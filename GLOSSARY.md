# Glossary

CrewPoint serves any event type and size, so code uses only these general terms. Event-specific words live in template data, and a CI guardrail enforces this (Req 2 of [Stage 1](https://github.com/sookoonspace/crewpoint/issues/44)).

## Terms

- **Event:** The whole occasion.
- **Organizer:** Who owns an event, either a person or an organization.
- **Member:** A login with a role in an event.
- **Participant:** A person attending an event, with or without a login.
- **Group:** People handled together.
- **Category:** A pricing or eligibility class.
- **Session:** Anything on the schedule.
- **Crew:** A working sub-team.
- **Registration:** A group's own sign-up for an event, with its status and answers. Someone signing up alone is a group of one. RSVP and entry are names for it, not separate concepts.
- **Waitlist:** Groups waiting for places, in order.
- **Personal link:** A link that opens one group's invitation without an account.
- **Linked adult:** An adult with an account who manages a group's people.
- **Event page:** The public page anyone with the event's link can open.
- **Waiver:** Text a person must accept, with a version.
- **Custom field:** A question the organizer defines.
- **Pass:** A token that proves entry.
- **Fee:** What a registration owes. The card transaction at the payment provider is a charge, a word people never see.
- **Payment:** Money received toward a fee, by any method: card, Zelle, check, cash or at check-in.
- **Refund:** Money returned against a payment.
- **Balance due:** A fee minus its payments plus its refunds.
- **Expense:** An organizer's own cost, shared among members and settled up between them. Never a fee or a payment.
- **Contribution:** Money or goods offered.
- **Donation:** A contribution of money given with a registration, kept apart from its fee.
- **Goal:** What contributions fund.
- **Update:** A live change sent to everyone.
- **Incident:** A reported problem.
- **Audience:** A saved set of recipients.

## How each event type uses them

These words appear only in template data and labels, never in code.

| Term | Convention | Cricket | Golf | Wedding | Party |
|---|---|---|---|---|---|
| **Event** | Convention | Tournament | Outing | Wedding | Party |
| **Organizer** | Nonprofit | Club | Club | Couple | Host |
| **Member** | Committee | Director, captain | Pro, marshal | Planner, vendor | Co-host |
| **Participant** | Attendee | Player | Golfer | Guest | Guest |
| **Group** | Family | Team | Foursome | Guest party | Household |
| **Category** | Adult, kid | Player, reserve | Member, guest | Adult, child | Adult, child |
| **Session** | Meal, program | Match | Tee time, round | Mehndi, ceremony | The party |
| **Crew** | Food team | Ground staff | Rules committee | Catering | Helpers |
| **Registration** | Registration | Team entry | Entry | RSVP | RSVP |
| **Waiver** | Waiver | Player waiver | Liability release | Usually off | Usually off |
| **Custom field** | Diet, T-shirt | Batting role | Handicap | Meal choice, side | Bringing what? |
| **Pass** | Family QR | Team QR | Player QR | Guest QR | Usually off |
| **Fee / Payment** | Family fee | Team fee | Entry, cart | Usually off | Usually off |
| **Contribution** | Sponsorship | Sponsor | Hole sponsor | Gift | Potluck dish |
| **Goal** | Dinner, $7,000 | Trophy | Hole 7 | Honeymoon fund | Dessert |
| **Update** | Lunch moved | Rain delay | Frost delay | Venue change | Time change |
| **Incident** | Lost child | Injury | Lightning | Vendor late | Rarely |
| **Audience** | Jain diet | Team A | Group 3 | Bride's side | Everyone |
