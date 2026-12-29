import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ConflictException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateSupplierDto } from './dto/create-supplier.dto';
import { UpdateSupplierDto } from './dto/update-supplier.dto';
import { CreateSupplierPaymentDto } from './dto/create-payment.dto';
import { Prisma } from '@prisma/client';

@Injectable()
export class SuppliersService {
  constructor(private prisma: PrismaService) {}

  async create(storeId: string, dto: CreateSupplierDto) {
    return this.prisma.supplier.create({
      data: { storeId, ...dto },
    });
  }

  async findAll(storeId: string, page = 1, limit = 20, search?: string) {
    const where: Prisma.SupplierWhereInput = { storeId };

    if (search) {
      where.OR = [
        { name: { contains: search, mode: 'insensitive' } },
        { phone: { contains: search, mode: 'insensitive' } },
      ];
    }

    const [data, total, sums] = await Promise.all([
      this.prisma.supplier.findMany({
        where,
        orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.supplier.count({ where }),
      this.prisma.supplier.aggregate({ where, _sum: { debt: true } }),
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
    const supplier = await this.prisma.supplier.findFirst({
      where: { id, storeId },
      include: {
        products: {
          where: { isActive: true },
          select: { id: true, name: true, sellPrice: true, quantity: true },
          take: 50,
        },
      },
    });
    if (!supplier) throw new NotFoundException('Supplier not found');
    return supplier;
  }

  async update(storeId: string, id: string, dto: UpdateSupplierDto) {
    await this.findOne(storeId, id);
    return this.prisma.supplier.update({
      where: { id },
      data: dto,
    });
  }

  /**
   * Deleting a supplier destroys their payment history with them, so this
   * refuses while any payment exists.
   *
   * That refusal used to come from the database: `supplier_payments` had an
   * ON DELETE RESTRICT foreign key, which surfaced as a raw Prisma constraint
   * error rather than something a user could read. Account deletion needed
   * that key to cascade — a merchant deleting their account must not be
   * blocked by their own supplier history — so the guarantee moved up here,
   * where it can say what is wrong and still holds for this endpoint.
   */
  async remove(storeId: string, id: string) {
    await this.findOne(storeId, id);

    const paymentCount = await this.prisma.supplierPayment.count({
      where: { supplierId: id },
    });
    if (paymentCount > 0) {
      throw new BadRequestException(
        `Supplier has ${paymentCount} recorded payment(s). ` +
          'Deleting them would erase that financial history.',
      );
    }

    return this.prisma.supplier.delete({ where: { id } });
  }

  async getDebts(storeId: string, supplierId: string) {
    const supplier = await this.findOne(storeId, supplierId);

    const recentPayments = await this.prisma.supplierPayment.findMany({
      where: { supplierId, storeId },
      orderBy: { createdAt: 'desc' },
      take: 20,
    });

    return {
      supplierId,
      debt: supplier.debt,
      recentPayments,
    };
  }

  async addPayment(
    storeId: string,
    supplierId: string,
    dto: CreateSupplierPaymentDto,
  ) {
    const supplier = await this.findOne(storeId, supplierId);

    // E.3: idempotent on localId. Offline-replay path may push the
    // same payment twice; return the existing row instead of double-
    // decrementing the supplier debt.
    if (dto.localId) {
      const existing = await this.prisma.supplierPayment.findUnique({
        where: { storeId_localId: { storeId, localId: dto.localId } },
      });
      if (existing) return existing;
    }

    if (Number(supplier.debt) <= 0) {
      throw new BadRequestException('This supplier has no outstanding debt');
    }

    if (dto.amount > Number(supplier.debt)) {
      throw new BadRequestException(
        'Payment amount exceeds the outstanding debt',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      // The check above can be out of date by now. Letting the database
      // compare and subtract in one step stops two payments from settling the
      // same debt; clamping it to zero afterwards only hid the overpayment.
      const { count } = await tx.supplier.updateMany({
        where: { id: supplierId, debt: { gte: dto.amount } },
        data: { debt: { decrement: dto.amount } },
      });
      if (count === 0) {
        throw new ConflictException(
          'Payment amount exceeds remaining debt (another payment may have just settled it).',
        );
      }

      const payment = await tx.supplierPayment.create({
        data: {
          storeId,
          supplierId,
          amount: dto.amount,
          method: dto.method,
          notes: dto.notes,
          localId: dto.localId ?? null,
        },
      });

      return payment;
    });
  }

  async getPayments(storeId: string, supplierId: string) {
    await this.findOne(storeId, supplierId);

    return this.prisma.supplierPayment.findMany({
      where: { supplierId, storeId },
      orderBy: { createdAt: 'desc' },
    });
  }
}
