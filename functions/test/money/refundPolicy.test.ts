/**
 * Spec #321 Req 31, 32, 33c; L15, L35 (#333): the refund a cancellation
 * suggests, from `test/fixtures/refund_policy_cases.json`.
 */
import * as fs from 'fs';
import * as path from 'path';
import {cardFeeOf, suggestedRefund} from '../../src/money/refundPolicy';
import {RefundPolicy} from '../../src/money/settings';

const fixture = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'fixtures', 'refund_policy_cases.json'), 'utf8'),
) as {cases: {name: string; committee?: boolean; policy: Partial<RefundPolicy> | null; feePaid: number;
  cardFeeParts?: number[]; at: number; expected: number}[]};

describe('suggestedRefund', () => {
  test.each(fixture.cases.map((c) => [c.name, c] as const))('%s', (_, c) => {
    const policy = c.policy ? {steps: [], afterPercent: 0, keepCardFee: false, ...c.policy} : null;
    expect(suggestedRefund({
      policy, feePaid: c.feePaid, cardFeeParts: c.cardFeeParts ?? [], at: c.at,
      by: c.committee ? 'committee' : 'group',
    })).toBe(c.expected);
  });
});

test('cardFeeOf is 2.9% + 30c, nothing for nothing', () => {
  expect(cardFeeOf(30000)).toBe(900);
  expect(cardFeeOf(0)).toBe(0);
});
