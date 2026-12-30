import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { Observable, from, of } from 'rxjs';
import { map, mergeMap } from 'rxjs/operators';
import { PrismaService } from '../../prisma/prisma.service';
import { grantedPermissions } from '../guards/permission-check.helper';

const COST_KEYS = new Set(['costPrice', 'unitCost', 'totalCost', 'stockCost']);

const isPlain = (v: unknown): v is Record<string, unknown> =>
  typeof v === 'object' &&
  v !== null &&
  (Object.getPrototypeOf(v) === Object.prototype ||
    Object.getPrototypeOf(v) === null);

function carriesCost(value: unknown): boolean {
  if (Array.isArray(value)) return value.some(carriesCost);
  if (!isPlain(value)) return false;
  return Object.entries(value).some(([key, v]) =>
    COST_KEYS.has(key) ? v != null : carriesCost(v),
  );
}

function withoutCost(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(withoutCost);
  if (!isPlain(value)) return value;
  return Object.fromEntries(
    Object.entries(value).map(([key, v]) => [
      key,
      COST_KEYS.has(key) ? null : withoutCost(v),
    ]),
  );
}

/**
 * Blanks purchase prices for staff who may not see them.
 *
 * Global rather than per route: cost travels with products, sale lines and
 * stock movements, and a new endpoint returning any of them would otherwise
 * leak it with nothing to say so. The permission is only looked up when a
 * response really carries a cost.
 *
 * Whoever manages products types these prices in, so they keep seeing them.
 */
@Injectable()
export class HideCostInterceptor implements NestInterceptor {
  constructor(private prisma: PrismaService) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const request = context.switchToHttp().getRequest();
    const storeId = request?.params?.storeId;
    const userId = request?.user?.id;
    if (!storeId || !userId) return next.handle();

    return next
      .handle()
      .pipe(
        mergeMap((data) =>
          carriesCost(data)
            ? from(
                grantedPermissions(this.prisma, storeId, userId, [
                  'finances.view',
                  'products.manage',
                ]),
              ).pipe(map((held) => (held.length ? data : withoutCost(data))))
            : of(data),
        ),
      );
  }
}
