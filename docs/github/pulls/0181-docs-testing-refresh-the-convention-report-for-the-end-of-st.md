# Pull request #181: docs(testing): refresh the convention report for the end of Stage 1

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `docs/stage-1-test-report`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/181

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #95: "`CONVENTION_TEST_REPORT_v3.md` is updated as scenarios turn green, with VENDOR rows marked as platform requirements", and "`CLAUDE.md` matches what was built".

- **Generator** (`test_acceptance/generate_report.py`): reads statuses and gaps from `fixtures/scenarios.json`, which has been kept by hand since Nov 3, instead of its own stale table. It no longer overwrites that file, and still refuses to write a status the acceptance results contradict (PASS with failures, FAIL without, NOT BUILT or PLATFORM with passes, or a finished scenario not marked PASS).
- **Records:**
  - The 61 VENDOR rows become PLATFORM, each naming the stage that builds it (L6).
  - H-05, H-06, X-01, X-02, X-03, X-05, X-06 and Z-04 were finished and green in CI, but still recorded as NOT BUILT or PARTIAL. They are now PASS.
  - Stale gaps fixed for K-03, H-04, X-04, A-04 and the J rows.
  - The L-01 and L-02 records no longer name a personal test account.
- **Report:** run of Nov 17 at the end of Stage 1. 30 pass (2 on Nov 3), 14 partial, 1 fail, 47 not built, 61 platform, 4 not run. The inventory, priorities, top gaps and testability gaps are rewritten for today, and each open row names its next stage.
- **CLAUDE.md:** the web build script, the billing-check workflow, the scenario record and report, the callable export check, and the role matrix.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
