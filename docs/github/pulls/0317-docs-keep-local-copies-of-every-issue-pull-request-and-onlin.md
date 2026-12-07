# Pull request #317: docs: keep local copies of every issue, pull request and online doc

- **State:** merged
- **Opened:** 2026-12-07 by sookoonspace
- **Closed:** 2026-12-07
- **Merged:** 2026-12-07
- **Branch:** `docs/local-copies`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/317

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

The owner asked for every document and work item to be saved in the project, past and future.

- `scripts/mirror_github.py` copies every GitHub issue (specs, work items, bugs) and pull request (description and comments, not code) to `docs/github/issues/` and `docs/github/pulls/`, with an index at `docs/github/README.md`. Now: 108 issues and 208 pull requests. Rerun it after any change on GitHub.
- `docs/online/README.md` lists every online CrewPoint document with its local copy, and adds a copy of the Wave 1 boot smoke checklist page. "Where We Stand", the design refresh mockups and "What CrewPoint Can Do" already had copies.
- CLAUDE.md says to keep both up to date.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
