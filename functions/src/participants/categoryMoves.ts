/**
 * Who moves when an event's age groups change (#351), pure, tested
 * against `functions/test/fixtures/category_move_cases.json`. The app
 * shows the server's preview (`saveCategories` with `preview: true`).
 *
 * A person moves only when they have a birth date, their age group was
 * worked out from age (or is missing, or no longer exists), and the new
 * age groups put them somewhere else, by their age on the event's first
 * day. Someone in an age group picked by hand stays.
 */
import {ageOn, CategoryDef, categoryForAge} from "../imports/plan";

export interface MovePerson {
  id: string;
  categoryId: string | null;
  /** `YYYY-MM-DD`, or null when unknown. */
  birthDate: string | null;
}

export interface CategoryMove {
  id: string;
  from: string | null;
  to: string | null;
}

const ruled = (c: CategoryDef | undefined) => c !== undefined && (c.minAge !== undefined || c.maxAge !== undefined);

/** Whether [current] was picked by hand in either list, so it stays. */
function pickedByHand(current: string | null, before: readonly CategoryDef[], after: readonly CategoryDef[]): boolean {
  if (current === null) return false;
  const was = before.find((c) => c.id === current);
  const now = after.find((c) => c.id === current);
  return (was !== undefined && !ruled(was)) || (now !== undefined && !ruled(now));
}

export function planCategoryMoves({people, before, after, on}: {
  people: readonly MovePerson[];
  before: readonly CategoryDef[];
  after: readonly CategoryDef[];
  /** The event's first day, `YYYY-MM-DD`. */
  on: string;
}): {moves: CategoryMove[]; noBirthDate: number} {
  const moves: CategoryMove[] = [];
  let noBirthDate = 0;
  for (const p of people) {
    if (pickedByHand(p.categoryId, before, after)) continue;
    if (!p.birthDate) {
      noBirthDate++;
      continue;
    }
    const to = categoryForAge(ageOn(p.birthDate, on), after)?.id ?? null;
    if (to !== p.categoryId) moves.push({id: p.id, from: p.categoryId, to});
  }
  return {moves, noBirthDate};
}
