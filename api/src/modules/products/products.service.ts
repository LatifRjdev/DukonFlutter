import {
  BadRequestException,
  Injectable,
  NotFoundException,
  ConflictException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateProductDto } from './dto/create-product.dto';
import { UpdateProductDto } from './dto/update-product.dto';
import { ProductQueryDto } from './dto/product-query.dto';
import { Prisma, ProductUnit } from '@prisma/client';
import { assertWithinPlanLimit } from '../../common/guards/plan-limit.helper';
import { checkStaffPermission } from '../../common/guards/permission-check.helper';
import { hasFeatureFlag } from '../../common/guards/feature-flag.helper';
import {
  assertFitsUnit,
  fitsUnit,
  toQuantity,
} from '../../common/quantity/quantity';

@Injectable()
export class ProductsService {
  constructor(private prisma: PrismaService) {}

  async create(storeId: string, dto: CreateProductDto) {
    // F2.1: enforce plan-limit before any write. Counts only active rows
    // so soft-deleted products don't burn quota (paired with F3.1 fix).
    const activeCount = await this.prisma.product.count({
      where: { storeId, isActive: true },
    });
    await assertWithinPlanLimit(
      this.prisma,
      storeId,
      'maxProducts',
      activeCount,
    );

    this.assertStockFitsUnit(dto, dto.name, dto.unit || 'PCS');
    await this.claimCodes(storeId, dto);

    return this.prisma.product.create({
      data: {
        storeId,
        name: dto.name,
        sku: dto.sku,
        barcode: dto.barcode,
        description: dto.description,
        categoryId: dto.categoryId,
        supplierId: dto.supplierId,
        costPrice: dto.costPrice,
        sellPrice: dto.sellPrice,
        wholesalePrice: dto.wholesalePrice,
        quantity: dto.quantity || 0,
        minQuantity: dto.minQuantity || 0,
        unit: dto.unit || 'PCS',
        imageUrl: dto.imageUrl,
      },
      include: { category: true, supplier: true },
    });
  }

  private assertStockFitsUnit(
    {
      quantity,
      minQuantity,
    }: Pick<UpdateProductDto, 'quantity' | 'minQuantity'>,
    name: string,
    unit: ProductUnit,
  ) {
    for (const value of [quantity, minQuantity]) {
      if (value != null) assertFitsUnit(value, { name, unit });
    }
  }

  /**
   * Makes sure the codes can be used, or says which one cannot.
   *
   * Deleting a product only hides it, and its row keeps the codes. Whoever
   * needs one next takes it over: the same goods may be entered again.
   */
  private async claimCodes(
    storeId: string,
    { barcode, sku }: Pick<Partial<CreateProductDto>, 'barcode' | 'sku'>,
    productId?: string,
  ) {
    const taken = async (code: Prisma.ProductWhereInput) =>
      (await this.prisma.product.count({
        where: {
          storeId,
          isActive: true,
          ...code,
          ...(productId && { id: { not: productId } }),
        },
      })) > 0;

    if (sku && (await taken({ sku }))) {
      throw new ConflictException({
        message: 'Товар с таким артикулом уже есть',
        code: 'SKU_TAKEN',
      });
    }
    if (barcode && (await taken({ barcode }))) {
      throw new ConflictException({
        message: 'Товар с таким штрихкодом уже есть',
        code: 'BARCODE_TAKEN',
      });
    }

    const release = (code: Prisma.ProductUpdateManyArgs) =>
      this.prisma.product.updateMany({
        where: { storeId, isActive: false, ...code.where },
        data: code.data,
      });
    if (sku) await release({ where: { sku }, data: { sku: null } });
    if (barcode) await release({ where: { barcode }, data: { barcode: null } });
  }

