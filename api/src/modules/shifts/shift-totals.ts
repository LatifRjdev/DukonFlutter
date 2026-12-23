import { Prisma } from '@prisma/client';

type Client = Pick<Prisma.TransactionClient, 'sale'>;

/**
 * What a shift sold, gave back, and should have in the drawer.
 *
 * One definition for closing a shift, the Z-report of an open one, and a sale
 * that syncs in after its shift closed.
 *
 * Sales are gross and returns are listed separately, so a returned sale still
 * counts in `salesTotal`. It has to: the drawer took its cash before giving it
 * back, and subtracting a return from takings that leave the sale out counts
 * it twice.
 *
 * Only cash moves the drawer. A sale puts in what was paid less change, and a
 * refund takes out what was returned less the part that cancelled debt. Card
 * sales do neither.
 *
 * Two things this cannot see, because nothing records them against a shift:
 * cash collected later against a customer's debt, and a refund paid out of a
 * different shift's drawer than the one that made the sale.
 */
export async function computeShiftTotals(
  client: Client,
  shift: {
    id: string;
    openingCash: Prisma.Decimal;
    cashWithdrawals: Prisma.Decimal;
  },
) {
  const sales = await client.sale.findMany({
    where: { shiftId: shift.id, status: { not: 'CANCELLED' } },
    select: {
      total: true,
      paymentType: true,
      paidAmount: true,
      change: true,
      refundedAmount: true,
      refundedDebt: true,
    },
  });

  const zero = new Prisma.Decimal(0);
  let salesTotal = zero;
  let cashSales = zero;
  let cardSales = zero;
  let debtSales = zero;
  let returnsTotal = zero;
  let returnsCount = 0;
  let cashReturns = zero;

  for (const sale of sales) {
    const received = sale.paidAmount.sub(sale.change);
    salesTotal = salesTotal.add(sale.total);
    debtSales = debtSales.add(sale.total.sub(received));
    if (sale.paymentType === 'CARD') {
      cardSales = cardSales.add(received);
    } else {
      cashSales = cashSales.add(received);
      cashReturns = cashReturns.add(sale.refundedAmount.sub(sale.refundedDebt));
    }
    if (sale.refundedAmount.gt(0)) {
      returnsCount += 1;
      returnsTotal = returnsTotal.add(sale.refundedAmount);
    }
  }

  return {
    salesTotal,
    salesCount: sales.length,
    cashSales,
    cardSales,
    debtSales,
    returnsTotal,
    returnsCount,
    cashReturns,
    expectedCash: shift.openingCash
      .add(cashSales)
      .sub(cashReturns)
      .sub(shift.cashWithdrawals),
  };
}

/** The columns a closed shift stores, given the cash counted at closing. */
export function closedShiftFigures(
  totals: Awaited<ReturnType<typeof computeShiftTotals>>,
  closingCash: Prisma.Decimal,
) {
  // cashReturns has no column: it follows from the ones that do.
  const { cashReturns: _derived, ...stored } = totals;
  return { ...stored, difference: closingCash.sub(totals.expectedCash) };
}
