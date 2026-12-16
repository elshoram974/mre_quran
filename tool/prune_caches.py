#!/usr/bin/env python3
"""Deletes the GitHub Actions caches that newer ones replaced.

GitHub keeps every version of a cache (each Flutter, Gradle and Shorebird one)
until the repository's 10 GB are full. Kept here: the newest of each kind on
each branch. A pull request's caches go too; only that pull request reads them.

    python3 tool/prune_caches.py [--dry-run]

Needs `gh`, signed in (CI passes it GH_TOKEN with `actions: write`).
"""

from __future__ import annotations

import json
import re
import subprocess
import sys

# What differs between two versions of one cache: hashes and version numbers.
VERSIONED = re.compile(r"[0-9a-f]{12,}|\d+(?:\.\d+)+")


def superseded(caches: list[dict]) -> list[dict]:
    """The caches to delete."""
    kept: set[tuple[str, str]] = set()
    old = []
    for cache in sorted(caches, key=lambda c: c["createdAt"], reverse=True):
        kind = (cache["ref"], VERSIONED.sub("*", cache["key"]))
        if cache["ref"].startswith("refs/pull/") or kind in kept:
            old.append(cache)
        else:
            kept.add(kind)
    return old


def gh(*args: str) -> str:
    done = subprocess.run(["gh", *args], capture_output=True, text=True, check=True)
    return done.stdout


def main() -> int:
    fields = "id,key,ref,createdAt,sizeInBytes"
    caches = json.loads(gh("cache", "list", "--limit", "1000", "--json", fields))
    old = superseded(caches)
    for cache in old:
        print(f"{cache['sizeInBytes'] / 1e6:7.0f} MB  {cache['ref']}  {cache['key']}")
        if "--dry-run" not in sys.argv:
            gh("cache", "delete", str(cache["id"]))
    left = sum(c["sizeInBytes"] for c in caches) - sum(c["sizeInBytes"] for c in old)
    print(f"{len(old)} of {len(caches)} caches replaced; {left / 1e9:.1f} GB kept.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
