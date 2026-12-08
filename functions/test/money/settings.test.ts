/**
 * Spec #321 Req 1, 3, 15, 44 (#325): an event's money settings, checked by
 * the pure `parseMoneySettings`, with template defaults for the ways to pay.
 */
import {
  DEFAULT_MONEY,
  MONEY_CURRENCIES,
  MoneySettingsError,
  hasPrices,
  moneyCurrencySupported,
  parseMoneySettings,
  validateTemplateMoney,
  withMoneyDefaults,
} from '../../src/money/settings';

const ctx = {categoryIds: ['adult', 'child'], sessionIds: ['dinner', 'golf-clinic']};
const parse = (raw: unknown) => parseMoneySettings(raw, ctx);
const refused = (raw: unknown, message: RegExp) => {
  expect(() => parse(raw)).toThrow(MoneySettingsError);
  expect(() => parse(raw)).toThrow(message);
};
const JUN_1 = Date.UTC(2027, 5, 1);
const JUL_1 = Date.UTC(2027, 6, 1);

describe('parseMoneySettings', () => {
  test('nothing sent is the defaults: no prices, every way to pay off, no policy', () => {
    expect(parse({})).toEqual(DEFAULT_MONEY);
    expect(hasPrices(DEFAULT_MONEY)).toBe(false);
    expect(DEFAULT_MONEY.refundPolicy).toBeNull();
  });

  test('a full convention setup is kept as sent', () => {
    const sent = {
      prices: {
        byCategory: {adult: 15000, child: 0},
        uncategorised: 15000,
        perGroup: null,
        groupCap: 60000,
        tiers: [{until: JUN_1, label: {en: 'Early-bird', gu: 'વહેલી નોંધણી'}, byCategory: {adult: 12500}}],
        addOns: {'golf-clinic': 2500},
      },
      methods: {
        card: {on: true},
        zelle: {on: true, to: 'treasurer@example.org', name: 'Sample Nonprofit'},
        check: {on: true, payee: 'Sample Nonprofit', address: '1 Main St, Chicago, IL 60601'},
        cash: {on: false},
        atCheckIn: {on: true},
      },
      processingHelp: true,
      paymentToConfirm: false,
      payBy: JUL_1,
      partPayments: {on: true, minimum: 5000},
      donation: {on: true, heading: {en: 'Support the convention'}, note: null, suggested: [2500, 5100, 10100, 25100]},
      refundPolicy: {steps: [{until: JUN_1, percent: 100}, {until: JUL_1, percent: 50}], afterPercent: 0, keepCardFee: true},
      receipt: {legalName: 'Sample Nonprofit Inc.', address: '1 Main St', ein: '12-3456789', charity501c3: true, prefix: 'dgc-2027'},
    };
    const parsed = parse(sent);
    expect(parsed).toEqual({...sent, receipt: {...sent.receipt, prefix: 'DGC-2027'}});
    expect(hasPrices(parsed)).toBe(true);
  });

  test('details of a way to pay that is off are kept, so switching it back loses nothing', () => {
    const parsed = parse({methods: {zelle: {on: false, to: 'a@b.org', name: ''}}});
    expect(parsed.methods.zelle).toEqual({on: false, to: 'a@b.org', name: ''});
  });

  describe('prices', () => {
    test.each([
      [{byCategory: {adult: -1}}, /amount/],
      [{byCategory: {adult: 1.5}}, /amount/],
      [{byCategory: {adult: 10_000_001}}, /amount/],
      [{byCategory: {senior: 100}}, /category/],
      [{uncategorised: 'free'}, /amount/],
      [{addOns: {nope: 100}}, /session/],
      [{tiers: [{until: JUL_1, label: {en: 'Early'}, byCategory: {}}, {until: JUN_1, label: {en: 'Late'}, byCategory: {}}]}, /order/],
      [{tiers: [{until: JUN_1, label: {en: ''}, byCategory: {}}]}, /name/],
      [{tiers: [{until: 'soon', label: {en: 'Early'}, byCategory: {}}]}, /date/],
      [{tiers: [{until: JUN_1, label: {en: 'Early'}, byCategory: {senior: 1}}]}, /category/],
    ])('%j is refused', (prices, message) => refused({prices}, message));

    test('a zero price is a price: the event has prices', () => {
      expect(hasPrices(parse({prices: {byCategory: {child: 0}}}))).toBe(true);
      expect(hasPrices(parse({prices: {addOns: {dinner: 1000}}}))).toBe(true);
    });
  });

  describe('ways to pay', () => {
    test.each([
      [{zelle: {on: true, to: '', name: 'X'}}, /Zelle/],
      [{zelle: {on: true, to: 'a@b.org', name: ''}}, /Zelle/],
      [{check: {on: true, payee: 'X', address: ''}}, /check/],
      [{check: {on: true, payee: '', address: '1 Main St'}}, /check/],
    ])('%j is refused', (methods, message) => refused({methods}, message));
  });

  describe('paying', () => {
    test('part payments need a minimum above zero', () => {
      refused({partPayments: {on: true, minimum: 0}}, /minimum/);
      expect(parse({partPayments: {on: false, minimum: 0}}).partPayments).toEqual({on: false, minimum: 0});
    });

    test('a pay-by date must be a date', () => refused({payBy: 'July'}, /date/));
  });

  describe('donation', () => {
    test('a donation box needs a heading in English', () =>
      refused({donation: {on: true, heading: null, note: null, suggested: []}}, /heading/));

    test('suggested amounts are above zero, at most six, and kept in order', () => {
      refused({donation: {on: true, heading: {en: 'Give'}, suggested: [0]}}, /amount/);
      refused({donation: {on: true, heading: {en: 'Give'}, suggested: [1, 2, 3, 4, 5, 6, 7]}}, /six/);
      expect(parse({donation: {on: true, heading: {en: 'Give'}, suggested: [5100, 2500, 2500]}}).donation.suggested)
        .toEqual([2500, 5100]);
    });

    test('Gujarati alone, without English, is dropped', () => {
      const parsed = parse({donation: {on: true, heading: {en: 'Give', gu: 'દાન'}, note: {en: '', gu: 'નોંધ'}}});
      expect(parsed.donation.heading).toEqual({en: 'Give', gu: 'દાન'});
      expect(parsed.donation.note).toBeNull();
    });
  });

  describe('refund policy', () => {
    test.each([
      [{steps: [{until: JUN_1, percent: 101}], afterPercent: 0}, /percent/],
      [{steps: [{until: JUN_1, percent: 50.5}], afterPercent: 0}, /percent/],
      [{steps: [], afterPercent: -1}, /percent/],
      [{steps: [{until: JUL_1, percent: 50}, {until: JUN_1, percent: 100}], afterPercent: 0}, /order/],
    ])('%j is refused', (refundPolicy, message) => refused({refundPolicy}, message));

    test('none is allowed', () => expect(parse({refundPolicy: null}).refundPolicy).toBeNull());
  });

  describe('receipt', () => {
    test.each([
      [{ein: '123456789'}, /EIN/],
      [{prefix: 'DGC 2027'}, /prefix/],
      [{prefix: '-DGC'}, /prefix/],
      [{prefix: 'A'.repeat(21)}, /prefix/],
      [{charity501c3: true, legalName: 'Sample', ein: ''}, /501\(c\)\(3\)/],
      [{charity501c3: true, legalName: '', ein: '12-3456789'}, /501\(c\)\(3\)/],
    ])('%j is refused', (receipt, message) => refused({receipt}, message));
  });

  test('text over its limit is refused', () =>
    refused({receipt: {legalName: 'x'.repeat(151)}}, /legal name/));
});

