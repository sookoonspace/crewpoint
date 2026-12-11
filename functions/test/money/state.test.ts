/**
 * Spec #321 Req 2, 9, 10, 29a, 30, 41; Testing Strategy 1 (#327): a
 * registration's balance, Amount to pay, Refund due and payment status, and
 * how a payment splits between fee and donation. The app runs the same
 * cases (`test/app/features/money/money_state_test.dart`).
 */
import * as fs from 'fs';
import * as path from 'path';
import {allocatePayment, moneyState, MoneyFigures, owesReminder, processingHelpFor, tallyShare} from '../../src/money/state';

const fixture = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'fixtures', 'money_state_cases.json'), 'utf8'),
) as {
  allocation: {name: string; amount: number; balanceDue: number; donationOwed: number;
    expected: {feePart: number; donationPart: number}}[];
  state: {name: string; figures: Partial<MoneyFigures> & {fee: number; atCheckIn?: boolean};
    expected: Record<string, unknown>}[];
  processingHelp: {name: string; total: number; expected: number}[];
};

const figures = (f: Partial<MoneyFigures> & {fee: number}): MoneyFigures => ({
  noFee: false, paid: 0, refunded: 0, pending: 0, donationPledged: 0, donationReceived: 0,
  disputeOpen: false, cancelled: false, ...f,
});

describe('allocatePayment', () => {
  test.each(fixture.allocation.map((c) => [c.name, c] as const))('%s', (_, c) => {
    expect(allocatePayment(c.amount, {balanceDue: c.balanceDue, donationOwed: c.donationOwed})).toEqual(c.expected);
  });
});

describe('processingHelpFor', () => {
  test.each(fixture.processingHelp.map((c) => [c.name, c] as const))('%s', (_, c) => {
    expect(processingHelpFor(c.total)).toBe(c.expected);
  });
});

describe('moneyState', () => {
  test.each(fixture.state.map((c) => [c.name, c] as const))('%s', (_, c) => {
    const {atCheckIn = false, ...rest} = c.figures;
    const state = moneyState(figures(rest));
    const {remind, ...expected} = c.expected;
    expect(state).toEqual(expected);
    expect(owesReminder(state, {atCheckIn, pending: rest.pending ?? 0})).toBe(remind);
  });
});

describe('tallyShare', () => {
  test('is what one registration adds to the event totals', () => {
    const f = figures({fee: 30000, paid: 10000, pending: 5000, donationPledged: 5100, donationReceived: 1000});
    expect(tallyShare(f, moneyState(f))).toEqual({
      billed: 30000, paid: 10000, pending: 5000, outstanding: 15000, refunded: 0, refundDue: 0,
      donationsPledged: 5100, donationsReceived: 1000, statuses: {partlyPaid: 1},
    });
  });

  test('"$2,550 billed · $1,650 paid · $300 pending · $600 outstanding" adds up', () => {
    const shares = [
      figures({fee: 60000, paid: 60000}),
      figures({fee: 45000, paid: 45000}),
      figures({fee: 30000, pending: 30000}),
      figures({fee: 60000}),
      figures({fee: 60000, paid: 60000}),
    ].map((f) => tallyShare(f, moneyState(f)));
    const sum = (k: 'billed' | 'paid' | 'pending' | 'outstanding') => shares.reduce((n, s) => n + s[k], 0);
    expect([sum('billed'), sum('paid'), sum('pending'), sum('outstanding')]).toEqual([255000, 165000, 30000, 60000]);
  });

  test('net paid takes refunds off', () => {
    const f = figures({fee: 15000, paid: 45000, refunded: 30000});
    expect(tallyShare(f, moneyState(f))).toEqual(expect.objectContaining({paid: 15000, refunded: 30000, refundDue: 0}));
  });
});
