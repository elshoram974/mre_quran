#!/usr/bin/env python3
"""Lists the tests of what changed, so CI runs those and not the whole suite.

    python3 tool/affected_tests.py                 since the previous version
    python3 tool/affected_tests.py --base main     since another commit
    python3 tool/affected_tests.py --run           and runs them
    python3 tool/affected_tests.py --since-ci      since CI's tests last passed

Prints one test file a line, `ALL` when every test must run, or nothing when no
test is touched. A test is picked when:

- it is a test of the feature a changed file is in (`lib/features/x` or
  `lib/core/x` goes with `test/features/x` or `test/core/x`), or is named after
  that file;
- a changed file has no such test: it imports the file, or imports what does;
- it changed itself, or a helper it uses did;
- it reads the sources (`Directory('lib')`) and any Dart file under lib changed;
- it names a changed file or its folder (assets, manifests, store pages);
- a text it shows changed: the files that use a changed ARB key count as changed.

Every test runs when the dependencies changed (pubspec.lock). A test of one
feature that another's change breaks is not picked: `--all` runs everything.
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PACKAGE = "package:mre_quran/"
GENERATED = "lib/l10n/generated/"
DIRECTIVE = re.compile(r"^\s*(?:import|export|part)\s[^;]*;", re.MULTILINE)
QUOTED = re.compile(r"""['"]([^'"]+\.dart)['"]""")
READS_SOURCES = re.compile(r"""(?:Directory|File)\(\s*['"]lib\b""")


def git(*args: str) -> str:
    done = subprocess.run(
        ["git", *args], cwd=ROOT, capture_output=True, text=True, check=True
    )
    return done.stdout


def previous_version() -> str | None:
    """The commit that set the version before the current one."""
    commits = git("log", "--format=%H", "-G^version:", "--", "pubspec.yaml").split()
    return commits[1] if len(commits) > 1 else None


def last_tested() -> str | None:
    """On CI: the newest commit of this branch whose «Tests» step passed. A run
    that skipped the tests, or failed them, does not count; one whose later
    upload failed does."""

    def gh(*args: str) -> str:
        done = subprocess.run(
            ["gh", *args], cwd=ROOT, capture_output=True, text=True, check=True
        )
        return done.stdout

    try:
        runs = json.loads(
            gh(
                "run", "list", "--workflow", "release.yml",
                "--branch", os.environ.get("GITHUB_REF_NAME", "main"),
                "--limit", "30", "--json", "databaseId,headSha",
            )
        )
        for run in runs:
            jobs = json.loads(
                gh(
                    "api",
                    f"repos/{os.environ['GITHUB_REPOSITORY']}"
                    f"/actions/runs/{run['databaseId']}/jobs",
                )
            )["jobs"]
            if any(
                step["name"] == "Tests" and step["conclusion"] == "success"
                for job in jobs
                for step in job.get("steps", [])
            ):
                # Rewritten since: not a commit to compare with.
                git("cat-file", "-e", run["headSha"] + "^{commit}")
                return run["headSha"]
    except (OSError, KeyError, ValueError, subprocess.CalledProcessError) as error:
        print(f"The last tested commit is unknown: {error}", file=sys.stderr)
    return None


def changed_files(base: str) -> set[str]:
    """What differs from [base], uncommitted and new files included."""
    changed = git("diff", "--name-only", "--no-renames", base).split("\n")
    changed += git("ls-files", "--others", "--exclude-standard").split("\n")
    return {path for path in changed if path}


def read(path: str) -> str:
    file = ROOT / path
    try:
        return file.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return ""


def imports(path: str) -> set[str]:
    found = set()
    for directive in DIRECTIVE.findall(read(path)):
        for target in QUOTED.findall(directive):
            if target.startswith(PACKAGE):
                found.add("lib/" + target[len(PACKAGE) :])
            elif not target.startswith(("package:", "dart:")):
                joined = os.path.normpath(os.path.join(os.path.dirname(path), target))
                found.add(joined.replace(os.sep, "/"))
    return found


def reach(test: str) -> tuple[set[str], set[str]]:
    """What [test] imports, itself or through its helpers: the files of test/
    it is made of, and the files of lib/ they use."""
    helpers = {test}
    used: set[str] = set()
    waiting = [test]
    while waiting:
        for target in imports(waiting.pop()):
            if target.startswith("lib/"):
                used.add(target)
            elif target not in helpers:
                helpers.add(target)
                waiting.append(target)
    return helpers, used


def area(path: str) -> str | None:
    """The test folder that goes with a file of lib/, when it has one."""
    parts = path.split("/")
    if len(parts) > 3 and parts[:2] in (["lib", "features"], ["lib", "core"]):
        return f"test/{parts[1]}/{parts[2]}/"
    if len(parts) > 2 and parts[:2] == ["lib", "app"]:
        return "test/app/"
    return None


def testers(path: str, reached: dict[str, tuple[set[str], set[str]]]) -> set[str]:
    """The tests that use [path], or else those that use what imports it."""
    direct = {test for test, (_, used) in reached.items() if path in used}
    if direct:
        return direct
    above = {
        file.relative_to(ROOT).as_posix()
        for file in (ROOT / "lib").rglob("*.dart")
        if path in imports(file.relative_to(ROOT).as_posix())
    }
    return {test for test, (_, used) in reached.items() if used & above}


def arb_keys_changed(base: str, changed: set[str]) -> set[str]:
    keys: set[str] = set()
    for path in changed:
        if not path.endswith(".arb"):
            continue
        try:
            before = json.loads(git("show", f"{base}:{path}"))
        except (subprocess.CalledProcessError, json.JSONDecodeError):
            before = {}
        after = json.loads(read(path) or "{}")
        keys |= {
            key.lstrip("@")
            for key in before.keys() | after.keys()
            if before.get(key) != after.get(key) and not key.startswith("@@")
        }
    return keys


def users_of(keys: set[str]) -> set[str]:
    if not keys:
        return set()
    use = re.compile(r"\.(?:" + "|".join(map(re.escape, sorted(keys))) + r")\b")
    return {
        path.relative_to(ROOT).as_posix()
        for path in (ROOT / "lib").rglob("*.dart")
        if not path.relative_to(ROOT).as_posix().startswith(GENERATED)
        and use.search(path.read_text(encoding="utf-8"))
    }


def mentions(source: str, path: str) -> bool:
    """Whether [source] names [path] or the folder it is in."""
    folder = os.path.dirname(path)
    return path in source or (folder.count("/") > 0 and folder in source)


def affected(base: str) -> list[str] | None:
    """The tests to run, or None for all of them."""
    changed = changed_files(base)
    if "pubspec.lock" in changed:
        return None
    tests = sorted(
        path.relative_to(ROOT).as_posix()
        for path in (ROOT / "test").rglob("*_test.dart")
    )
    dart = {
        path
        for path in changed
        if path.endswith(".dart") and not path.startswith(GENERATED)
    }
    dart |= users_of(arb_keys_changed(base, changed))
    others = {
        path
        for path in changed
        if not path.endswith((".dart", ".arb", ".md"))
        and path not in ("pubspec.yaml", "pubspec.lock")
    }
    lib_changed = {path for path in dart if path.startswith("lib/")}
    reached = {test: reach(test) for test in tests}

    own: set[str] = set()
    for path in lib_changed:
        folder = area(path)
        name = "/" + pathlib.PurePosixPath(path).stem + "_test.dart"
        beside = {
            test
            for test in tests
            if test.endswith(name) or (folder and test.startswith(folder))
        }
        own |= beside or testers(path, reached)

    chosen = []
    for test, (helpers, _) in reached.items():
        sources = [read(path) for path in helpers]
        if (
            test in own
            or helpers & dart
            or (lib_changed and any(READS_SOURCES.search(s) for s in sources))
            or any(mentions(s, path) for s in sources for path in others)
            or any(
                path.endswith("flutter_test_config.dart")
                and test.startswith(os.path.dirname(path) + "/")
                for path in dart
            )
        ):
            chosen.append(test)
    return chosen


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--base", help="the commit to compare with")
    parser.add_argument("--all", action="store_true", help="every test")
    parser.add_argument(
        "--since-ci", action="store_true", help="since CI's tests last passed"
    )
    parser.add_argument("--run", action="store_true", help="run what is listed")
    args, flutter_args = parser.parse_known_args()

    base = args.base or (last_tested() if args.since_ci else None)
    base = base or previous_version()
    chosen = None if args.all or not base else affected(base)

    total = sum(1 for _ in (ROOT / "test").rglob("*_test.dart"))
    count = total if chosen is None else len(chosen)
    print(f"{count} of {total} test files, since {base or 'the start'}", file=sys.stderr)

    if not args.run:
        print("ALL" if chosen is None else "\n".join(chosen))
        return 0
    if chosen == []:
        return 0
    command = ["flutter", "test", *flutter_args, *(chosen or [])]
    code = subprocess.run(command, cwd=ROOT).returncode
    # 79: the files picked hold only tests the tags leave out (goldens on CI).
    return 0 if code == 79 and chosen else code


if __name__ == "__main__":
    sys.exit(main())
