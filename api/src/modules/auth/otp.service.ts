import { Injectable, BadRequestException, Inject } from '@nestjs/common';
import { randomInt } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { OtpType } from '@prisma/client';
import type { SmsProvider } from './sms-provider.interface';
import { SMS_PROVIDER } from './sms-provider.interface';

@Injectable()
export class OtpService {
  constructor(
    private prisma: PrismaService,
    @Inject(SMS_PROVIDER) private smsProvider: SmsProvider,
  ) {}

  async sendOtp(phone: string, type: OtpType): Promise<void> {
    const recentCount = await this.prisma.otpCode.count({
      where: {
        phone,
        type,
        createdAt: { gte: new Date(Date.now() - 60_000) },
      },
    });

    if (recentCount >= 3) {
      throw new BadRequestException(
        'Слишком много запросов. Попробуйте через минуту.',
      );
    }

    const code = randomInt(100000, 1000000).toString();
    const expiresAt = new Date(Date.now() + 60_000);

    await this.prisma.otpCode.create({
      data: { phone, code, type, expiresAt },
    });

    await this.smsProvider.sendSms(
      phone,
      `DukonPro: Ваш код подтверждения: ${code}`,
    );
  }

  async verifyOtp(
    phone: string,
    code: string,
    type: OtpType,
  ): Promise<boolean> {
    const otp = await this.prisma.otpCode.findFirst({
      where: {
        phone,
        code,
        type,
        used: false,
        expiresAt: { gte: new Date() },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!otp) {
      throw new BadRequestException('Неверный или истёкший код');
    }

    // Whoever marks it used gets in; a second attempt that found the same
    // code a moment earlier does not.
    const { count } = await this.prisma.otpCode.updateMany({
      where: { id: otp.id, used: false },
      data: { used: true },
    });
    if (count === 0) {
      throw new BadRequestException('Неверный или истёкший код');
    }

    return true;
  }
}
