# Issue #24: Evaluate adopting Riverpod code generation (@riverpod) for providers

- **State:** open
- **Opened:** 2026-08-10 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/24

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

**This is an evaluation item, not a Work Item.** It has no parent Spec. If the answer is "adopt", it needs its own Spec via `act-interview` -> `act-create-spec` before any Work Items are cut.

## Question

Should CrewPoint adopt Riverpod code generation (`@riverpod` + `riverpod_generator`) for its providers, replacing the 36 hand-written `Notifier` / `NotifierProvider` declarations in `lib/app/core/providers.dart`?

## Why this is open

`riverpod_annotation` and `riverpod_generator` are declared in `pubspec.yaml` but entirely unused — zero `@riverpod` / `@Riverpod` annotations and zero imports across `lib/` and `test/`. Spec #16 requirement 16 removes them in Wave 1 of the dependency refresh.

That removal is a **scope decision, not a verdict on codegen**. Nobody ever evaluated codegen and rejected it; the project simply never adopted it, and `CLAUDE.md`'s "follow the existing style rather than introducing `@riverpod`" is a convention someone chose rather than a constraint. Removing unused packages and declining codegen are separate decisions that happened to be bundled.

## What the upstream guidance actually says

https://riverpod.dev/docs/concepts/about_code_generation:

- "When using Riverpod, code generation is completely optional. It is entirely possible to use Riverpod without."
- "At the same time, Riverpod embraces code generation and **recommends using it**."
- Qualified by: "if you are not already using code generation in your project, it is probably not worth it to start using it just for Riverpod."

**That qualifier does not apply here.** `build_runner` is already a mandatory step in this repo for `drift_dev` and `envied_generator` — a clean build writes 760 generated outputs. The usual cost objection is already paid, which puts CrewPoint in the category the docs lean toward.

Codegen is **not** deprecated and is actively developed: Riverpod 3.0 (September 2025) added `@mutation`, generic type parameters on generated providers, and always-const generated providers. What changed is the *justification* — codegen was once "the future" because Dart macros were coming, and the Dart team cancelled macros. So it is endorsed on its present merits rather than as a migration path to something else.

Hand-written `Notifier` is fully supported in Riverpod 3 and is not a legacy path, so there is no deadline pressure in either direction.

## What an evaluation should weigh

**For adopting**
- Officially recommended, and the "already using build_runner" precondition is met.
- Removes provider-declaration boilerplate and the manual choice of provider type.
- `family` parameters become ordinary function parameters instead of hand-rolled argument records.
- Refactor safety: renaming a provider function updates the generated symbol.

**Against adopting**
- ~36 providers to convert in a single composition-root file, each with existing tests to keep green.
- `lib/app/core/providers.dart` is deliberately hand-written as the documented composition root; codegen scatters declarations to their point of use, which is a real architectural change, not just syntax.
- Longer `build_runner` runs and more generated-file churn in review.
- Requires `riverpod_annotation` / `riverpod_generator` at `4.x`, so adoption starts with a major bump rather than the versions currently declared.
- The macro cancellation means the long-term trajectory is less certain than it was when codegen was first promoted.

## Constraints to check before deciding

- `riverpod_lint` (retained per Spec #16 requirement 14) lints both styles, so lint coverage is not an argument either way.
- Spec #16's `analyzer <9` ceiling (requirement 14/15, [L3]) is unaffected — the cap arrives via `riverpod_lint -> riverpod_analyzer_utils -> custom_lint_core` and via `custom_lint` directly, neither of which this decision touches.
- Verify `riverpod_generator` 4.x's `analyzer` constraint is compatible with that ceiling **before** committing to adoption; if it demands `analyzer >=9`, adoption collides head-on with the retained lint chain and that becomes the deciding factor.

## Sequencing

Do not fold this into the dependency refresh (#16). That Spec's design goal is attributable, individually revertible waves; a 36-provider rewrite inside one would destroy the attribution it exists to provide. Let Wave 1 remove the unused packages as specced — re-adding a package later is one `pubspec.yaml` line, so nothing here is foreclosed.

## Related

- Spec #16 requirement 16 (and its 2026-08-09 clarification note)
- Work Item #22 / PR #23 — where this came up

## Comments

### sookoonspace on 2026-08-10

**Deferred 2026-08-09.** Decision: proceed without Riverpod codegen for now; revisit deliberately if a concrete need appears rather than by default.

Wave 1 (#17) removes `riverpod_annotation` and `riverpod_generator` as specced. Nothing here is foreclosed — re-adding either is one `pubspec.yaml` line, and hand-written `Notifier` remains fully supported in Riverpod 3 rather than a legacy path, so there is no deadline pressure.

This issue stays open as the record of the open question and the analysis behind it. If it is ever picked up, check `riverpod_generator` 4.x's `analyzer` constraint first — if 4.x requires `analyzer >=9` it collides with the retained `custom_lint` / `riverpod_lint` chain (Spec #16 requirements 14/15), which would likely settle the question before the merits of codegen even come up.
