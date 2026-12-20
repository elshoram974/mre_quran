#!/usr/bin/env python3
"""Builds assets/quran/svg/<edition>_index.json: where each file lies inside a
reading's two release archives.

The app downloads a whole reading in parts of those archives (D-110). With the
list bundled it can plan the parts, and hand them to the system downloader,
with no connection: the system then fetches them when there is one (D-173).

Usage:
  python3 tool/build_svg_index.py [--archives DIR] [EDITION ...]

With no edition, every manifest in assets/quran/svg. Each archive is taken
from DIR when it holds one of that name, else downloaded from the manifest's
address, and is used only when its size and SHA-256 are the manifest's. The
list is keyed by that SHA-256, so it is never applied to other bytes.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import tempfile
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ASSETS = Path("assets/quran/svg")


def checked(archive: dict, given: Path | None, work: Path) -> Path:
    """The file of [archive], proven to be the one its manifest names."""
    path = given / archive["name"] if given else None
    if path is None or not path.is_file():
        path = work / archive["name"]
        urllib.request.urlretrieve(archive["url"], path)
    digest = hashlib.sha256()
    with path.open("rb") as file:
        while chunk := file.read(1 << 20):
            digest.update(chunk)
    if (path.stat().st_size, digest.hexdigest()) != (
        archive["bytes"],
        archive["sha256"],
    ):
        raise SystemExit(f"{archive['name']}: not the manifest's archive")
    return path


def entries(path: Path) -> list[list]:
    """Each file of [path] as ZipRanges keeps it: name, where its header
    begins, where the next one begins, its packed size and its compression."""
    with zipfile.ZipFile(path) as bundle:
        files = sorted(bundle.infolist(), key=lambda info: info.header_offset)
        directory = bundle.start_dir
    ends = [info.header_offset for info in files[1:]] + [directory]
    return [
        [
            info.filename,
            info.header_offset,
            end,
            info.compress_size,
            info.compress_type,
        ]
        for info, end in zip(files, ends)
    ]


def build(manifest_path: Path, given: Path | None) -> str:
    manifest = json.loads(manifest_path.read_text())
    with tempfile.TemporaryDirectory() as work:
        index = {
            archive["sha256"]: entries(checked(archive, given, Path(work)))
            for archive in manifest["archives"]
        }
    out = manifest_path.with_name(
        manifest_path.name.replace("_manifest", "_index")
    )
    content = json.dumps(index, separators=(",", ":"))
    out.write_text(content + "\n")
    # Of the content, however an editor lays the file out: recorded in
    # docs/QURAN_SOURCES.md and checked by a test.
    digest = hashlib.sha256(content.encode()).hexdigest()
    return f"{out}: {out.stat().st_size} bytes, content sha256 {digest}"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--archives", type=Path)
    parser.add_argument("editions", nargs="*")
    arguments = parser.parse_args()
    manifests = [
        ASSETS / f"{edition.replace('-', '_')}_manifest.json"
        for edition in arguments.editions
    ] or sorted(ASSETS.glob("*_manifest.json"))
    with ThreadPoolExecutor(len(manifests)) as pool:
        for line in pool.map(
            lambda manifest: build(manifest, arguments.archives), manifests
        ):
            print(line, flush=True)


if __name__ == "__main__":
    main()
