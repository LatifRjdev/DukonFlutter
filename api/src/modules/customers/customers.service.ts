import {
  Injectable,
  NotFoundException,
  ConflictException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditLogService } from '../../common/audit/audit-log.service';
import { TelegramService } from '../telegram/telegram.service';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { CreateCustomerPaymentDto } from './dto/create-payment.dto';
import { Prisma } from '@prisma/client';

export const CUSTOMER_FILTERS = ['debt', 'vip', 'new'] as const;
export type CustomerFilter = (typeof CUSTOMER_FILTERS)[number];

const NEW_CUSTOMER_DAYS = 30;

/** Filtered here rather than in the app: the app only has one page. */
function customerFilter(filter: CustomerFilter): Prisma.CustomerWhereInput {
  switch (filter) {
    case 'debt':
      return { debt: { gt: 0 } };
    case 'vip':
      return {
        OR: [{ loyaltyPoints: { gt: 1000 } }, { totalSpent: { gt: 50000 } }],
      };
    case 'new':
      return {
        createdAt: {
          gt: new Date(Date.now() - NEW_CUSTOMER_DAYS * 86_400_000),
        },
      };
  }
}

@Injectable()
export class CustomersService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditLogService,
    private telegram: TelegramService,
  ) {}

  async create(storeId: string, dto: CreateCustomerDto) {
    if (dto.phone) {
      const existing = await this.prisma.customer.findUnique({
        where: { storeId_phone: { storeId, phone: dto.phone } },
      });
      if (existing)
        throw new ConflictException('Customer with this phone already exists');
    }

    return this.prisma.customer.create({
      data: {
        storeId,
        name: dto.name,
        phone: dto.phone,
        email: dto.email,
        birthday: dto.birthday ? new Date(dto.birthday) : undefined,
        notes: dto.notes,
      },
    });
  }

  async findAll(
    storeId: string,
    page = 1,
    limit = 20,
    search?: string,
    filter?: CustomerFilter,
  ) {
    const where: Prisma.CustomerWhereInput = { storeId, isActive: true };
    if (filter) where.AND = customerFilter(filter);

    if (search) {
      where.OR = [
        { name: { contains: search, mode: 'insensitive' } },
        { phone: { contains: search, mode: 'insensitive' } },
      ];
    }

    const [data, total, sums] = await Promise.all([
      this.prisma.customer.findMany({
        where,
        orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.customer.count({ where }),
      this.prisma.customer.aggregate({ where, _sum: { debt: true } }),
    ]);

    return {
      data,
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
      summary: { debt: Number(sums._sum.debt ?? 0) },
    };
  }

  async findOne(storeId: string, id: string) {
    // F5.2: only return active customers. Soft-deleted rows surface as 404.
    const customer = await this.prisma.customer.findFirst({
      where: { id, storeId, isActive: true },
      include: {
        sales: {
          orderBy: { createdAt: 'desc' },
          take: 10,
          select: {
            id: true,
            receiptNo: true,
            total: true,
            createdAt: true,
            status: true,
          },
        },
      },
    });
    if (!customer) throw new NotFoundException('Customer not found');
    return customer;
  }

  async update(storeId: string, id: string, dto: UpdateCustomerDto) {
    await this.findOne(storeId, id);
    return this.prisma.customer.update({
      where: { id },
      data: {
        ...dto,
        // null clears a date entered by mistake; undefined leaves it be.
        birthday: dto.birthday ? new Date(dto.birthday) : dto.birthday,
      },
    });
  }

  async remove(storeId: string, id: string) {
    await this.findOne(storeId, id);
    return this.prisma.customer.update({
      where: { id },
      data: { isActive: false },
    });
  }

  async getDebts(storeId: string, customerId: string) {
    await this.findOne(storeId, customerId);

    const sales = await this.prisma.sale.findMany({
      where: {
        customerId,
        storeId,
        debtAmount: { gt: 0 },
        // A partly returned sale can still be owed for. Leaving it out hid
        // the only row the customer could pay against.
        status: { in: ['COMPLETED', 'PARTIALLY_RETURNED'] },
      },
      orderBy: { createdAt: 'desc' },
      select: {
        id: true,
        receiptNo: true,
        total: true,
        debtAmount: true,
        createdAt: true,
        status: true,
      },
    });

    const customer = await this.prisma.customer.findUnique({
      where: { id: customerId },
      select: { debt: true },
    });

    return {
      customerId,
      totalDebt: customer?.debt ?? 0,
      sales,
    };
  }

  async addPayment(
    storeId: string,
    customerId: string,
    dto: CreateCustomerPaymentDto,
    receivedBy?: string,
  ) {
    await this.findOne(storeId, customerId);

    // E.3: idempotent on localId. Offline-replay path may push the
    // same payment twice; return the existing row instead of double-
    // decrementing the debt.
    if (dto.localId) {
      const existing = await this.prisma.debtPayment.findFirst({
        where: { localId: dto.localId, sale: { storeId, customerId } },
      });
      if (existing) return existing;
    }

    const sale = await this.prisma.sale.findFirst({
      where: { id: dto.saleId, customerId, storeId },
    });

    if (!sale) {
      throw new NotFoundException('Sale not found for this customer and store');
    }

    if (Number(sale.debtAmount) <= 0) {
      throw new BadRequestException('This sale has no outstanding debt');
    }

    if (dto.amount > Number(sale.debtAmount)) {
      throw new BadRequestException(
        'Payment amount exceeds the outstanding debt for this sale',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      // F-RACE-3: under concurrency two payments each = full debt
      // both passed the pre-tx check at default READ COMMITTED, both
      // wrote a debt_payment row, then both decremented. The clamp-
      // to-0 safety net hid the overpayment in the aggregate but
      // left orphan payment rows recording money that wasn't owed.
      // Atomic conditional update makes the DB enforce "you can only
      // pay off what's still owed".
      const result = await tx.sale.updateMany({
        where: {
          id: dto.saleId,
          debtAmount: { gte: dto.amount },
        },
        data: { debtAmount: { decrement: dto.amount } },
      });
      if (result.count === 0) {
        throw new ConflictException(
          'Payment amount exceeds remaining debt (another payment may have just settled it).',
        );
      }

      const payment = await tx.debtPayment.create({
        data: {
          shiftId: await this.lockOpenShift(tx, storeId, receivedBy),
          saleId: dto.saleId,
          amount: dto.amount,
          method: dto.method,
          notes: dto.notes,
          localId: dto.localId,
        },
      });

      // Customer.debt is the rolling aggregate across all sales —
      // guard with a conditional decrement so the same race can't
      // push it negative. The clamp-to-0 fallback stays as belt-
      // and-braces for legacy data.
      await tx.customer.updateMany({
        where: { id: customerId, debt: { gte: dto.amount } },
        data: { debt: { decrement: dto.amount } },
      });
      await tx.customer.updateMany({
        where: { id: customerId, debt: { lt: 0 } },
        data: { debt: 0 },
      });

      // D.3: log debt payment for audit. Caller may not have actor
      // context (e.g. batch reconcile), so default to 'system'.
      void this.audit.record(
        'system',
        'debt.payment',
        'debt_payment',
        payment.id,
        {
          saleId: dto.saleId,
          customerId,
          amount: dto.amount,
          method: dto.method,
        },
      );

      return payment;
    });
  }

  /**
   * The shift whose drawer the money goes into: the open one of whoever takes
   * it. Locked like a sale's, so it cannot close without counting this.
   */
  private async lockOpenShift(
    tx: Prisma.TransactionClient,
    storeId: string,
    userId?: string,
  ): Promise<string | undefined> {
    if (!userId) return undefined;
    const open = { storeId, status: 'OPEN' as const, staff: { userId } };
    const shift = await tx.shift.findFirst({
      where: open,
      select: { id: true },
    });
    if (!shift) return undefined;
    await tx.$queryRaw`SELECT id FROM shifts WHERE id = ${shift.id} FOR UPDATE`;
    const still = await tx.shift.count({ where: { ...open, id: shift.id } });
    return still ? shift.id : undefined;
  }

  async getPayments(storeId: string, customerId: string) {
    await this.findOne(storeId, customerId);

    return this.prisma.debtPayment.findMany({
      where: {
        sale: {
          customerId,
          storeId,
        },
      },
      orderBy: { createdAt: 'desc' },
      include: {
        sale: {
          select: {
            id: true,
            receiptNo: true,
            total: true,
            debtAmount: true,
          },
        },
      },
    });
  }

  async linkTelegram(
    storeId: string,
    customerId: string,
    username: string,
  ): Promise<void> {
    const customer = await this.prisma.customer.findFirst({
      where: { id: customerId, storeId, isActive: true },
    });
    if (!customer) throw new NotFoundException('Customer not found');

    const chatId = await this.telegram.resolveUsername(username);
    if (!chatId)
      throw new NotFoundException(
        'Telegram user not found or account is private',
      );

    await this.prisma.customer.update({
      where: { id: customerId },
      data: { telegramChatId: chatId },
    });
  }
}
