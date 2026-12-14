import { TelegramBotClient } from './telegram-bot.client';

// The client is the HTTP boundary itself, so the fake is fetch: it records
// what was sent and answers like the Bot API does ({ ok, result } or
// { ok: false, description }).
function fakeFetch(reply: { status?: number; body: unknown }) {
  const calls: Array<{ url: string; init: RequestInit }> = [];
  const fn = jest.fn(async (url: string, init: RequestInit) => {
    calls.push({ url, init });
    return new Response(JSON.stringify(reply.body), {
      status: reply.status ?? 200,
      headers: { 'content-type': 'application/json' },
    });
  });
  return { fn: fn as unknown as typeof fetch, calls };
}

const TOKEN = '123456:SECRET-token-value';

describe('TelegramBotClient', () => {
  it('should POST sendMessage as JSON to the bot URL when sending text', async () => {
    const f = fakeFetch({ body: { ok: true, result: { message_id: 1 } } });
    const client = new TelegramBotClient(TOKEN, f.fn);

    await client.sendMessage('42', 'привет', {
      reply_markup: { keyboard: [[{ text: 'a', request_contact: true }]] },
    });

    expect(f.calls).toHaveLength(1);
    expect(f.calls[0].url).toBe(
      `https://api.telegram.org/bot${TOKEN}/sendMessage`,
    );
    expect(f.calls[0].init.method).toBe('POST');
    expect(JSON.parse(f.calls[0].init.body as string)).toEqual({
      chat_id: '42',
      text: 'привет',
      reply_markup: { keyboard: [[{ text: 'a', request_contact: true }]] },
    });
  });

  it('should return the chat when getChat succeeds', async () => {
    const f = fakeFetch({ body: { ok: true, result: { id: 987654321 } } });
    const client = new TelegramBotClient(TOKEN, f.fn);

    const chat = await client.getChat('@someone');

    expect(chat.id).toBe(987654321);
    expect(JSON.parse(f.calls[0].init.body as string)).toEqual({
      chat_id: '@someone',
    });
  });

  it('should throw with Telegram\'s description when the API answers ok: false', async () => {
    const f = fakeFetch({
      status: 400,
      body: { ok: false, error_code: 400, description: 'Bad Request: chat not found' },
    });
    const client = new TelegramBotClient(TOKEN, f.fn);

    await expect(client.sendMessage('1', 'x')).rejects.toThrow(
      'chat not found',
    );
  });

  it('should never put the bot token in an error message when a request fails', async () => {
    // The token is part of the URL. Errors are logged by the service, so a
    // message that quoted the URL would write the token to the logs.
    const failing = jest.fn(async () => {
      throw new TypeError(
        `fetch failed for https://api.telegram.org/bot${TOKEN}/sendMessage`,
      );
    }) as unknown as typeof fetch;
    const apiError = fakeFetch({
      status: 401,
      body: { ok: false, description: `Unauthorized ${TOKEN}` },
    });

    for (const fn of [failing, apiError.fn]) {
      const client = new TelegramBotClient(TOKEN, fn);
      const err = await client.sendMessage('1', 'x').catch((e: Error) => e);
      expect(err).toBeInstanceOf(Error);
      expect((err as Error).message).not.toContain(TOKEN);
      expect(String((err as Error).cause ?? '')).not.toContain(TOKEN);
    }
  });

  it('should give up when Telegram does not answer within the timeout', async () => {
    const hanging = jest.fn(
      (_url: string, init: RequestInit) =>
        new Promise<Response>((_resolve, reject) => {
          init.signal?.addEventListener('abort', () =>
            reject(new DOMException('aborted', 'AbortError')),
          );
        }),
    ) as unknown as typeof fetch;
    const client = new TelegramBotClient(TOKEN, hanging, 20);

    await expect(client.sendMessage('1', 'x')).rejects.toThrow();
  });
});