describe('withMoneyDefaults', () => {
  test("missing ways to pay come from the template; an event's own choice wins", () => {
    const template = {methods: {card: true, zelle: true, check: true, atCheckIn: true}};
    expect(withMoneyDefaults(undefined, template).methods).toEqual({
      card: {on: true},
      zelle: {on: true, to: '', name: ''},
      check: {on: true, payee: '', address: ''},
      cash: {on: false},
      atCheckIn: {on: true},
    });
    const own = withMoneyDefaults({methods: {card: {on: false}}}, template);
    expect(own.methods.card).toEqual({on: false});
    expect(own.methods.zelle.on).toBe(true);
  });

  test('a template never sets prices', () => {
    expect(hasPrices(withMoneyDefaults(undefined, {methods: {card: true}}))).toBe(false);
  });
});

describe('validateTemplateMoney', () => {
  test('ways to pay as yes or no are allowed', () =>
    expect(() => validateTemplateMoney({methods: {card: true, cash: false}})).not.toThrow());

  test.each([
    [{prices: {byCategory: {adult: 100}}}],
    [{methods: {card: 'yes'}}],
    [{methods: {bitcoin: true}}],
    [{methods: {zelle: {on: true, to: 'a@b.org'}}}],
  ])('%j is refused: templates set only which ways to pay are on', (money) =>
    expect(() => validateTemplateMoney(money)).toThrow(MoneySettingsError));
});

describe('currencies', () => {
  test('only currencies with cents that Stripe takes', () => {
    expect(MONEY_CURRENCIES).toEqual(['USD', 'EUR', 'GBP', 'CAD', 'AUD', 'INR']);
    expect(moneyCurrencySupported('USD')).toBe(true);
    expect(moneyCurrencySupported('JPY')).toBe(false);
    expect(moneyCurrencySupported(undefined)).toBe(true);
  });
});
