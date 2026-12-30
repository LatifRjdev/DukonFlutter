import {
  Injectable,
  NotFoundException,
  ConflictException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { OMIT_PAY } from '../staff/staff-pay';
import { OpenShiftDto } from './dto/open-shift.dto';
import { CloseShiftDto } from './dto/close-shift.dto';
import { Prisma, Shift } from '@prisma/client';
import { closedShiftFigures, computeShiftTotals } from './shift-totals';

@Injectable()
export class ShiftsService {
  constructor(private prisma: PrismaService) {}

  /**
   * Resolve the Staff record for the current user in the given store.
   * Store owners may not have a Staff record, so we also check ownership.
   */
  private async getStaffId(storeId: string, userId: string): Promise<string> {
    const staff = await this.prisma.staff.findUnique({
      where: { storeId_userId: { storeId, userId } },
      select: { id: true, isActive: true },
    });

    if (!staff || !staff.isActive) {
      throw new BadRequestException(
        'You do not have an active staff record in this store',
      );
    }

    return staff.id;
  }

  /**
   * The figures of a shift are stored when it closes. Until then its columns
   * hold zeros, so what it has sold so far is worked out here.
   */
  private async withTotals<T extends Shift>(shift: T): Promise<T> {
    if (shift.status !== 'OPEN') return shift;
    const soFar = await computeShiftTotals(this.prisma, shift);
    return {
      ...shift,
      salesTotal: soFar.salesTotal,
      salesCount: soFar.salesCount,
      cashSales: soFar.cashSales,
      cardSales: soFar.cardSales,
      debtSales: soFar.debtSales,
      debtCollected: soFar.debtCollected,
      expectedCash: soFar.expectedCash,
    };
  }

  async openShift(storeId: string, userId: string, dto: OpenShiftDto) {
    const staffId = await this.getStaffId(storeId, userId);

    // E.1: idempotent on localId. If a queued offline open-shift
    // arrives twice (network blip + replay), return the existing
    // shift instead of throwing the active-shift conflict.
    if (dto.localId) {
      const existing = await this.prisma.shift.findFirst({
        where: { storeId, staffId, localId: dto.localId },
        include: {
          staff: {
            omit: OMIT_PAY,
            include: { user: { select: { id: true, name: true } } },
          },
        },
      });
      if (existing) return existing;
    }

    // Check no active shift exists for this staff
    const activeShift = await this.prisma.shift.findFirst({
      where: { storeId, staffId, status: 'OPEN' },
    });

    if (activeShift) {
      throw new ConflictException(
        'You already have an active shift. Close it before opening a new one.',
      );
    }

    return this.prisma.shift.create({
      data: {
        storeId,
        staffId,
        openingCash: dto.openingCash,
        status: 'OPEN',
        localId: dto.localId,
      },
      include: {
        staff: {
          omit: OMIT_PAY,
          include: { user: { select: { id: true, name: true } } },
        },
      },
    });
  }

  async closeShift(storeId: string, shiftId: string, userId: string, dto: CloseShiftDto) {
    const staffId = await this.getStaffId(storeId, userId);

    return this.prisma.$transaction(async (tx) => {
      // A sale being written locks its shift too, so by the time this returns
      // either the sale is committed and counted below, or it will see the
      // shift closed and correct the figures itself.
      await tx.$queryRaw`SELECT id FROM shifts WHERE id = ${shiftId} FOR UPDATE`;
      const shift = await tx.shift.findFirst({
        where: { id: shiftId, storeId, staffId, status: 'OPEN' },
      });

      if (!shift) {
        throw new NotFoundException(
          'Active shift not found. It may be already closed or does not belong to you.',
        );
      }

      const closingCash = new Prisma.Decimal(dto.closingCash);
      const cashWithdrawals =
        dto.cashWithdrawals === undefined
          ? shift.cashWithdrawals
          : new Prisma.Decimal(dto.cashWithdrawals);
      return tx.shift.update({
        where: { id: shiftId },
        data: {
          ...closedShiftFigures(
            await computeShiftTotals(tx, { ...shift, cashWithdrawals }),
            closingCash,
          ),
          cashWithdrawals,
          closedAt: new Date(),
          closingCash,
          status: 'CLOSED',
        },
        include: {
          staff: {
            omit: OMIT_PAY,
            include: { user: { select: { id: true, name: true } } },
          },
        },
      });
    });
  }

  async findCurrent(storeId: string, userId: string) {
    const staffId = await this.getStaffId(storeId, userId);

    const shift = await this.prisma.shift.findFirst({
      where: { storeId, staffId, status: 'OPEN' },
      include: {
        staff: {
          omit: OMIT_PAY,
          include: { user: { select: { id: true, name: true } } },
        },
      },
    });

    if (!shift) {
      throw new NotFoundException('No active shift found');
    }

    return this.withTotals(shift);
  }

  async findAll(
    storeId: string,
    page = 1,
    limit = 20,
    staffId?: string,
    dateFrom?: string,
    dateTo?: string,
  ) {
    const where: Prisma.ShiftWhereInput = { storeId };

    if (staffId) {
      where.staffId = staffId;
    }

    if (dateFrom || dateTo) {
      where.openedAt = {};
      if (dateFrom) {
        where.openedAt.gte = new Date(dateFrom);
      }
      if (dateTo) {
        where.openedAt.lte = new Date(dateTo);
      }
    }

    const [data, total] = await Promise.all([
      this.prisma.shift.findMany({
        where,
        orderBy: { openedAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
        include: {
          staff: {
            omit: OMIT_PAY,
            include: { user: { select: { id: true, name: true } } },
          },
        },
      }),
      this.prisma.shift.count({ where }),
    ]);

    return {
      data: await Promise.all(data.map((shift) => this.withTotals(shift))),
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
    };
  }

  async findOne(storeId: string, shiftId: string) {
    const shift = await this.prisma.shift.findFirst({
      where: { id: shiftId, storeId },
      include: {
        staff: {
          omit: OMIT_PAY,
          include: { user: { select: { id: true, name: true } } },
        },
      },
    });

    if (!shift) {
      throw new NotFoundException('Shift not found');
    }

    return this.withTotals(shift);
  }

  async getZReport(storeId: string, shiftId: string) {
    const shift = await this.prisma.shift.findFirst({
      where: { id: shiftId, storeId },
      include: {
        staff: {
          omit: OMIT_PAY,
          include: { user: { select: { id: true, name: true } } },
        },
      },
    });

    if (!shift) {
      throw new NotFoundException('Shift not found');
    }

    // A closed shift reports the figures it closed with, the ones its
    // `difference` was worked out from. Recomputing would let a refund made
    // next week change a report that has already been printed and signed.
    const totals =
      shift.status === 'CLOSED' && shift.expectedCash
        ? {
            salesTotal: shift.salesTotal,
            salesCount: shift.salesCount,
            cashSales: shift.cashSales,
            cardSales: shift.cardSales,
            debtSales: shift.debtSales,
            returnsTotal: shift.returnsTotal,
            returnsCount: shift.returnsCount,
            debtCollected: shift.debtCollected,
            cashReturns: shift.openingCash
              .add(shift.cashSales)
              .add(shift.debtCollected)
              .sub(shift.cashWithdrawals)
              .sub(shift.expectedCash),
            expectedCash: shift.expectedCash,
          }
        : await computeShiftTotals(this.prisma, shift);

    // Top 3 products by quantity sold in this shift
    const topProducts = await this.prisma.saleItem.groupBy({
      by: ['productId', 'productName', 'unit'],
      where: {
        sale: { shiftId, status: { not: 'CANCELLED' } },
      },
      _sum: { quantity: true, total: true },
      orderBy: { _sum: { quantity: 'desc' } },
      take: 3,
    });

    return {
      shift: {
        id: shift.id,
        storeId: shift.storeId,
        staffId: shift.staffId,
        staffName: shift.staff?.user?.name,
        openedAt: shift.openedAt,
        closedAt: shift.closedAt,
        status: shift.status,
        notes: shift.notes,
      },
      sales: {
        cashTotal: totals.cashSales,
        cardTotal: totals.cardSales,
        debtTotal: totals.debtSales,
        total: totals.salesTotal,
        count: totals.salesCount,
      },
      returns: {
        count: totals.returnsCount,
        total: totals.returnsTotal,
      },
      cashDrawer: {
        opening: shift.openingCash,
        cashSales: totals.cashSales,
        cashReturns: totals.cashReturns,
        debtCollected: totals.debtCollected,
        withdrawals: shift.cashWithdrawals,
        expected: totals.expectedCash,
        actual: shift.closingCash,
        difference: shift.difference,
      },
      topProducts: topProducts.map((p) => ({
        productId: p.productId,
        productName: p.productName,
        quantitySold: p._sum.quantity,
        unit: p.unit,
        totalRevenue: p._sum.total,
      })),
    };
  }
}
