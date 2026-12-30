import { plainToInstance } from 'class-transformer';
import { validate } from 'class-validator';
import { ReceiptTemplateDto } from './receipt-template.dto';

describe('ReceiptTemplateDto', () => {
  const check = (body: object) =>
    validate(plainToInstance(ReceiptTemplateDto, body), {
      whitelist: true,
      forbidNonWhitelisted: true,
    });

  it('should accept every field the app sends', async () => {
    expect(
      await check({
        header: 'Дукони Алишер',
        footer: 'Ташаккур!',
        fontSize: 'large',
        paperWidth: '58mm',
        showDate: false,
        showCashier: false,
        showDiscount: true,
      }),
    ).toEqual([]);
  });

  it('should refuse a paper or a letter size nobody can print', async () => {
    const errors = await check({ fontSize: 'huge', paperWidth: '100mm' });

    expect(errors.map((e) => e.property)).toEqual(['fontSize', 'paperWidth']);
  });
});
