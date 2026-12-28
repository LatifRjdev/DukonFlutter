import { NestExpressApplication } from '@nestjs/platform-express';

/**
 * Takes the client address from the one proxy in front of the API.
 *
 * Exactly one hop: the proxy appends the address it saw, so anything earlier in
 * X-Forwarded-For was written by the client. The API port must stay reachable
 * only through that proxy, as docker-compose.yml has it.
 */
export function trustReverseProxy(app: NestExpressApplication): void {
  app.set('trust proxy', 1);
}
