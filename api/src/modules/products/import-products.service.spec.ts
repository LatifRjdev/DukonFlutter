import 'reflect-metadata';
import { Test } from '@nestjs/testing';
import { BadRequestException } from '@nestjs/common';
import * as ExcelJS from 'exceljs';
import JSZip from 'jszip';
import { readImportFile } from './import-file-sandbox';
import { ImportProductsService } from './import-products.service';
import { PrismaService } from '../../prisma/prisma.service';

describe('ImportProductsService — parseFile guard', () => {
  let service: ImportProductsService;

  beforeEach(async () => {
    const moduleRef = await Test.createTestingModule({
      providers: [
        ImportProductsService,
        { provide: PrismaService, useValue: {} },
      ],
    }).compile();
    service = moduleRef.get(ImportProductsService);
  });

  it('should throw BadRequestException when buffer is empty (zero bytes)', async () => {
    await expect(
      (service as any).parseFile(Buffer.alloc(0)),
    ).rejects.toBeInstanceOf(BadRequestException);
  });

  it('should throw BadRequestException when buffer is null', async () => {
    await expect((service as any).parseFile(null)).rejects.toBeInstanceOf(
      BadRequestException,
    );
  });

  it('should include a descriptive message in the exception', async () => {
    await expect(
      (service as any).parseFile(Buffer.alloc(0)),
    ).rejects.toMatchObject({ message: 'Файл пустой или повреждён' });
  });
});

const SHEET = 'xl/worksheets/sheet1.xml';
const TOO_MUCH_DATA =
  'В файле слишком много данных. Оставьте только список товаров (до 1000 строк) и загрузите файл снова';
const NOT_XLSX =
  'Не удалось открыть файл. Сохраните таблицу в формате Excel (.xlsx) и загрузите её снова';

const TOO_COMPLEX =
  'Не удалось прочитать таблицу: в ней слишком сложное оформление. Скопируйте товары в наш шаблон и загрузите его';

async function productFile(count: number, description = 'Описание') {
  const workbook = new ExcelJS.Workbook();
  const sheet = workbook.addWorksheet('Товары');
  sheet.addRow(['Название', 'Штрихкод', 'Категория', 'Закупка', 'Продажа']);
  for (let i = 1; i <= count; i++) {
    sheet.addRow([
      `Товар ${i}`,
      String(4900000000000 + i),
      `Категория ${i % 20}`,
      100,
      150,
      10,
      'шт',
      `${description} ${i}`,
    ]);
  }
  return Buffer.from(await workbook.xlsx.writeBuffer());
}

/** A valid product file with extra or replaced parts, compressed like Excel does. */
async function productFileWith(parts: Record<string, string>) {
  const zip = await JSZip.loadAsync(await productFile(1));
  for (const [name, content] of Object.entries(parts)) zip.file(name, content);
  return zip.generateAsync({ type: 'nodebuffer', compression: 'DEFLATE' });
}

function sheetXmlOf(bytes: number) {
  const rows: string[] = [];
  for (let size = 0, r = 1; size < bytes; r++) {
    const row = `<row r="${r}"><c r="A${r}" t="inlineStr"><is><t>x</t></is></c></row>`;
    rows.push(row);
    size += row.length;
  }
  return `<worksheet><sheetData>${rows.join('')}</sheetData></worksheet>`;
}

/** Overwrites the unpacked size that the zip headers declare for one part. */
function forgeDeclaredSize(file: Buffer, name: string, size: number) {
  const forged = Buffer.from(file);
  let patched = 0;
  for (
    let at = forged.indexOf(name);
    at !== -1;
    at = forged.indexOf(name, at + 1)
  ) {
    if (forged.readUInt32LE(at - 46) === 0x02014b50) {
      forged.writeUInt32LE(size, at - 46 + 24); // central directory
      patched++;
    } else if (forged.readUInt32LE(at - 30) === 0x04034b50) {
      forged.writeUInt32LE(size, at - 30 + 22); // local header
      patched++;
    }
  }
  expect(patched).toBe(2);
  return forged;
}

