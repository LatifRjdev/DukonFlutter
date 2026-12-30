import { Test } from '@nestjs/testing';
import { INestApplication, NotFoundException } from '@nestjs/common';
import request from 'supertest';
import { AllExceptionsFilter } from '../src/common/filters/http-exception.filter';
import { RuValidationPipe } from '../src/common/pipes/ru-validation-pipe';
import { PrismaService } from '../src/prisma/prisma.service';
import { ImportProductsService } from '../src/modules/products/import-products.service';
import { ProductsService } from '../src/modules/products/products.service';
import { AuthService } from '../src/modules/auth/auth.service';
import { AppModule } from '../src/app.module';

// Deleting a product only hides it, and its row went on holding the barcode:
// the same goods could never be entered again.
describe('Product codes (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let products: ProductsService;
  let imports: ImportProductsService;

  // '' rather than undefined: Prisma drops undefined filter fields.
  let storeId = '';
  let userId = '';
  let token = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    app.useGlobalPipes(new RuValidationPipe());
    app.useGlobalFilters(new AllExceptionsFilter());
    await app.init();
    prisma = app.get(PrismaService);
    products = app.get(ProductsService);
    imports = app.get(ImportProductsService);
  });

  beforeEach(async () => {
    const phone = `+99299${Date.now().toString().slice(-7)}`;
    const session = await app
      .get(AuthService)
      .register({ phone, password: 'Probe-2026-x', name: 'codes e2e' } as any);
    token = session.accessToken;
    userId = (await prisma.user.findUniqueOrThrow({ where: { phone } })).id;
    storeId = (
      await prisma.store.create({
        data: {
          name: 'codes e2e',
          ownerId: userId,
          category: 'OTHER',
          staff: { create: { userId, role: 'OWNER' } },
        },
      })
    ).id;
  });

  // The user row cascades to the store and everything beneath it.
  afterEach(async () => {
    if (userId) await prisma.user.deleteMany({ where: { id: userId } });
    userId = '';
    storeId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const add = (extra: object) =>
    products.create(storeId, { name: 'tea', sellPrice: 5, ...extra } as any);
  const post = (body: object) =>
    request(app.getHttpServer())
      .post(`/stores/${storeId}/products`)
      .set('Authorization', `Bearer ${token}`)
      .send(body);

  it('should let a new product take the codes of a deleted one', async () => {
    const old = await add({ barcode: '111', sku: 'T-1' });
    await products.remove(storeId, old.id);

    const again = await add({ barcode: '111', sku: 'T-1' });

    expect([again.barcode, again.sku]).toEqual(['111', 'T-1']);
    const kept = await prisma.product.findUniqueOrThrow({
      where: { id: old.id },
    });
    expect([kept.name, kept.isActive]).toEqual(['tea', false]);
  });

  it('should let an edit take the barcode of a deleted product', async () => {
    const old = await add({ barcode: '222' });
    await products.remove(storeId, old.id);
    const other = await add({ name: 'coffee' });

    const edited = await products.update(storeId, other.id, {
      barcode: '222',
    } as any);

    expect(edited.barcode).toBe('222');
  });

  it('should import a row with the barcode of a deleted product', async () => {
    const old = await add({ barcode: '333' });
    await products.remove(storeId, old.id);
    jest.spyOn(imports, 'parseFile').mockResolvedValueOnce({
      rows: [
        {
          row: 2,
          name: 'tea',
          barcode: '333',
          salePrice: 5,
          quantity: 1,
          unit: 'PCS',
        },
      ],
      errors: [],
    } as any);

    const result = await imports.importProducts(storeId, Buffer.from('x'));

    expect(result).toMatchObject({ created: 1, skipped: 0 });
  });

  it('should not find a deleted product by its barcode', async () => {
    const old = await add({ barcode: '444' });
    await products.remove(storeId, old.id);

    await expect(products.findByBarcode(storeId, '444')).rejects.toBeInstanceOf(
      NotFoundException,
    );
  });

  it('should say which code is taken', async () => {
    await add({ barcode: '555', sku: 'S-5' });
    const free = await add({ name: 'coffee' });

    const barcode = await post({ name: 'x', sellPrice: 1, barcode: '555' });
    const sku = await post({ name: 'x', sellPrice: 1, sku: 'S-5' });
    const edit = await request(app.getHttpServer())
      .put(`/stores/${storeId}/products/${free.id}`)
      .set('Authorization', `Bearer ${token}`)
      .send({ barcode: '555' });

    expect([barcode.status, barcode.body.code]).toEqual([409, 'BARCODE_TAKEN']);
    expect([sku.status, sku.body.code]).toEqual([409, 'SKU_TAKEN']);
    expect([edit.status, edit.body.code]).toEqual([409, 'BARCODE_TAKEN']);
    // Nothing but the new field is added to an error.
    expect(barcode.body.message).toEqual([expect.any(String)]);
  });

  it('should keep its own codes when it is saved again', async () => {
    const tea = await add({ barcode: '666', sku: 'S-6' });
    const saved = await products.update(storeId, tea.id, {
      barcode: '666',
      sku: 'S-6',
      sellPrice: 7,
    } as any);
    expect(Number(saved.sellPrice)).toBe(7);
  });

  it('should accept a product sold by the box', async () => {
    const box = await post({ name: 'x', sellPrice: 1, unit: 'BOX' });
    expect([box.status, box.body.unit]).toEqual([201, 'BOX']);
  });
});