  async findAll(
    storeId: string,
    query: ProductQueryDto,
    requestingUserId?: string,
  ) {
    // F3.1: soft-deleted (isActive=false) products previously remained
    // visible in list + total count. Default to active-only here; pass
    // `?includeArchived=true` to see archived rows.
    const where: Prisma.ProductWhereInput = { storeId };
    if (!query.includeArchived) {
      where.isActive = true;
    }

    if (query.search) {
      where.OR = [
        { name: { contains: query.search, mode: 'insensitive' } },
        { sku: { contains: query.search, mode: 'insensitive' } },
        { barcode: { contains: query.search, mode: 'insensitive' } },
      ];
    }

    if (query.categoryId) where.categoryId = query.categoryId;
    if (query.inStock === true) where.quantity = { gt: 0 };
    if (query.inStock === false) where.quantity = { lte: 0 };
    if (query.stock) where.AND = this.stockFilter(query.stock);

    const orderBy: Prisma.ProductOrderByWithRelationInput = {};
    if (query.sortBy) {
      (orderBy as any)[query.sortBy] = query.sortOrder || 'desc';
    }
    // The id settles ties: an import creates every product at one moment, and
    // without it a product could show up on two pages, or on none.
    const effectiveOrderBy: Prisma.ProductOrderByWithRelationInput[] = [
      Object.keys(orderBy).length ? orderBy : { createdAt: 'desc' },
      { id: 'desc' },
    ];
    const limit = query.limit || 20;

    let products: any[];
    let total: number;

    // "Low stock" means quantity <= minQuantity (and quantity > 0, since an
    // out-of-stock product is a distinct concept handled by inStock=false).
    // That's a column-vs-column comparison on the same row, which Prisma's
    // query builder cannot express in `where`. There's no existing
    // $queryRaw precedent in this module/module set, so rather than bolt on
    // raw SQL for this one filter, fetch rows matching every other filter
    // normally, apply the low-stock predicate in application code, and
    // paginate the filtered result ourselves. Store catalogs are bounded in
    // size, so loading the filtered set before paginating is fine here.
    if (query.lowStock) {
      const candidates = await this.prisma.product.findMany({
        where,
        include: { category: { select: { id: true, name: true } } },
        orderBy: effectiveOrderBy,
      });
      const filtered = candidates.filter(
        (p) =>
          toQuantity(p.quantity).gt(0) &&
          toQuantity(p.quantity).lte(p.minQuantity),
      );
      total = filtered.length;
      products = filtered.slice(query.skip, query.skip + limit);
    } else {
      const [data, count] = await Promise.all([
        this.prisma.product.findMany({
          where,
          include: { category: { select: { id: true, name: true } } },
          orderBy: effectiveOrderBy,
          skip: query.skip,
          take: limit,
        }),
        this.prisma.product.count({ where }),
      ]);
      products = data;
      total = count;
    }

    // Field-level gating (not a route guard): the list endpoint stays open
    // to every role, but `paybackPercent` is only computed/exposed when the
    // caller both has the `products.viewProfitability` permission AND the
    // store's plan carries `hasBatchProfitability`. Missing caller id (e.g.
    // an internal/service call with no authenticated user) fails closed.
    let canViewProfitability = false;
    if (requestingUserId) {
      const [hasPermission, planHasFlag] = await Promise.all([
        checkStaffPermission(this.prisma, storeId, requestingUserId, [
          'products.viewProfitability',
        ]),
        hasFeatureFlag(this.prisma, storeId, 'hasBatchProfitability'),
      ]);
      canViewProfitability = hasPermission && planHasFlag;
    }

    // Known/deliberate N+1 for v1: computing paybackPercent per row calls
    // getBatchProfitability once per product. Not batched/cached by design
    // for this task — out of scope.
    //
    // getBatchProfitability internally requires isActive:true and throws
    // NotFoundException otherwise. Since `products` here can include
    // archived (isActive=false) rows when the caller passed
    // ?includeArchived=true, that throw is expected for archived rows, not
    // a genuine "unknown id" — degrade to paybackPercent: null for that row
    // instead of letting the rejection fail the whole page. Any other
    // error still propagates.
    const data = canViewProfitability
      ? await Promise.all(
          products.map(async (p) => {
            try {
              const { paybackPercent } = await this.getBatchProfitability(
                storeId,
                p.id,
              );
              return { ...p, paybackPercent };
            } catch (err) {
              if (err instanceof NotFoundException) {
                return { ...p, paybackPercent: null };
              }
              throw err;
            }
          }),
        )
      : products.map((p) => ({ ...p, paybackPercent: null }));

    return {
      data,
      total,
      page: query.page || 1,
      limit,
      totalPages: Math.ceil(total / limit),
      // With the first page only: scrolling on does not change it.
      summary: query.skip > 0 ? null : await this.stockSummary(where),
    };
  }

  private stockFilter(
    stock: NonNullable<ProductQueryDto['stock']>,
  ): Prisma.ProductWhereInput {
    if (stock === 'in') return { quantity: { gt: 0 } };
    if (stock === 'out') return { quantity: { lte: 0 } };
    const low = { quantity: { lte: this.prisma.product.fields.minQuantity } };
    return stock === 'low'
      ? { AND: [low, { quantity: { gt: 0 } }] }
      : { OR: [low, { quantity: { lte: 0 } }] };
  }

  /** What everything matching [where] is worth, not just the page returned. */
  private async stockSummary(where: Prisma.ProductWhereInput) {
    const products = await this.prisma.product.findMany({
      where,
      select: { quantity: true, sellPrice: true, costPrice: true },
    });
    let stockValue = new Prisma.Decimal(0);
    let stockCost = new Prisma.Decimal(0);
    for (const { quantity, sellPrice, costPrice } of products) {
      stockValue = stockValue.add(new Prisma.Decimal(sellPrice).mul(quantity));
      stockCost = stockCost.add(
        new Prisma.Decimal(costPrice ?? 0).mul(quantity),
      );
    }
    return {
      stockValue: stockValue.toNumber(),
      stockCost: stockCost.toNumber(),
    };
  }

  async findOne(storeId: string, id: string) {
    // F3.1: only return active products. Soft-deleted rows surface as 404.
    const product = await this.prisma.product.findFirst({
      where: { id, storeId, isActive: true },
      include: { category: true, supplier: true },
    });
    if (!product) throw new NotFoundException('Product not found');
    return product;
  }