// 10.5 kg used to be read as 10 without a word.
describe('ImportProductsService — quantities', () => {
  const service = new ImportProductsService({} as PrismaService);
  const read = async (quantity: ExcelJS.CellValue, unit: string) => {
    const workbook = new ExcelJS.Workbook();
    const sheet = workbook.addWorksheet('Товары');
    sheet.addRow(['Название']);
    sheet.addRow(['Товар', '', '', 1, 2, quantity, unit]);
    const { rows, errors } = await service.parseFile(
      Buffer.from(await workbook.xlsx.writeBuffer()),
    );
    return errors.length
      ? errors.map((e) => [e.row, e.field, e.message])
      : rows[0].quantity;
  };

  it('should read a fraction of a kilogram typed either way', async () => {
    expect(await read(10.5, 'кг')).toBe(10.5);
    expect(await read('10,5', 'кг')).toBe(10.5);
    expect(await read(' 1.533 ', 'л')).toBe(1.533);
    expect(await read(null, 'кг')).toBe(0);
    expect(await read(12, 'шт')).toBe(12);
  });

  it('should read the number people write with spaces or words', async () => {
    expect(await read('10 шт', 'шт')).toBe(10);
    expect(await read('1 000,5 кг', 'кг')).toBe(1000.5);
  });

  it('should drop the noise a formula leaves after the grams', async () => {
    expect(await read(0.1 + 0.2, 'кг')).toBe(0.3);
    expect(await read(2.9999999999999996, 'шт')).toBe(3);
  });

  it('should refuse a fraction of a piece and name the row', async () => {
    expect(await read(10.5, 'шт')).toEqual([
      [2, 'quantity', 'Для единицы «шт» количество должно быть целым'],
    ]);
    expect(await read('2,5', 'коробка')).toEqual([
      [2, 'quantity', 'Для единицы «кор» количество должно быть целым'],
    ]);
  });

  it.each(['много', '1,2,3', -1, '-0,5'])(
    'should refuse %p',
    async (quantity) => {
      expect(await read(quantity, 'кг')).toEqual([
        [2, 'quantity', 'Некорректное количество'],
      ]);
    },
  );
});

// The app shows a refusal in its own words and in the shop's language, so it
// has to be told which one it is.
describe('ImportProductsService — why a file was refused', () => {
  const service = new ImportProductsService({} as PrismaService);
  const codeOf = (work: Promise<unknown>) =>
    work.then(
      () => null,
      (e: BadRequestException) => (e.getResponse() as { code?: string }).code,
    );

  it('should name the reason', async () => {
    const text = Buffer.from('name;price');

    expect(await codeOf(service.parseFile(Buffer.alloc(0)))).toBe(
      'IMPORT_EMPTY',
    );
    expect(await codeOf(service.parseFile(text))).toBe('IMPORT_NOT_EXCEL');
    expect(
      await codeOf(service.importProducts('s', await productFile(0))),
    ).toBe('IMPORT_EMPTY');
  });
});

describe('ImportProductsService — unpacked size of the uploaded file', () => {
  const MB = 1024 * 1024;
  const service = new ImportProductsService({} as PrismaService);

  const expectRefused = async (file: Buffer, message: string) => {
    const error = await service.parseFile(file).then(
      () => null,
      (e: unknown) => e,
    );
    expect(error).toBeInstanceOf(BadRequestException);
    expect(error).toMatchObject({ message });
  };

  it('should read every row when the file holds 1000 products with long descriptions', async () => {
    const file = await productFile(
      1000,
      'Подробное описание товара '.repeat(20),
    );

    const { rows, errors } = await service.parseFile(file);

    expect(rows).toHaveLength(1000);
    expect(errors).toEqual([]);
    expect(rows[999]).toMatchObject({ name: 'Товар 1000', salePrice: 150 });
  });

  it('should refuse the file when one part unpacks to more than the limit', async () => {
    const file = await productFileWith({ [SHEET]: sheetXmlOf(11 * MB) });
    expect(file.length).toBeLessThan(MB);

    await expectRefused(file, TOO_MUCH_DATA);
  });

  it('should refuse the file when its parts exceed the limit only together', async () => {
    const file = await productFileWith({
      'xl/media/image1.png': 'a'.repeat(4 * MB),
      'xl/media/image2.png': 'b'.repeat(4 * MB),
      'xl/media/image3.png': 'c'.repeat(4 * MB),
    });

    await expectRefused(file, TOO_MUCH_DATA);
  });

  it('should refuse the file by its real size when the headers declare a small one', async () => {
    const file = await productFileWith({ [SHEET]: sheetXmlOf(11 * MB) });

    await expectRefused(forgeDeclaredSize(file, SHEET, 1000), TOO_MUCH_DATA);
  });

  it('should refuse the file as unreadable when a small part declares a wrong size', async () => {
    const file = await productFile(3);

    await expectRefused(forgeDeclaredSize(file, SHEET, 10), NOT_XLSX);
  });

  it('should ask for an .xlsx file when the upload is not a zip archive', async () => {
    await expectRefused(
      Buffer.from('Название;Цена\nЧай;15\n', 'utf-8'),
      NOT_XLSX,
    );
  });

  it('should ask for an .xlsx file when the archive is cut short', async () => {
    const file = await productFile(3);

    await expectRefused(file.subarray(0, file.length / 2), NOT_XLSX);
  });
});

