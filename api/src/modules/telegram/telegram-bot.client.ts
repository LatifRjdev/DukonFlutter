/**
 * The two Bot API calls this backend makes, over the runtime's own fetch.
 *
 * This replaces node-telegram-bot-api 0.67, whose dependency on the
 * deprecated `request` library pulled in two critical advisories
 * (request, form-data). The library's only fixed release is v2, a rewrite
 * with no v1 compatibility, and all it was doing for us was two JSON POSTs.
 *
 * The bot token is part of every URL, so no error raised here ever quotes
 * the URL, the underlying fetch error, or Telegram's own description
 * unscrubbed: the service logs these errors.
 */

export interface TelegramChat {
  id: number;
  type?: string;
}

export interface TelegramMessage {
  message_id: number;
  chat: TelegramChat;
  text?: string;
  from?: { id: number };
  /** `user_id` is absent when the contact is not a Telegram user. */
  contact?: { phone_number: string; user_id?: number };
}

/** The subset of a webhook Update that TelegramService reads. */
export interface TelegramUpdate {
  update_id?: number;
  message?: TelegramMessage;
}

export interface SendMessageOptions {
  reply_markup?: unknown;
}

const API_BASE = 'https://api.telegram.org';
const DEFAULT_TIMEOUT_MS = 10_000;

export class TelegramBotClient {
  constructor(
    private readonly token: string,
    private readonly fetchImpl: typeof fetch = fetch,
    private readonly timeoutMs: number = DEFAULT_TIMEOUT_MS,
  ) {}

  async sendMessage(
    chatId: string | number,
    text: string,
    options: SendMessageOptions = {},
  ): Promise<TelegramMessage> {
    return this.call<TelegramMessage>('sendMessage', {
      chat_id: chatId,
      text,
      ...options,
    });
  }

  async getChat(chatId: string | number): Promise<TelegramChat> {
    return this.call<TelegramChat>('getChat', { chat_id: chatId });
  }

  private async call<T>(method: string, params: object): Promise<T> {
    let response: Response;
    try {
      response = await this.fetchImpl(`${API_BASE}/bot${this.token}/${method}`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify(params),
        signal: AbortSignal.timeout(this.timeoutMs),
      });
    } catch (err) {
      // Deliberately no `cause`: fetch errors can carry the full URL.
      const kind = err instanceof Error ? err.name : 'Error';
      throw new Error(`Telegram ${method} failed: ${kind}`);
    }

    let body: { ok?: boolean; result?: T; description?: string };
    try {
      body = (await response.json()) as typeof body;
    } catch {
      throw new Error(
        `Telegram ${method} failed: HTTP ${response.status}, body was not JSON`,
      );
    }

    if (!response.ok || !body.ok) {
      const description = this.scrub(body.description ?? 'no description');
      throw new Error(
        `Telegram ${method} failed: HTTP ${response.status}: ${description}`,
      );
    }
    return body.result as T;
  }

  private scrub(text: string): string {
    return text.split(this.token).join('<token>');
  }
}