  async findByBarcode(storeId: string, barcode: string) {
    const product = await this.prisma.product.findUnique({
      where: { storeId_barcode: { storeId, barcode } },
      include: { category: true },
    });
    if (!product?.isActive) throw new NotFoundException('Product not found');
    return product;
  }

  async update(storeId: string, id: string, dto: UpdateProductDto) {
    const product = await this.findOne(storeId, id);
    const unit = dto.unit ?? product.unit;
    this.assertStockFitsUnit(dto, product.name, unit);
    // What the request leaves as it is has to fit the new unit too.
    const kept = [
      dto.quantity ?? product.quantity,
      dto.minQuantity ?? product.minQuantity,
    ];
    if (!kept.every((value) => fitsUnit(value, unit))) {
      throw new BadRequestException({
        message: `Остаток «${product.name}» дробный: сначала сделайте его целым, потом меняйте единицу`,
        code: 'UNIT_NEEDS_WHOLE_STOCK',
      });
    }
    await this.claimCodes(storeId, dto, id);
    return this.prisma.product.update({
      where: { id },
      data: dto as any,
      include: { category: true, supplier: true },
    });
  }

  async remove(storeId: string, id: string) {
    await this.findOne(storeId, id);
    return this.prisma.product.update({
      where: { id },
      data: { isActive: false },
    });
  }

  // Finds the product's most recent PURCHASE stock movement ("the anchor" /
  // "the batch") and computes how much of it has sold, for how much
  // revenue and profit, and how far the batch is from cash-payback.
  async getBatchProfitability(storeId: string, id: string) {
    const [product, anchor] = await Promise.all([
      this.prisma.product.findFirst({ where: { id, storeId, isActive: true } }),
      this.prisma.stockMovement.findFirst({
        where: { productId: id, type: 'PURCHASE' },
        orderBy: { createdAt: 'desc' },
      }),
    ]);
    if (!product) throw new NotFoundException('Product not found');

    const remainingQuantity = Number(product.quantity);
    const remainingStockValue = product.costPrice
      ? new Prisma.Decimal(product.costPrice).mul(remainingQuantity).toNumber()
      : null;

    if (!anchor || anchor.totalCost == null) {
      return {
        hasBatch: false,
        batchQuantity: null,
        batchCost: null,
        soldQuantity: null,
        revenue: null,
        profitEarned: null,
        remainingQuantity,
        remainingStockValue,
        paybackPercent: null,
        paybackShortfall: null,
      };
    }

    const soldItems = await this.prisma.saleItem.findMany({
      where: {
        productId: id,
        sale: { storeId, createdAt: { gte: anchor.createdAt } },
      },
      select: {
        quantity: true,
        refundedQuantity: true,
        costPrice: true,
        total: true,
        sale: { select: { discount: true, subtotal: true } },
      },
    });

    let soldQuantity = toQuantity(0);
    let revenue = new Prisma.Decimal(0);
    let profitEarned = new Prisma.Decimal(0);
    for (const item of soldItems) {
      const netQty = toQuantity(item.quantity).sub(item.refundedQuantity);
      soldQuantity = soldQuantity.add(netQty);
      // F-RACE-2 pattern (see sales.service.ts refund()): `total` already
      // nets out any *line-level* discount, so pro-rate it to the
      // non-refunded quantity rather than recomputing from unitPrice. But
      // `total` does NOT reflect the *sale-level* discount (Sale.discount),
      // which is applied once across the whole sale and never written back
      // onto individual SaleItem.total rows — so apply that same
      // proportional ratio here too, exactly as refund() does.
      const perUnitNet = new Prisma.Decimal(item.total).div(item.quantity);
      let lineRevenue = perUnitNet.mul(netQty);
      const saleDiscount = item.sale.discount as unknown as number;
      const saleSubtotal = item.sale.subtotal as unknown as number;
      if (saleDiscount > 0 && saleSubtotal > 0) {
        const ratio = new Prisma.Decimal(1).sub(
          new Prisma.Decimal(item.sale.discount).div(item.sale.subtotal),
        );
        lineRevenue = lineRevenue.mul(ratio);
      }
      revenue = revenue.add(lineRevenue);
      const costSnapshot =
        item.costPrice != null
          ? new Prisma.Decimal(item.costPrice)
          : new Prisma.Decimal(0);
      profitEarned = profitEarned.add(
        lineRevenue.sub(costSnapshot.mul(netQty)),
      );
    }

    const batchCost = new Prisma.Decimal(anchor.totalCost);
    const paybackPercent = batchCost.gt(0)
      ? revenue.div(batchCost).mul(100).toNumber()
      : null;
    // Negative = the batch has not yet earned back its full cash cost
    // (this many TJS still short of payback). Positive or zero = the
    // batch has fully paid for itself; this is profit beyond payback.
    const paybackShortfall = revenue.sub(batchCost).toNumber();

    return {
      hasBatch: true,
      batchQuantity: Number(anchor.quantity),
      batchCost: batchCost.toNumber(),
      soldQuantity: soldQuantity.toNumber(),
      revenue: revenue.toNumber(),
      profitEarned: profitEarned.toNumber(),
      remainingQuantity,
      remainingStockValue,
      paybackPercent,
      paybackShortfall,
    };
  }
}
