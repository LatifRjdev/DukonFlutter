import { NestExpressApplication } from '@nestjs/platform-express';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { trustReverseProxy } from '../src/common/bootstrap/trust-proxy';

// Behind nginx every request arrives from nginx's own address. Without trusting
// it, all customers shared one limit: five sign-ins a minute for everybody.
describe('Rate limit behind the reverse proxy (e2e)', () => {
  let app: NestExpressApplication;

  beforeAll(async () => {
    process.env.REDIS_URL = 'redis://127.0.0.1:1';
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication<NestExpressApplication>();
    trustReverseProxy(app);
    await app.init();
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const remaining = async (forwardedFor: string) => {
    const res = await request(app.getHttpServer())
      .get('/health')
      .set('X-Forwarded-For', forwardedFor);
    return Number(res.headers['x-ratelimit-remaining']);
  };

  it('should give each address its own limit when requests come through the proxy', async () => {
    const first = await remaining('203.0.113.1');

    expect(await remaining('203.0.113.1')).toBe(first - 1);
    expect(await remaining('203.0.113.2')).toBe(first);
  });

  it('should ignore an address the client made up when the proxy appended the real one', async () => {
    const first = await remaining('198.51.100.1, 203.0.113.9');

    expect(await remaining('198.51.100.2, 203.0.113.9')).toBe(first - 1);
  });
});
