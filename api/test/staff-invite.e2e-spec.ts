import { JwtService } from '@nestjs/jwt';
import { NestExpressApplication } from '@nestjs/platform-express';
import { Test } from '@nestjs/testing';
import * as bcrypt from 'bcrypt';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { trustReverseProxy } from '../src/common/bootstrap/trust-proxy';
import { RuValidationPipe } from '../src/common/pipes/ru-validation-pipe';
import { AdminService } from '../src/modules/admin/admin.service';
import { PrismaService } from '../src/prisma/prisma.service';

/** A new staff member's first sign-in, against the real database. */
describe('Staff invite (e2e)', () => {
  const OWNER = '+992900000881';
  const OTHER_OWNER = '+992900000882';
  const HIRED = '+992900000883';
  const PASSWORD = 'my-own-password';
  type Added = {
    id: string;
    userId: string;
    user: { invitePending: boolean };
    invite: { code: string; expiresAt: string } | null;
  };
  type Shop = { id: string; token: string };
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let shop: Shop;
  let otherShop: Shop;
  let testNo = 0;

  const clean = () =>
    prisma.user.deleteMany({
      where: { phone: { in: [OWNER, OTHER_OWNER, HIRED] } },
    });

  const openShop = async (phone: string): Promise<Shop> => {
    const owner = await prisma.user.create({
      data: { phone, name: 'Owner', password: await bcrypt.hash('x', 4) },
    });
    const store = await prisma.store.create({
      data: { name: `Shop ${phone}`, ownerId: owner.id, category: 'OTHER' },
    });
    await prisma.staff.create({
      data: { storeId: store.id, userId: owner.id, role: 'OWNER' },
    });
    const token = new JwtService().sign(
      { sub: owner.id, phone },
      { secret: process.env.JWT_ACCESS_SECRET, expiresIn: '5m' },
    );
    return { id: store.id, token };
  };

  beforeAll(async () => {
    process.env.REDIS_URL = 'redis://127.0.0.1:1';
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication<NestExpressApplication>();
    app.useGlobalPipes(new RuValidationPipe());
    trustReverseProxy(app);
    await app.init();
    prisma = app.get(PrismaService);
  });

  beforeEach(async () => {
    testNo += 1;
    await clean();
    shop = await openShop(OWNER);
    otherShop = await openShop(OTHER_OWNER);
  });

  afterAll(async () => {
    await clean();
    await app.close();
  });

  const call = (
    method: 'get' | 'post' | 'delete',
    token: string,
    path: string,
    body?: object,
  ) =>
    request(app.getHttpServer())
      [method](path)
      .set('Authorization', `Bearer ${token}`)
      .send(body);

  const add = async (to = shop) => {
    const res = await call('post', to.token, `/stores/${to.id}/staff`, {
      name: 'Hired',
      phone: HIRED,
      role: 'CASHIER',
    });
    expect(res.status).toBe(201);
    return res.body as Added;
  };

  const newCode = (id: string, from = shop) =>
    call('post', from.token, `/stores/${from.id}/staff/${id}/invite`);

  // Another address each time: the limit per address is not what is tested.
  let addressNo = 0;
  const accept = (code: string, password = PASSWORD) =>
    request(app.getHttpServer())
      .post('/auth/accept-invite')
      .set('X-Forwarded-For', `198.51.${testNo}.${(addressNo += 1) % 250}`)
      .send({ phone: HIRED, code, password });

  const signIn = (password: string) =>
    request(app.getHttpServer())
      .post('/auth/login')
      .set('X-Forwarded-For', `203.0.113.${testNo}`)
      .send({ phone: HIRED, password });

  const otherThan = (code: string) => (code === '111111' ? '222222' : '111111');

  it('should let a new staff member in with their own password', async () => {
    const { invite, user } = await add();
    expect(user.invitePending).toBe(true);
    expect(invite!.code).toMatch(/^\d{6}$/);
    const days = (Date.parse(invite!.expiresAt) - Date.now()) / 86_400_000;
    expect(days).toBeCloseTo(7, 1);
    expect((await signIn(PASSWORD)).status).toBe(401);

    const accepted = await accept(invite!.code);
    expect(accepted.status).toBe(200);
    const { accessToken, user: me } = accepted.body as {
      accessToken: string;
      user: { phone: string; name: string };
    };
    expect(me).toMatchObject({ phone: HIRED, name: 'Hired' });

    const stores = await call('get', accessToken, '/stores');
    expect(stores.body).toEqual([expect.objectContaining({ id: shop.id })]);
    expect((await signIn(PASSWORD)).status).toBe(200);
  });

  it('should refuse a code that has been used', async () => {
    const { invite } = await add();
    await accept(invite!.code).expect(200);
    await accept(invite!.code, 'someone-elses').expect(400);
    await signIn(PASSWORD).expect(200);
  });

  it('should let in only one of two people with the same code', async () => {
    const { invite } = await add();
    const answers = await Promise.all([
      accept(invite!.code, 'first-password'),
      accept(invite!.code, 'second-password'),
    ]);
    expect(answers.map((a) => a.status).sort()).toEqual([200, 400]);
  });

  it('should stop taking the code after five wrong guesses', async () => {
    const { id, invite } = await add();
    const wrong = otherThan(invite!.code);
    const guesses = await Promise.all(
      Array.from({ length: 5 }, () => accept(wrong)),
    );
    expect(guesses.map((g) => g.status)).toEqual([400, 400, 400, 400, 400]);
    await accept(invite!.code).expect(400);

    const again = await newCode(id).expect(201);
    await accept((again.body as { code: string }).code).expect(200);
  });

  it('should refuse the old code when the shop asked for a new one', async () => {
    const { id, invite } = await add();
    const again = (await newCode(id).expect(201)).body as { code: string };
    // One time in 900,000 they are the same.
    if (again.code !== invite!.code) await accept(invite!.code).expect(400);
    await accept(again.code).expect(200);
  });

  it('should refuse an expired code', async () => {
    const { id, invite } = await add();
    await prisma.staffInvite.update({
      where: { staffId: id },
      data: { expiresAt: new Date(Date.now() - 1000) },
    });
    await accept(invite!.code).expect(400);
  });

  it('should refuse the code of someone the shop has removed', async () => {
    const { id, invite } = await add();
    await call('delete', shop.token, `/stores/${shop.id}/staff/${id}`).expect(
      200,
    );
    await accept(invite!.code).expect(400);
    await newCode(id).expect(409);
  });

  it('should give a new code to someone removed before signing in and taken back', async () => {
    const first = await add();
    await call(
      'delete',
      shop.token,
      `/stores/${shop.id}/staff/${first.id}`,
    ).expect(200);

    const back = await add();
    expect(back.id).toBe(first.id);
    expect(back.user.invitePending).toBe(true);
    await accept(first.invite!.code).expect(400);
    await accept(back.invite!.code).expect(200);
    await signIn(PASSWORD).expect(200);
  });

  it('should give no code to someone taken back who has signed in', async () => {
    const { id, invite } = await add();
    await accept(invite!.code).expect(200);
    await call('delete', shop.token, `/stores/${shop.id}/staff/${id}`).expect(
      200,
    );

    const back = await add();
    expect(back.id).toBe(id);
    expect(back.user.invitePending).toBe(false);
    expect(back.invite).toBeNull();
    await signIn(PASSWORD).expect(200);
  });

  it('should not let a shop unblock a person', async () => {
    const { id, userId, invite } = await add();
    await app.get(AdminService).blockUser(userId);
    await accept(invite!.code).expect(400);
    await newCode(id).expect(409);
  });

  it('should not give a code to a second shop', async () => {
    const first = await add();
    const second = await add(otherShop);
    expect(second.user.invitePending).toBe(true);
    expect(second.invite).toBeNull();
    await newCode(second.id, otherShop).expect(409);

    // The first shop's code still works, and the person sees both.
    const { accessToken } = (await accept(first.invite!.code).expect(200))
      .body as { accessToken: string };
    const stores = await call('get', accessToken, '/stores');
    expect(stores.body).toHaveLength(2);
  });

  it('should give the next shop a code when the first removed the person', async () => {
    const first = await add();
    await call(
      'delete',
      shop.token,
      `/stores/${shop.id}/staff/${first.id}`,
    ).expect(200);
    const second = await add(otherShop);
    const { accessToken } = (await accept(second.invite!.code).expect(200))
      .body as { accessToken: string };
    const stores = await call('get', accessToken, '/stores');
    expect(stores.body).toEqual([
      expect.objectContaining({ id: otherShop.id }),
    ]);
  });

  it('should give no code for someone who has an account', async () => {
    await prisma.user.create({
      data: {
        phone: HIRED,
        name: 'Registered',
        password: await bcrypt.hash(PASSWORD, 4),
      },
    });
    const { id, invite, user } = await add();
    expect(invite).toBeNull();
    expect(user.invitePending).toBe(false);
    await newCode(id).expect(409);
    await signIn(PASSWORD).expect(200);
  });

  it('should show the code to nobody but the one who asked for it', async () => {
    const { id, invite } = await add();
    const list = await call('get', shop.token, `/stores/${shop.id}/staff`);
    const one = await call('get', shop.token, `/stores/${shop.id}/staff/${id}`);
    for (const res of [list, one]) {
      expect(res.status).toBe(200);
      expect(res.text).toContain('"invitePending":true');
      expect(res.text).not.toContain(invite!.code);
      expect(res.text).not.toContain('codeHash');
    }
    const stored = await prisma.staffInvite.findUnique({
      where: { staffId: id },
    });
    expect(stored!.codeHash).not.toContain(invite!.code);
  });

  it('should not let a cashier issue codes', async () => {
    const { invite, id } = await add();
    const { accessToken } = (await accept(invite!.code).expect(200)).body as {
      accessToken: string;
    };
    await newCode(id, { id: shop.id, token: accessToken }).expect(403);
  });

  it.each(['901234567', '992901234567', '+992 90 123 45 67', ''])(
    'should refuse the phone number "%s", which nobody can sign in with',
    async (phone) => {
      await call('post', shop.token, `/stores/${shop.id}/staff`, {
        name: 'Hired',
        phone,
        role: 'CASHIER',
      }).expect(400);
    },
  );
});
