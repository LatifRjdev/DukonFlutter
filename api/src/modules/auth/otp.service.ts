import {
  Injectable,
  BadRequestException,
  HttpException,
  HttpStatus,
  Inject,
} from '@nestjs/common';
import { randomInt } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { OtpType } from '@prisma/client';
import type { SmsProvider } from './sms-provider.interface';
import { SMS_PROVIDER } from './sms-provider.interface';
import type { EmailProvider } from './email.provider';
import { EMAIL_PROVIDER } from './email.provider';

const MINUTE = 60_000;
const SMS_LIFETIME = MINUTE;
/** A letter can take a while, and a new password is typed in after it. */
const EMAIL_LIFETIME = 10 * MINUTE;
/** A code lives long enough to be guessed, so guesses are counted. */
const MAX_ATTEMPTS = 5;

const wrongCode = () => new BadRequestException('Неверный или истёкший код');

@Injectable()
export class OtpService {
  constructor(
    private prisma: PrismaService,
    @Inject(SMS_PROVIDER) private smsProvider: SmsProvider,
    @Inject(EMAIL_PROVIDER) private emailProvider: EmailProvider,
  ) {}

  async sendOtp(phone: string, type: OtpType): Promise<void> {
    const code = await this.issue(phone, type, SMS_LIFETIME);
    await this.smsProvider.sendSms(
      phone,
      `DukonPro: Ваш код подтверждения: ${code}`,
    );
  }

  async sendEmailCode(
    phone: string,
    email: string,
    type: OtpType,
  ): Promise<void> {
    const code = await this.issue(phone, type, EMAIL_LIFETIME, email);
    const purpose =
      type === OtpType.RESET
        ? 'Код для сброса пароля в DukonPro'
        : 'Код для подтверждения почты в DukonPro';
    await this.emailProvider.sendEmail(
      email,
      purpose,
      `${purpose}: ${code}\n\n` +
        'Код действует 10 минут. Никому его не сообщайте.\n' +
        'Если вы ничего не запрашивали, просто удалите это письмо.',
    );
  }

  async verifyOtp(
    phone: string,
    code: string,
    type: OtpType,
  ): Promise<boolean> {
    await this.consume(phone, code, type);
    return true;
  }

  /**
   * Tells whether the code is right without using it up. A wrong one counts as
   * a guess; the right one must leave an attempt for when it is really used.
   */
  async checkOtp(phone: string, code: string, type: OtpType): Promise<void> {
    const { id } = await this.match(phone, code, type);
    await this.prisma.otpCode.updateMany({
      where: { id, attempts: { gt: 0 } },
      data: { attempts: { decrement: 1 } },
    });
  }

  /** Returns the address the code was sent to. */
  async consumeEmailCode(
    phone: string,
    code: string,
    type: OtpType,
  ): Promise<string> {
    const { email } = await this.consume(phone, code, type);
    if (!email) throw new BadRequestException('Неверный или истёкший код');
    return email;
  }

  private async issue(
    phone: string,
    type: OtpType,
    lifetime: number,
    email?: string,
  ): Promise<string> {
    const sentSince = (ms: number) =>
      this.prisma.otpCode.count({
        where: { phone, type, createdAt: { gte: new Date(Date.now() - ms) } },
      });
    // Every new code brings new attempts, hence the hourly limit too.
    if ((await sentSince(MINUTE)) >= 3 || (await sentSince(60 * MINUTE)) >= 10) {
      throw new HttpException(
        'Слишком много запросов. Попробуйте позже.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    const code = randomInt(100000, 1000000).toString();
    await this.prisma.otpCode.create({
      data: {
        phone,
        email,
        code,
        type,
        expiresAt: new Date(Date.now() + lifetime),
      },
    });
    return code;
  }

  /** Only the latest code counts, and only for a few attempts. */
  private async match(phone: string, code: string, type: OtpType) {
    const otp = await this.prisma.otpCode.findFirst({
      where: { phone, type },
      orderBy: { createdAt: 'desc' },
    });
    if (!otp || otp.expiresAt < new Date()) throw wrongCode();

    // Counted before comparing, so parallel guesses cannot share an attempt.
    const attempt = await this.prisma.otpCode.updateMany({
      where: { id: otp.id, used: false, attempts: { lt: MAX_ATTEMPTS } },
      data: { attempts: { increment: 1 } },
    });
    if (attempt.count === 0 || otp.code !== code) throw wrongCode();
    return otp;
  }

  private async consume(phone: string, code: string, type: OtpType) {
    const otp = await this.match(phone, code, type);
    // Whoever marks it used gets in; a second attempt that found the same
    // code a moment earlier does not.
    const { count } = await this.prisma.otpCode.updateMany({
      where: { id: otp.id, used: false },
      data: { used: true },
    });
    if (count === 0) throw wrongCode();
    return otp;
  }
}
