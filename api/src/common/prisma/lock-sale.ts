import { Prisma } from '@prisma/client';

/**
 * Locks one sale row until the transaction ends.
 *
 * Everything that gives units or money back (a refund, an online-order
 * cancellation) works out what is left from what was already returned. Two of
 * them reading at once both see the same remainder and both give it back.
 * Read the sale and its items only after this returns; a debt payment needs no
 * explicit lock because its conditional UPDATE waits on the same row.
 */
export async function lockSale(
  tx: Prisma.TransactionClient,
  saleId: string,
): Promise<void> {
  await tx.$queryRaw`SELECT id FROM sales WHERE id = ${saleId} FOR UPDATE`;
}
