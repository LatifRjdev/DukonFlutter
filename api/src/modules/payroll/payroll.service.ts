import {
  Injectable,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { CalculatePayrollDto } from './dto/calculate-payroll.dto';
import { CreateAdjustmentDto } from './dto/create-adjustment.dto';

@Injectable()
export class PayrollService {
  constructor(private prisma: PrismaService) {}

  async calculate(storeId: string, dto: CalculatePayrollDto) {
    const { month, year } = dto;

    // 1. FindOrCreate PayrollPeriod
    let period = await this.prisma.payrollPeriod.findFirst({
      where: { storeId, month, year },
    });

    if (!period) {
      period = await this.prisma.payrollPeriod.create({
        data: {
          storeId,
          month,
          year,
          status: 'DRAFT',
          totalAmount: 0,
          paidAmount: 0,
        },
      });
    }

    // 2. Get all active staff in store
    const staffList = await this.prisma.staff.findMany({
      where: { storeId, isActive: true },
      include: { user: { select: { name: true, phone: true, avatar: true } } },
    });

    // Date range for the month
    const startDate = new Date(year, month - 1, 1);
    const endDate = new Date(year, month, 1);

    const figures: {
      staffId: string;
      baseSalary: number;
      commission: number;
      commissionRate: number;
      salesTotal: number;
      shiftsWorked: number;
    }[] = [];
    for (const staff of staffList) {
      const baseSalary = Number(staff.salary) || 0;
      const commissionRate = Number(staff.commission) || 0;

      // Count closed shifts in the month
      const shiftsWorked = await this.prisma.shift.count({
        where: {
          staffId: staff.id,
          status: 'CLOSED',
          openedAt: { gte: startDate, lt: endDate },
        },
      });

      // Sum sales total by staffId in the month
      const salesAgg = await this.prisma.sale.aggregate({
        where: {
          staffId: staff.id,
          storeId,
          status: { not: 'CANCELLED' },
          createdAt: { gte: startDate, lt: endDate },
        },
        _sum: { total: true, refundedAmount: true },
      });

      // Commission is on what the customer kept.
      const salesTotal =
        (Number(salesAgg._sum.total) || 0) -
        (Number(salesAgg._sum.refundedAmount) || 0);
      const commission = (salesTotal * commissionRate) / 100;

      figures.push({
        staffId: staff.id,
        baseSalary,
        commission,
        commissionRate,
        salesTotal,
        shiftsWorked,
      });
    }

    const periodId = period.id;
    return this.prisma.$transaction(async (tx) => {
      await this.lockPeriod(tx, periodId);

      for (const { staffId, ...figure } of figures) {
        const existing = await tx.payroll.findFirst({
          where: { payrollPeriodId: periodId, staffId },
          include: { adjustments: true },
        });
        // What has been handed over stays as it was, whatever the salary or
        // the sales look like now.
        if (existing?.isPaid) continue;

        const totalAmount =
          figure.baseSalary +
          figure.commission +
          this.netAdjustments(existing?.adjustments ?? []);

        // 3. Upsert Payroll record
        await tx.payroll.upsert({
          where: {
            payrollPeriodId_staffId: { payrollPeriodId: periodId, staffId },
          },
          create: {
            payrollPeriodId: periodId,
            staffId,
            ...figure,
            shiftsExpected: 26,
            totalAmount,
            isPaid: false,
          },
          update: { ...figure, totalAmount },
        });
      }

      // 4. Update PayrollPeriod totals and status
      await this.recalculatePeriod(tx, periodId);

      // 5. Return full period with payrolls
      return this.findOneWithClient(tx, storeId, periodId);
    });
  }

  async findAll(storeId: string) {
    return this.prisma.payrollPeriod.findMany({
      where: { storeId },
      orderBy: [{ year: 'desc' }, { month: 'desc' }],
      include: {
        _count: { select: { payrolls: true } },
      },
    });
  }

  async findOne(storeId: string, periodId: string) {
    return this.findOneWithClient(this.prisma, storeId, periodId);
  }

  // Shared query shape for findOne, usable with either the outer `this.prisma`
  // client or a `tx` transaction client. Using `tx` here (from inside an
  // active $transaction) ensures the read sees the transaction's own
  // uncommitted writes instead of a stale pre-mutation snapshot from a
  // separate connection/context.
  private async findOneWithClient(
    client: any,
    storeId: string,
    periodId: string,
  ) {
    const period = await client.payrollPeriod.findFirst({
      where: { id: periodId, storeId },
      include: {
        payrolls: {
          include: {
            staff: {
              include: {
                user: { select: { name: true, phone: true, avatar: true } },
              },
            },
            adjustments: {
              orderBy: { date: 'desc' },
            },
          },
          orderBy: { totalAmount: 'desc' },
        },
      },
    });

    if (!period) throw new NotFoundException('Payroll period not found');
    return period;
  }

  async addAdjustment(
    storeId: string,
    periodId: string,
    dto: CreateAdjustmentDto,
  ) {
    const period = await this.prisma.payrollPeriod.findFirst({
      where: { id: periodId, storeId },
    });
    if (!period) throw new NotFoundException('Payroll period not found');

    const { staffId } = dto;
    return this.prisma.$transaction(async (tx) => {
      await this.lockPeriod(tx, periodId);

      // Omitting staffId applies the adjustment to every staff member on this
      // period (mobile's "ID сотрудника (необязательно)" field) rather than
      // one specific payroll record.
      const payrolls = await tx.payroll.findMany({
        where: { payrollPeriodId: periodId, ...(staffId && { staffId }) },
      });
      if (payrolls.length === 0) {
        throw new NotFoundException(
          staffId
            ? 'Payroll record not found for this staff'
            : 'No payroll records found for this period',
        );
      }
      const unpaid = payrolls.filter((p) => !p.isPaid);
      if (unpaid.length === 0) {
        throw new BadRequestException('Payroll already paid');
      }

      const adjustments = [];
      for (const payroll of unpaid) {
        adjustments.push(
          await tx.payrollAdjustment.create({
            data: {
              payrollId: payroll.id,
              type: dto.type,
              amount: dto.amount,
              description: dto.description,
              date: dto.date ? new Date(dto.date) : new Date(),
            },
          }),
        );
        await this.recalculatePayroll(tx, payroll.id);
      }
      await this.recalculatePeriod(tx, periodId);

      return staffId ? adjustments[0] : adjustments;
    });
  }

  async removeAdjustment(
    storeId: string,
    periodId: string,
    adjustmentId: string,
  ) {
    const period = await this.prisma.payrollPeriod.findFirst({
      where: { id: periodId, storeId },
    });
    if (!period) throw new NotFoundException('Payroll period not found');

    return this.prisma.$transaction(async (tx) => {
      await this.lockPeriod(tx, periodId);

      const adjustment = await tx.payrollAdjustment.findFirst({
        where: { id: adjustmentId, payroll: { payrollPeriodId: periodId } },
      });
      if (!adjustment) throw new NotFoundException('Adjustment not found');
      const payroll = await tx.payroll.findUnique({
        where: { id: adjustment.payrollId },
      });
      if (payroll?.isPaid) {
        throw new BadRequestException('Payroll already paid');
      }

      await tx.payrollAdjustment.delete({ where: { id: adjustmentId } });

      // Recalculate payroll totalAmount
      await this.recalculatePayroll(tx, adjustment.payrollId);
      await this.recalculatePeriod(tx, periodId);

      return { message: 'Adjustment deleted successfully' };
    });
  }

  async payOne(storeId: string, periodId: string, payrollId: string) {
    const period = await this.prisma.payrollPeriod.findFirst({
      where: { id: periodId, storeId },
    });
    if (!period) throw new NotFoundException('Payroll period not found');

    return this.prisma.$transaction(async (tx) => {
      await this.lockPeriod(tx, periodId);

      const payroll = await tx.payroll.findFirst({
        where: { id: payrollId, payrollPeriodId: periodId },
      });
      if (!payroll) throw new NotFoundException('Payroll record not found');
      if (payroll.isPaid) throw new BadRequestException('Payroll already paid');

      await tx.payroll.update({
        where: { id: payrollId },
        data: { isPaid: true, paidAt: new Date() },
      });
      await this.recordExpense(tx, period, [payrollId]);

      await this.recalculatePeriod(tx, periodId);

      return this.findOneWithClient(tx, storeId, periodId);
    });
  }

  async payAll(storeId: string, periodId: string) {
    const period = await this.prisma.payrollPeriod.findFirst({
      where: { id: periodId, storeId },
    });
    if (!period) throw new NotFoundException('Payroll period not found');

    return this.prisma.$transaction(async (tx) => {
      await this.lockPeriod(tx, periodId);

      const unpaid = await tx.payroll.findMany({
        where: { payrollPeriodId: periodId, isPaid: false },
        select: { id: true },
      });
      const ids = unpaid.map((p) => p.id);
      await tx.payroll.updateMany({
        where: { id: { in: ids } },
        data: { isPaid: true, paidAt: new Date() },
      });
      await this.recordExpense(tx, period, ids);

      await this.recalculatePeriod(tx, periodId);

      return this.findOneWithClient(tx, storeId, periodId);
    });
  }

  /**
   * A salary handed over is money spent. Left out of the expenses, it made the
   * profit look higher by the whole payroll until somebody typed it in.
   *
   * One sum with no names: whoever may enter expenses is not always allowed to
   * see who is paid what.
   */
  private async recordExpense(
    tx: Prisma.TransactionClient,
    period: { storeId: string; month: number; year: number },
    payrollIds: string[],
  ) {
    const { _sum } = await tx.payroll.aggregate({
      where: { id: { in: payrollIds } },
      _sum: { totalAmount: true },
    });
    if (!_sum.totalAmount?.gt(0)) return;
    const month = String(period.month).padStart(2, '0');
    await tx.expense.create({
      data: {
        storeId: period.storeId,
        category: 'SALARY',
        amount: _sum.totalAmount,
        description: `Зарплата за ${month}.${period.year}`,
      },
    });
  }

  /**
   * Every change to a period takes this first. Paying, adjusting and
   * recalculating all read a payroll and write a total back, so whichever ran
   * second used to work from figures the first had already replaced.
   */
  private async lockPeriod(tx: Prisma.TransactionClient, periodId: string) {
    await tx.$queryRaw`SELECT id FROM payroll_periods WHERE id = ${periodId} FOR UPDATE`;
  }

  private netAdjustments(adjustments: { type: string; amount: unknown }[]) {
    return adjustments.reduce(
      (sum, a) =>
        a.type === 'BONUS' ? sum + Number(a.amount) : sum - Number(a.amount),
      0,
    );
  }

  private async recalculatePayroll(tx: any, payrollId: string) {
    const payroll = await tx.payroll.findUnique({
      where: { id: payrollId },
      include: { adjustments: true },
    });

    const totalAmount =
      Number(payroll.baseSalary) +
      Number(payroll.commission) +
      this.netAdjustments(payroll.adjustments);

    await tx.payroll.update({
      where: { id: payrollId },
      data: { totalAmount },
    });
  }

  private async recalculatePeriod(tx: any, periodId: string) {
    const payrolls = await tx.payroll.findMany({
      where: { payrollPeriodId: periodId },
    });

    const totalAmount = payrolls.reduce(
      (sum: number, p: any) => sum + Number(p.totalAmount),
      0,
    );
    const paidAmount = payrolls
      .filter((p: any) => p.isPaid)
      .reduce((sum: number, p: any) => sum + Number(p.totalAmount), 0);

    const allPaid = payrolls.length > 0 && payrolls.every((p: any) => p.isPaid);
    const somePaid = payrolls.some((p: any) => p.isPaid);

    let status = 'CALCULATED';
    if (allPaid) status = 'PAID';
    else if (somePaid) status = 'PARTIALLY_PAID';

    await tx.payrollPeriod.update({
      where: { id: periodId },
      data: { totalAmount, paidAmount, status },
    });
  }
}
