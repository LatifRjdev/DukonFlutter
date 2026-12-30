import type { ProductUnit } from '@prisma/client';

// No other imports: the process that reads uploaded Excel files uses this too,
// and it has little time and memory.

/** Grams, millilitres and millimetres; the columns are Decimal(12,3). */
export const QUANTITY_DECIMALS = 3;

export const UNIT_LABELS: Record<ProductUnit, string> = {
  PCS: 'шт',
  KG: 'кг',
  L: 'л',
  M: 'м',
  PACK: 'уп',
  BOX: 'кор',
};

/** Sugar is sold by the gram, lamps are not. */
export const allowsFraction = (unit: ProductUnit) =>
  unit === 'KG' || unit === 'L' || unit === 'M';
