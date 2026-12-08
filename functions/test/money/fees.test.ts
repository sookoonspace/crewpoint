/**
 * Spec #321 Req 8, 9 (#326): a registration's stored fee when its people
 * change. People already priced keep their line; new people are priced at
 * that day's rules; the group price and cap keep the rules of the first
 * pricing; later price changes leave stored fees alone.
 */
import {repriceGroup, StoredFee} from '../../src/money/fees';
import {MoneyPrices} from '../../src/money/settings';

const FEB = Date.UTC(2027, 1, 10);
const MAY = Date.UTC(2027, 4, 2);

const prices = (over: Partial<MoneyPrices> = {}): MoneyPrices => ({
  byCategory: {adult: 15000, child: 5000}, uncategorised: null, perGroup: null, groupCap: null,
  tiers: [], addOns: {}, ...over,
});

const first = (over: Partial<MoneyPrices> = {}) => repriceGroup({
  prices: prices(over),
  people: [
    {id: 'a', categoryId: 'adult', addOns: ['golf']},
    {id: 'c', categoryId: 'child', addOns: []},
  ],
  stored: null,
  now: FEB,
});

describe('repriceGroup', () => {
  test('the first pricing prices everyone on that day and keeps the rules', () => {
    const fee = first({perGroup: 1000, groupCap: 18000, addOns: {golf: 2500}});
    expect(fee.lines.map((l) => [l.personId, l.amount, l.pricedOn])).toEqual([['a', 15000, FEB], ['c', 5000, FEB]]);
    expect(fee.groupPrice).toBe(1000);
    expect(fee.capApplied).toBe(3000);
    expect(fee.addOns).toEqual([{personId: 'a', sessionId: 'golf', amount: 2500}]);
    expect(fee.total).toBe(20500);
    expect(fee.rules).toEqual({perGroup: 1000, groupCap: 18000});
    expect(fee.pricedAt).toBe(FEB);
  });

  test('later price changes leave existing people, the group price, the cap and add-ons alone', () => {
    const stored = first({perGroup: 1000, groupCap: 18000, addOns: {golf: 2500}});
    const fee = repriceGroup({
      prices: prices({byCategory: {adult: 20000, child: 9000}, perGroup: 5000, groupCap: null, addOns: {golf: 4000}}),
      people: [
        {id: 'a', categoryId: 'adult', addOns: ['golf']},
        {id: 'c', categoryId: 'child', addOns: []},
      ],
      stored,
      now: MAY,
    });
    expect(fee.total).toBe(stored.total);
    expect(fee.lines).toEqual(stored.lines);
    expect(fee.pricedAt).toBe(MAY);
  });

  test('a person added later is priced at that day; the others keep theirs', () => {
    const stored = first();
    const fee = repriceGroup({
      prices: prices({byCategory: {adult: 20000, child: 5000}}),
      people: [
        {id: 'a', categoryId: 'adult', addOns: []},
        {id: 'c', categoryId: 'child', addOns: []},
        {id: 'n', categoryId: 'adult', addOns: []},
      ],
      stored,
      now: MAY,
    });
    expect(fee.lines.map((l) => [l.personId, l.amount, l.pricedOn])).toEqual([
      ['a', 15000, FEB], ['c', 5000, FEB], ['n', 20000, MAY],
    ]);
    expect(fee.total).toBe(40000);
  });

  test('removing a person removes their line, and the cap is applied again', () => {
    const stored = first({groupCap: 18000});
    expect(stored.total).toBe(18000);
    const fee = repriceGroup({
      prices: prices({groupCap: 18000}),
      people: [{id: 'c', categoryId: 'child', addOns: []}],
      stored,
      now: MAY,
    });
    expect(fee.lines.map((l) => l.personId)).toEqual(['c']);
    expect(fee.capApplied).toBe(0);
    expect(fee.total).toBe(5000);
  });

  test("a person whose age band changed is priced again at their own pricing date", () => {
    const stored = first();
    const fee = repriceGroup({
      prices: prices(),
      people: [
        {id: 'a', categoryId: 'adult', addOns: []},
        {id: 'c', categoryId: 'adult', addOns: []},
      ],
      stored,
      now: MAY,
    });
    expect(fee.lines[1]).toEqual(expect.objectContaining({personId: 'c', categoryId: 'adult', amount: 15000, pricedOn: FEB}));
  });

  test('a new add-on is priced that day; one already chosen keeps its price', () => {
    const stored = repriceGroup({
      prices: prices({addOns: {golf: 2500, dinner: 1000}}),
      people: [{id: 'a', categoryId: 'adult', addOns: ['golf']}],
      stored: null,
      now: FEB,
    });
    const fee = repriceGroup({
      prices: prices({addOns: {golf: 4000, dinner: 1500}}),
      people: [{id: 'a', categoryId: 'adult', addOns: ['golf', 'dinner']}],
      stored,
      now: MAY,
    });
    expect(fee.addOns).toEqual([
      {personId: 'a', sessionId: 'golf', amount: 2500},
      {personId: 'a', sessionId: 'dinner', amount: 1500},
    ]);
  });

  test("Finance's adjustments and No fee apply", () => {
    const fee = repriceGroup({
      prices: prices(), people: [{id: 'a', categoryId: 'adult', addOns: []}], stored: null, now: FEB,
      adjustments: [{amount: -5000, reason: 'Volunteer'}],
    });
    expect(fee.total).toBe(10000);
    const none = repriceGroup({
      prices: prices(), people: [{id: 'a', categoryId: 'adult', addOns: []}], stored: null, now: FEB, noFee: true,
    });
    expect(none.total).toBe(0);
  });

  test('a stored fee read back from Firestore reprices the same', () => {
    const stored = JSON.parse(JSON.stringify(first({groupCap: 18000}))) as StoredFee;
    const fee = repriceGroup({
      prices: prices(), people: [{id: 'a', categoryId: 'adult', addOns: ['golf']}, {id: 'c', categoryId: 'child', addOns: []}],
      stored, now: MAY,
    });
    expect(fee.total).toBe(stored.total);
  });
});
