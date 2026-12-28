import { ExecutionContext } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { AuthController } from '../../modules/auth/auth.controller';
import { ClientThrottlerGuard } from './client-throttler.guard';

describe('ClientThrottlerGuard', () => {
  const secret = 'a'.repeat(64);
  const jwt = new JwtService();
  class ShopController {}

  const guard = new ClientThrottlerGuard(
    { throttlers: [{ ttl: 60000, limit: 300 }] },
    {} as never,
    {} as never,
    new ConfigService({ JWT_ACCESS_SECRET: secret }),
  );
  const trackerFor = (token?: string, controller: unknown = ShopController) =>
    guard['getTracker'](
      {
        ip: '203.0.113.7',
        headers: token ? { authorization: `Bearer ${token}` } : {},
      },
      { getClass: () => controller } as ExecutionContext,
    );

  it('should count each signed-in person apart when they share an address', async () => {
    const one = await trackerFor(jwt.sign({ sub: 'u1' }, { secret }));
    const two = await trackerFor(jwt.sign({ sub: 'u2' }, { secret }));

    expect(one).not.toBe(two);
  });

  it('should fall back to the address when there is no token', async () => {
    expect(await trackerFor()).toBe('203.0.113.7');
  });

  it('should fall back to the address when the token is forged or expired', async () => {
    const forged = jwt.sign({ sub: 'u1' }, { secret: 'b'.repeat(64) });
    const expired = jwt.sign({ sub: 'u1' }, { secret, expiresIn: '-1m' });

    expect(await trackerFor(forged)).toBe('203.0.113.7');
    expect(await trackerFor(expired)).toBe('203.0.113.7');
  });

  it('should count sign-in attempts by address even when a valid token is sent', async () => {
    const token = jwt.sign({ sub: 'u1' }, { secret });

    expect(await trackerFor(token, AuthController)).toBe('203.0.113.7');
  });
});
