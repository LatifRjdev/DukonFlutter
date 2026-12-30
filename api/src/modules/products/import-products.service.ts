import { Injectable, BadRequestException } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import type { ParsedFile, RowError } from './import-file';
import { readImportFile } from './import-file-sandbox';

@Injectable()
export class ImportProductsService {
  constructor(private prisma: PrismaService) {}

  async parseFile(buffer: Buffer): Promise<ParsedFile> {
    if (!buffer || buffer.length === 0) {
      throw new BadRequestException({
        code: 'IMPORT_EMPTY',
        message: 'Файл пустой или повреждён',
      });
    }
    return readImportFile(buffer);
  }

  async preview(buffer: Buffer) {
    const { rows, errors } = await this.parseFile(buffer);
    return {
      totalRows: rows.length,
      previewRows: rows.slice(0, 20).map((r) => ({
        name: r.name,
        barcode: r.barcode,
        category: r.category,
        salePrice: r.salePrice,
        quantity: r.quantity,
        unit: r.unit,
      })),
      errors,
    };
  }

  async importProducts(storeId: string, buffer: Buffer) {
    const { rows, errors } = await this.parseFile(buffer);

    if (rows.length === 0) {
      throw new BadRequestException({
        code: 'IMPORT_EMPTY',
        message: 'Файл не содержит данных для импорта',
      });
    }

    if (rows.length > 1000) {
      throw new BadRequestException({
        code: 'IMPORT_TOO_MUCH',
        message: 'Максимум 1000 товаров за один импорт',
      });
    }

    let created = 0;
    let skipped = 0;
    const importErrors: RowError[] = [...errors];

    // Collect unique category names
    const categoryNames = [
      ...new Set(rows.map((r) => r.category).filter(Boolean)),
    ] as string[];

    // D.4: was an N+1 (one findUnique per category name on Excel
    // import; a 2k-row file with 50 distinct categories meant 50
    // round-trips). Now: single findMany batches the lookup, then a
    // createMany handles missing rows in one round-trip. With 50
    // distinct categories the query count drops from 50 → 2.
    const categoryMap = new Map<string, string>();
    const existingCats = await this.prisma.category.findMany({
      where: { storeId, name: { in: categoryNames } },
      select: { id: true, name: true },
    });
    for (const ec of existingCats) categoryMap.set(ec.name, ec.id);

    const missingNames = categoryNames.filter((n) => !categoryMap.has(n));
    if (missingNames.length > 0) {
      await this.prisma.category.createMany({
        data: missingNames.map((name) => ({ storeId, name })),
        skipDuplicates: true,
      });
      const created = await this.prisma.category.findMany({
        where: { storeId, name: { in: missingNames } },
        select: { id: true, name: true },
      });
      for (const c of created) categoryMap.set(c.name, c.id);
    }

    // A deleted product keeps its row, but not its barcode once the same goods
    // are entered again.
    await this.prisma.product.updateMany({
      where: {
        storeId,
        isActive: false,
        barcode: {
          in: rows.map((r) => r.barcode).filter((b): b is string => !!b),
        },
      },
      data: { barcode: null },
    });

    // Fetch existing barcodes for this store
    const existingBarcodes = new Set(
      (
        await this.prisma.product.findMany({
          where: { storeId, barcode: { not: null } },
          select: { barcode: true },
        })
      ).map((p) => p.barcode),
    );

    // Import in transaction
    await this.prisma.$transaction(async (tx) => {
      for (const row of rows) {
        // Check barcode uniqueness
        if (row.barcode && existingBarcodes.has(row.barcode)) {
          importErrors.push({
            row: row.row,
            field: 'barcode',
            message: `Штрихкод ${row.barcode} уже существует`,
          });
          skipped++;
          continue;
        }

        try {
          await tx.product.create({
            data: {
              storeId,
              name: row.name,
              barcode: row.barcode || null,
              categoryId: row.category
                ? (categoryMap.get(row.category) ?? null)
                : null,
              costPrice: row.purchasePrice ?? null,
              sellPrice: row.salePrice,
              quantity: row.quantity,
              unit: row.unit as any,
              description: row.description || null,
            },
          });
          created++;

          // Track barcode to prevent duplicates within import
          if (row.barcode) {
            existingBarcodes.add(row.barcode);
          }
        } catch (e: any) {
          importErrors.push({
            row: row.row,
            field: 'general',
            message: e.message || 'Ошибка создания товара',
          });
          skipped++;
        }
      }
    });

    return { created, skipped, errors: importErrors };
  }
}
