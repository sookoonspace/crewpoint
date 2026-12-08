/**
 * Spec #321 Req 12 (#326): the short price summary in English, which the
 * server-rendered first page shows; the app words it the same way.
 */
import {getAdminApp} from '../setup';
import {priceSummaryEn} from '../../src/money/moneyOf';

getAdminApp();
// eslint-disable-next-line @typescript-eslint/no-var-requires
const {renderEventPage} = require('../../src/registration/eventPage');

const categories = [{id: 'child', name: 'Child', maxAge: 17}, {id: 'adult', name: 'Adult', minAge: 18}];
const prices = {
  byCategory: {adult: 15000, child: 0}, uncategorised: null, perGroup: null, groupCap: null,
  tiers: [{until: Date.UTC(2027, 2, 2, 5, 59), label: {en: 'Early-bird'}, byCategory: {adult: 12500}}],
  addOns: {},
};

describe('priceSummaryEn', () => {
  test('the convention: a price per adult, children free, early-bird in the event\'s zone', () => {
    expect(priceSummaryEn({currency: 'USD', prices, categories}, 'family', 'America/Chicago'))
      .toBe('Child (up to 17) free, $150 per Adult (18+); Early-bird until Mar 1: $125 per Adult (18+)');
  });

  test('group price, cap, a default price and cents', () => {
    expect(priceSummaryEn({
      currency: 'USD', categories: [{id: 'kid', name: 'Kid', minAge: 5, maxAge: 12}],
      prices: {byCategory: {kid: 1250}, uncategorised: 2000, perGroup: 2500, groupCap: 60000, tiers: [], addOns: {}},
    }, 'team', 'UTC')).toBe('$12.50 per Kid (5–12); $20 for anyone else; $25 per team; at most $600 per team');
  });

  test('the first page shows it under the dates, in English', () => {
    const html = renderEventPage({
      slug: 's', origin: 'https://x',
      view: {
        state: 'open', slug: 's', title: 'Convention', description: '', gu: null, startDate: null, endDate: null,
        dateOnly: true, timeZone: 'America/Chicago', venues: [], included: null, contactLine: null, deadline: null,
        mode: 'open', placesRemain: true, hasCover: false, labels: {group: {one: 'Family'}}, waysToPay: [],
        price: {currency: 'USD', prices, categories},
      },
    });
    expect(html).toContain('<p class="cp-price">Child (up to 17) free, $150 per Adult (18+); Early-bird until Mar 1: $125 per Adult (18+)</p>');
  });
});
