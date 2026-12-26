# Recitation timing

Makes the three data files that tell the player where to stop and start in the reciters' recordings (D-251). The
recordings are not changed. Run it on the maker's machine; nothing here ships.

| Script | Writes (`lib/features/recitation/data/`) | Downloads | Time on 16 CPU cores |
|---|---|---|---|
| `late_cuts.py` | `late_cuts.dart`: ayah files that end with the start of the next ayah | every ayah file, twice over in parts | several hours |
| `basmalas.py` | `opening_basmalas.dart`: where the basmala ends in a first ayah's file | 112 files | minutes |
| `surah_starts.py` | `timing_fixes.dart`: ayah starts of the surah recordings | every surah recording | about 2 hours |

```sh
python3 -m venv /tmp/timing && . /tmp/timing/bin/activate
pip install -r tool/recitation_timing/requirements.txt    # and ffmpeg on the PATH
python3 tool/recitation_timing/late_cuts.py all
python3 tool/recitation_timing/basmalas.py all
python3 tool/recitation_timing/surah_starts.py all
```

Each stage keeps what it found in `--work` (default `~/.cache/mre_quran_recitation`), so a stopped run resumes.
**Delete that folder when a recording changes,** or its old measurements are used again.

- `common.py` reads the reciters, the addresses and the ayah numbering from the app's own sources.
- `speech.py` is Meta's MMS_FA model (weights CC BY-NC 4.0, downloaded into `--work`). It aligns the Mushaf text with
  the sound. It does not judge tajweed and it can be wrong: a change needs a second reading to agree, and what stays
  unsure is left as it is (`docs/PLAN.md` §11).
- The code around the data in those three Dart files is written by hand; the scripts replace the data only.
