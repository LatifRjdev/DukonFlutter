import { Test } from '@nestjs/testing';
import { INestApplication, RequestMethod } from '@nestjs/common';
import { METHOD_METADATA, PATH_METADATA } from '@nestjs/common/constants';
import { DiscoveryService, Reflector } from '@nestjs/core';
import { DiscoveryModule } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/prisma/prisma.service';
import { AuthService } from '../src/modules/auth/auth.service';
import { OtpService } from '../src/modules/auth/otp.service';
import { PERMISSIONS_KEY } from '../src/common/decorators/permissions.decorator';

describe('Access control (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  // '' rather than undefined: Prisma drops undefined filter fields, which
  // would turn the cleanup deletes into deletes of the whole table.
  const users: Record<string, { id: string; phone: string; token: string }> =
    {};
  const staffIds: Record<string, string> = {};
  let storeId = '';
  let customerId = '';
  let supplierId = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule, DiscoveryModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);

    const jwt = new JwtService();
    const stamp = Date.now().toString().slice(-7);
    const roles = ['OWNER', 'ADMIN', 'CASHIER', 'WAREHOUSE'] as const;
    for (const [i, role] of roles.entries()) {
      const phone = `+9929${i}${stamp}`;
      const user = await prisma.user.create({
        data: { phone, name: role, password: await bcrypt.hash('old-pass', 4) },
      });
      users[role] = {
        id: user.id,
        phone,
        token: jwt.sign(
          { sub: user.id, phone },
          { secret: process.env.JWT_ACCESS_SECRET, expiresIn: '5m' },
        ),
      };
    }
    const store = await prisma.store.create({
      data: { name: 'access', ownerId: users.OWNER.id, category: 'OTHER' },
    });
    storeId = store.id;
    for (const role of roles) {
      const staff = await prisma.staff.create({
        data: {
          storeId,
          userId: users[role].id,
          role,
          salary: 1000,
          commission: 5,
        },
      });
      staffIds[role] = staff.id;
    }
    customerId = (
      await prisma.customer.create({ data: { storeId, name: 'c' } })
    ).id;
    supplierId = (
      await prisma.supplier.create({ data: { storeId, name: 's' } })
    ).id;
  });

  // The user rows cascade to the store and everything beneath it.
  afterAll(async () => {
    const ids = Object.values(users).map((u) => u.id);
    if (prisma && ids.length) {
      await prisma.user.deleteMany({ where: { id: { in: ids } } });
    }
    if (app) await app.close();
  });

  const call = (
    role: string,
    method: 'get' | 'post' | 'put' | 'delete',
    path: string,
  ) =>
    request(app.getHttpServer())
      [method](`/stores/${storeId}/${path}`)
      .set('Authorization', `Bearer ${users[role].token}`);

  describe('the store list', () => {
    const list = async (role: string) => {
      const res = await request(app.getHttpServer())
        .get('/stores')
        .set('Authorization', `Bearer ${users[role].token}`)
        .expect(200);
      return (res.body as { id: string }[]).map((s) => s.id);
    };

    // The app opens whatever store this returns; an empty list sends the
    // person to "create a store".
    it.each(['OWNER', 'ADMIN', 'CASHIER', 'WAREHOUSE'])(
      'should include the store once when the %s works there',
      async (role) => {
        expect(await list(role)).toEqual([storeId]);
      },
    );

    it('should drop the store when the person is no longer active staff', async () => {
      const where = { id: staffIds.CASHIER };
      await prisma.staff.update({ where, data: { isActive: false } });
      try {
        expect(await list('CASHIER')).toEqual([]);
      } finally {
        await prisma.staff.update({ where, data: { isActive: true } });
      }
    });

    it('should not show a closed store to its staff', async () => {
      const where = { id: storeId };
      await prisma.store.update({ where, data: { isActive: false } });
      try {
        expect(await list('CASHIER')).toEqual([]);
      } finally {
        await prisma.store.update({ where, data: { isActive: true } });
      }
    });
  });

  describe('who may do what', () => {
    // Bodies are empty on purpose: anything but 403 means the caller got past
    // the permission check, and nothing is written.
    it.each([
      ['CASHIER', 'get', 'payroll'],
      ['WAREHOUSE', 'get', 'payroll/any'],
      ['WAREHOUSE', 'put', 'customers/:customer'],
      ['WAREHOUSE', 'post', 'customers/:customer/payments'],
      ['WAREHOUSE', 'put', 'customers/:customer/telegram'],
      ['WAREHOUSE', 'delete', 'customers/:customer'],
      ['CASHIER', 'get', 'finances/dashboard'],
      ['CASHIER', 'get', 'finances/summary'],
      ['WAREHOUSE', 'get', 'finances/balance'],
      ['CASHIER', 'get', 'expenses'],
      ['WAREHOUSE', 'get', 'expenses/any'],
      ['CASHIER', 'post', 'suppliers'],
      ['CASHIER', 'post', 'suppliers/:supplier/payments'],
      ['CASHIER', 'delete', 'suppliers/:supplier'],
      ['CASHIER', 'post', 'categories'],
      ['CASHIER', 'delete', 'categories/any'],
      ['ADMIN', 'post', 'subscription/request-change'],
      ['ADMIN', 'post', 'subscription/upload-receipt/any'],
    ] as const)('should refuse %s %s %s', async (role, method, path) => {
      const res = await call(
        role,
        method,
        path.replace(':customer', customerId).replace(':supplier', supplierId),
      );
      expect(res.status).toBe(403);
    });

    it.each([
      ['ADMIN', 'get', 'payroll'],
      ['ADMIN', 'get', 'finances/dashboard'],
      ['ADMIN', 'get', 'finances/summary'],
      ['ADMIN', 'get', 'finances/balance'],
      ['ADMIN', 'get', 'expenses'],
      ['CASHIER', 'get', 'finances/overview'],
      ['CASHIER', 'get', 'finances/credits-summary'],
      ['CASHIER', 'get', 'customers'],
      ['CASHIER', 'post', 'customers/none/payments'],
      ['WAREHOUSE', 'get', 'suppliers'],
      ['WAREHOUSE', 'put', 'suppliers/none'],
      ['WAREHOUSE', 'delete', 'categories/none'],
      ['CASHIER', 'get', 'categories'],
      ['OWNER', 'post', 'subscription/upload-receipt/none'],
    ] as const)('should let %s %s %s', async (role, method, path) => {
      expect((await call(role, method, path)).status).not.toBe(403);
    });

    it('should refuse to fetch exchange rates for anyone but a platform admin', async () => {
      const server = app.getHttpServer();
      expect(
        (await request(server).post('/currencies/rates/fetch')).status,
      ).toBe(401);
      expect(
        (
          await request(server)
            .post('/currencies/rates/fetch')
            .set('Authorization', `Bearer ${users.OWNER.token}`)
        ).status,
      ).toBe(403);
    });
  });

  // New endpoints are how the gaps above came about: a write route without
  // @Permissions is open to every member of staff, and nothing said so.
  it('should name a permission on every route that changes a store', () => {
    const OPEN_TO_ALL_STAFF = [
      'POST stores/:storeId/shifts/open',
      'POST stores/:storeId/shifts/:id/close',
      'PUT stores/:storeId/notifications/:id/read',
      'PUT stores/:storeId/notifications/settings',
      'POST stores/:storeId/telegram/send-receipt',
      // Called by the merchant's site with its own API key.
      'POST stores/:storeId/ecommerce/orders',
    ];
    const reflector = app.get(Reflector);
    const open: string[] = [];
    for (const { instance, metatype } of app
      .get(DiscoveryService)
      .getControllers()) {
      if (!instance || !metatype) continue;
      const proto = Object.getPrototypeOf(instance);
      for (const name of Object.getOwnPropertyNames(proto)) {
        const handler = proto[name];
        if (typeof handler !== 'function') continue;
        const method = Reflect.getMetadata(METHOD_METADATA, handler);
        if (method === undefined || method === RequestMethod.GET) continue;
        const path = [
          Reflect.getMetadata(PATH_METADATA, metatype),
          Reflect.getMetadata(PATH_METADATA, handler),
        ]
          .map((p) => String(p ?? '').replace(/^\/|\/$/g, ''))
          .filter(Boolean)
          .join('/');
        if (!path.includes(':storeId')) continue;
        const needed = reflector.getAllAndOverride(PERMISSIONS_KEY, [
          handler,
          metatype as any,
        ]);
        if (!needed?.length) open.push(`${RequestMethod[method]} ${path}`);
      }
    }
    expect(open.sort()).toEqual(OPEN_TO_ALL_STAFF.sort());
  });

  describe('salaries', () => {
    const salaryOf = (list: any[], role: string) =>
      list.find((s) => s.id === staffIds[role]).salary;

    it('should show everyone’s pay to those who manage staff', async () => {
      const { body } = await call('ADMIN', 'get', 'staff');
      expect(Number(salaryOf(body, 'CASHIER'))).toBe(1000);
      expect(Number(salaryOf(body, 'OWNER'))).toBe(1000);
    });

    it('should show a cashier only their own pay', async () => {
      const { body } = await call('CASHIER', 'get', 'staff');
      expect(Number(salaryOf(body, 'CASHIER'))).toBe(1000);
      expect(salaryOf(body, 'ADMIN')).toBeNull();
      expect(body.every((s: any) => s.name)).toBe(true);

      const other = await call('CASHIER', 'get', `staff/${staffIds.ADMIN}`);
      expect(other.body.salary).toBeNull();
      expect(other.body.commission).toBeNull();
      const own = await call('CASHIER', 'get', `staff/${staffIds.CASHIER}`);
      expect(Number(own.body.salary)).toBe(1000);
    });

    it('should not carry pay along with a shift', async () => {
      await call('ADMIN', 'post', 'shifts/open').send({ openingCash: 0 });

      const { body } = await call('CASHIER', 'get', 'shifts');
      const text = JSON.stringify(body);
      expect(text).toContain(staffIds.ADMIN);
      expect(text).not.toContain('salary');
      expect(text).not.toContain('commission');
    });
  });

  describe('what the store earns', () => {
    let productId = '';
    let saleId = '';

    beforeAll(async () => {
      const product = await prisma.product.create({
        data: {
          storeId,
          name: 'secret cost',
          barcode: '77',
          costPrice: 7,
          sellPrice: 10,
          quantity: 50,
        },
      });
      productId = product.id;
      await prisma.stockMovement.create({
        data: {
          productId,
          type: 'PURCHASE',
          quantity: 50,
          unitCost: 7,
          totalCost: 350,
        },
      });
      const sold = await call('CASHIER', 'post', 'sales').send({
        items: [{ productId, quantity: 2 }],
        paymentType: 'CASH',
        paidAmount: 20,
      });
      expect(sold.status).toBe(201);
      // Selling must not give the cost away either.
      expect(sold.body.items[0].costPrice).toBeNull();
      saleId = sold.body.id;
    });

    it('should leave profit off a cashier’s home screen', async () => {
      const { body } = await call('CASHIER', 'get', 'finances/overview');
      expect(body).toMatchObject({
        canViewProfit: false,
        todayRevenue: 20,
        todaySalesCount: 1,
        todayCost: null,
        todayExpenses: null,
        todayProfit: null,
      });
      const admin = await call('ADMIN', 'get', 'finances/overview');
      expect(admin.body).toMatchObject({
        canViewProfit: true,
        todayCost: 14,
        todayProfit: 6,
      });
    });

    // Warehouse staff type purchase prices in, so they have to see them.
    it.each([
      ['CASHIER', false],
      ['WAREHOUSE', true],
      ['ADMIN', true],
      ['OWNER', true],
    ] as const)('should show purchase prices to %s: %s', async (role, sees) => {
      const get = async (path: string) => {
        const res = await call(role, 'get', path);
        expect(res.status).toBe(200);
        return res.body;
      };
      const cost = (value: unknown) => (value === null ? null : Number(value));

      expect(
        cost((await get('products')).data.find((p: any) => p.id === productId).costPrice),
      ).toBe(sees ? 7 : null);
      expect(cost((await get(`products/${productId}`)).costPrice)).toBe(
        sees ? 7 : null,
      );
      expect(cost((await get('products/barcode/77')).costPrice)).toBe(
        sees ? 7 : null,
      );
      expect(cost((await get(`sales/${saleId}`)).items[0].costPrice)).toBe(
        sees ? 7 : null,
      );
      const moves = await get(`products/${productId}/stock-movements`);
      const intake = (moves.data ?? moves).find(
        (m: any) => m.type === 'PURCHASE',
      );
      expect(cost(intake.unitCost)).toBe(sees ? 7 : null);
      expect(cost(intake.totalCost)).toBe(sees ? 350 : null);
      // The rest of the row is untouched.
      expect(Number(intake.quantity)).toBe(50);
    });

    it('should follow the owner’s view_profit switch', async () => {
      const where = { storeId, role: 'CASHIER' as const };
      await prisma.rolePermission.create({
        data: { ...where, permission: 'view_profit', isGranted: true },
      });
      try {
        const { body } = await call('CASHIER', 'get', 'finances/overview');
        expect(body.canViewProfit).toBe(true);
        expect(
          (await call('CASHIER', 'get', 'finances/dashboard')).status,
        ).toBe(200);
      } finally {
        await prisma.rolePermission.deleteMany({ where });
      }
    });

    it('should tell the app what each person may do', async () => {
      const permissions = async (role: string) => {
        const res = await request(app.getHttpServer())
          .get('/stores')
          .set('Authorization', `Bearer ${users[role].token}`);
        return res.body[0].permissions as string[];
      };
      const cashier = await permissions('CASHIER');
      expect(cashier).toContain('sales.manage');
      expect(cashier).not.toContain('finances.view');
      expect(cashier).not.toContain('payroll.manage');
      expect(await permissions('OWNER')).toEqual(
        expect.arrayContaining(['finances.view', 'payroll.manage']),
      );
    });
  });

  describe('password reset', () => {
    const code = async (value: string) =>
      prisma.otpCode.create({
        data: {
          phone: users.WAREHOUSE.phone,
          code: value,
          type: 'RESET',
          expiresAt: new Date(Date.now() + 60_000),
        },
      });

    afterAll(async () => {
      const phone = users.WAREHOUSE?.phone;
      if (phone) await prisma.otpCode.deleteMany({ where: { phone } });
    });

    it('should sign out every session when the password is reset', async () => {
      expect((await call('WAREHOUSE', 'get', 'customers')).status).toBe(200);
      await code('111111');

      await app
        .get(AuthService)
        .resetPassword(users.WAREHOUSE.phone, '111111', 'new-pass');

      expect((await call('WAREHOUSE', 'get', 'customers')).status).toBe(401);
    });

    it('should accept a code once when it is used twice together', async () => {
      const { id } = await code('222222');
      const otp = app.get(OtpService);

      const running: Promise<unknown>[] = [];
      // Hold the code so both attempts have found it before either uses it.
      await prisma.$transaction(async (tx) => {
        await tx.$queryRaw`SELECT id FROM otp_codes WHERE id = ${id} FOR UPDATE`;
        for (let i = 0; i < 2; i++) {
          const p = otp.verifyOtp(users.WAREHOUSE.phone, '222222', 'RESET');
          p.catch(() => undefined);
          running.push(p);
          await new Promise((done) => setTimeout(done, 150));
        }
      });
      const results = await Promise.allSettled(running);
      expect(results.map((r) => r.status).sort()).toEqual([
        'fulfilled',
        'rejected',
      ]);
    });
  });
});
