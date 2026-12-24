import { Logger, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

/** Throws when the message cannot be delivered. */
export interface EmailProvider {
  sendEmail(to: string, subject: string, text: string): Promise<void>;
}

export const EMAIL_PROVIDER = 'EMAIL_PROVIDER';

const UNAVAILABLE = 'Не удалось отправить письмо. Попробуйте позже.';

/** https://resend.com/docs/api-reference/emails/send-email */
export class ResendEmailProvider implements EmailProvider {
  private readonly logger = new Logger(ResendEmailProvider.name);

  constructor(
    private readonly apiKey: string,
    private readonly from: string,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  async sendEmail(to: string, subject: string, text: string): Promise<void> {
    let reason: string;
    try {
      const response = await this.fetchImpl('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          authorization: `Bearer ${this.apiKey}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({ from: this.from, to, subject, text }),
        signal: AbortSignal.timeout(10_000),
      });
      if (response.ok) return;
      reason = `HTTP ${response.status}`;
    } catch (err) {
      reason = err instanceof Error ? err.name : 'Error';
    }
    // The status only: the answer can quote the address.
    this.logger.error(`Email was not sent: ${reason}`);
    throw new ServiceUnavailableException(UNAVAILABLE);
  }
}

/** Prints the message in development; in production nobody would see it. */
export class ConsoleEmailProvider implements EmailProvider {
  private readonly logger = new Logger(ConsoleEmailProvider.name);

  constructor(private readonly production: boolean) {}

  async sendEmail(to: string, subject: string, text: string): Promise<void> {
    if (this.production) {
      this.logger.error('RESEND_API_KEY and EMAIL_FROM are not set');
      throw new ServiceUnavailableException(UNAVAILABLE);
    }
    this.logger.log(`[Email to ${to}] ${subject}: ${text}`);
  }
}

export function createEmailProvider(config: ConfigService): EmailProvider {
  const apiKey = config.get<string>('RESEND_API_KEY');
  const from = config.get<string>('EMAIL_FROM');
  return apiKey && from
    ? new ResendEmailProvider(apiKey, from)
    : new ConsoleEmailProvider(config.get('NODE_ENV') === 'production');
}
