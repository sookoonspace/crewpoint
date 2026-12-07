# Pull request #152: feat(events): work out attendance from a policy and stored exceptions

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/attendance-rules`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/152

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Server half of #82 (Stage 1.7: Attendance policies and personal agenda).

- **Data (Req 50):** participants gain optional `arrivalAt`/`departureAt` and session-ID lists `optOuts`, `signUps`, `invitedTo` (up to 200 each); groups gain `invitedTo`; sessions gain an optional `attendance` override; events gain `settings.attendancePolicy` (`arrivalToDeparture`, `invitedOnly`, `everyone`, `bySession`; missing means everyone).
- **Rules (owner's decision, 2026-11-11):** invitations need `participants.edit`, for people and groups. A group's linked adults set their own people's stay, opt-outs and sign-ups, and cannot add or change invitations. Departure is not before arrival.
- **`functions/src/schedule/attendance.ts`:** pure `attends()` for counts in #83: cancelled or opted out → no; invited (person or group) → yes; otherwise eligibility, then the session's rule or the event's policy (within the stay, invited only, everyone, or sign-ups). `functions/test/fixtures/attendance_cases.json` holds 20 cases the app's Dart copy runs too.

Tests: 20 attendance cases, 8 rules tests. `npm run build` and `npm test` pass (1,090).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
