#!/usr/bin/env python3
"""Keep a local copy of every GitHub issue and pull request in the repo.

Specs, work items, release notes and decisions live in GitHub issues and pull
request descriptions. The owner wants all of it saved in the project too, so
this script writes each one, with its comments, to
`docs/github/issues/NNNN-title.md` and `docs/github/pulls/NNNN-title.md`, and
an index at `docs/github/README.md`. Code diffs are not copied: git holds them.

Run it after opening, changing or closing an issue or pull request:

    python3 scripts/mirror_github.py

It needs the `gh` CLI signed in. Files are rewritten only when the content
changed, and a file whose issue or pull request no longer exists is kept.
"""
from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "github"
LIMIT = "5000"


def gh(*args: str) -> object:
    result = subprocess.run(["gh", *args], check=True, capture_output=True, text=True)
    return json.loads(result.stdout)


def slug(title: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")
    return s[:60].rstrip("-") or "untitled"


def day(stamp: str | None) -> str:
    return stamp[:10] if stamp else ""


def author(item: dict) -> str:
    who = item.get("author") or {}
    return who.get("login") or "unknown"


def comments_md(comments: list[dict]) -> str:
    if not comments:
        return ""
    parts = ["", "## Comments", ""]
    for c in comments:
        parts.append(f"### {author(c)} on {day(c.get('createdAt'))}")
        parts.append("")
        parts.append((c.get("body") or "").strip() or "_(empty)_")
        parts.append("")
    return "\n".join(parts)


def write(path: Path, text: str) -> bool:
    if path.exists() and path.read_text(encoding="utf-8") == text:
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")
    return True


def render(kind: str, item: dict, url: str) -> str:
    labels = ", ".join(l["name"] for l in item.get("labels") or []) or "none"
    lines = [
        f"# {kind} #{item['number']}: {item['title']}",
        "",
        f"- **State:** {item['state'].lower()}",
        f"- **Opened:** {day(item.get('createdAt'))} by {author(item)}",
    ]
    if item.get("closedAt"):
        lines.append(f"- **Closed:** {day(item['closedAt'])}")
    if item.get("mergedAt"):
        lines.append(f"- **Merged:** {day(item['mergedAt'])}")
    if item.get("headRefName"):
        lines.append(f"- **Branch:** `{item['headRefName']}`")
    lines += [
        f"- **Labels:** {labels}",
        f"- **Link:** {url}",
        "",
        "> Copy of the GitHub "
        + ("issue" if kind == "Issue" else "pull request")
        + ", made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.",
        "",
        "## Description",
        "",
        (item.get("body") or "").strip() or "_(no description)_",
    ]
    return "\n".join(lines) + "\n" + comments_md(item.get("comments") or [])


def mirror(kind: str, folder: str, items: list[dict], base: str) -> tuple[list[tuple], int]:
    rows, changed = [], 0
    for item in sorted(items, key=lambda i: i["number"]):
        name = f"{item['number']:04d}-{slug(item['title'])}.md"
        # A renamed issue keeps one file: drop the old name.
        for old in (OUT / folder).glob(f"{item['number']:04d}-*.md"):
            if old.name != name:
                old.unlink()
        url = f"{base}/{'issues' if kind == 'Issue' else 'pull'}/{item['number']}"
        if write(OUT / folder / name, render(kind, item, url)):
            changed += 1
        rows.append((item["number"], item["title"], item["state"].lower(), f"{folder}/{name}"))
    return rows, changed


def main() -> None:
    repo = gh("repo", "view", "--json", "url")["url"]
    issue_fields = "number,title,state,body,labels,author,createdAt,closedAt,comments"
    pr_fields = issue_fields + ",mergedAt,headRefName"
    issues = gh("issue", "list", "--state", "all", "--limit", LIMIT, "--json", issue_fields)
    pulls = gh("pr", "list", "--state", "all", "--limit", LIMIT, "--json", pr_fields)

    issue_rows, a = mirror("Issue", "issues", issues, repo)
    pull_rows, b = mirror("Pull request", "pulls", pulls, repo)

    def table(rows: list[tuple]) -> str:
        out = ["| # | Title | State |", "| --- | --- | --- |"]
        for n, title, state, path in sorted(rows, reverse=True):
            safe = title.replace("|", "\\|")
            out.append(f"| {n} | [{safe}]({path}) | {state} |")
        return "\n".join(out)

    index = "\n".join([
        "# GitHub issues and pull requests",
        "",
        "A local copy of every issue (specs, work items, bugs) and pull request",
        "(descriptions and comments, not code) in this repository's GitHub project,",
        "made by `scripts/mirror_github.py`. Rerun it after any change on GitHub.",
        "",
        f"## Issues ({len(issue_rows)})",
        "",
        table(issue_rows),
        "",
        f"## Pull requests ({len(pull_rows)})",
        "",
        table(pull_rows),
        "",
    ])
    write(OUT / "README.md", index)
    print(f"{len(issue_rows)} issues ({a} changed), {len(pull_rows)} pull requests ({b} changed)")


if __name__ == "__main__":
    main()
