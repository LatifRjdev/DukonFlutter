import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../../prisma/prisma.service';
import {
  formatQuantity,
  quantityWithUnit,
} from '../../common/quantity/quantity';
import { TelegramBotClient, TelegramUpdate } from './telegram-bot.client';

export type ReceiptDelivery =
  | { sent: true }
  | { sent: false; reason: 'BOT_DISABLED' | 'CUSTOMER_NOT_LINKED' | 'FAILED' };

@Injectable()
export class TelegramService {
  private readonly logger = new Logger(TelegramService.name);
  private bot: TelegramBotClient | null = null;

  constructor(
    private prisma: PrismaService,
    private config: ConfigService,
  ) {
    const token = this.config.get<string>('TELEGRAM_BOT_TOKEN');
    if (!token) {
      this.logger.warn(
        'TELEGRAM_BOT_TOKEN not set — Telegram integration disabled',
      );
      return;
    }

    // Updates arrive via the webhook; this client only sends.
    this.bot = new TelegramBotClient(token);
    this.logger.log('Telegram bot initialized');
  }

  /** Process a Telegram Update object received at the webhook endpoint. */
  async handleWebhook(update: TelegramUpdate): Promise<void> {
    if (!this.bot) return;

    const message = update.message;
    if (!message) return;

    const chatId = message.chat.id;

    // Handle /start command
    if (message.text?.startsWith('/start')) {
      await this.bot.sendMessage(
        chatId,
        'Добро пожаловать в DukonPro! 📲\nПожалуйста, отправьте ваш номер телефона для привязки аккаунта.',
        {
          reply_markup: {
            keyboard: [
              [{ text: '📱 Поделиться номером', request_contact: true }],
            ],
            one_time_keyboard: true,
            resize_keyboard: true,
          },
        },
      );
      return;
    }

    // Handle shared contact (phone number)
    if (message.contact?.phone_number) {
      // Anyone can forward anyone's contact card. Only a person's own card
      // carries their own user id, and only in a private chat is the chat
      // theirs: otherwise receipts and shop reports go to whoever asked.
      const senderId = message.from?.id;
      if (
        senderId === undefined ||
        message.contact.user_id !== senderId ||
        chatId !== senderId
      ) {
        await this.bot.sendMessage(
          chatId,
          'Можно привязать только свой номер. Нажмите кнопку «📱 Поделиться номером» в личном чате с ботом.',
        );
        return;
      }

      const rawPhone = message.contact.phone_number.replace(/\D/g, '');
      // Normalize to +992XXXXXXXXX format
      const phone = rawPhone.length === 9 ? `+992${rawPhone}` : `+${rawPhone}`;

      // Look up both customer and user in parallel
      const [customers, user] = await Promise.all([
        this.prisma.customer.findMany({ where: { phone } }),
        this.prisma.user.findUnique({ where: { phone } }),
      ]);

      if (customers.length === 0 && !user) {
        await this.bot.sendMessage(
          chatId,
          'Номер не найден в системе. Обратитесь к продавцу.',
        );
        return;
      }

      // The same person is a separate customer in every shop they buy from.
      if (customers.length > 0) {
        await this.prisma.customer.updateMany({
          where: { phone },
          data: { telegramChatId: String(chatId) },
        });
        await this.bot.sendMessage(
          chatId,
          `✅ Номер привязан! Теперь вы будете получать чеки в Telegram, ${customers[0].name}.`,
        );
      }

      if (user) {
        await this.prisma.user.update({
          where: { id: user.id },
          data: { telegramChatId: String(chatId) },
        });
        await this.bot.sendMessage(
          chatId,
          `✅ Telegram привязан к вашему аккаунту владельца магазина.`,
        );
      }
      return;
    }
  }

  /**
   * Format and send a sale receipt to the customer's Telegram chat, and say
   * whether it went: the cashier used to be told so either way.
   */
  async sendReceipt(saleId: string, storeId: string): Promise<ReceiptDelivery> {
    if (!this.bot) return { sent: false, reason: 'BOT_DISABLED' };

    const sale = await this.prisma.sale.findFirst({
      where: { id: saleId, storeId },
      include: {
        store: true,
        customer: true,
        items: { include: { product: true } },
      },
    });

    if (!sale) throw new NotFoundException('Sale not found');

    const customer = sale.customer;
    if (!customer?.telegramChatId) {
      this.logger.debug(
        `Customer for sale ${saleId} has no telegramChatId — skipping`,
      );
      return { sent: false, reason: 'CUSTOMER_NOT_LINKED' };
    }

    const date = new Date(sale.createdAt);
    const dateStr = date
      .toLocaleString('ru-RU', {
        day: '2-digit',
        month: '2-digit',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
      })
      .replace(',', '');

    const line = '─────────────────';

    const itemLines = sale.items
      .map((item) => {
        const name = item.productName.padEnd(14, ' ').slice(0, 14);
        // Pieces need no word: `× 2`, but `× 1,5 кг`.
        const qty = `× ${
          item.unit === 'PCS'
            ? formatQuantity(item.quantity)
            : quantityWithUnit(item.quantity, item.unit)
        }`;
        const total = Number(item.total).toFixed(2);
        return `${name} ${qty.padStart(5)}  ${total}`;
      })
      .join('\n');

    const paymentLabel: Record<string, string> = {
      CASH: 'Наличные',
      CARD: 'Карта',
      DEBT: 'В долг',
      MIXED: 'Смешанный',
      LOYALTY_POINTS: 'Баллы',
    };

    const receipt = [
      `🧾 Чек #${sale.receiptNo} | ${sale.store.name}`,
      `📅 ${dateStr}`,
      line,
      itemLines,
      line,
      `Итого:   ${Number(sale.total).toFixed(2)} сом.`,
      `Оплата: ${paymentLabel[sale.paymentType] ?? sale.paymentType}`,
      line,
      'Спасибо за покупку!',
    ].join('\n');

    try {
      await this.bot.sendMessage(customer.telegramChatId, receipt);
      this.logger.log(
        `Receipt sent to chatId ${customer.telegramChatId} for sale ${saleId}`,
      );
      return { sent: true };
    } catch (err) {
      this.logger.error(
        `Failed to send receipt to Telegram for sale ${saleId}`,
        err,
      );
      return { sent: false, reason: 'FAILED' };
    }
  }

  /** Generic fire-and-forget message. No-op if bot is not configured. */
  async sendMessage(chatId: string, text: string): Promise<void> {
    if (!this.bot) return;
    try {
      await this.bot.sendMessage(chatId, text);
    } catch (err) {
      this.logger.error(
        `Failed to send Telegram message to chatId ${chatId}`,
        err,
      );
    }
  }

  /**
   * Resolve a Telegram @username to a numeric chatId string.
   * Returns null if the bot is not configured or username is not found/private.
   */
  async resolveUsername(username: string): Promise<string | null> {
    if (!this.bot) return null;
    try {
      const handle = username.startsWith('@') ? username : `@${username}`;
      const chat = await this.bot.getChat(handle);
      return String(chat.id);
    } catch {
      return null;
    }
  }

  /** Return the store owner's Telegram chatId, or null if not linked. */
  async getStoreChatId(storeId: string): Promise<string | null> {
    const store = await this.prisma.store.findUnique({
      where: { id: storeId },
      include: { owner: { select: { telegramChatId: true } } },
    });
    return store?.owner?.telegramChatId ?? null;
  }
}
