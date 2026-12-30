import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import * as bcrypt from 'bcrypt';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { RuValidationPipe } from '../src/common/pipes/ru-validation-pipe';
import { PrismaService } from '../src/prisma/prisma.service';
import { AuthService } from '../src/modules/auth/auth.service';
import { UsersService } from '../src/modules/users/users.service';
import { EMAIL_PROVIDER } from '../src/modules/auth/email.provider';

/** Recovering a password by email, against the real database. */
describe('Password recovery by email (e2e)', () => {
  const PHONE = '+992900000871';
  const PASSWORD = 'old-password-1';
  let app: INestApplication;
  let prisma: PrismaService;
  let auth: AuthService;
  let users: UsersService;
  let userId: string;
  let letters: { to: string; code: string }[];

  const clean = async () => {
    await prisma.otpCode.deleteMany({ where: { phone: PHONE } });
    await prisma.user.deleteMany({ where: { phone: PHONE } });
  };

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(EMAIL_PROVIDER)
      .useValue({
        sendEmail: async (to: string, _subject: string, text: string) => {
          letters.push({ to, code: /\d{6}/.exec(text)![0] });
        },
      })
      .compile();
    app = moduleRef.createNestApplication();
    app.useGlobalPipes(new RuValidationPipe());
    await app.init();
    prisma = app.get(PrismaService);
    auth = app.get(AuthService);
    users = app.get(UsersService);
  });

  beforeEach(async () => {
    letters = [];
    await clean();
    const user = await prisma.user.create({
      data: {
        phone: PHONE,
        name: 'Recovery',
        password: await bcrypt.hash(PASSWORD, 4),
      },
    });
    userId = user.id;
  });

  afterAll(async () => {
    await clean();
    await app.close();
  });

  const attach = async (email: string) => {
    await users.requestEmail(userId, email, PASSWORD);
    return users.confirmEmail(userId, letters.at(-1)!.code);
  };

  it('should set a new password with a code from the confirmed mailbox', async () => {
    const profile = await attach('ali@example.com');
    expect(profile).toMatchObject({
      email: 'ali@example.com',
      emailVerifiedAt: expect.any(Date),
    });

    expect(await auth.forgotPassword(PHONE)).toMatchObject({
      channel: 'email',
      sentTo: 'a***@example.com',
    });
    expect(letters.at(-1)!.to).toBe('ali@example.com');
    await auth.resetPassword(PHONE, letters.at(-1)!.code, 'new-password-1');

    await expect(
      auth.login({ phone: PHONE, password: PASSWORD }),
    ).rejects.toMatchObject({ status: 401 });
    await auth.login({ phone: PHONE, password: 'new-password-1' });
  });

  it('should not send a code to an address nobody confirmed', async () => {
    await prisma.user.update({
      where: { id: userId },
      data: { email: 'typed@example.com' },
    });
    expect(await auth.forgotPassword(PHONE)).toMatchObject({ channel: 'sms' });
    expect(letters).toEqual([]);
  });

  it('should drop the confirmation when the profile gets another address', async () => {
    await attach('ali@example.com');
    // What the app in the shops sends with every save.
    await users.updateProfile(userId, { name: 'N', email: 'ali@example.com' });
    expect((await users.getProfile(userId)).emailVerifiedAt).not.toBeNull();

    await users.updateProfile(userId, { email: 'thief@example.com' });
    expect((await users.getProfile(userId)).emailVerifiedAt).toBeNull();
  });

  it('should ask for the password before sending anything', async () => {
    await expect(
      users.requestEmail(userId, 'thief@example.com', 'guess'),
    ).rejects.toMatchObject({ status: 403 });
    expect(letters).toEqual([]);
  });

  it('should keep the old address until the new one is confirmed', async () => {
    await attach('ali@example.com');
    await users.requestEmail(userId, 'new@example.com', PASSWORD);
    expect((await users.getProfile(userId)).email).toBe('ali@example.com');
  });

  it('should not accept a code of the other kind', async () => {
    await attach('ali@example.com');
    await users.requestEmail(userId, 'new@example.com', PASSWORD);
    await expect(
      auth.resetPassword(PHONE, letters.at(-1)!.code, 'new-password-1'),
    ).rejects.toMatchObject({ status: 400 });
  });

  it('should cancel a password code sent to the previous address', async () => {
    await attach('old@example.com');
    await auth.forgotPassword(PHONE);
    const { code } = letters.at(-1)!;
    await attach('new@example.com');
    await expect(
      auth.resetPassword(PHONE, code, 'new-password-1'),
    ).rejects.toMatchObject({ status: 400 });
  });

  it('should leave no codes behind when the account is deleted', async () => {
    await attach('ali@example.com');
    await users.deleteAccount(userId, PASSWORD);
    expect(await prisma.otpCode.count({ where: { phone: PHONE } })).toBe(0);
  });

  it('should work over HTTP and only for the signed-in user', async () => {
    const http = request(app.getHttpServer());
    await http
      .post('/users/me/email')
      .send({ email: 'ali@example.com', password: PASSWORD })
      .expect(401);

    const { accessToken } = await auth.login({
      phone: PHONE,
      password: PASSWORD,
    });
    const post = (path: string, body: object) =>
      request(app.getHttpServer())
        .post(path)
        .set('authorization', `Bearer ${accessToken}`)
        .send(body);
    await post('/users/me/email', { email: 'nope', password: PASSWORD }).expect(
      400,
    );
    await post('/users/me/email', {
      email: ' Ali@Example.com ',
      password: PASSWORD,
    }).expect(200);
    expect(letters[0].to).toBe('ali@example.com');
    await post('/users/me/email/confirm', { code: letters[0].code }).expect(200);
  });

  it('should tell a wrong code before a new password is typed, and keep the right one usable', async () => {
    await attach('ali@example.com');
    await auth.forgotPassword(PHONE);
    const { code } = letters.at(-1)!;
    const check = (value: string) =>
      request(app.getHttpServer())
        .post('/auth/verify-reset-code')
        .send({ phone: PHONE, code: value });

    const wrong = code === '111111' ? '222222' : '111111';
    // One attempt is left, and the right code must not spend it.
    for (let i = 0; i < 4; i++) {
      expect((await check(wrong)).status).toBe(400);
    }
    expect((await check(code)).status).toBe(200);

    await auth.resetPassword(PHONE, code, 'new-password-2');
    await expect(
      auth.login({ phone: PHONE, password: 'new-password-2' }),
    ).resolves.toMatchObject({ accessToken: expect.any(String) });
  });

  it('should count checks as guesses', async () => {
    await attach('ali@example.com');
    await auth.forgotPassword(PHONE);
    const { code } = letters.at(-1)!;
    const wrong = code === '111111' ? '222222' : '111111';
    for (let i = 0; i < 5; i++) {
      await expect(auth.verifyResetCode(PHONE, wrong)).rejects.toThrow();
    }
    await expect(auth.verifyResetCode(PHONE, code)).rejects.toThrow();
    await expect(
      auth.resetPassword(PHONE, code, 'new-password-2'),
    ).rejects.toThrow();
  });
});
