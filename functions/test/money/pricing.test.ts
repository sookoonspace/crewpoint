/**
 * Spec #321 Req 7, 7a, 9, 10; Testing Strategy 1 (#326): a group's fee from
 * the event's prices and its people. The app runs the same cases from the
 * same fixture (`test/app/features/money/pricing_test.dart`), so the form's
 * "Fee so far" and the server's fee cannot drift apart.
 */
import * as fs from 'fs';
import * as path from 'path';
import {ageOn, categoryForAge, CategoryDef} from '../../src/imports/plan';
import {FeeLine, PricedPerson, priceGroup} from '../../src/money/pricing';
import {MoneyPrices} from '../../src/money/settings';

interface CasePerson {
  id: string;
  categoryId?: string | null;
  birthDate?: string;
  pricedOn: string;
  addOns?: string[];
}

interface PricingCase {
  name: string;
  categories?: CategoryDef[];
  firstDay?: string;
  prices: Partial<Omit<MoneyPrices, 'tiers'>> & {tiers?: {until: string; label: {en: string; gu?: string}; byCategory: Record<string, number>}[]};
  people: CasePerson[];
  adjustments?: {amount: number; reason: string}[];
  noFee?: boolean;
  expected: Omit<ReturnType<typeof priceGroup>, 'lines'> & {lines: (Omit<FeeLine, 'pricedOn'> & {pricedOn: string})[]};
}

const {cases} = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'fixtures', 'pricing_cases.json'), 'utf8'),
) as {cases: PricingCase[]};

const ms = (iso: string) => Date.parse(iso);

describe('priceGroup', () => {
  test.each(cases.map((c) => [c.name, c] as const))('%s', (_, c) => {
    const people: PricedPerson[] = c.people.map((p) => ({
      id: p.id,
      categoryId: p.birthDate ?
        categoryForAge(ageOn(p.birthDate, c.firstDay!), c.categories ?? [])?.id ?? null :
        p.categoryId ?? null,
      pricedOn: ms(p.pricedOn),
      addOns: p.addOns ?? [],
    }));
    const fee = priceGroup({
      prices: {
        byCategory: c.prices.byCategory ?? {},
        uncategorised: c.prices.uncategorised ?? null,
        perGroup: c.prices.perGroup ?? null,
        groupCap: c.prices.groupCap ?? null,
        tiers: (c.prices.tiers ?? []).map((t) => ({...t, until: ms(t.until)})),
        addOns: c.prices.addOns ?? {},
      },
      people,
      adjustments: c.adjustments ?? [],
      noFee: c.noFee ?? false,
    });
    expect(fee).toEqual({
      ...c.expected,
      lines: c.expected.lines.map((l) => ({...l, pricedOn: ms(l.pricedOn)})),
    });
  });
});
