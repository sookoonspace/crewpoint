/**
 * Spec #233 Req 47-49 (#252): the pure rules of personal RSVP links. Yes
 * counts like a submitted registration, Maybe apart, No nowhere; extra
 * guests up to the party's allowance count like invited guests.
 */
import {planRsvp, rsvpCounts} from '../../src/registration/rsvp';

const GUESTS = [
  {id: 'anil', name: 'Anil', guestOf: null},
  {id: 'mira', name: 'Mira', guestOf: null},
  {id: 'kid', name: 'Dev', guestOf: null},
];

describe('planRsvp', () => {
  test('takes each invited guest\'s answer, and leaves anyone unanswered as they were', () => {
    const plan = planRsvp({guests: GUESTS, answers: {anil: 'yes', mira: 'maybe'}, extras: [], allowance: 0});
    expect(plan.problems).toEqual([]);
    expect(plan.answers).toEqual({anil: 'yes', mira: 'maybe'});
    expect(plan.yes).toBe(1);
  });

  test('refuses an answer that is not Yes, No or Maybe, or for someone not in the party', () => {
    expect(planRsvp({guests: GUESTS, answers: {anil: 'sure', stranger: 'yes'}, extras: [], allowance: 0}).problems)
      .toEqual(['guests.anil', 'guests.stranger']);
  });

  test('adds extra guests up to the allowance, each with someone coming, and counts them', () => {
    const plan = planRsvp({
      guests: GUESTS,
      answers: {anil: 'yes', mira: 'no'},
      extras: [{name: 'Ravi', guestOf: 'anil'}, {name: 'Guest of Anil', guestOf: 'anil'}],
      allowance: 2,
    });
    expect(plan.problems).toEqual([]);
    expect(plan.extras).toEqual([
      {id: null, name: 'Ravi', guestOf: 'anil'}, {id: null, name: 'Guest of Anil', guestOf: 'anil'},
    ]);
    expect(plan.yes).toBe(3);
  });

  test('refuses too many extras, a blank name, and a host who is not coming', () => {
    expect(planRsvp({
      guests: GUESTS,
      answers: {anil: 'yes', mira: 'maybe'},
      extras: [{name: ' ', guestOf: 'anil'}, {name: 'Sam', guestOf: 'mira'}, {name: 'Jo', guestOf: 'anil'}],
      allowance: 2,
    }).problems).toEqual(['extras', 'extras.0.name', 'extras.1.guestOf']);
  });

  test('keeps saved extras sent again, and removes those left out', () => {
    const plan = planRsvp({
      guests: [...GUESTS, {id: 'x1', name: 'Ravi', guestOf: 'anil'}, {id: 'x2', name: 'Jo', guestOf: 'anil'}],
      answers: {anil: 'yes'},
      extras: [{id: 'x2', name: 'Joanna', guestOf: 'anil'}, {id: 'forged', name: 'Z', guestOf: 'anil'}],
      allowance: 3,
    });
    expect(plan.extras[0]).toEqual({id: 'x2', name: 'Joanna', guestOf: 'anil'});
    expect(plan.problems).toEqual(['extras.1.id']);
    expect(plan.removed).toEqual(['x1']);
  });
});

describe('rsvpCounts', () => {
  test('counts each answer, and people on a link who have not answered', () => {
    expect(rsvpCounts([
      {rsvp: 'yes'}, {rsvp: 'yes'}, {rsvp: 'maybe'}, {rsvp: 'no'}, {rsvp: 'notAnswered'},
    ])).toEqual({yes: 2, maybe: 1, no: 1, notAnswered: 1});
  });

  test('leaves out cancelled people and people added without a link', () => {
    expect(rsvpCounts([{rsvp: 'yes', status: 'cancelled'}, {}, {rsvp: null}]))
      .toEqual({yes: 0, maybe: 0, no: 0, notAnswered: 0});
  });
});
