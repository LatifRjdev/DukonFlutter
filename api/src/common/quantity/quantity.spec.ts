import { BadRequestException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { plainToInstance } from 'class-transformer';
import { validateSync } from 'class-validator';
import {
  IsQuantity,
  assertFitsUnit,
  formatQuantity,
  lineTotal,
  quantityWithUnit,
  toQuantity,
} from './quantity';
import { allowsFraction } from './units';

class Sold {
  @IsQuantity()
  quantity: number;
}

class Counted {
  @IsQuantity({ allowZero: true })
  quantity: number;
}

const accepts = (dto: new () => object, quantity: unknown) =>
  validateSync(plainToInstance(dto, { quantity })).length === 0;

describe('quantity', () => {
  it('should allow a fraction only for what is weighed or measured', () => {
    expect(['KG', 'L', 'M'].map((u) => allowsFraction(u as never))).toEqual([
      true,
      true,
      true,
    ]);
    expect(
      ['PCS', 'PACK', 'BOX'].map((u) => allowsFraction(u as never)),
    ).toEqual([false, false, false]);
  });

  it('should refuse a fraction of a whole unit and name the product', () => {
    const lamp = { name: 'Лампа', unit: 'PCS' as const };
    expect(() => assertFitsUnit(2, lamp)).not.toThrow();
    expect(() =>
      assertFitsUnit(new Prisma.Decimal('2.000'), lamp),
    ).not.toThrow();
    try {
      assertFitsUnit(1.5, lamp);
      throw new Error('was accepted');
    } catch (e) {
      const refusal = e as BadRequestException;
      expect(refusal.getStatus()).toBe(400);
      expect(refusal.getResponse()).toEqual({
        message: 'Лампа is sold in whole units only: 1.5 PCS',
        code: 'QUANTITY_NOT_WHOLE',
      });
    }
  });

  it('should take a fraction of a weighed product', () => {
    expect(() =>
      assertFitsUnit(1.533, { name: 'Сахар', unit: 'KG' }),
    ).not.toThrow();
  });

  it('should compare as numbers and not as text', () => {
    expect(toQuantity(new Prisma.Decimal('9.5')).lt(toQuantity('10.5'))).toBe(
      true,
    );
    expect(toQuantity(0.1).add(0.2).eq(0.3)).toBe(true);
  });

  it('should round a line to whole dirams, halves up', () => {
    expect(lineTotal('12.50', 1.5).toFixed(2)).toBe('18.75');
    expect(lineTotal(9.99, '1.333').toFixed(2)).toBe('13.32');
    expect(lineTotal('0.67', 1.5).toFixed(3)).toBe('1.010');
  });

  it('should write a quantity as it is read in Russian', () => {
    expect(formatQuantity(new Prisma.Decimal('1.500'))).toBe('1,5');
    expect(formatQuantity(10)).toBe('10');
    expect(quantityWithUnit('1.533', 'KG')).toBe('1,533 кг');
    expect(quantityWithUnit(3, 'BOX')).toBe('3 кор');
  });

  it('should accept grams and refuse finer or empty amounts', () => {
    expect(accepts(Sold, 0.3)).toBe(true);
    expect(accepts(Sold, 0.001)).toBe(true);
    expect(accepts(Sold, 3)).toBe(true);
    expect(accepts(Sold, 0)).toBe(false);
    expect(accepts(Sold, -1)).toBe(false);
    expect(accepts(Sold, 1.0001)).toBe(false);
    expect(accepts(Sold, 1e-7)).toBe(false);
    expect(accepts(Sold, 'abc')).toBe(false);
    // The column holds nine digits before the point.
    expect(accepts(Sold, 1_000_000_000)).toBe(false);
  });

  it('should accept zero where nothing left is a valid answer', () => {
    expect(accepts(Counted, 0)).toBe(true);
    expect(accepts(Counted, 1.0001)).toBe(false);
  });
});
