import { BadRequestException } from '@nestjs/common';
import { Prisma, ProductUnit } from '@prisma/client';
import { ValidateBy } from 'class-validator';
import { QUANTITY_DECIMALS, UNIT_LABELS, allowsFraction } from './units';

const SMALLEST = 0.001;
const LARGEST = 999_999_999;

type Quantity = Prisma.Decimal | number | string;

/**
 * Quantities are compared and added only through this.
 *
 * `<`, `>=` and `+` take two Prisma Decimals without a word from the compiler
 * and treat them as text: 10.5 is then less than 9.5.
 */
export const toQuantity = (value: Quantity) => new Prisma.Decimal(value);

/** `1,5`, `10`: no zeros at the end. */
export const formatQuantity = (value: Quantity) =>
  toQuantity(value).toFixed().replace('.', ',');

export const quantityWithUnit = (value: Quantity, unit: ProductUnit) =>
  `${formatQuantity(value)} ${UNIT_LABELS[unit]}`;

export const fitsUnit = (quantity: Quantity, unit: ProductUnit) =>
  allowsFraction(unit) || toQuantity(quantity).isInteger();

/**
 * The code is for a sale made now; the message is for one sent later: the app
 * reads the product's name out of it, as it does out of "Insufficient stock".
 */
export const notWhole = (
  quantity: Quantity,
  name: string,
  unit: ProductUnit,
) => ({
  message: `${name} is sold in whole units only: ${toQuantity(quantity).toFixed()} ${unit}`,
  code: 'QUANTITY_NOT_WHOLE',
});

export function assertFitsUnit(
  quantity: Quantity,
  { name, unit }: { name: string; unit: ProductUnit },
) {
  if (!fitsUnit(quantity, unit)) {
    throw new BadRequestException(notWhole(quantity, name, unit));
  }
}

/**
 * What a line costs, in whole dirams. Rounded line by line, as the app does:
 * otherwise the lines on a receipt do not add up to its total.
 */
export const lineTotal = (price: Quantity, quantity: Quantity) =>
  toQuantity(price)
    .mul(quantity)
    .toDecimalPlaces(2, Prisma.Decimal.ROUND_HALF_UP);

/**
 * A quantity in a request. Whether the unit allows a fraction is checked later.
 *
 * Not `IsNumber({ maxDecimalPlaces })`: it throws on 1e-7, and the client gets
 * a 500 instead of a refusal.
 */
export const IsQuantity = ({ allowZero = false } = {}) =>
  ValidateBy({
    name: 'isQuantity',
    validator: {
      validate: (value: unknown) =>
        typeof value === 'number' &&
        Number.isFinite(value) &&
        value >= (allowZero ? 0 : SMALLEST) &&
        value <= LARGEST &&
        toQuantity(value).decimalPlaces() <= QUANTITY_DECIMALS,
      defaultMessage: () =>
        `Количество должно быть числом ${allowZero ? 'от нуля' : 'больше нуля'}, ` +
        `не больше ${QUANTITY_DECIMALS} знаков после запятой`,
    },
  });
