/**
 * #351: who moves when an event's age groups change.
 */
import * as fs from 'fs';
import * as path from 'path';
import {MovePerson, planCategoryMoves} from '../../src/participants/categoryMoves';
import {CategoryDef} from '../../src/imports/plan';

interface Case {
  name: string;
  on: string;
  before: CategoryDef[];
  after: CategoryDef[];
  people: MovePerson[];
  expected: unknown;
}

const fixture = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'fixtures', 'category_move_cases.json'), 'utf8'),
) as {cases: Case[]};

describe('planCategoryMoves', () => {
  test.each(fixture.cases.map((c) => [c.name, c] as const))('%s', (_, c) => {
    const {people, before, after, on, expected} = c;
    expect(planCategoryMoves({people, before, after, on})).toEqual(expected);
  });
});
