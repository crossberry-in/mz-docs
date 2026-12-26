#!/usr/bin/env python3
"""Build a static activity/health API for the Mozhi documentation site."""
from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "public" / "api"
# The documentation repository (renamed from crossberry-in/mozhi-doc).
SOURCES = ("crossberry-in/mz-docs",)
LIMIT = 15


def get_commits(repository: str) -> list[dict]:
    url = f"https://api.github.com/repos/{repository}/commits?per_page={LIMIT}"
    headers = {
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": "Mozhi-Docs-Activity",
    }
    # Authenticate when a token is provided (the deploy workflow injects
    # MOZHI_READ_TOKEN): unauthenticated /commits calls rate-limit quickly
    # on shared runners, which failed the whole build.
    token = os.environ.get("MOZHI_READ_TOKEN", "").strip()
    if token:
        headers["Authorization"] = f"Bearer {token}"
    request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request, timeout=20) as response:
        payload = json.load(response)

    result = []
    for entry in payload:
        commit = entry.get("commit") or {}
        author = commit.get("author") or {}
        account = entry.get("author") or {}
        result.append({
            "sha": entry.get("sha", ""),
            "short_sha": (entry.get("sha") or "")[:7],
            "message": (commit.get("message") or "").splitlines()[0][:240],
            "author": (account.get("login") or author.get("name") or "Contributor")[:80],
            "committed_at": author.get("date"),
            "url": entry.get("html_url"),
            "repository": repository,
        })
    return result


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    items: list[dict] = []
    errors: list[str] = []
    for repository in SOURCES:
        try:
            items.extend(get_commits(repository))
        except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError, ValueError) as exc:
            code = getattr(exc, "code", None)
            reason = f"HTTP {code}" if code else type(exc).__name__
            errors.append(f"{repository}: {reason}")

    if not items:
        print("No repository activity could be retrieved: " + "; ".join(errors), file=sys.stderr)
        return 1

    items.sort(key=lambda item: item.get("committed_at") or "", reverse=True)
    generated_at = datetime.now(timezone.utc).isoformat()
    feed = {
        "ok": True,
        "generated_at": generated_at,
        "repositories": list(SOURCES),
        "items": items[:24],
        "partial": bool(errors),
        "warnings": errors,
    }
    health = {
        "ok": not errors,
        "service": "mozhi-docs-activity",
        "runtime": "Python / GitHub Actions",
        "generated_at": generated_at,
        "sources_checked": len(SOURCES),
        "sources_available": len(SOURCES) - len(errors),
        "partial": bool(errors),
    }

    (OUT / "activity.json").write_text(
        json.dumps(feed, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    (OUT / "health.json").write_text(
        json.dumps(health, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Generated {len(feed['items'])} activity entries; {health['sources_available']}/{len(SOURCES)} repositories available.")
    if errors:
        print("Warnings: " + "; ".join(errors))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
