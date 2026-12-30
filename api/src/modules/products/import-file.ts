import * as ExcelJS from 'exceljs';
import JSZip from 'jszip';
import type { ProductUnit } from '@prisma/client';
import {
  QUANTITY_DECIMALS,
  UNIT_LABELS,
  allowsFraction,
} from '../../common/quantity/units';

// Everything here works on a file somebody uploaded, so it runs only in the
// child process that import-file-sandbox.ts starts, never in the API itself.

export interface ParsedRow {
  row: number;
  name: string;
  barcode?: string;
  category?: string;
  purchasePrice?: number;
  salePrice: number;
  quantity: number;
  unit: ProductUnit;
  description?: string;
}

export interface RowError {
  row: number;
  field: string;
  message: string;
}

export interface ParsedFile {
  rows: ParsedRow[];
  errors: RowError[];
}

export type ImportFileProblem = 'not-xlsx' | 'no-sheets' | 'too-much-data';

export type ImportFileOutcome =
  | ParsedFile
  | { problem: ImportFileProblem; detail?: string };

/**
 * How much an uploaded .xlsx may unpack to, all parts together.
 *
 * The 5 MB upload cap is on the compressed file, and repetitive XML shrinks
 * about 300 times: a 354 KB file can unpack to 100 MB. Measured: 1000 ordinary
 * products unpack to 0.5 MB, 1000 products with 3000-character descriptions
 * to 5.8 MB.
 */
const MAX_UNPACKED_BYTES = 10 * 1024 * 1024;

const UNIT_MAP: Record<string, ProductUnit> = {
  шт: 'PCS',
  штук: 'PCS',
  штука: 'PCS',
  pcs: 'PCS',
  кг: 'KG',
  kg: 'KG',
  л: 'L',
  литр: 'L',
  l: 'L',
  м: 'M',
  метр: 'M',
  m: 'M',
  уп: 'PACK',
  упаковка: 'PACK',
  pack: 'PACK',
  кор: 'BOX',
  коробка: 'BOX',
  box: 'BOX',
};

/**
 * `10,5`, `1 000 шт`, or a number, which a formula may have left with a tail
 * like 10.299999999999999. NaN when it is none of these.
 */
function readQuantity(raw: ExcelJS.CellValue): number {
  if (!raw) return 0;
  const value =
    typeof raw === 'number'
      ? raw
      : Number(
          /^(\d+(?:[.,]\d+)?)\D*$/
            .exec(String(raw).replace(/\s/g, ''))?.[1]
            .replace(',', '.'),
        );
  return Number(value.toFixed(QUANTITY_DECIMALS));
}

export async function parseImportFile(
  file: Buffer,
): Promise<ImportFileOutcome> {
  try {
    if (!(await unpacksWithinLimit(file))) return { problem: 'too-much-data' };
    const workbook = new ExcelJS.Workbook();
    // Drop-down lists often cover whole columns, and ExcelJS stores one entry
    // per cell: a million for each column. The import has no use for them.
    await workbook.xlsx.load(file as any, {
      ignoreNodes: ['dataValidations'],
    });
    const sheet = workbook.worksheets[0];
    if (!sheet) return { problem: 'no-sheets' };
    return readRows(sheet);
  } catch (e) {
    return { problem: 'not-xlsx', detail: String(e) };
  }
}

/**
 * The sizes in the zip headers are set by whoever made the file, so the bytes
 * are counted while inflating. JSZip is what ExcelJS opens the file with, so
 * both see the same list of parts.
 */
async function unpacksWithinLimit(file: Buffer): Promise<boolean> {
  const zip = await JSZip.loadAsync(file);
  let unpacked = 0;
  for (const part of Object.values(zip.files)) {
    if (part.dir) continue;
    unpacked += await inflatedSize(part, MAX_UNPACKED_BYTES - unpacked);
    if (unpacked > MAX_UNPACKED_BYTES) return false;
  }
  return true;
}

/** Unpacked size of one part. Stops inflating once it is over `limit`. */
function inflatedSize(part: JSZip.JSZipObject, limit: number): Promise<number> {
  return new Promise((resolve, reject) => {
    let size = 0;
    const stream = part.nodeStream();
    stream.on('data', (chunk: Buffer) => {
      size += chunk.length;
      if (size > limit) {
        stream.pause();
        resolve(size);
      }
    });
    stream.on('end', () => resolve(size));
    stream.on('error', reject);
  });
}

function readRows(sheet: ExcelJS.Worksheet): ImportFileOutcome {
  const rows: ParsedRow[] = [];
  const errors: RowError[] = [];

  sheet.eachRow((row, rowNumber) => {
    if (rowNumber === 1) return; // skip header

    const name = row.getCell(1).text?.trim();
    const barcode = row.getCell(2).text?.trim() || undefined;
    const category = row.getCell(3).text?.trim() || undefined;
    const purchasePriceRaw = row.getCell(4).value;
    const salePriceRaw = row.getCell(5).value;
    const quantityRaw = row.getCell(6).value;
    const unitRaw = row.getCell(7).text?.trim()?.toLowerCase() || 'шт';
    const description = row.getCell(8).text?.trim() || undefined;

    // Skip completely empty rows
    if (!name && !barcode && !salePriceRaw) return;

    // Validate name
    if (!name) {
      errors.push({
        row: rowNumber,
        field: 'name',
        message: 'Название обязательно',
      });
      return;
    }

    // Validate sale price
    const salePrice =
      typeof salePriceRaw === 'number'
        ? salePriceRaw
        : parseFloat(String(salePriceRaw));
    if (!salePrice || isNaN(salePrice) || salePrice <= 0) {
      errors.push({
        row: rowNumber,
        field: 'salePrice',
        message: 'Цена продажи обязательна и должна быть > 0',
      });
      return;
    }

    const purchasePrice = purchasePriceRaw
      ? typeof purchasePriceRaw === 'number'
        ? purchasePriceRaw
        : parseFloat(String(purchasePriceRaw))
      : undefined;
    if (
      purchasePrice !== undefined &&
      (isNaN(purchasePrice) || purchasePrice < 0)
    ) {
      errors.push({
        row: rowNumber,
        field: 'purchasePrice',
        message: 'Некорректная цена закупки',
      });
      return;
    }

    const quantity = readQuantity(quantityRaw);
    if (isNaN(quantity) || quantity < 0) {
      errors.push({
        row: rowNumber,
        field: 'quantity',
        message: 'Некорректное количество',
      });
      return;
    }

    const unit = UNIT_MAP[unitRaw] || 'PCS';
    if (!allowsFraction(unit) && !Number.isInteger(quantity)) {
      errors.push({
        row: rowNumber,
        field: 'quantity',
        message: `Для единицы «${UNIT_LABELS[unit]}» количество должно быть целым`,
      });
      return;
    }

    rows.push({
      row: rowNumber,
      name,
      barcode,
      category,
      purchasePrice,
      salePrice,
      quantity,
      unit,
      description,
    });
  });

  // The file stores a repeated text once, but every row that uses it is sent
  // to the API with its own copy.
  const textLength = rows.reduce(
    (sum, r) =>
      sum +
      r.name.length +
      (r.barcode?.length ?? 0) +
      (r.category?.length ?? 0) +
      (r.description?.length ?? 0),
    0,
  );
  if (textLength > MAX_UNPACKED_BYTES) return { problem: 'too-much-data' };

  return { rows, errors };
}
