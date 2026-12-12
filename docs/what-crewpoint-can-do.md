# What CrewPoint Can Do

As of Dec 12, 2026

> Copy of the Claude Doc "What CrewPoint Can Do"
> (<https://claude.ai/artifact/AjRxavgkUBfmpgqZVsdSmd>). Update both together
> after every feature or fix.

## About this document

This is what CrewPoint can do as of December 10, 2026, in plain English. Each section covers one area of the app: what organizers can do, what guests and families see, and any limits.

It is updated whenever a feature is added or a fix lands. Each update gets a dated line in the change log at the end, and the date at the top moves forward. Anything built but not yet checked on real phones or inboxes is listed under "Not yet built or not yet checked".

CrewPoint runs in three separate setups: **dev** (testing, holds the newest work), **staging** (a rehearsal copy) and **live** (real users). Everything below is built and running on dev. Staging and live have not received this work yet. It moves there after the owner's full test on dev.

## CrewPoint in brief

CrewPoint is an app for running events of any kind and size, from a birthday party to a 2,000-person convention. Organizers plan together in one place, and guests register and see what they need.

- **For organizers:** set up the event, invite helpers with the right access, keep a list of attendees, plan the schedule, share tasks, track spending, chat, count heads and export reports.
- **For guests and families:** open a link, register the whole family in a few minutes (or answer a personal invitation), and later check or change the registration.
- **Where it runs:** iPhone, Android and the web. Guests can do everything on the web without installing anything.
- **Languages:** English and Gujarati, chosen by each person.
- **Words fit the event:** each event can rename general words, so a convention says "family" where a wedding says "guest party", without changing the app.

The first large real use is the convention, whose registration opens in February 2027.

## Signing in and accounts

People sign in with Google, Apple, or an email and password. Guests who are registering get lighter ways in, with no password to remember.

- **Email sign-in link:** CrewPoint emails a link; tapping it signs you in. On a different device it asks you to confirm the email first, and refuses a different address. An expired or used link offers a new link, a phone code, Google or Apple.
- **Text message code:** a six-digit code sent to a US, Canadian or UK phone number. A number typed without a country code is read in the event's country.
- **One account per email:** signing in with Google and later with an email link to the same address lands in the same account.
- **Links open the app:** on a phone with the app installed, sign-in links and event links open the app; without it, they open the web.
- **Language:** each person picks English or ગુજરાતી on the sign-in screen or in Profile. The choice follows their account to other devices and to their emails.
- **Deleting an account:** a person can delete their own account. Their name is removed from events; numbers like headcounts and age bands stay correct.
- **Older app versions:** the organizer side can require a minimum app version. Older phones see an upgrade screen; the web offers a reload when a new version is out.

## Creating and setting up events

An organizer starts an event from a template, and only a title is required. Everything else can be added later.

| Template | Ready-made for | Registration by default |
| --- | --- | --- |
| Blank | Anything; just a title and a date | Invited guests |
| Party | Small get-togethers; just a title and a date | Invited guests |
| Wedding | Several sessions, invited guests, RSVPs | Invited guests (RSVP) |
| Cricket tournament | Teams and players | Open to anyone with the link (team entry) |
| Golf outing | Players and groups | Open to anyone with the link (entry) |
| Convention | Families, age bands, meals, many sessions | Open to anyone with the link |

- **Templates set the starting point:** which parts are on, the words used, roles, questions, age bands and who sees expenses. Later template changes never alter an existing event.
- **Save your own template:** an organizer can save an event's setup (not its people, money, messages or dates) and start new events from it.
- **Setup checklist:** after creating from a fuller template, a skippable checklist walks through dates, places, schedule, questions and people.
- **Cover photo:** an optional photo shown on the event and its tiles; it also shows offline.
- **Dates and time zones:** an event has its own time zone, and times show in it wherever you are. All-day dates never shift by a day.
- **Places:** several venues, each with an address (or "to be announced"), a map link and directions.
- **Event status:** draft (only organizers see it), published, live, ended and archived. CrewPoint moves an event to live and to ended on its dates.
- **Turn parts on or off:** tasks, budget, chat and schedule can each be switched off; their data is kept.
- **Rename words:** member, group, session and other general words can be renamed per event, in English and Gujarati.
- **Size limits:** an event can set a capacity (attendees) and a member limit (people with access).

## Organizers, roles and invitations

Each person in an event has one or more roles, and each role is a set of permissions. The app and the server both check every permission, so hiding a button is never the only protection.

- **Twelve ready-made roles,** including Owner, Co-owner, Admin, Participant, Observer and Vendor. Templates can rename them (for example "Player" or "Photographer").
- **Custom roles:** organizers can change a role's permissions or create new roles.
- **One owner:** an event always has exactly one Owner. Ownership moves only when the new owner accepts an offer; the old owner becomes a Co-owner.
- **Crews:** named teams of helpers. Tasks can be given to a crew and filtered by crew.
- **Limited roles see less:** Observers and Vendors see only tasks given to them and expenses they are part of, unless given more access.
- **Invite links:** organizers make as many join links as they need, each joining as a chosen role, with an expiry date, optional single use and a use count. Each link has a QR code, copy and share. A link can be turned off or given a new expiry at any time.
- **Clear refusals:** someone opening a link sees what they are joining, or why they cannot (expired, used, turned off, event full, event not open yet, event ended).
- **Removing people:** organizers can remove someone from the event, and a member can leave on their own.

## Attendees: people and groups

The People list holds everyone attending, with or without an account, children included. People belong to groups (a family, a team, a guest party).

- **Adding people:** one at a time, or a whole group at once (up to 20 people), with "Same answers as" to copy answers between people.
- **Custom questions:** organizers add questions for each person or each group: text, number, date, single choice, multiple choice or yes/no. Each can be standard or private.
- **Private details:** birth dates, emails, phone numbers and private answers are seen only by organizers allowed to, and by the adults of that person's own group.
- **Age bands:** set from birth dates by the organizer's rules (for example Child, Youth, Adult), worked out on the event's first day.
- **Changing an age band's ages:** when the new ages would put people already in the event into a different age band, CrewPoint lists who would move (for example "3 from Child to Adult") before saving. The organizer keeps them where they are (the new ages apply only from now on) or moves them; headcounts, filters and waivers follow. In an event with prices, the organizer also chooses whether each group's fee stays the same or follows the new age band (only someone who handles refunds can let fees follow). People without a birth date, and age bands picked by hand, stay as they are.
- **Search and filters:** by name, group, age band, answers, registration status, RSVP answer, missing waivers and possible duplicates. The list loads 50 at a time, so large events stay quick.
- **Import a spreadsheet:** upload a CSV, check a preview with suggested column matches, then import. A dry run reports problems first; re-importing updates the same people.
- **Families manage their own:** the adults linked to a group can add and edit their own people and answers.
- **Account linking:** when someone signs in with a verified email or phone that matches exactly one adult on the list, their account links to that person automatically. Anything less certain goes to organizers to decide.
- **Photo consent:** each person answers whether they may appear in photos and videos (a parent answers for a child). A Photographer role sees only the list of people who said no or haven't answered, with name, group and age band.

## Schedule and attendance

Organizers build a schedule of sessions, and each person sees their own agenda of the sessions they attend.

- **Sessions:** a title, start and optional end time (or "time to be confirmed"), a venue (or "to be announced"), a type, tags, a capacity and who it is for (by age band or answer). A session can stay hidden as a draft.
- **Two views:** by day, with a button per day, or by venue.
- **Who attends what:** each event picks a rule: everyone attends everything, people attend between their arrival and departure, only invited people attend, or people sign up per session. A session can override the event's rule.
- **Exceptions only:** a person's own arrival and departure times, sessions they skip, sessions they signed up for, and invitations for a person or a whole group.
- **Choose one of two:** sign-up sessions at the same time are offered as an either/or choice.
- **Personal agenda:** "Now" and "Next", then the rest of each day, built from the person's own record. Someone with no record sees the whole schedule.
- **Wedding-style invitations:** a group can be invited to only some sessions (for example the mehndi but not the reception), and an individual can be invited separately.

## Tasks, budget and shared spending

Organizers share a task list and split costs between themselves, Splitwise-style. Collecting money from attendees is not built yet (see the last section).

**Tasks**

- A title, notes, a due date, a checklist, a person or crew responsible, and an optional budget figure.
- Each task shows done, due this week or overdue. Filter by status, person, crew or "has budget".
- Reminders before a task is due, and a notification when a task is given to you.
- Budget figures are seen only by people allowed to see the budget.

**Shared spending**

- Record an expense: who paid, how much, and who shares it (split equally), or a payment made straight to one person.
- See balances (who owes whom) and the fewest payments that settle everyone up.
- Settle up through payment links (such as Venmo) and record the payment; the other person can dispute it.
- Choose who sees expenses: everyone, only those involved, or chosen roles and people. Someone with limited access still sees their own balance.
- Events with more than 50 members must name who shares a new expense, and show the 20 largest balances.
- Each event has its own currency.
- Export the budget as a PDF.

## Chat, notifications and email

Each event has a group chat, and CrewPoint tells people what matters by push notification and email.

- **Event chat:** messages appear instantly; the latest 50 load first, with "Show earlier messages" for more.
- **Urgent messages** show in red and pop up for everyone who can read the chat.
- **Inbox:** one list of all your event chats, with unread counts and the event's cover photo.
- **Settlements in chat:** a payment between members appears in green. It shows the amount only when everyone in the chat may see expenses.
- **Push notifications** for urgent messages, tasks given to you, tasks coming due, new expenses, disputed payments, people joining, a daily summary, and registration news. People can mute an event.
- **Email:** registration confirmations, waitlist numbers, place offers, reminders, invitations and sign-in links. Each email is in the person's language, uses the event's own words, and never shows money amounts.
- **Delivery log:** every email records whether it was sent, failed or held back, and why.
- **Families without the app** still get every email.

## Headcounts and reports

The Counts screen gives organizers live headcounts for planning food, seats and supplies, updated every 5 minutes or on demand.

- **What it counts:** confirmed people by age band, by every choice and yes/no answer (private ones as totals only), and per session.
- **Not yet confirmed:** people who are pending review, waitlisted, or haven't answered an RSVP are shown on a separate line, never in the total.
- **RSVP answers** (Yes, No, Maybe, Not answered) and **photo consent** totals.
- **Freeze the numbers:** save today's counts with a note (for example "sent to caterer"), then compare later counts with any freeze and export what changed.
- **Exports (CSV):** counts per session, the full attendee list (private answers only when chosen and allowed), and changes since a freeze. The attendee list includes registration status, contact, date registered and waivers, and leaves out cancelled registrations.
- **Tested at scale:** with 2,000 people, an import takes about 1.4 seconds and a full count about 0.14 seconds on the test system.

## Registration

Families register through a public link, or answer a personal RSVP link, and organizers manage everything from one summary. This is Stage 2A, complete on dev and awaiting the release checks below.

**The public event page**

- Each event gets its own short link name (for example `/e/convention-2027`), with a QR code, copy and share.
- The page shows the title, dates, venues with maps, what's included and the deadline. It says "Places remain" or "Full: you'll join the waitlist", never a number.
- A draft says "Not open yet"; past the deadline it says "Registration is closed".
- Link previews in WhatsApp and messages show the title and cover photo.

**Organizer settings**

- Open to anyone with the link, or invited guests only.
- A deadline, review before confirming (on or off), extra guests allowed per party (0 to 20) and a capacity.
- Which steps the form has, questions grouped into named sections, and questions that show only for an age band or an earlier answer.
- A note shown after registering, a replacement note from a chosen date, a contact line, and the role registered families receive.

**The registration form**

- Steps: People (names and birth dates or ages), each question section, Stay (arrival and departure), Sessions, Waivers, Contact, then Review and Submit.
- Problems show beside each field, with a count, when Submit is pressed.
- **Drafts save themselves** on the device and on the server, so a family can stop and finish later on another device. Offline, it keeps the answers and asks to submit when back online.
- A double tap or reload never registers twice.
- The result: registered, sent for review, or "You're on the waitlist, number N". A confirmation email follows.

**After registering: "My registration"**

- Shows the status, the waitlist number, the people and the organizer's note.
- Before the deadline anything can change: people added or removed, answers, stay, sign-ups, and opting out of shared meals. Adding people needs room. After the deadline only contact details change.
- Families can cancel their own registration before the deadline.
- Home shows waiting registrations under "Not confirmed yet", with the waitlist number or "A place is available".

**Waivers**

- Organizers write waivers in English and Gujarati, for everyone, an age band, or one session's sign-ups, required or optional.
- Each person accepts on the form; a parent or guardian accepts for a child. Changing the text makes a new version, and organizers choose whether to ask again.
- A "Missing waiver" filter on People, with one-tap email reminders.

**Waitlist and offers**

- When the event is full, the whole family joins the waitlist with a number.
- When places free up, CrewPoint offers them to the first waiting family that fits, by email and notification, for 72 hours (adjustable). They accept or say no thanks. An expired offer moves them to the end and the next family is offered.
- Organizers can offer a place by hand, extend an offer or withdraw it. Raising the capacity offers the new places straight away.
- A nightly check recounts places and fixes any mismatch.

**Committee tools**

- A summary of groups and people by status, places used and held, the deadline, the link with its QR code, and a reminder email to families with unfinished drafts.
- Each family's registration page: status, contact, adults, waivers and a full change log naming who changed what and when.
- Approve, move to the waitlist, reinstate (asking first if it goes over capacity), resend the confirmation and cancel, at any time, after the deadline too.
- **Complete your registration:** for a family added by hand or by import, email a link so they finish it themselves.
- **Possible duplicates:** CrewPoint flags registrations that look like the same family (by name with birth date, email or phone). Organizers compare them side by side, then merge them or mark "Not a duplicate". The family is never told.

**More than one adult per family**

- The family contact invites other adults in the registration by email (CrewPoint sends it) or by phone (shared from the person's own phone).
- Linked adults can see and change the registration. The contact can remove an adult or hand the contact role to another.

**Personal RSVP links (weddings and invited events)**

- Each invited group gets its own private link; no sign-in needed.
- Each guest answers Yes, No or Maybe, answers questions, and can add extra guests up to the allowance. Answers can be changed until the deadline.
- Organizers create links for every group at once, email invitations, remind those who haven't answered, export the list, and see each link as Not sent, Sent, Opened or Answered.
- A link can be replaced or turned off at any time.

## Fees and payments

Stage 2B (money) is being built. Organizers can set up how their event charges, groups pay by card or report Zelle and checks they've sent, give an optional donation and get numbered receipts, and Finance records cash and checks.

- **Fees and payments** in Event settings, which Finance also reaches from the event's page: a price per person by age band, a price for anyone without an age band, a price per group, a cap per group, dated price tiers such as early-bird, and paid add-ons per session.
- **Ways to pay:** card (with Apple Pay and Google Pay, offered once the event's Stripe account is connected), Zelle, check, cash ("Pay cash at check-in") and pay at check-in. Templates turn sensible ones on: Convention offers card, Zelle, check and pay at check-in; Cricket and Golf offer card, Zelle and check. Templates never set prices.
- **Also set there:** help with processing fees, "Payment needed to confirm" (needs Stripe), a pay-by date, part payments with a minimum, a donation box with suggested amounts, a refund policy by dates, and receipt details (legal name, address, EIN, 501(c)(3), receipt number prefix). Gujarati boxes appear for the donation text and tier names when the event offers Gujarati.
- **Who:** only people who handle refunds (Finance, Admins and the Owner) change them; other organizers can read them.
- **Connecting Stripe:** only the event's Owner connects or disconnects the event's own Stripe account, from Fees and payments. Connect first asks the country of the account (United States, Canada or United Kingdom, starting from the event's time zone), which Stripe can never change, then opens Stripe's sign-up page; the screen then shows Not connected, Verification pending or Ready, each with its own icon and colour. Money goes straight into the organizer's own Stripe account and CrewPoint takes no fee. Until the account is Ready, card shows as not available and "Payment needed to confirm" can't be turned on. If Stripe stops the account later, "Payment needed to confirm" turns off by itself and the Owner and Finance get an email. Disconnecting stops card payments in CrewPoint and changes nothing in the Stripe account.
- **Families:** the event page shows a short price summary in English or Gujarati (for example "Child (up to 17) free, $150 per Adult (18+); Early-bird until Mar 1: $125 per Adult (18+)") and lists the ways to pay once prices are set; it never shows who has paid.
- **Fees on every registration:** the registration form shows "Fee so far" for each person as they are added, by age band on the event's first day, and Review shows the fee the server works out, which counts. The server stores each group's fee when it registers, edits or completes its registration, and for groups added by hand, imported or added at the door. Someone added later is priced at that day's prices; someone removed takes their line away; later price changes never change a stored fee. Personal RSVP links stay free.
- **Finance records money:** on a group's registration page, Finance sees the group's money: its payment status (Unpaid, Payment pending, Partly paid, Paid, Refunded, Disputed or No fee, each with its own icon and colour), what was paid, what's left to pay, the fee person by person, and every payment and change with who made it and when. Finance can record cash or a check (a check needs its number), adjust the fee up or down with a reason, mark a group "No fee" (it owes nothing and gets no reminders) or charge it again, and apply new prices to a group after prices change. Tapping twice, or trying again after a dropped connection, never records a payment twice.
- **Groups report Zelle and checks:** My registration has a Payments section: the fee person by person (for example "Amit (Adult) $150 · Riya (Child) $0"), any donation and the total, the balance due in large type with its status, each payment with its method, date and status (Paid, Pending, or Rejected with the reason), refunds, and the refund policy in one line. Where the event takes them, it shows the Zelle address and name and the check payee and mailing address, each with a Copy button (no bank app is opened), and "I paid by Zelle" (amount, date and the sender's name if they like) and "I'm mailing a check" (amount, date and check number). A report shows as Pending, is never counted as paid, and pauses payment reminders. The forms refuse $0, more than 10 times what's due and a future date, and need a connection.
- **Paying by card:** once the event's Stripe account is Ready, a group that owes money sees "Pay $300 now" on My registration and on the screen right after it registers, and the confirmation email has a Pay now button that opens My registration. Pay opens Stripe's secure page (card, Apple Pay or Google Pay), in the same tab on a computer and inside the app on a phone. Where the event allows part payments, "Pay another amount" takes anything from the event's minimum up to what's due (the whole remainder is always allowed). While the page is open, My registration shows "Payment processing…" and checks again on its own; after 5 minutes it adds that the card company hasn't confirmed yet. Once Stripe confirms, the payment shows as Paid (or Partly paid) with method Card. Tapping Pay twice, or Stripe sending its message again, never records a payment twice; a declined or abandoned card records and sends nothing, and Pay stays available. Offline, Pay says a connection is needed; if Stripe isn't Ready, it says card payments aren't available right now. On a phone, Stripe ends on a CrewPoint page saying "Payment received. Return to CrewPoint." (in English and Gujarati).
- **Donations:** where the event turns on its donation box, the registration form has a Donation step before Review with the organizer's heading and note (in English or Gujarati), suggested amounts such as $25, $51, $101 and $251, "Other amount" and "No, thank you"; nothing is chosen for them, and moving on without choosing gives nothing. Where the event turns on help with processing fees and takes cards, Review offers an unticked box "Add $10.80 to help cover processing fees": the amount is what the card company's US rate (2.9% + 30¢) would take from the total, so the event receives the whole amount, and it counts as a donation, never as part of the fee. With the switch off (the default), the event absorbs card fees as its own cost and guests never see the box. Review shows "Fee $300 · Donation $51 · Total $351", and one payment covers both, the fee first. My registration shows the donation and any help with processing fees as their own lines with how much has arrived, "Donation not yet sent: $51" with Pay once the fee is paid (the status stays Paid), and Change donation (or Give a donation) to change, remove or add to what hasn't been sent; changing it closes any open card page so the next Pay charges the new amount. Donation amounts are seen only by the family and by people who can read money.
- **Receipts:** every payment gets a numbered receipt, unique within the event and starting with the organizer's prefix (for example DGC-2027-0042), taken the moment the payment is recorded, whether by card, a confirmed Zelle or check report, or cash and checks Finance records. The receipt is a PDF in the group's language (English or Gujarati) showing the organization's legal name, address and EIN when entered; the number and date; the group and contact; the fee person by person with their age band; the donation as its own line; how it was paid ("Check #1043", "Zelle from Amit", Card); the amount paid, the balance still due and the refund policy in one line. For an organizer marked 501(c)(3), the donation line carries the legal name, EIN, date and the statement that no goods or services were given for it, and the fee line says it is a registration fee and not tax-deductible; a Gujarati receipt keeps that wording in English beside the Gujarati, and amounts are written the same in both. The group's contact gets it by email with the PDF attached, once, and anyone in the group, or Finance, can download it again with Download receipt under the payment (on My registration, or in the group's money history for Finance). Payments recorded before receipts existed have none. Every refund gets a numbered refund receipt the same way.
- **Finance confirms or rejects reports:** on the group's registration page, reported payments wait with Confirm and Reject. Confirm records the amount actually received, which may differ from what was reported, and how much of it goes to the donation. Reject takes a reason; the group's contact is emailed it in their language and the group is unpaid again.
- **Overpaid:** when a group has paid more than its fee (for example after someone drops out), "Refund due" shows the amount. Nothing is refunded on its own; Finance decides.
- **Cancelling and refunds:** a family can cancel their own registration from My registration before the deadline. Before they confirm, they see what the refund policy gives back on that day (for example "Under the refund policy you'd get $150 back"), that the organizer sends refunds, and that donations aren't refunded. Cancelling stores a refund request for that amount, and the people who handle refunds are emailed and notified. When the committee cancels a group that paid, the request is a full refund. Nothing is ever refunded on its own.
- **Refund policy:** dated percentages of the fee, for example 100% until Jun 1, 50% until Jul 1 and nothing after, worked out on the day the family cancels. If the policy keeps the card fee, the card company's fee (2.9% + 30¢ of each card payment) is kept back first. With no policy, the suggestion is everything paid.
- **Finance refunds:** on the group's registration page, the request shows with its amount and why ("50% under the refund policy", or a full refund because the organizer cancelled), with Refund and Dismiss request. Refund is also there for any group that paid, for example one that paid more than its fee after someone dropped out. A refund can be full or part. By card it goes back to the card it was paid with through Stripe (newest payment first, and never more than is left on the cards), taking 5 to 10 days to arrive. Cash, check and Zelle refunds are paid outside CrewPoint and recorded with the check number or Zelle confirmation. Refunds come off the fee; Finance can choose to refund some of the donation too. Each refund updates the balance, goes in the group's history and change log, and emails a numbered refund receipt. Dismiss request needs a reason, which the family sees.
- **Refunds due list:** the Registration summary has a Refunds due line opening a list of every group that paid more than it owes or has a refund request, largest first, with why and what was asked. Each opens the group's registration.
- **Cancel event:** the Owner can cancel an event from its screen, after confirming. Registration closes, every registration is cancelled, each family is emailed that the event is cancelled, open card payment pages are closed, and every group that paid gets a full refund request, so they all appear on the Refunds due list. Finance still sends each refund; "Refund everyone" in one step comes later. People stay in the event, so they can still see it and their registration. The public event page says the event has been cancelled. An event that has taken payments can no longer be deleted, so its money records are kept; cancel it instead.
- **Merging duplicates with money:** when two registrations are merged, every payment, refund, pending Zelle or check report and donation moves to the kept registration and shows in its history. Its fee is worked out again for everyone now in it, and anything paid over the new fee shows as Refund due. Nothing is charged or refunded on its own.
- **Price changes:** changing prices never changes what a group already owes. Finance chooses which groups get the new prices, and each person keeps the date they were first priced on.
- **Who sees money:** only people who can read money (Finance, Admins, Co-owners and the Owner) see amounts. The Registration summary shows them a line such as "$2,550 billed · $1,650 paid · $300 pending · $600 outstanding". People shows each person's payment status with a Payment filter for them only. The registration desk sees registrations but never amounts; Finance sees no registration actions. Money records are kept permanently and are never changed, only added to.
- **Currency:** an event's currency locks once it has prices or any money. Fees and payments is offered in US, Canadian and Australian dollars, euros, pounds and rupees.
- **Next:** refunds made directly in Stripe and chargebacks, holding places until payment, reminders and the full Money screen (today a placeholder).

## Gujarati

The whole registration path works in Gujarati, from the event page to "My registration", including its emails. Organizer screens outside registration are still English.

- **Translated:** sign-in, the event page, the registration form, waivers, review, results, my registration, RSVP links, the committee's registration tools, the waitlist, photo consent, and every email.
- **Organizers write their own Gujarati:** the event's name and description, what's included, the contact line, section names, notes, questions and their choices, waivers, and the event's renamed words. Where no Gujarati is given, English shows.
- **Approved spellings:** key words (for example સંમતિપત્ર for waiver, દેરોદ for Derod) are checked automatically on every change.
- **Font:** the Gujarati font downloads only for people who choose Gujarati, so English users load less.
- **Still English:** the first page that appears before the app loads, link previews, and PDF exports.
- **Gujarati PDFs on the server (first step for 2B):** the server can now turn a page into a PDF with Gujarati letters joined correctly (ક્ષ, શ્ર, દેરોદ). It is a test on dev that makes a sample receipt in English and in Gujarati and a sample finance report; payment receipts and finance reports will use it. The owner checked the Gujarati sample on a phone on Dec 8, 2026. The app's own PDF exports stay as they are until Stage 3.
- **Review pending:** a native speaker's review of all 1,330 Gujarati items is the next release step.

## Offline, speed, safety and upkeep

The phone apps keep working without a connection, and the server protects private data and watches itself.

- **Offline on phones:** events, tasks, chat, the schedule and your agenda open instantly from the phone's own copy, with "Offline. Last updated …" when not connected. Changes made offline are sent when back online. Registration never submits offline.
- **Works on any screen:** phone, tablet and desktop layouts, dark mode, text up to 200% size, and large tap targets.
- **Event page speed:** the page's content appears in about 0.3 seconds (target 4). The app is ready in about 8.6 seconds on a mid-range phone connection, still over the 6-second target.
- **Web updates:** an open browser tab offers "Reload" when a new version is out.
- **Privacy:** people see only what their role allows; private details are hidden from everyone else. Money is kept apart from what everyone reads. Crash reports never include who the user is.
- **Abuse protection:** public pages and sign-in check that requests come from the real app and limit how often one address can try.
- **Backups and alerts:** daily backups kept for 14 days on all three setups, with recovery to any recent moment on dev and live (a restore was rehearsed on Nov 12). Server errors and outages email the team, and an hourly check outside Google emails both alert addresses if billing stops.
- **Tested every change:** about 2,110 app tests, 2,040 server tests and 89 real-life scenarios run automatically before anything merges.

## Not yet built or not yet checked

Registration is built but not released: it waits on the checks below. The later stages are planned but not built.

**Release checks still open for registration**

- [ ] A native speaker reviews all 1,330 Gujarati items
- [ ] Sign-in codes reach a Canadian and a UK phone number
- [ ] Sign-in links work on an iPhone, with and without the app (needs a macOS and Xcode update first)
- [ ] The event page and sign-in work on a real Android phone (a blank screen was seen on an emulator)
- [ ] An older Gujarati-speaking family member registers on the web without help
- [ ] Email sending set up on live before launch
- [ ] Decide how to bring the app's ready time from 8.6 seconds to under 6

Done so far: email reaches Gmail and Yahoo inboxes with Gujarati shown correctly (Outlook skipped), US text codes, Android emulator links, and all automated tests.

**Later stages (not built)**

| Stage | What it adds |
| --- | --- |
| 2B Money | Fees by person, age band or group, add-ons, early-bird, card payments and other ways to pay, partial payments and refunds |
| 2C Contributions | Fundraising goals, pledges, sponsorships, gifts, sign-up lists and budget lines |
| 2 Raffle | Ticket sales in the app and on paper, prizes and draws |
| 3 Communications | Scheduled announcements to chosen groups, age bands, crews or sessions, with quiet hours, unsubscribe and web push; Gujarati PDFs |
| 4 Competition and programme | Cricket and golf fixtures, scores and standings; wedding seating; transport; a Kanban board and recurring tasks |
| 5 Event day | QR check-in, volunteer shifts, incidents and safety, live schedule changes, a directory people opt into, and working without a network |
| 6 Organizer finance | Vendors and contracts, unequal expense splits, reconciliation, full exports, and copying an event for next year |
| 7 Launch readiness | App store releases, load tests, sessions with older users, small pilots, and a full convention rehearsal |
| 8 Extended features | Requests that were not needed for launch |

## Change log

Each feature or fix adds a line here, newest first.

| Date | Change | Area |
| --- | --- | --- |
| Dec 12, 2026 | Refunds and cancellations: families cancel and see the policy's refund, Finance refunds by card or records other refunds and dismisses requests, a Refunds due list, merging moves money, and the Owner can cancel an event | Money |
| Dec 11, 2026 | Numbered receipts: every payment gets a receipt PDF in the group's language with the organizer's details and, for a 501(c)(3), the tax wording; emailed to the contact and downloadable from My registration and the group's money history | Money |
| Dec 11, 2026 | Optional donations: a Donation step before Review, an unticked box to help with processing fees (off by default, so the event absorbs card fees), "Fee · Donation · Total" on Review, and changing or adding a donation from My registration | Money |
| Dec 10, 2026 | Families pay by card, Apple Pay or Google Pay from My registration, the result after registering and the confirmation email, in full or in part; a payment is recorded once, only when Stripe confirms it | Money |
| Dec 10, 2026 | Connect Stripe first asks the Owner the country of the event's Stripe account (US, Canada or UK), as Stripe needs it and can never change it | Money |
| Dec 10, 2026 | Connecting Stripe now sets up the event's account the way Stripe requires of new platforms (Accounts v2); nothing changes for the Owner, and the account is still the organizer's own | Money |
| Dec 10, 2026 | If Stripe refuses to set up an event's account, the Owner can try Connect Stripe again straight away instead of being stuck for a day, and sees "Stripe isn't available here" rather than a general error | Money |
| Dec 9, 2026 | The Owner connects the event's Stripe account from Fees and payments, with its status shown; CrewPoint hears Stripe's updates securely | Money |
| Dec 9, 2026 | Changing an age band's ages asks what happens to people already registered: keep them, or move them with their fees kept or following | Attendees, money |
| Dec 9, 2026 | Groups see their fee, payments and balance on My registration and report Zelle or a mailed check; Finance confirms the amount received or rejects with a reason, which emails the group | Money |
| Dec 9, 2026 | Finance records cash and checks, adjusts fees, marks No fee and applies new prices; payment status on People and each group's registration page; the money line on the Registration summary | Money |
| Dec 8, 2026 | Fees on every registration: price summary on the event page, "Fee so far" on the form, the server's fee on Review, and fees for groups added by hand or imported | Money |
| Dec 8, 2026 | Fees and payments settings: prices, ways to pay, paying rules, donation box, refund policy and receipt details; the event page lists ways to pay | Money |
| Dec 8, 2026 | The server makes PDFs with Gujarati shown correctly: a test on dev with sample receipts and a sample report, measured for speed and memory | Gujarati, money |
| Dec 7, 2026 | Email confirmed reaching Gmail and Yahoo inboxes, with Gujarati shown correctly | Release checks |
| Dec 7, 2026 | A family's change log names committee members instead of showing account IDs | Registration |
| Dec 7, 2026 | First version of this document | All |
