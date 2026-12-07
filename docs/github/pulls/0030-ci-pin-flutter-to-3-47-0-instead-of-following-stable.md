# Pull request #30: ci: pin Flutter to 3.47.0 instead of following stable

- **State:** merged
- **Opened:** 2026-08-15 by sookoonspace
- **Closed:** 2026-08-15
- **Merged:** 2026-08-15
- **Branch:** `chore/pin-ci-flutter-version`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/30

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Both `flutter.yml` and `web-build.yml` used `channel: stable` with no version, so CI silently followed every new Flutter release. Its analyzer and test runner could change under an open PR for reasons unrelated to that PR.

**This already happened.** During PR #28 (Wave 2), CI moved to Flutter 3.47.0 while local was on 3.44.8. The newer analyzer flagged three warnings in files the change never touched, and `flutter analyze` exits 1 on a warning — so Wave 2 failed a gate it had not broken, and `main` failed identically at the same moment. It cost a full debugging cycle to establish the wave wasn't at fault.

Spec #16 rests on per-wave attribution: a wave is reverted when its gate fails, so the gate must fail *only* for reasons belonging to that wave. An unpinned toolchain breaks that guarantee outright.

Pinned to **3.47.0** — the version local now runs and the version Waves 1 and 2 were verified against — so CI and developer machines agree. Bumping it becomes a deliberate change with its own gate rather than a surprise on an unrelated PR.

This matters most for **Wave 3** (#19), which upgrades the entire Firebase suite across all three platforms. An iOS failure there needs to be attributable to Firebase, not to an SDK that moved overnight.

No source or dependency changes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01M8VjrSCpnZYbpYLAF8X24g
