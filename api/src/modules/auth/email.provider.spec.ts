import { Logger, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  ConsoleEmailProvider,
  ResendEmailProvider,
  createEmailProvider,
} from './email.provider';
import { ConsoleSmsProvider } from './console-sms.provider';

describe('email provider', () => {
  let logged: string[];

  beforeEach(() => {
    logged = [];
    for (const level of ['log', 'error'] as const) {
      jest
        .spyOn(Logger.prototype, level)
        .mockImplementation((m: unknown) => void logged.push(String(m)));
    }
  });
  afterEach(() => jest.restoreAllMocks());

  const answering = (status: number, body = '{}') =>
    jest.fn(async () => new Response(body, { status })) as jest.Mock;

  it('should post the letter to Resend', async () => {
    const fetchFake = answering(200);
    await new ResendEmailProvider('key', 'D <a@b.tj>', fetchFake).sendEmail(
      'ali@example.com',
      'Код',
      'Код: 123456',
    );
    const [url, init] = fetchFake.mock.calls[0];
    expect(url).toBe('https://api.resend.com/emails');
    expect(init.headers.authorization).toBe('Bearer key');
    expect(JSON.parse(init.body)).toEqual({
      from: 'D <a@b.tj>',
      to: 'ali@example.com',
      subject: 'Код',
      text: 'Код: 123456',
    });
  });

  it('should fail without logging the address when the letter is refused', async () => {
    const refusals = [
      answering(422, '{"message":"bad ali@example.com"}'),
      jest.fn().mockRejectedValue(new Error('no route for ali@example.com')),
    ];
    for (const fetchFake of refusals) {
      await expect(
        new ResendEmailProvider('key', 'a@b.tj', fetchFake).sendEmail(
          'ali@example.com',
          's',
          '123456',
        ),
      ).rejects.toBeInstanceOf(ServiceUnavailableException);
    }
    expect(logged).toHaveLength(2);
    expect(logged.join()).not.toMatch(/ali@|123456|key/);
  });

  it('should use Resend only when both settings are present', () => {
    const make = (env: Record<string, string>) =>
      createEmailProvider(new ConfigService(env));
    expect(
      make({ RESEND_API_KEY: 'k', EMAIL_FROM: 'a@b.tj' }),
    ).toBeInstanceOf(ResendEmailProvider);
    expect(make({ RESEND_API_KEY: 'k' })).toBeInstanceOf(ConsoleEmailProvider);
  });

  it('should refuse rather than log codes in production', async () => {
    await expect(
      new ConsoleEmailProvider(true).sendEmail('ali@example.com', 's', '123456'),
    ).rejects.toBeInstanceOf(ServiceUnavailableException);

    const before = process.env.NODE_ENV;
    process.env.NODE_ENV = 'production';
    try {
      await expect(
        new ConsoleSmsProvider().sendSms('+992901234567', '123456'),
      ).rejects.toMatchObject({ status: 422 });
    } finally {
      process.env.NODE_ENV = before;
    }
    expect(logged.join()).not.toContain('123456');
  });
});
