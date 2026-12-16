#!/usr/bin/env python3
"""Waits for a Codemagic build and takes its result, so the GitHub job that
started it shows whether iOS was released.

    TOKEN=... tool/wait_for_codemagic.py BUILD_ID

Exits 1 when the build failed, was cancelled, timed out or was skipped. A step
that failed inside a build that finished (the store page may) is shown as a
warning. A build whose state cannot be read is left running, with a warning:
it is not known to have failed.
"""

import json
import os
import sys
import time
import urllib.error
import urllib.request

API = "https://codemagic.io/api/v3/builds"
FAILED = ("failed", "canceled", "timeout", "skipped")
# Seconds between two questions, and how many unanswered ones are put up with.
PAUSE = 60
PATIENCE = 10


def ask(path: str) -> dict:
    request = urllib.request.Request(
        f"{API}/{path}",
        headers={"x-auth-token": os.environ["TOKEN"], "User-Agent": "release-ci"},
    )
    with urllib.request.urlopen(request, timeout=30) as reply:
        return json.load(reply)


def warn(message: str) -> None:
    print(f"::warning::{message}", flush=True)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as file:
            file.write(f"- Warning: {message}\n")


def main(build: str, pause: float = PAUSE) -> int:
    unanswered = 0
    last = None
    while True:
        try:
            status = ask(build)["data"]["status"]
            unanswered = 0
        except (OSError, KeyError, TypeError, ValueError) as error:
            unanswered += 1
            print(f"Codemagic did not say ({error}).", flush=True)
            if unanswered >= PATIENCE:
                warn("The Codemagic build's result could not be read: look at it there.")
                return 0
            time.sleep(pause)
            continue
        if status != last:
            print(f"Codemagic: {status}", flush=True)
            last = status
        if status == "finished" or status in FAILED:
            break
        time.sleep(pause)

    try:
        for step in ask(f"{build}/actions")["data"]:
            if step.get("status") == "failed":
                warn(f"Codemagic step failed: {step.get('name')}")
    except (OSError, KeyError, TypeError, ValueError, AttributeError) as error:
        print(f"The build's steps could not be read ({error}).", flush=True)

    if status in FAILED:
        print(f"::error::The Codemagic build ended {status}.", flush=True)
        return 1
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1]))
