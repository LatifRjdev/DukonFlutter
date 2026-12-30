import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateExpenseDto } from './dto/create-expense.dto';
import { UpdateExpenseDto } from './dto/update-expense.dto';
import { ExpenseQueryDto } from './dto/expense-query.dto';
import { Prisma } from '@prisma/client';

// A bare day ("2026-12-29") means that whole day on the shop's calendar, as it
// does in the other reports. An exact moment is taken as it is.
const isDay = (value: string) => value.length === 10;

function periodStart(value: string): Date {
  const date = new Date(value);
  if (isDay(value)) date.setHours(0, 0, 0, 0);
  return date;
}

function periodEnd(value: string): Date {
  const date = new Date(value);
  if (isDay(value)) date.setHours(23, 59, 59, 999);
  return date;
}

@Injectable()
export class ExpensesService {
  constructor(private prisma: PrismaService) {}

  async create(storeId: string, dto: CreateExpenseDto) {
    // Entered without a network and sent again after a lost reply.
    if (dto.localId) {
      const existing = await this.prisma.expense.findUnique({
        where: { storeId_localId: { storeId, localId: dto.localId } },
      });
      if (existing) return existing;
    }

    return this.prisma.expense.create({
      data: {
        storeId,
        category: dto.category,
        amount: dto.amount,
        description: dto.description,
        notes: dto.notes,
        receiptUrl: dto.receiptUrl,
        isRecurring: dto.isRecurring,
        recurringDay: dto.recurringDay,
        date: dto.date ? new Date(dto.date) : undefined,
        localId: dto.localId,
      },
    });
  }

  async findAll(storeId: string, query: ExpenseQueryDto) {
    const where: Prisma.ExpenseWhereInput = { storeId };

    if (query.category) {
      where.category = query.category;
    }

    if (query.startDate || query.endDate) {
      where.date = {};
      if (query.startDate) where.date.gte = periodStart(query.startDate);
      if (query.endDate) where.date.lte = periodEnd(query.endDate);
    }

    if (query.search) {
      where.description = { contains: query.search, mode: 'insensitive' };
    }

    const limit = query.limit || 20;
    const page = query.page || 1;

    const [data, total, sums] = await Promise.all([
      this.prisma.expense.findMany({
        where,
        orderBy: [{ date: 'desc' }, { id: 'desc' }],
        skip: query.skip,
        take: limit,
      }),
      this.prisma.expense.count({ where }),
      this.prisma.expense.aggregate({ where, _sum: { amount: true } }),
    ]);

    return {
      data,
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
      summary: { amount: Number(sums._sum.amount ?? 0) },
    };
  }

  async findOne(storeId: string, id: string) {
    const expense = await this.prisma.expense.findFirst({
      where: { id, storeId },
    });
    if (!expense) throw new NotFoundException('Expense not found');
    return expense;
  }

  async update(storeId: string, id: string, dto: UpdateExpenseDto) {
    await this.findOne(storeId, id);
    return this.prisma.expense.update({
      where: { id },
      data: {
        ...dto,
        date: dto.date ? new Date(dto.date) : undefined,
      },
    });
  }

  async remove(storeId: string, id: string) {
    await this.findOne(storeId, id);
    return this.prisma.expense.delete({ where: { id } });
  }
}
