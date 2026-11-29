/**
 * Spec #233 Req 38 (#250): who is a likely duplicate. Names ignore case,
 * spacing and accents; a match is the same name with the same birth date,
 * or with the same group contact email or phone.
 */
import cases from '../fixtures/duplicate_cases.json';
import {duplicateKeys, normaliseName} from '../../src/registration/duplicates';

describe('normaliseName', () => {
  for (const c of cases.normalise) {
    test(JSON.stringify(c.in), () => expect(normaliseName(c.in)).toBe(c.out));
  }
});

describe('duplicateKeys', () => {
  for (const c of cases.keys) {
    test(c.name, () => {
      expect(duplicateKeys(c.person, c.contact).map((k) => k.kind).sort()).toEqual([...c.kinds].sort());
    });
  }
});

describe('two people match when they share a key', () => {
  for (const c of cases.match) {
    test(c.name, () => {
      const a = new Set(duplicateKeys(c.a, c.aContact).map((k) => k.key));
      const shared = duplicateKeys(c.b, c.bContact).some((k) => a.has(k.key));
      expect(shared).toBe(c.match);
    });
  }
});
