/**
 * Where merchants send the money for a plan. Kept in the server's settings,
 * so that a changed card needs no new version of the app.
 *
 * Null without a card number: the app then offers no transfer at all.
 */
export function paymentDetails() {
  const read = (name: string) => process.env[name]?.trim() ?? '';
  const card = read('PAYMENT_CARD_NUMBER');
  if (!card) return null;
  return {
    card,
    recipient: read('PAYMENT_RECIPIENT'),
    bank: read('PAYMENT_BANK'),
  };
}
