# Pull request #301: feat(registration): invite, accept and manage linked adults in the app

- **State:** merged
- **Opened:** 2026-11-29 by sookoonspace
- **Closed:** 2026-11-30
- **Merged:** 2026-11-30
- **Branch:** `feat/registration-linked-adults-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/301

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

The app half of linked adults. The server half landed in #300.

**My registration → Linked adults**
- Lists the linked adults, with the contact tagged.
- The contact gets **Make contact** and **Remove** on each other adult, both confirmed.
- Every adult with no account shows their invite's state: not invited, waiting until a date, or expired. Each has **Invite** or **Resend**:
  - **Email:** CrewPoint sends the invite.
  - **Phone:** the number is read in the event's country, and the link opens the person's own share sheet. CrewPoint sends no texts.

**Accepting**
- `/e/:slug/registration?invite=ID` keeps the invite through sign-in, accepts it, then opens My registration without the invite in the address.
- Each refusal has its own message. A link opened with the wrong account offers **Use another account**.

**Also**
- New `IShareSheet` seam with `FakeShareSheet`. The event page, the registration summary and member invite links now share through it.
- The committee log names the four new entries.
- English and Gujarati strings.
- Narrow rows stack at 320 px with 200% text.
- L-05 and N-02 are marked PASS and finished. CLAUDE.md and the report are updated.

**Checks:** `flutter analyze` and custom_lint are clean; cspell, the naming guardrail and `appCallables` pass. All 1,968 Flutter tests pass, including six new linked-adult journeys.

Closes #251

🤖 Generated with [Claude Code](https://claude.com/claude-code)
