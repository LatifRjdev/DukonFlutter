import { BadRequestException, Injectable } from '@nestjs/common';
import { User } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import { randomInt } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';

/** Someone may be hired on Friday and start next week. */
const LIFETIME = 7 * 24 * 60 * 60_000;
/** Six digits can be guessed in a week, so guesses are counted. */
const MAX_ATTEMPTS = 5;

/**
 * Codes with which people whom a shop added as staff set their password.
 *
 * The shop passes the code on itself, in person or in a messenger. So it proves
 * that the shop let the person in, not that the phone number is theirs.
 */
@Injectable()
export class InviteService {
  constructor(private prisma: PrismaService) {}

  /**
   * A new code instead of the previous one. Null when this shop has no say over
   * the account: it is already in use, or another shop has the person too, and
   * then the code would open that shop as well.
   */
  async issue(staff: {
    id: string;
    storeId: string;
    userId: string;
  }): Promise<{ code: string; expiresAt: Date } | null> {
    const account = await this.prisma.user.findFirst({
      where: {
        id: staff.userId,
        invitePending: true,
        // Of all the shops they work in, this one is the only one.
        staffRoles: {
          some: { id: staff.id, isActive: true },
          none: { isActive: true, storeId: { not: staff.storeId } },
        },
      },
      select: { id: true },
    });
    if (!account) return null;

    const code = randomInt(100000, 1000000).toString();
    const data = {
      codeHash: await bcrypt.hash(code, 12),
      attempts: 0,
      expiresAt: new Date(Date.now() + LIFETIME),
    };
    await this.prisma.staffInvite.upsert({
      where: { staffId: staff.id },
      create: { staffId: staff.id, ...data },
      update: data,
    });
    return { code, expiresAt: data.expiresAt };
  }

  /** Sets the password and opens the account, once. */
  async redeem(phone: string, code: string, password: string): Promise<User> {
    const wrong = () => new BadRequestException('Неверный или истёкший код');
    const invite = await this.prisma.staffInvite.findFirst({
      where: { staff: { user: { phone, invitePending: true } } },
      include: { staff: { select: { userId: true } } },
    });
    if (!invite) throw wrong();
    // The hash too: a code issued a moment later is not the one read here.
    const { staffId, codeHash } = invite;

    // Counted before comparing, so parallel guesses cannot share an attempt.
    const attempt = await this.prisma.staffInvite.updateMany({
      where: {
        staffId,
        codeHash,
        attempts: { lt: MAX_ATTEMPTS },
        expiresAt: { gt: new Date() },
      },
      data: { attempts: { increment: 1 } },
    });
    if (attempt.count === 0 || !(await bcrypt.compare(code, codeHash))) {
      throw wrong();
    }

    const hashedPassword = await bcrypt.hash(password, 12);
    return this.prisma.$transaction(async (tx) => {
      // Whoever deletes it gets in. Nobody does if it was used, replaced or
      // withdrawn in the meantime.
      const { count } = await tx.staffInvite.deleteMany({
        where: { staffId, codeHash },
      });
      if (count === 0) throw wrong();
      return tx.user.update({
        where: { id: invite.staff.userId, invitePending: true },
        data: {
          password: hashedPassword,
          isActive: true,
          invitePending: false,
        },
      });
    });
  }
}
