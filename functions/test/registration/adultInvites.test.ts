/**
 * Spec #233 Req 43-46 (#251): the pure rules for inviting another adult of
 * a group: who may be invited, an invite's state, and whether the signed-in
 * account is the one it was sent to.
 */
import {INVITE_DAYS, firstDayOf, inviteMatches, inviteState, isInvitable} from '../../src/registration/adultInvites';

const DAY = 24 * 3600_000;

describe('isInvitable (Req 45)', () => {
  const adult = {isChild: false, status: 'active', registrationStatus: 'submitted'};
  test('an adult with no account is invitable', () => {
    expect(isInvitable(adult, {birthDate: '1980-04-02'}, '2027-07-16')).toBe(true);
    expect(isInvitable(adult, {}, '2027-07-16')).toBe(true);
  });
  test('18 on the event\'s first day counts; 17 does not', () => {
    expect(isInvitable(adult, {birthDate: '2009-07-16'}, '2027-07-16')).toBe(true);
    expect(isInvitable(adult, {birthDate: '2009-07-17'}, '2027-07-16')).toBe(false);
  });
  test('children, linked people and cancelled people never are', () => {
    expect(isInvitable({...adult, isChild: true}, {}, '2027-07-16')).toBe(false);
    expect(isInvitable({...adult, uid: 'u1'}, {}, '2027-07-16')).toBe(false);
    expect(isInvitable({...adult, registrationStatus: 'cancelled'}, {}, '2027-07-16')).toBe(false);
    expect(isInvitable({...adult, status: 'cancelled'}, {}, '2027-07-16')).toBe(false);
  });
});

describe('inviteState', () => {
  const now = Date.UTC(2027, 1, 1);
  test('pending until it expires after 14 days', () => {
    expect(INVITE_DAYS).toBe(14);
    expect(inviteState({status: 'pending', expiresAt: now + DAY}, now)).toBe('pending');
    expect(inviteState({status: 'pending', expiresAt: now}, now)).toBe('expired');
  });
  test('accepted and replaced invites keep their state', () => {
    expect(inviteState({status: 'accepted', expiresAt: now + DAY}, now)).toBe('accepted');
    expect(inviteState({status: 'replaced', expiresAt: now + DAY}, now)).toBe('replaced');
  });
});

describe('inviteMatches (Req 43, 45)', () => {
  const byEmail = {method: 'email', email: 'meera@example.com'};
  const byPhone = {method: 'phone', phone: '+13125550100'};
  test('an email invite needs that verified email, from any sign-in', () => {
    expect(inviteMatches(byEmail, {email: 'Meera@Example.com', email_verified: true})).toBe(true);
    expect(inviteMatches(byEmail, {email: 'meera@example.com', email_verified: false})).toBe(false);
    expect(inviteMatches(byEmail, {email: 'other@example.com', email_verified: true})).toBe(false);
    expect(inviteMatches(byEmail, {phone_number: '+13125550100'})).toBe(false);
  });
  test('a phone invite needs that phone number', () => {
    expect(inviteMatches(byPhone, {phone_number: '+13125550100'})).toBe(true);
    expect(inviteMatches(byPhone, {phone_number: '+13125550199'})).toBe(false);
    expect(inviteMatches(byPhone, {email: 'meera@example.com', email_verified: true})).toBe(false);
  });
});

describe('firstDayOf', () => {
  test('a date-only event is its stored date; a timed one is the day in its zone', () => {
    expect(firstDayOf({startDate: Date.UTC(2027, 6, 16), dateOnly: true, timeZone: 'America/Chicago'})).toBe('2027-07-16');
    // 02:00 UTC on the 16th is still the 15th in Chicago.
    expect(firstDayOf({startDate: Date.UTC(2027, 6, 16, 2), dateOnly: false, timeZone: 'America/Chicago'})).toBe('2027-07-15');
    expect(firstDayOf({startDate: null, dateOnly: false, timeZone: 'UTC'}, Date.UTC(2027, 0, 5))).toBe('2027-01-05');
  });
});
