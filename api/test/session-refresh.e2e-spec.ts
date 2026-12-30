import { JwtService } from '@nestjs/jwt';
import { NestExpressApplication } from '@nestjs/platform-express';
import { Test } from '@nestjs/testing';
import * as bcrypt from 'bcrypt';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { trustReverseProxy } from '../src/common/bootstrap/trust-proxy';
import { PrismaService } from '../src/prisma/prisma.service';

/** Renewing a sign-in, against the real database: a fake one cannot roll back. */
describe('Session refresh (e2e)', () => {
  const PHONE = '+992900000872';
  const PASSWORD = 'refresh-password-1';
  type Tokens = { accessToken: string; refreshToken: string };
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let userId: string;
  let testNo = 0;

  const clean = () => prisma.user.deleteMany({ where: { phone: PHONE } });

  beforeAll(async () => {
    process.env.REDIS_URL = 'redis://127.0.0.1:1';
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication<NestExpressApplication>();
    trustReverseProxy(app);
    await app.init();
    prisma = app.get(PrismaService);
  });

  beforeEach(async () => {
    testNo += 1;
    await clean();
    const user = await prisma.user.create({
      data: {
        phone: PHONE,
        name: 'Refresh',
        password: await bcrypt.hash(PASSWORD, 4),
      },
    });
    userId = user.id;
  });

  afterAll(async () => {
    await clean();
    await app.close();
  });

  // An address per test, or the sign-in limit counts them together.
  const post = (path: string, body: object = {}) =>
    request(app.getHttpServer())
      .post(path)
      .set('X-Forwarded-For', `203.0.113.${testNo}`)
      .send(body);

  const signIn = async () => {
    const res = await post('/auth/login', { phone: PHONE, password: PASSWORD });
    expect(res.status).toBe(200);
    return res.body as Tokens;
  };

  const refresh = async (tokens: Tokens) => {
    const { refreshToken } = tokens;
    const res = await post('/auth/refresh', { refreshToken });
    return { status: res.status, tokens: res.body as Tokens };
  };

  const sessions = () => prisma.refreshToken.count({ where: { userId } });

  const NEW_PASSWORD = 'refresh-password-2';
  const changePassword = (tokens: Tokens, currentPassword = PASSWORD) =>
    request(app.getHttpServer())
      .put('/users/me/password')
      .set('Authorization', `Bearer ${tokens.accessToken}`)
      .send({ currentPassword, newPassword: NEW_PASSWORD });

  const profileStatus = async ({ accessToken }: Tokens) =>
    (
      await request(app.getHttpServer())
        .get('/users/me')
        .set('Authorization', `Bearer ${accessToken}`)
    ).status;

  it('should let the phone try again when the reply was lost', async () => {
    const phone = await signIn();
    await refresh(phone); // the reply never arrives
    await refresh(phone); // nor does this one

    const third = await refresh(phone);

    expect(third.status).toBe(200);
    expect((await refresh(third.tokens)).status).toBe(200);
    expect(await sessions()).toBe(1);
  });

  it('should end every session when a token older than the previous one returns', async () => {
    const stolen = await signIn();
    const otherDevice = await signIn();
    const second = await refresh(stolen);
    const third = await refresh(second.tokens);

    expect((await refresh(stolen)).status).toBe(401);

    expect(await sessions()).toBe(0);
    expect((await refresh(third.tokens)).status).toBe(401);
    expect((await refresh(otherDevice)).status).toBe(401);
  });

  it('should end every session when both the owner and a thief use the same token', async () => {
    const copied = await signIn();
    const thief = await refresh(copied);
    const owner = await refresh(copied);
    expect(owner.status).toBe(200);

    expect((await refresh(thief.tokens)).status).toBe(401);

    expect(await sessions()).toBe(0);
    expect((await refresh(owner.tokens)).status).toBe(401);
  });

  it('should answer both requests when one token is refreshed twice at once', async () => {
    const phone = await signIn();

    const answers = await Promise.all([refresh(phone), refresh(phone)]);

    expect(answers.map((a) => a.status)).toEqual([200, 200]);
    const [row] = await prisma.refreshToken.findMany({ where: { userId } });
    const jti = ({ tokens }: { tokens: Tokens }) =>
      app.get(JwtService).decode<{ jti: string }>(tokens.refreshToken).jti;
    const live = answers.filter((a) => jti(a) === row.token);
    expect(live).toHaveLength(1);
    expect((await refresh(live[0].tokens)).status).toBe(200);
  });

  it('should refuse the previous token too when the user has signed out', async () => {
    const before = await signIn();
    const { tokens } = await refresh(before);
    await post('/auth/logout')
      .set('Authorization', `Bearer ${tokens.accessToken}`)
      .expect(200);
    const signedInAgain = await signIn();

    expect((await refresh(before)).status).toBe(401);
    expect((await refresh(tokens)).status).toBe(401);

    // A session that has ended is no theft: the new one stays.
    expect((await refresh(signedInAgain)).status).toBe(200);
  });

  it('should keep only this phone signed in when its owner changes the password', async () => {
    const phone = await signIn();
    const otherDevice = await signIn();

    const res = await changePassword(phone);
    expect(res.status).toBe(200);
    const renewed = res.body as Tokens;

    // At once, within the second in which the old tokens were revoked.
    expect(await profileStatus(renewed)).toBe(200);
    // Token times are whole seconds.
    await new Promise((resolve) => setTimeout(resolve, 1100));
    const next = await refresh(renewed);
    expect(next.status).toBe(200);
    expect(await profileStatus(next.tokens)).toBe(200);
    for (const old of [phone, otherDevice]) {
      expect(await profileStatus(old)).toBe(401);
      expect((await refresh(old)).status).toBe(401);
    }
    // The old devices coming back did not end the new session.
    expect((await refresh(next.tokens)).status).toBe(200);
  });

  it('should leave every device signed in when the current password is wrong', async () => {
    const phone = await signIn();
    const otherDevice = await signIn();

    const res = await changePassword(phone, 'not-the-password');

    expect(res.status).toBe(400);
    expect(res.body).not.toHaveProperty('accessToken');
    expect(await sessions()).toBe(2);
    expect(await profileStatus(phone)).toBe(200);
    expect((await refresh(otherDevice)).status).toBe(200);
  });

  it('should keep the new session when an old device returns after a password change', async () => {
    const oldDevice = await signIn();
    const { tokens } = await refresh(oldDevice);
    await prisma.user.update({
      where: { id: userId },
      data: { tokensRevokedAt: new Date() },
    });
    // Token times are whole seconds.
    await new Promise((resolve) => setTimeout(resolve, 1100));
    const signedInAgain = await signIn();

    expect((await refresh(oldDevice)).status).toBe(401);
    expect((await refresh(tokens)).status).toBe(401);

    expect((await refresh(signedInAgain)).status).toBe(200);
  });

  it('should refuse a token that names no session', async () => {
    await signIn();
    const [row] = await prisma.refreshToken.findMany({ where: { userId } });
    const refreshToken = await app
      .get(JwtService)
      .signAsync(
        { sub: userId, phone: PHONE, jti: row.token },
        { secret: process.env.JWT_REFRESH_SECRET, expiresIn: '7d' },
      );

    const { status } = await refresh({ accessToken: '', refreshToken });

    expect(status).toBe(401);
    expect(await sessions()).toBe(1);
  });
});
