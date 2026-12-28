import { ExecutionContext, Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import {
  InjectThrottlerOptions,
  InjectThrottlerStorage,
  ThrottlerGuard,
} from '@nestjs/throttler';
import type {
  ThrottlerModuleOptions,
  ThrottlerStorage,
} from '@nestjs/throttler';
import { AuthController } from '../../modules/auth/auth.controller';

/**
 * Rate limit per person rather than per address.
 *
 * A shop's phones share one Wi-Fi, and mobile operators put many shops behind
 * one address, so counting by address alone makes strangers use up each
 * other's limit. This guard runs before the JWT guard, hence the check here:
 * an unverified token would let anyone mint themselves a fresh limit.
 *
 * Sign-in, codes and refresh always go by address. A valid token must not buy
 * extra password guesses.
 */
@Injectable()
export class ClientThrottlerGuard extends ThrottlerGuard {
  private readonly jwt = new JwtService();

  constructor(
    @InjectThrottlerOptions() options: ThrottlerModuleOptions,
    @InjectThrottlerStorage() storage: ThrottlerStorage,
    reflector: Reflector,
    private readonly config: ConfigService,
  ) {
    super(options, storage, reflector);
  }

  protected async getTracker(
    req: Record<string, any>,
    context?: ExecutionContext,
  ): Promise<string> {
    const { authorization } = req.headers as { authorization?: string };
    const token = /^Bearer (.+)$/i.exec(authorization ?? '')?.[1];
    if (token && context?.getClass() !== AuthController) {
      try {
        const { sub } = await this.jwt.verifyAsync<{ sub: string }>(token, {
          secret: this.config.getOrThrow<string>('JWT_ACCESS_SECRET'),
        });
        return `user:${sub}`;
      } catch {
        // Not one of ours, or expired: count it by address.
      }
    }
    return req.ip as string;
  }
}
