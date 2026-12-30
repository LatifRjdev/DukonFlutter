import {
  Injectable,
  ConflictException,
  ForbiddenException,
  UnauthorizedException,
  BadRequestException,
  Logger,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import * as bcrypt from 'bcrypt';
import { v4 as uuidv4 } from 'uuid';
import { PrismaService } from '../../prisma/prisma.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { AcceptInviteDto } from './dto/accept-invite.dto';
import { InviteService } from './invite.service';
import { OtpService } from './otp.service';
import { OtpType, User } from '@prisma/client';
import * as Sentry from '@sentry/nestjs';

/** a***@mail.ru: enough to know which mailbox to open, not to learn it. */
export function maskEmail(email: string): string {
  return `${email[0]}***${email.slice(email.lastIndexOf('@'))}`;
}

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private prisma: PrismaService,
    private jwtService: JwtService,
    private configService: ConfigService,
    private otpService: OtpService,
    private inviteService: InviteService,
  ) {}

  async register(dto: RegisterDto) {
    const existing = await this.prisma.user.findUnique({
      where: { phone: dto.phone },
    });

    if (existing) {
      throw new ConflictException('User with this phone already exists');
    }

    const hashedPassword = await bcrypt.hash(dto.password, 12);

    const user = await this.prisma.user.create({
      data: {
        phone: dto.phone,
        password: hashedPassword,
        name: dto.name,
        email: dto.email,
      },
    });

    return this.signIn(user);
  }

  /** First sign-in of a person whom a shop added as staff. */
  async acceptInvite(dto: AcceptInviteDto) {
    return this.signIn(
      await this.inviteService.redeem(dto.phone, dto.code, dto.password),
    );
  }

  async login(dto: LoginDto) {
    const user = await this.prisma.user.findUnique({
      where: { phone: dto.phone },
    });

    if (!user) {
      throw new UnauthorizedException('Invalid phone or password');
    }

    const isPasswordValid = await bcrypt.compare(dto.password, user.password);
    if (!isPasswordValid) {
      throw new UnauthorizedException('Invalid phone or password');
    }

    // After the password, so that only the owner of the account learns it. Not
    // 401, which the app shows as a wrong password.
    if (!user.isActive) {
      throw new ForbiddenException('Account is deactivated');
    }

    Sentry.addBreadcrumb({
      category: 'auth',
      message: 'auth.login',
      data: { userId: user.id },
    });

    return this.signIn(user);
  }

  private async signIn(user: User) {
    const tokens = await this.generateTokens(user.id, user.phone, user.isAdmin);
    return {
      user: {
        id: user.id,
        phone: user.phone,
        name: user.name,
        email: user.email,
        isAdmin: user.isAdmin,
      },
      ...tokens,
    };
  }

  /**
   * Swaps the session's refresh token for a new one.
   *
   * The previous token is accepted too. A phone that never got our reply still
   * holds it, and refusing it would sign the cashier out for a bad connection.
   * There is no time limit, since the connection can be gone for hours.
   *
   * Any other token of a live session is a copy: an older one, or one that was
   * replaced when the previous token came back. So a thief and the owner cannot
   * both go on. Whoever comes second ends every session of the user.
   */
  async refresh(user: {
    id: string;
    phone: string;
    sessionId: string;
    tokenId: string;
  }) {
    const jti = uuidv4();
    // One statement, so of two requests at once the second sees the first.
    const { count } = await this.prisma.refreshToken.updateMany({
      where: {
        id: user.sessionId,
        userId: user.id,
        OR: [{ token: user.tokenId }, { previousToken: user.tokenId }],
      },
      data: {
        token: jti,
        previousToken: user.tokenId,
        expiresAt: this.refreshExpiry(),
      },
    });
    if (count === 0) {
      await this.logoutAll(user.id);
      this.logger.warn(`Refresh token reused, sessions ended: user ${user.id}`);
      throw new UnauthorizedException(
        'Refresh token replay detected — all sessions revoked',
      );
    }

    // Re-read isAdmin on every refresh so admin status revocations
    // propagate into the next access token (BE-P1-004 / Admin #3).
    const current = await this.prisma.user.findUnique({
      where: { id: user.id },
      select: { isAdmin: true },
    });
    return this.signTokens(
      user.id,
      user.phone,
      current?.isAdmin ?? false,
      user.sessionId,
      jti,
    );
  }

  async logout(userId: string, refreshTokenJti?: string) {
    if (refreshTokenJti) {
      await this.prisma.refreshToken.deleteMany({
        where: { token: refreshTokenJti, userId },
      });
    } else {
      await this.prisma.refreshToken.deleteMany({
        where: { userId },
      });
    }
  }

  /**
   * Nuke every refresh token for the given user, kicking every active
   * session at once. Used by the logout-all endpoint — e.g. after the
   * user notices suspicious activity or changes their password
   * (BE-P1-002).
   */
  async logoutAll(userId: string) {
    await this.prisma.refreshToken.deleteMany({ where: { userId } });
  }

  async sendOtp(phone: string) {
    const user = await this.prisma.user.findUnique({ where: { phone } });
    if (!user) {
      throw new BadRequestException('Пользователь с таким номером не найден');
    }
    await this.otpService.sendOtp(phone, OtpType.VERIFY);
    return { message: 'Код отправлен' };
  }

  async verifyOtp(phone: string, code: string) {
    await this.otpService.verifyOtp(phone, code, OtpType.VERIFY);
    const user = await this.prisma.user.findUnique({ where: { phone } });
    if (!user) {
      throw new BadRequestException('Пользователь с таким номером не найден');
    }
    return this.generateTokens(user.id, user.phone, user.isAdmin);
  }

  async forgotPassword(phone: string) {
    const user = await this.prisma.user.findUnique({ where: { phone } });
    if (!user) {
      throw new BadRequestException('Пользователь с таким номером не найден');
    }
    const message = 'Код для сброса пароля отправлен';
    // Only a confirmed address: anyone can type in someone else's.
    if (user.email && user.emailVerifiedAt) {
      await this.otpService.sendEmailCode(phone, user.email, OtpType.RESET);
      return { message, channel: 'email', sentTo: maskEmail(user.email) };
    }
    await this.otpService.sendOtp(phone, OtpType.RESET);
    return { message, channel: 'sms', sentTo: phone };
  }

  /**
   * Before the person is asked for a new password. The code stays good, and
   * resetPassword still checks it.
   */
  async verifyResetCode(phone: string, code: string) {
    await this.otpService.checkOtp(phone, code, OtpType.RESET);
    return { valid: true };
  }

  async resetPassword(phone: string, code: string, newPassword: string) {
    await this.otpService.verifyOtp(phone, code, OtpType.RESET);
    const hashed = await bcrypt.hash(newPassword, 12);
    await this.prisma.user.update({
      where: { phone },
      // Someone resetting a password may be doing it because another person
      // is signed in. Same revocation as changePassword.
      data: { password: hashed, tokensRevokedAt: new Date() },
    });
    return { message: 'Пароль успешно изменён' };
  }

  /**
   * A session for the device that has just revoked all the others at
   * `revokedAt`. Token times are whole seconds, so a token issued within that
   * second counts as revoked: these are dated the second after.
   */
  startSessionAfter(
    revokedAt: Date,
    user: { id: string; phone: string; isAdmin: boolean },
  ) {
    const issuedAt = Math.floor(revokedAt.getTime() / 1000) + 1;
    return this.generateTokens(user.id, user.phone, user.isAdmin, issuedAt);
  }

  /** Starts a session: one row, and the first access+refresh pair for it. */
  private async generateTokens(
    userId: string,
    phone: string,
    isAdmin: boolean = false,
    issuedAt?: number,
  ) {
    const { id, token } = await this.prisma.refreshToken.create({
      data: { token: uuidv4(), userId, expiresAt: this.refreshExpiry() },
    });
    return this.signTokens(userId, phone, isAdmin, id, token, issuedAt);
  }

  private refreshExpiry() {
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 7);
    return expiresAt;
  }

  /**
   * Refresh expiry shrunk from 30d to 7d (BE-P1-002). Access is 15m.
   *
   * Access token payload includes `isAdmin` so stateless consumers
   * (e.g. the admin panel Next.js middleware) can gate routes without
   * hitting the API (Admin #3).
   */
  private async signTokens(
    userId: string,
    phone: string,
    isAdmin: boolean,
    sid: string,
    jti: string,
    issuedAt?: number,
  ) {
    const iat = issuedAt && { iat: issuedAt };
    const [accessToken, refreshToken] = await Promise.all([
      this.jwtService.signAsync(
        { sub: userId, phone, isAdmin, ...iat },
        {
          secret: this.configService.getOrThrow<string>('JWT_ACCESS_SECRET'),
          expiresIn: '15m',
        },
      ),
      this.jwtService.signAsync(
        { sub: userId, phone, sid, jti, ...iat },
        {
          secret: this.configService.getOrThrow<string>('JWT_REFRESH_SECRET'),
          expiresIn: '7d',
        },
      ),
    ]);
    return { accessToken, refreshToken };
  }
}
