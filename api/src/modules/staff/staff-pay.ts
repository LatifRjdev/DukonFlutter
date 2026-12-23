/**
 * For `omit` wherever a staff member travels along with something else. A
 * shift is visible to the whole team; what its cashier earns is not.
 */
export const OMIT_PAY = { salary: true, commission: true } as const;
