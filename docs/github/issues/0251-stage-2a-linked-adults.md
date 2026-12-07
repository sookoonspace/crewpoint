# Issue #251: Stage 2A: Linked adults

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-30
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/251

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
The contact invites other adults in the group by email (emailed) or phone (shared from their own phone through `IShareSheet`); invites last 14 days and work only for the email or phone they were sent to; linked adults can do everything the contact can on that group only; the contact can remove a linked adult and hand over the contact role.

## Required context
- Spec #233 Req 43–46, 52 (family invite); Testing Strategy 4 and 5.
- Groups' `adultUids`, `group.editOwn`, `setGroupAdults`; phone linking from #237.
- `pubspec.yaml`: exact resolved version for any share package.

## Acceptance criteria
- [ ] The contact invites another adult in the group by email (the family invite email, N-02) or by phone (the invite link sent from their own phone through `IShareSheet`; CrewPoint sends no SMS) (Req 43).
- [ ] Only adults (18+ on the event's first day) can be invited; an invite works only for the email or phone it was sent to, expires after 14 days, and can be resent; children never get accounts this way (Req 45).
- [ ] Accepting by signing in with that email or phone (or Google/Apple with that email) makes them a linked adult (`adultUids`, `group.editOwn`) who can do everything the contact can on that group, including waivers for themselves and the group's children, and sees no other group (Req 44, L-05).
- [ ] The contact can remove a linked adult and hand the contact role to another; a group always has exactly one contact (Req 46).
- [ ] `IShareSheet` (share text and a link) with a fake that records shares.
- [ ] Robot journey: a contact invites a family member, who edits the registration and sees no other group.
- [ ] Acceptance tests L-05 and N-02 named by ID.
- [ ] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 4
- Requirements: 43, 44, 45, 46, 52
- Testing Strategy: 2, 4, 5, 6
- Interview Ledger: L12, L24, L30

## Blocked by
- #242
- #235
- #237
