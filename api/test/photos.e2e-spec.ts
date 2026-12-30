import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { AllExceptionsFilter } from '../src/common/filters/http-exception.filter';
import { RuValidationPipe } from '../src/common/pipes/ru-validation-pipe';
import { PrismaService } from '../src/prisma/prisma.service';
import { AuthService } from '../src/modules/auth/auth.service';
import { UsersService } from '../src/modules/users/users.service';
import { AppModule } from '../src/app.module';

const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);
const PASSWORD = 'Probe-2026-x';

// The app let people pick a photo of a product and of themselves, showed it,
// and then dropped it: there was nowhere to send it.
describe('Photos (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  // '' rather than undefined: Prisma drops undefined filter fields.
  let userId = '';
  let storeId = '';
  let productId = '';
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
  });

  beforeEach(async () => {
    const phone = `+99288${Date.now().toString().slice(-7)}`;
    token = (
      await app
        .get(AuthService)
        .register({ phone, password: PASSWORD, name: 'photos e2e' } as any)
    ).accessToken;
    userId = (await prisma.user.findUniqueOrThrow({ where: { phone } })).id;
    const store = await prisma.store.create({
      data: {
        name: 'photos e2e',
        ownerId: userId,
        category: 'OTHER',
        staff: { create: { userId, role: 'OWNER' } },
        products: { create: { name: 'tea', sellPrice: 5 } },
      },
      include: { products: true },
    });
    storeId = store.id;
    productId = store.products[0].id;
  });

  // Through the service, so the files go too.
  afterEach(async () => {
    if (userId && (await prisma.user.count({ where: { id: userId } }))) {
      await app.get(UsersService).deleteAccount(userId, PASSWORD);
    }
    userId = storeId = productId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const http = () => request(app.getHttpServer());
  const send = (path: string, body: Buffer = PNG, name = 'p.png') =>
    http()
      .post(path)
      .set('Authorization', `Bearer ${token}`)
      .attach('file', body, name);
  const productPhoto = () => `/stores/${storeId}/products/${productId}/photo`;
  const file = (url: string) =>
    join(process.cwd(), 'uploads', 'photos', url.split('/').pop()!);

  it('should keep the photo of a product and show it to anyone', async () => {
    const saved = await send(productPhoto());

    expect(saved.status).toBe(201);
    expect(saved.body.imageUrl).toMatch(/^\/photos\/[0-9a-f-]{36}\.png$/);
    const product = await prisma.product.findUniqueOrThrow({
      where: { id: productId },
    });
    expect(product.imageUrl).toBe(saved.body.imageUrl);

    const shown = await http().get(saved.body.imageUrl);
    expect([shown.status, shown.type]).toEqual([200, 'image/png']);
    expect(shown.body).toEqual(PNG);
  });

  it('should drop the old photo when there is a new one', async () => {
    const first = (await send(productPhoto())).body.imageUrl;
    const second = (await send(productPhoto())).body.imageUrl;

    expect([existsSync(file(first)), existsSync(file(second))]).toEqual([
      false,
      true,
    ]);
  });

  it('should keep the photo of the person', async () => {
    const saved = await send('/users/me/photo');

    expect(saved.status).toBe(201);
    const me = await app.get(UsersService).getProfile(userId);
    expect(me.avatar).toBe(saved.body.avatar);
    expect((await http().get(saved.body.avatar)).status).toBe(200);
  });

  it('should refuse what is not a picture, whatever it is called', async () => {
    const page = Buffer.from('<html><script>alert(1)</script></html>');

    expect((await send(productPhoto(), page)).status).toBe(400);
    expect(
      (await prisma.product.findUniqueOrThrow({ where: { id: productId } }))
        .imageUrl,
    ).toBeNull();
  });

  it('should refuse a photo for a product of another shop', async () => {
    const other = await prisma.store.create({
      data: {
        name: 'photos e2e 2',
        ownerId: userId,
        category: 'OTHER',
        products: { create: { name: 'x', sellPrice: 1 } },
      },
      include: { products: true },
    });

    const path = `/stores/${storeId}/products/${other.products[0].id}/photo`;
    expect((await send(path)).status).toBe(404);
  });

  it('should serve nothing but photos', async () => {
    for (const name of [
      '..%2F..%2Fpackage.json',
      'package.json',
      '..%2Freceipts%2Fx.png',
    ]) {
      expect((await http().get(`/photos/${name}`)).status).toBe(404);
    }
  });

  it('should delete the photos together with the account', async () => {
    const product = (await send(productPhoto())).body.imageUrl;
    const avatar = (await send('/users/me/photo')).body.avatar;

    await app.get(UsersService).deleteAccount(userId, PASSWORD);

    expect([existsSync(file(product)), existsSync(file(avatar))]).toEqual([
      false,
      false,
    ]);
  });
});
