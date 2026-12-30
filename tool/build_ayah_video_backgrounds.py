#!/usr/bin/env python3
"""Brings the ayah video backgrounds of `mre_quran_global` into the app (D-271).

    python3 tool/build_ayah_video_backgrounds.py [<the mre_quran_global folder>]

It writes `assets/ayah_video/backgrounds.json` (each background's section, length, size and SHA-256), a small still of
every one, and the few loops of SHIPPED, which work with no network. The rest are downloaded when they are chosen.
Sources and rights are in the README beside the originals.
"""

import collections
import hashlib
import json
import pathlib
import shutil
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHIPPED = ['cloud_sea', 'canyon_sunrise', 'shore', 'clouds', 'lightning', 'stars', 'snow_valley', 'valley_dusk']


def main():
    source = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ROOT.parent / 'mre_quran_global') / 'backgrounds'
    target = ROOT / 'assets/ayah_video'
    for folder in ('stills', 'loops'):
        shutil.rmtree(target / folder, ignore_errors=True)
        (target / folder).mkdir(parents=True)
    rows = []
    items = json.loads((source / 'catalogue.json').read_text())['backgrounds']
    # The host files two films each under two names; the app needs one id for one film (D-298).
    reused = {i for i, n in collections.Counter(item['id'] for item in items).items() if n > 1}
    for item in items:
        if item['id'] in reused and item['category'] == 'majesty':
            item['id'] = f"majesty_{item['id']}"
        video = source / item['video']
        assert hashlib.sha256(video.read_bytes()).hexdigest() == item['sha256'], item['id']
        still = Image.open(source / item['poster']).convert('RGB')
        still.resize((270, 480), Image.LANCZOS).save(target / f"stills/{item['id']}.webp", quality=62, method=6)
        shipped = item['id'] in SHIPPED
        if shipped:
            shutil.copy(video, target / f"loops/{item['id']}.mp4")
        rows.append(
            {
                'id': item['id'],
                'section': item['category'],
                'path': f"backgrounds/{item['video']}",
                'bytes': item['bytes'],
                'sha256': item['sha256'],
                'seconds': item['seconds'],
                'shipped': shipped,
            }
        )
    assert len({r['id'] for r in rows}) == len(rows), 'an id names two films'
    assert {r['id'] for r in rows} >= set(SHIPPED)
    (target / 'backgrounds.json').write_text('[\n' + ',\n'.join(json.dumps(r) for r in rows) + '\n]\n')
    print(len(rows), 'backgrounds', sum(f.stat().st_size for f in target.rglob('*') if f.is_file()) // 1024, 'KB')


if __name__ == '__main__':
    main()
