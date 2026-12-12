# CrewPoint To-Do List

As of Dec 12, 2026

> Copy of the Claude Doc "CrewPoint To-Do List"
> (<https://claude.ai/artifact/Fi93R81Ci1y7Brdx1cyqeY>). Update both together:
> tick an item with its date, and add it to the Done table. The detailed
> technical backlog behind "Technical backlog" is `ai_specs/todo.md`.

## How to use this list

This is every open to-do for CrewPoint, by stage, with step-by-step instructions. Development carries on while these are done on the side.

- **Who:** each item says **You** (needs you, a phone, an account or a decision) or **Claude** (I do it, usually after you've done your part).
- **Marking done:** tick the box and write the date after "Done:". I copy it to the Done log at the end and to the repo copy, `docs/todo.md`.
- **Results:** a check that fails is still finished: write what you saw under the item, and I'll turn it into a fix.
- **Order:** the Stage 2A items block the registration release, so they come first. Later stages' items are needed before that stage starts, not now.

## Stage 2A registration: your checks

These six checks block the registration release; everything else in 2A is built and tested on dev. All of them use dev (`crewpoint-dev.web.app`) and the test event at `crewpoint-dev.web.app/e/checks-2026`. Never use a password or real card anywhere in these checks. If the page says registration is closed, tell me and I'll reopen it first.

- [ ] **Proofread all Gujarati** (You, about 3–4 hours, can be split over days). Done:
    1. Print `docs/i18n/gujarati-review.pdf` (1,194 lines, regenerated Dec 10 with Finance's money tools, the Payments section on My registration, the payment report email, the age band change prompt, the Stripe connection and its country question, and paying by card), or open it on a tablet. Each line shows the English beside the Gujarati, with an OK box and a space for a correction.
    2. For each line, tick OK, or write the correct Gujarati in the space. Check spelling, the formal "you" (તમે), and that it reads naturally to an older family member.
    3. Parts 1 and 4 (63 key words and 56 event words) matter most: they repeat everywhere. Do those first.
    4. Send me the corrections: a photo of each marked page, or type them as "line number: correct Gujarati". Then mark this done.
- [ ] **Sign-in code to a Canadian number** (You, with someone in Canada, 10 minutes). Done:
    1. Ask a relative in Canada to open `crewpoint-dev.web.app/e/checks-2026` on their phone and tap Register.
    2. They choose "Text me a code", enter their number with +1 (for example +1 416 555 0100), and tap Send.
    3. A six-digit code should arrive by text within a minute. They type it in; registration opens.
    4. Write here: did the text arrive, how long it took, and the sender name shown. They can stop at the form; nothing needs submitting.
- [ ] **Sign-in code to a UK number** (You, with someone in the UK, 10 minutes). Done:
    1. Same steps as Canada, with a UK number starting +44 (for example +44 7700 900123).
    2. Write here: did the text arrive, how long it took, and the sender name shown.
- [ ] **Sign-in link on your iPhone** (You, then Claude, 30 minutes once Xcode is updated). Done:
    1. Update macOS, then Xcode, until Xcode supports iOS 27.2 (Xcode › About shows the version; tell me and I'll confirm).
    2. Plug in the iPhone and tell me; I install the dev app on it.
    3. **With the app:** on the iPhone, open the event page in Safari, tap Register, choose "Email me a link" with your Gmail address. Open the email in the Mail or Gmail app and tap the link. It should open the CrewPoint app, signed in, on the registration form.
    4. **Without the app:** delete the app, request a new link, tap it. It should open Safari, signed in, on the form.
    5. Write here what happened in each case.
- [ ] **Event page and sign-in on a real Android phone** (You, 20 minutes). Done:
    1. On the Android phone, using mobile data (Wi‑Fi off), open `crewpoint-dev.web.app/e/checks-2026` in Chrome.
    2. Note how long until the title shows, and whether the screen ever goes blank after that (on Nov 25 an emulator stayed blank for over 2 minutes).
    3. Tap Register, request an email link, open it from the Gmail app. It should sign you in and show the form.
    4. If it goes blank: plug the phone into the Mac with a USB cable, turn on USB debugging (Settings › About phone › tap Build number 7 times, then Developer options › USB debugging), and tell me; I'll read Chrome's errors from the Mac.
- [ ] **An older family member registers in Gujarati, unaided** (You, with a Gujarati-speaking elder, 30 minutes). Done:
    1. Wait until the Gujarati corrections are in (the first item), so they see the final wording. Tell me their email address first: dev only emails addresses on its allowed list, so I add theirs.
    2. Give them the event link on their own phone. Ask them to switch to ગુજરાતી and register their family, with no help from you.
    3. Watch only. Note every place they pause, ask a question, or tap the wrong thing, and how long the whole thing takes.
    4. Afterwards, ask what was confusing. Write the notes here; I'll turn them into fixes. Then I cancel the test registration on dev.

## Stage 2A registration: decisions and follow-ups

One decision from you, then the work that follows your checks.

- [ ] **Choose how to make the event page ready faster** (You, a reply in chat). Done:

    The page's content shows in 0.3 seconds, but the app is ready to type in at 8.6 seconds; the target is 6. Reply with one:
    1. **Load less at first** (recommended first): the event page and form load first, organizer screens only when opened. About a week of work; no change for users beyond speed.
    2. **The WebAssembly build:** a faster web engine from Flutter. Quicker to try, but older iPhones (before iOS 18.2) fall back to the current build.
    3. **Accept 8.6 seconds** for February and revisit later.
- [ ] **Put your Gujarati corrections into the app** (Claude, after your proofreading). Done:

    I update the screens, emails and event words, add each corrected spelling to the approved list so it is checked automatically, regenerate the review sheet, and send you only the changed lines to check once more.
- [ ] **Turn your test notes into fixes** (Claude, after each check). Done:

    Each problem you write under a check becomes a fix or an item here; the release checklist (`docs/release/registration-release-checklist.md`) records every result with its date.
- [ ] **Sign off the registration release** (You, once everything above is done). Done:

    I send you the finished checklist; you reply "approved". That closes Stage 2A. Moving it to staging and live is the next section.

## Before anything goes to staging or live

Staging and live still run the app from early November. Everything since (Stage 1 and registration) moves there only after these, and real registration opens in February 2027 on live.

- [ ] **Your full test on dev** (You, a few sessions). Done:

    You planned one complete test of Stage 1 and registration on dev before anything moves to staging. Walk through `docs/guide/` (one guide per kind of event) on your phone and the web, and write what's wrong here or in chat. I fix as you go.
- [ ] **A lawyer approves the privacy policy** (You). Done:
    1. Send the lawyer `docs/legal/privacy-policy.md` (version 1.1). It covers children entered by parents, Canada (PIPEDA and Quebec), account linking and deleted accounts.
    2. Each "Counsel to confirm" note in it is a question for them, including the minimum account age.
    3. Also ask them to confirm the new line on keeping payment records for 7 years after an account is deleted (added with Stage 2B). Send me their changes; I update the policy and the app's copy. Nothing reaches live until this is done.
- [ ] **Move everything to staging** (Claude, with your go-ahead for each step). Done:

    The permissions move on staging (runbook `docs/ops/permissions-cutover.md`), then functions, rules, indexes and the web app, then the minimum app version. I ask before each deploy.
- [ ] **Firebase console settings on staging and live** (You or Claude, with your OK; 20 minutes each). Done:

    Steps in `docs/ops/sign-in.md`: turn on email-link sign-in and phone sign-in; set the SMS region policy to only the US, Canada and UK; keep "one account per email"; add each site's address to the authorized domains.
- [ ] **Email on live** (You and Claude, about an hour, by early January). Done:
    1. Confirm the sending address (today `noreply@crewpoint.sookoon.space`, already verified in Resend).
    2. I add the Resend key to live as a secret and create live's mail settings; you approve each.
    3. We send a test email to your Gmail and Yahoo from live. Steps: `docs/ops/email.md`, "Turning on real delivery".
- [ ] **App Check and crash reporting on staging and live** (Claude, with your OK). Done:

    Register each site with reCAPTCHA (App Check) and add the keys and the Sentry address to `.env.stg` and `.env.prod`, as dev has. Without App Check the public event page refuses visitors.
- [ ] **Live web address for families** (You, then Claude). Done:

    Decide the address families will open (for example `crewpoint.sookoon.space/e/convention-2027`) and confirm it in your domain settings; I connect it to live and to the sign-in links.
- [ ] **Rehearse a backup restore on live** (Claude, with your OK, before the convention). Done:

    Done once on dev (Nov 12). Repeat on live once it holds real events, and write a script that copies lost records back from a restored copy (`docs/ops/backups-and-alerts.md`).
- [ ] **Turn on point-in-time recovery and alerts on staging** (Claude, with your OK). Done:

    Dev and live have them; staging doesn't.

## Stages 2B, 2C and the raffle: what's needed first

These are the next stages to build, so their decisions come soonest. Each starts with a short interview where I ask the questions below one at a time.

- [x] **How CrewPoint makes money (D5)** (You, before 2B). Done: Dec 7, 2026

    Decided: CrewPoint takes no fee on any event for now. Stripe bills each organizer directly.
- [x] **Payment provider (D6)** (You, before 2B). Done: Dec 7, 2026

    Decided: Stripe Connect with Standard accounts. Each organizer owns their Stripe account and is paid directly; refunds, chargebacks and tax forms are theirs. Full Stage 2B spec: GitHub issue #321.
- [x] **Check the Gujarati receipt PDF on your phone** (You, 5 minutes, before receipts and reports are built). Done: Dec 8, 2026
    1. The PDF prototype is on dev (#324). On your phone, open the "Gujarati PDF Check" page (<https://claude.ai/artifact/RnrBgXWs25j7sVQErLbwhn>) and tap Gujarati receipt (the English receipt and the report are there too). The Firebase console's download doesn't work for these files.
    2. Open it on your phone and check that ક્ષ (in શિક્ષણ), શ્ર (in શ્રી) and દેરોદ look right, and that the English tax line and the amounts read correctly.
    3. Tell me it's right, or send a photo of what's wrong.
- [x] **Create Sookoon LLC's Stripe platform account** (You, 30 minutes, before 2B testing on dev). Done: Dec 10, 2026 (sandbox; both secrets on dev, webhook live, Accounts v1 support turned on in the sandbox)
    1. Sign up at stripe.com as Sookoon LLC (company and identity details; only you can enter them).
    2. In the Stripe dashboard, turn on Connect (Settings › Connect) and choose that connected accounts use their own Stripe dashboard and pay Stripe's fees themselves.
    3. Tell me when it's done; I add its test-mode keys to dev and staging and its live keys to live, as server secrets. Never paste keys in chat: I'll show you where to enter them.
    4. In the Stripe dashboard (test mode first), add a webhook endpoint for events on connected accounts, pointing at the `stripeWebhook` function, with "account.updated" and "account.application.deauthorized" (more are added with card payments). Its signing secret becomes the second server secret. Until both secrets exist, the Stripe connection (built in #329) can't be deployed to dev.
- [x] **Stripe's older account setup ("Accounts v1") or its new one ("Accounts v2")** (You, before card payments #330, and before live). Done: Dec 10, 2026. You chose Accounts v2; built the same day. Once it's on dev, turn "Accounts v1 support" back off in the sandbox and connect a fresh test event; live never needs the switch.

    Stripe now refuses new platforms that make connected accounts the older way unless a switch is on. You turned it on in the sandbox on Dec 10 (Settings › Developers › API policies › Accounts v1 support), so Connect Stripe works on dev. Choose:
    1. Keep the older way: the same switch must be turned on in live mode before anyone connects on live. No code change.
    2. Move to Stripe's new way: a code change to how accounts are made and which updates Stripe sends, best done before card payments are built on top. Claude's recommendation: decide before #330 starts.
- [x] **Add the payment events to the Stripe webhook** (You, 2 minutes, before testing card payments on dev). Done: Dec 11, 2026. A sandbox card payment on a Christmas Party test event was recorded and showed under Participants.
    1. In the Stripe sandbox, open Developers › Webhooks (Event destinations) and the Snapshot destination for connected accounts.
    2. Add the events `checkout.session.completed` and `checkout.session.expired` beside `account.updated` and `account.application.deauthorized`, and save. The signing secret stays the same.
    3. Tell me, and I'll deploy card payments (#330) to dev once you approve.
- [ ] **Check a Gujarati receipt on your phone** (You, 5 minutes, once receipts are on dev). Done:
    1. Set your account to Gujarati (Profile › ગુજરાતી), then pay a test registration by card, or have Finance record a check for it.
    2. On My registration, tap "રસીદ … ડાઉનલોડ કરો" under the payment, or open the receipt email.
    3. Check the Gujarati reads right, the amounts match the English, and the English tax lines are there (if the event is marked 501(c)(3) in Fees and payments).
- [ ] **Approve the receipt tax wording (Z-06)** (You, with the nonprofit's treasurer or lawyer, before registration opens). Done:

    For a 501(c)(3) organizer, receipts print under the donation: "No goods or services were provided in exchange for this donation of $X. [Legal name] is a tax-exempt organization under section 501(c)(3) of the Internal Revenue Code, EIN [EIN]. Date received: [date]." Under the fee: "Registration fee: not tax-deductible." Gujarati receipts add the Gujarati beside it (Part 5 of the Gujarati review PDF). Tell me any change.
- [ ] **Try a cancellation and refund on dev** (You, 10 minutes, once refunds are on dev). Done:
    1. On a test event with a refund policy (Fees and payments), register, pay by card, then on My registration tap Cancel my registration and check the refund line before confirming.
    2. As Finance, open Registration › Refunds due, open the group, tap Refund and send it back to the card. Check the refund receipt email, and that the Stripe sandbox shows the refund.
    3. Optional: on another test event, try Cancel event from the event's screen and check the families' emails and the Refunds due list.
- [ ] **Is the card fee kept on refunds close enough?** (You, before registration opens). Done:

    When the refund policy keeps the card fee, CrewPoint works it out as 2.9% + 30¢ of each card payment (Stripe's US rate), not the exact fee Stripe charged. Keep the estimate (recommended), or ask me to read the exact fee from Stripe for each payment.
- [ ] **Text message wording for sign-in codes** (You, before live). Done:

    Firebase sends the code as "123456 is your verification code for [the website's address]" and its wording can't be changed. Choose: keep it (the live address will read crewpoint.sookoon.space; recommended), or send our own texts through a paid service such as Twilio to set the wording ourselves (a few days of work, about 1–5¢ per text, and US sender registration).
- [ ] **The convention's nonprofit connects its Stripe account** (You, with the nonprofit's treasurer, by January 15, 2027). Done:
    1. Once 2B is on live, the event Owner opens Event settings › Fees and payments › Connect Stripe.
    2. The treasurer signs up with the nonprofit's legal name, EIN and bank account. Stripe verifies it, usually within a few days.
    3. Fees and payments then shows "Ready".
- [ ] **One real $1 payment and refund on live** (You and Claude, before registration opens). Done:

    On a test event on live, pay $1 by card, check the receipt email and PDF, then refund it from the registration page and check the refund receipt.
- [ ] **Enter the convention's money settings** (You, or me with your numbers). Done:

    Prices, ways to pay, Zelle and check details, refund policy, donation suggestions, pay-by date (or none), legal name, address, EIN and receipt prefix, in Event settings › Fees and payments (built and on dev Dec 8, #325).
- [x] **When the age cutoff changes, do registered people move age bands?** (You, before the convention's prices are final). Done: Dec 9, 2026. You chose to let the owner decide each time: keep them, or move them with fees kept or following (built in #351).

    Today a changed age band (for example the children's age going from 17 to 12) applies only to people registered afterwards; people already registered keep their age band and fee. Tell me whether Finance should be able to move them to the new age bands, which would then change their fee when Finance applies new prices (scenario C-08).
- [ ] **Refunds, waivers, tax and countries (D7)** (You, before 2B). Done:
    1. The default refund rule (for example full refund until 30 days before, none after).
    2. Whether prices include tax, and which countries to launch in (today: US, Canada and UK).
- [ ] **Convention details (D10)** (You, before 2B for the convention). Done:
    1. The nonprofit's legal name and EIN (for receipts).
    2. The convention's refund policy and who pays card fees (the family or the convention).
    3. The real waiver text, in English and Gujarati (placeholder text is used until then).
    4. Registration fees: per adult, per child by age, any family cap, early-bird dates.
    5. Whether emergency messages on the day should go by text message (costs money per text).
    6. Read the 17 assumptions in section 7 of `docs/testing/CONVENTION_TEST_REPORT_v4.md` and the 11 items marked [OWNER INPUT] in `docs/testing/CREWPOINT_CONVENTION_TEST_v4.md`. Correct or confirm each.
- [ ] **Sponsorship levels and meal sponsorships (2C)** (You, before 2C). Done:

    The draft in "Message to All Families" has Platinum $3,001, Gold $1,001, Silver $501 and 16 meal and event items. Confirm them, and say whether sponsors' names should be shown publicly.
- [ ] **Raffle rules** (You, before the raffle). Done:

    Ticket price, prizes, whether children get free entries, and how paper tickets are sold on the day.

## Stages 3 to 8: what's needed first

None of these is needed now; each is asked when its stage starts.

**Stage 3: Communications**

- [ ] **When to announce, remind and close registration** (You). Done:

    Dates for the first announcement, reminders and the deadline, and how to reach families without smartphones (a phone tree, printed letters).
- [ ] **Text messages for announcements** (You). Done:

    Whether CrewPoint should send texts at all (each costs money), or only email and app notifications.
- [ ] **Send the iPhone push key to Firebase** (You and Claude, 15 minutes, before app store release). Done:

    In your Apple Developer account, create an APNs key and download it; I add it to Firebase. Steps: `docs/apns-auth-key-setup.md`.

**Stage 4: Competition and planning**

- [ ] **Live scoring or results only (D8)** (You). Done:

    Recommended: results and standings first; ball-by-ball cricket or hole-by-hole golf later.
- [ ] **Which other sports need formats (D9)** (You). Done:

    Cricket and golf are planned. Name any others you'll run (for example volleyball or pickleball).

**Stage 5: Event day**

- [ ] **Venue checks for the convention** (You). Done:

    The real hall capacity, the venue's Wi‑Fi and mobile signal, and a test day at the venue with two phones scanning check-ins offline.
- [ ] **On-the-day people and kit** (You). Done:

    Volunteers and a family support contact; scanner phones, chargers, a hotspot, printed rosters and QR backups.

**Stage 7: Launch readiness**

- [ ] **App store accounts** (You). Done:

    An Apple Developer and Google Play developer account under Sookoon LLC (you create these; they need payment and identity details).
- [ ] **Pilots before the convention** (You). Done:

    A small party first, then a wedding or club match, then a cricket or golf event, with real people.
- [ ] **Convention dress rehearsal** (You, before the July 9, 2027 freeze). Done:

    A full run with real volunteers.

**Stage 8: Extended features**

Nothing needed from you; these are chat reactions, search, read receipts, multi-currency and receipt scanning, built if pilots ask for them.

## Technical backlog

Work for Claude that no stage has picked up yet, from `ai_specs/todo.md` and open GitHub issues. None needs you, except where it says so; I pick these up between stages or when they get in the way.

**Closing out open issues**

- [ ] Close Stage 1 (#95): needs your full test on dev (in "Before anything goes to staging or live"), which shows each event type set up on a real phone and the web. Done:
- [ ] Close the event page (#240) and light sign-in (#241) issues once the iPhone, Android and text-message checks pass. Done:
- [ ] Close Stage 2A (#233, #255) after your sign-off. Done:

**Known bugs and gaps**

- [ ] PDF exports lose Gujarati and curly apostrophes (#29); planned for Stage 3. Done:
- [ ] Web push notifications don't work: no web key, and the background script points at dev (#31); planned for Stage 3. Done:
- [ ] Deleting a task leaves its budget figure behind; remove it when the task is deleted. Done:
- [ ] The daily summary's "open settlements" counts other people's expenses, not your own debts; use your real balance instead. Done:
- [ ] A removed member's old chat messages show an account ID instead of "Former member". Done:
- [ ] A picture chosen as an event cover on the web was saved as a large PNG (875 KB) instead of a resized JPEG. Done:
- [ ] App Check on dev can lock a visitor out for a day when Google scores their browser as a likely robot; decide the threshold before launch. Done:
- [ ] One app test failed once in three full runs on Nov 25 and passed on rerun; find which. Done:

**Clean-up after the move to member records**

- [ ] Remove the old member lists on events once staging and live run on member records (runbook `docs/ops/permissions-cutover.md`). Done:

**Tools and dependencies**

- [ ] Raise Android's build version to 37 once the Android build tools allow it (#25). Done:
- [ ] Decide whether to adopt Riverpod's code generation (#24); held back by the analyzer version. Done:
- [ ] Finish the dependency refresh issue (#16) or close it as done. Done:

**Not planned yet (ideas)**

End-to-end encrypted chat; typing indicators; right-to-left languages; showing the sign-in popup on CrewPoint's own address; receipt photos inside PDF exports; a "linked sign-in methods" list in Profile; Apple sign-in by redirect for Safari; per-person limits on joining; an audit log of member changes; India's data rules (DPDP). Each becomes a stage item when it's needed.

## Done

Finished release items and decisions, newest first. Earlier work is in "What CrewPoint Can Do" and the release checklist.

| Date | Item | Who | Result |
| --- | --- | --- | --- |
| Dec 12, 2026 | Refunds and cancellations built (#333) | Claude | Families cancel and see the policy's refund; Finance refunds by card through Stripe or records cash, check and Zelle refunds, or dismisses with a reason; a Refunds due list; merging moves money; the Owner can cancel an event (your choice Dec 12), and events with payments can't be deleted; C-06, C-10 and C-13 pass |
| Dec 11, 2026 | Receipts built (#332) | Claude | Every payment gets a numbered receipt PDF in the group's language, with the 501(c)(3) wording for a nonprofit, emailed with the PDF and downloadable from My registration and the group's money history; C-03 and C-07 pass, Z-06 waits for your approval of the wording |
| Dec 11, 2026 | Donations built (#331) | You, Claude | You chose that help with processing fees is the card rate (2.9% + 30¢) on the total, offered only when the organizer switches it on; a Donation step before Review, "Fee · Donation · Total" on Review, and Change donation on My registration |
| Dec 11, 2026 | Card payments tested on dev | You | Payment events added to the Stripe webhook; a sandbox card payment was recorded once and shown to the Owner |
| Dec 10, 2026 | Card payments built (#330) | Claude | Pay by card from My registration, the result after registering and the confirmation email, in full or part; recorded once when Stripe confirms; C-17 and C-18 pass |
| Dec 10, 2026 | Country of the event's Stripe account | You, Claude | You chose that the Owner picks it (US, Canada or UK) before Connect; built the same day |
| Dec 10, 2026 | Stripe account setup: Accounts v2 | You, Claude | You chose v2; event accounts are now made Stripe's new way, same Standard-style account, webhook unchanged |
| Dec 10, 2026 | Stripe sandbox set up and connected on dev | You, Claude | Platform account, keys and webhook on dev; Accounts v1 switch on; a refused account setup no longer blocks the next try |
| Dec 9, 2026 | Stripe connection built (#329) | Claude | Owner-only Connect and Disconnect, status on Fees and payments, verified webhook; deploying it waits for your Stripe platform account and its keys |
| Dec 9, 2026 | Age band changes and people already registered (#351) | You, Claude | You chose a choice each time; built: keep, or move with fees kept or following; C-08 passes |
| Dec 9, 2026 | Zelle and check reports and My registration's Payments built (#328) | Claude | Groups report Zelle and checks, Finance confirms or rejects; C-14, C-15 and GAP-WED-15 pass, C-03 partial until receipts (#332) |
| Dec 9, 2026 | Finance's money record built (#327) | Claude | Payments, fee changes, No fee and new prices in a permanent money record; payment status on People; C-04 and C-11 pass, C-08 partial |
| Dec 8, 2026 | Fees on every registration built (#326) | Claude | Pricing rules in both languages, fees stored for every group, "Fee so far" and the price summary; C-01 passes |
| Dec 8, 2026 | Fees and payments settings built (#325) | Claude | Prices, ways to pay, paying rules, donation, refund policy and receipt details; card waits for Stripe (#329) |
| Dec 8, 2026 | Gujarati receipt PDF checked on a phone (#324) | You | ક્ષ, શ્ર and દેરોદ correct; the server PDF renderer is approved for receipts and reports |
| Dec 8, 2026 | Stage 2B money spec reviewed and split into work items | Claude, you | 17 fixes applied to #321; 16 work items #324–#339, the Gujarati PDF prototype (#324) first |
| Dec 7, 2026 | Stage 2B money spec written | Claude | GitHub issue #321, 42 decisions |
| Dec 7, 2026 | Payment provider (D6) | You | Stripe Connect, Standard accounts |
| Dec 7, 2026 | How CrewPoint makes money (D5) | You | No CrewPoint fee |
| Dec 7, 2026 | B-08 (directory opt-in) stays in Stage 5 | You | Recorded in the test records |
| Dec 7, 2026 | Email reaches a Yahoo inbox | You | Inbox, English and Gujarati |
| Dec 7, 2026 | Gujarati email reads correctly | You | Correct in Gmail and Yahoo |
| Dec 7, 2026 | Email reaches an Outlook inbox | You | Skipped: no Outlook account |
| Dec 6, 2026 | Event page speed re-measured | Claude | Content 0.3 s; ready 8.6 s, over the 6 s target |
| Dec 6, 2026 | Gujarati review sheet made | Claude | 870 lines, `docs/i18n/gujarati-review.pdf` |
| Nov 25, 2026 | Email reaches a Gmail inbox | You | Inbox |
| Nov 25, 2026 | Sign-in code to a US number | You | Arrived |
| Nov 25, 2026 | Email links on an Android emulator, a second device, and expired links | Claude | Passed |
