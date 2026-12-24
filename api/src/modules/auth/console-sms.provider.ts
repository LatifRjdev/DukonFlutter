import {
  Injectable,
  Logger,
  UnprocessableEntityException,
} from '@nestjs/common';
import { SmsProvider } from './sms-provider.interface';

/**
 * Stands in until there is an SMS service. In production it refuses: the
 * person would wait for a code that only reached the log, where it does not
 * belong either. 422 lets the app say that no email is attached.
 */
@Injectable()
export class ConsoleSmsProvider implements SmsProvider {
  private readonly logger = new Logger(ConsoleSmsProvider.name);

  async sendSms(phone: string, message: string): Promise<void> {
    if (process.env.NODE_ENV === 'production') {
      throw new UnprocessableEntityException('СМС пока не отправляются');
    }
    this.logger.log(`[SMS to ${phone}]: ${message}`);
  }
}
