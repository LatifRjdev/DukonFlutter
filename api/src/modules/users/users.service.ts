import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ForbiddenException,
} from '@nestjs/common';
import * as bcrypt from 'bcrypt';
import { unlink } from 'fs/promises';
import { resolve, sep } from 'path';
import { PrismaService } from '../../prisma/prisma.service';
import { OtpType, Prisma } from '@prisma/client';
import { AuthService } from '../auth/auth.service';
import { OtpService } from '../auth/otp.service';
import { removePhotos } from '../photos/photos.service';
import { UpdateUserDto } from './dto/update-user.dto';

@Injectable()
export class UsersService {
  constructor(
    private prisma: PrismaService,
    private otpService: OtpService,
    private authService: AuthService,
  ) {}

  async getProfile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        phone: true,
        name: true,
        email: true,
        emailVerifiedAt: true,
        avatar: true,
        isAdmin: true,
        createdAt: true,
      },
    });

    if (!user) throw new NotFoundException('User not found');
    return user;
  }

  async updateProfile(userId: string, dto: UpdateUserDto) {
    const data: Prisma.UserUpdateInput = { ...dto };
    if (dto.email !== undefined) {
      // A new address has not been confirmed. Otherwise an unlocked phone
      // would be enough to point password codes at someone else's mailbox.
      const { email } = await this.getProfile(userId);
      if (dto.email !== email) data.emailVerifiedAt = null;
    }
    return this.prisma.user.update({
      where: { id: userId },
      data,
      select: {
        id: true,
        phone: true,
        name: true,
        email: true,
        emailVerifiedAt: true,
        avatar: true,
        isAdmin: true,
        createdAt: true,
      },
    });
  }

  /**
   * Sends a code to the address the user wants to recover the password with.
   * The password is asked because whoever controls that mailbox controls the
   * account. 403, not 401, for the same reason as in `deleteAccount`.
   */
  async requestEmail(userId: string, email: string, password: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { phone: true, password: true },
    });
    if (!user) throw new NotFoundException('User not found');
    if (!(await bcrypt.compare(password, user.password))) {
      throw new ForbiddenException('Password is incorrect');
    }
    await this.otpService.sendEmailCode(user.phone, email, OtpType.EMAIL);
    return { message: 'Код отправлен' };
  }

  /** The address is saved here and not before, so a typo changes nothing. */
  async confirmEmail(userId: string, code: string) {
    const { phone } = await this.getProfile(userId);
    const email = await this.otpService.consumeEmailCode(
      phone,
      code,
      OtpType.EMAIL,
    );
    // A password code may still be on its way to the previous address.
    await this.prisma.otpCode.updateMany({
      where: { phone, type: OtpType.RESET, used: false },
      data: { used: true },
    });
    await this.prisma.user.update({
      where: { id: userId },
      data: { email, emailVerifiedAt: new Date() },
    });
    return this.getProfile(userId);
  }

  async changePassword(
    userId: string,
    currentPassword: string,
    newPassword: string,
  ) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, phone: true, isAdmin: true, password: true },
    });

    if (!user) throw new NotFoundException('User not found');

    const isMatch = await bcrypt.compare(currentPassword, user.password);
    if (!isMatch)
      throw new BadRequestException('Current password is incorrect');

    const hashedPassword = await bcrypt.hash(newPassword, 12);

    // F.1: bump tokensRevokedAt so any token issued before this moment is
    // rejected by the JWT strategies. Every other device has to log in again
    // with the new password; the one it was changed on goes on with new tokens.
    const tokensRevokedAt = new Date();
    await this.prisma.user.update({
      where: { id: userId },
      data: { password: hashedPassword, tokensRevokedAt },
    });

    return {
      message: 'Password changed successfully',
      ...(await this.authService.startSessionAfter(tokensRevokedAt, user)),
    };
  }

  /**
   * Deletes the account and everything that cascades from it: the stores this
   * user owns, and every product, sale, customer and document beneath them.
   *
   * Refuses while an owned store still has other staff. Removing someone
   * else's workplace without warning is not a safe default, and the owner can
   * resolve it themselves by removing the staff or handing the store over.
   *
   * Wrong password raises 403, not 401 and not the 400 `changePassword` uses
   * for the same check. The client has to tell "you typed it wrong" apart from
   * "you still have staff", and the status code is the only signal it gets —
   * the exception's `message` is diagnostic and never reaches the UI.
   *
   * 401 is specifically wrong here even though "wrong password" sounds like it.
   * The mobile client's Dio interceptor treats any 401 as an expired access
   * token: it silently refreshes and REPLAYS the request. The refresh succeeds
   * (this user's session is perfectly valid — they just mistyped), so a typo
   * would fire a pointless second DELETE, and a refresh that happened to fail
   * would sign the user out for mistyping a password. 403 means "authenticated,
   * but this is refused", which is exactly the case, and no interceptor
   * touches it.
   */
  async deleteAccount(userId: string, password: string): Promise<void> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, phone: true, password: true },
    });

    if (!user) throw new NotFoundException('User not found');

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) throw new ForbiddenException('Password is incorrect');

    const blockingStaff = await this.prisma.staff.findFirst({
      where: {
        store: { ownerId: userId },
        userId: { not: userId },
        isActive: true,
      },
      select: { store: { select: { name: true } } },
    });

    if (blockingStaff) {
      throw new BadRequestException(
        `Store "${blockingStaff.store.name}" still has other staff. ` +
          'Remove them or transfer the store, then try again.',
      );
    }

    // Collect the receipt images BEFORE the delete: once the cascade runs,
    // the rows naming these files are gone and the files would be orphaned on
    // disk forever. The privacy policy says receipts are deleted with the
    // account, and a cascade alone only deletes the database row.
    const receipts = await this.prisma.payment.findMany({
      where: {
        subscription: { store: { ownerId: userId } },
        receiptImage: { not: null },
      },
      select: { receiptImage: true },
    });

    // The same goes for photos of the person and of what they sold.
    const photos = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        avatar: true,
        ownedStores: {
          select: {
            products: {
              where: { imageUrl: { not: null } },
              select: { imageUrl: true },
            },
          },
        },
      },
    });

    // Not linked to the user row, and they hold the phone and the address.
    await this.prisma.otpCode.deleteMany({ where: { phone: user.phone } });
    await this.prisma.user.delete({ where: { id: userId } });

    await this.removeReceiptFiles(
      receipts
        .map((p) => p.receiptImage)
        .filter((path): path is string => path !== null),
    );
    await removePhotos(
      photos?.avatar,
      ...(photos?.ownedStores ?? []).flatMap((store) =>
        store.products.map((product) => product.imageUrl),
      ),
    );
  }

  /**
   * Best-effort deletion of uploaded receipt images.
   *
   * Runs after the account is already gone, so a failure here must not throw:
   * the caller would report an error for a deletion that actually succeeded,
   * and the user cannot retry — there is no account left to retry with. A
   * leftover file is a smaller problem than that.
   *
   * Every path is re-resolved under `uploads/receipts` and rejected if it
   * escapes. These values are written by our own upload handler, which
   * generates the filename, so they are not attacker-controlled today — the
   * check is here so that stays true if the column is ever populated from
   * somewhere else.
   */
  private async removeReceiptFiles(paths: string[]): Promise<void> {
    const root = resolve(process.cwd(), 'uploads', 'receipts');
    for (const stored of paths) {
      try {
        const full = resolve(process.cwd(), stored);
        if (full !== root && !full.startsWith(root + sep)) continue;
        await unlink(full);
      } catch {
        // Already gone, never written, or unreadable — nothing to do.
      }
    }
  }
}