describe('ImportProductsService — small files that expand while being read', () => {
  const service = new ImportProductsService({} as PrismaService);
  const WHOLE_SHEET = 'A1:XFD1048576';
  const sheet = (inner: string) => `<worksheet>${inner}</worksheet>`;
  const hugeRowNumber = sheet(
    '<sheetData><row r="4000000000"><c r="A4000000000"><v>1</v></c></row></sheetData>',
  );

  const refusal = (reading: Promise<unknown>) =>
    reading.then(
      () => null,
      (e: unknown) => e,
    );

  it.each([
    [
      'merged cells cover the whole sheet',
      {
        [SHEET]: sheet(
          `<sheetData/><mergeCells><mergeCell ref="${WHOLE_SHEET}"/></mergeCells>`,
        ),
      },
    ],
    [
      'a column definition spans billions of columns',
      {
        [SHEET]: sheet(
          '<cols><col min="1" max="4000000000"/></cols><sheetData/>',
        ),
      },
    ],
    [
      'a named range covers the whole sheet',
      {
        'xl/workbook.xml':
          '<workbook><sheets><sheet name="A" sheetId="1" r:id="rId1"/></sheets>' +
          '<definedNames><definedName name="n">A!$A$1:$XFD$1048576</definedName></definedNames></workbook>',
      },
    ],
  ])(
    'should refuse the file when %s',
    async (_case, parts) => {
      const file = await productFileWith(parts);
      expect(file.length).toBeLessThan(10_000);

      const error = await refusal(service.parseFile(file));

      expect(error).toBeInstanceOf(BadRequestException);
      expect(error).toMatchObject({ message: TOO_COMPLEX });
    },
    20_000,
  );

  it('should stop reading when the file takes longer than the time limit', async () => {
    const file = await productFileWith({ [SHEET]: hugeRowNumber });

    const error = await refusal(readImportFile(file, { timeoutMs: 1500 }));

    expect(error).toBeInstanceOf(BadRequestException);
    expect(error).toMatchObject({ message: TOO_COMPLEX });
  }, 20_000);

  it('should read files one at a time when several arrive together', async () => {
    const file = await productFileWith({ [SHEET]: hugeRowNumber });
    const started = Date.now();

    await Promise.all([
      refusal(readImportFile(file, { timeoutMs: 700 })),
      refusal(readImportFile(file, { timeoutMs: 700 })),
    ]);

    expect(Date.now() - started).toBeGreaterThanOrEqual(1400);
  }, 20_000);

  it('should refuse the file when one long text is repeated in thousands of cells', async () => {
    const rows = Array.from(
      { length: 5000 },
      (_, i) =>
        `<row r="${i + 2}"><c r="A${i + 2}" t="s"><v>0</v></c><c r="E${i + 2}"><v>5</v></c></row>`,
    );
    const file = await productFileWith({
      'xl/sharedStrings.xml': `<sst><si><t>${'ы'.repeat(30_000)}</t></si></sst>`,
      [SHEET]: sheet(`<sheetData>${rows.join('')}</sheetData>`),
    });

    const error = await refusal(service.parseFile(file));

    expect(error).toBeInstanceOf(BadRequestException);
    expect(error).toMatchObject({ message: TOO_MUCH_DATA });
  }, 20_000);

  it('should read the products when a drop-down list covers whole columns', async () => {
    const zip = await JSZip.loadAsync(await productFile(3));
    const xml = await zip.file(SHEET)!.async('string');
    const file = await productFileWith({
      'xl/sharedStrings.xml': await zip
        .file('xl/sharedStrings.xml')!
        .async('string'),
      [SHEET]: xml.replace(
        '</sheetData>',
        '</sheetData><dataValidations count="1"><dataValidation type="list" sqref="A2:H1048576">' +
          '<formula1>"шт,кг"</formula1></dataValidation></dataValidations>',
      ),
    });

    const { rows } = await service.parseFile(file);

    expect(rows.map((r) => r.name)).toEqual(['Товар 1', 'Товар 2', 'Товар 3']);
  }, 20_000);

  it('should give every row its category when the category cell is merged over them', async () => {
    const workbook = new ExcelJS.Workbook();
    const products = workbook.addWorksheet('Товары');
    products.addRow(['Название', 'Штрихкод', 'Категория', 'Закупка', 'Цена']);
    products.addRow(['Чай', '', 'Напитки', 5, 10]);
    products.addRow(['Кофе', '', '', 20, 30]);
    products.mergeCells('C2:C3');

    const { rows } = await service.parseFile(
      Buffer.from(await workbook.xlsx.writeBuffer()),
    );

    expect(rows.map((r) => r.category)).toEqual(['Напитки', 'Напитки']);
  }, 20_000);
});
