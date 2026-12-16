#!/usr/bin/env python3
"""Builds the classical tafsirs the app downloads, one file a surah.

Source: Quranpedia (الموسوعة القرآنية, https://quranpedia.net), its dumps
tafsir-book-<id>.json.gz, under the Quranpedia data licence (version
2026-12-12, https://quranpedia.net/dumps/LICENSE.md): free to use inside apps;
republishing the data as a dataset needs a credit with a link and the dump's
version. The classical works are public; the modern editors' introductions and
footnotes are not, so they are taken out. See docs/QURAN_SOURCES.md.

The dumps are downloaded once into --cache and must match their SHA-256. The
words of each tafsir are kept as they are; what goes is the markup, the
editors' footnotes with their numbers, the front matter the dumps hang on the
last ayah, and stray manuscript folio marks. A passage that explains several
ayahs is stored once. An ayah a source says nothing under takes the passage of
the ayah beside it only when that passage quotes it.

Output, under --out (the mre_quran_global folder):
  tafsir/<book>/<surah>.json.gz
    {"texts": [...], "ayahs": [index or -1, one for each ayah]}
and, in this repository, assets/quran/tafsir/books.json: each book's details,
version and the size and SHA-256 of each surah's file.

Run from the repository root:

  python3 tool/build_tafsir_books.py --cache <folder> --out ../mre_quran_global
"""

import argparse
import gzip
import hashlib
import html
import json
import pathlib
import re
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
CATALOG = ROOT / "assets/quran/tafsir/books.json"
QURAN = ROOT / "assets/quran/quran-simple-clean.txt"
DUMP = "https://quranpedia.net/dumps/tafsir-book-{}.json.gz"

# first_page: the printed page the tafsir itself starts on; what the dump holds
# from earlier pages of the first volume is front matter. inherit: whether the
# book comments several ayahs under one, so an ayah with nothing of its own may
# take its neighbour's passage.
BOOKS = [
    {
        "id": "tabari",
        "marks": "()",
        "quranpedia": 4,
        "sha256": "ea7132febfe16c40247388ca37716aee05e1d320f6c470f70f784c2f2051b966",
        "firstPage": 114,
        "inherit": True,
        "name": "الطبري",
        "title": "جامع البيان في تأويل آي القرآن",
        "author": "أبو جعفر محمد بن جرير الطبري (ت 310هـ)",
        "edition": "تحقيق أحمد شاكر، مؤسسة الرسالة، الطبعة الأولى 1420هـ - 2000م",
    },
    {
        "id": "ibn_kathir",
        "marks": "()",
        "quranpedia": 136,
        "sha256": "26749df050617a92fb12e871395dcf1228a475e008d29035d71e61f75ed4f230",
        "firstPage": 101,
        "inherit": True,
        "name": "ابن كثير",
        "title": "تفسير القرآن العظيم",
        "author": "أبو الفداء إسماعيل بن عمر بن كثير (ت 774هـ)",
        "edition": "تحقيق سامي سلامة، دار طيبة، الطبعة الثانية 1420هـ",
    },
    {
        "id": "baghawi",
        "marks": "()",
        "quranpedia": 2,
        "sha256": "cdf2680094d6f11a80388e6b5bd44053644c2c95f3e739662e1ddda6dc0a511c",
        "firstPage": 49,
        "inherit": True,
        "name": "البغوي",
        "title": "معالم التنزيل",
        "author": "أبو محمد الحسين بن مسعود البغوي (ت 516هـ)",
        "edition": "تحقيق محمد عبد الله النمر وآخرين، دار طيبة، الطبعة الرابعة 1417هـ",
    },
    {
        "id": "qurtubi",
        "marks": "«»",
        "quranpedia": 366,
        "sha256": "46b315b242c6255df66b4fcab7be015800b49e86f9afe57ed5584addef913014",
        "firstPage": 91,
        "inherit": True,
        "name": "القرطبي",
        "title": "الجامع لأحكام القرآن",
        "author": "أبو عبد الله محمد بن أحمد القرطبي (ت 671هـ)",
        "edition": "تحقيق أحمد البردوني وإبراهيم أطفيش، دار الكتب المصرية، الطبعة الثانية 1384هـ",
    },
    {
        "id": "jalalayn",
        "marks": "()",
        "quranpedia": 272,
        "sha256": "20be5cc194f0a53d3d7f48d51a21541a6fe68b36b299936876183f4f017af3e4",
        "firstPage": 2,
        # One short gloss an ayah: a neighbour's would mislead.
        "inherit": False,
        "name": "الجلالين",
        "title": "تفسير الجلالين",
        "author": "جلال الدين المحلي (ت 864هـ) وجلال الدين السيوطي (ت 911هـ)",
        "edition": "دار الحديث، القاهرة، الطبعة الأولى 1422هـ - 2001م",
    },
]

DIGITS = "0-9٠-٩"
NOTES = re.compile(r"<div class=['\"]foot-notes['\"]>(.*?)</div>", re.S)
NOTE_LINK = re.compile(r"<a class=['\"]foot-note[^>]*>.*?</a>", re.S)
# A note starts a line; some are wrapped in formatting tags.
NOTE_NUMBER = re.compile(rf"(?:^|<br\s*/?>)(?:\s|<[^>]+>)*[(«]([{DIGITS}]+)[)»]")
AYAH = re.compile(r"<span class=['\"]book-ayah[^>]*>(.*?)</span>", re.S)
# Quoted ayahs, whose numbers are not footnote markers. The last two are quotes
# cut in two by a page's end.
QUOTE = re.compile(
    r"(<span class=['\"]book-ayah[^>]*>.*?</span>|\{[^{}]*\}|﴿[^﴿﴾]*﴾"
    r"|\{[^{}]*$|^[^{}]*\})",
    re.S,
)
BREAK = re.compile(r"<br\s*/?>|</?p[^>]*>|</?h\d[^>]*>|<hr[^>]*>|</?table[^>]*>|</?div[^>]*>")
FOLIO = re.compile(rf"(?<=\s)[{DIGITS}]{{1,3}}\s?/?\s?[أب](?=\s)")
STRAY = re.compile(rf"(?:\n[{DIGITS}\s.\-]+)+$")
SHARED = re.compile(rf"نص مكرر لاشتراكه مع الآية\s*[{DIGITS}]+\s*:?")


def is_front(item, first_page):
    """Whether a dump's passage is the book's front matter, not the tafsir."""
    part, page = str(item.get("part")), item.get("page")
    if not part.isdigit() or part == "0":
        return True
    return part == "1" and page is not None and int(page) < first_page


def footnotes(sources):
    """The numbers of the footnotes under a passage's pages."""
    return {
        number
        for source in sources
        for note in NOTES.finditer(source.replace("\r", " ").replace("\n", " "))
        for number in NOTE_NUMBER.findall(note.group(1).strip())
    }


def clean(source, marks, numbers):
    """The words of one printed page's passage, with quoted ayahs marked.

    [marks] are the brackets the book puts a footnote's number in, and
    [numbers] the footnotes of the passage's pages: a note may stand under the
    page after the words it explains.
    """
    text = source.replace("\r", " ").replace("\n", " ")
    text = NOTES.sub(" ", text)
    text = NOTE_LINK.sub("", text)
    if numbers:
        opening, closing = (re.escape(mark) for mark in marks)
        marker = re.compile(rf"\s?{opening}(?:{'|'.join(numbers)}){closing}")
        # A quoted ayah keeps its own numbers: split() leaves the quotes at
        # the odd places.
        pieces = QUOTE.split(text)
        for index in range(0, len(pieces), 2):
            pieces[index] = marker.sub("", pieces[index])
        text = "".join(pieces)
    # A verse of poetry is a row of two halves.
    text = re.sub(r"</td>\s*<td[^>]*>", " … ", text)
    text = re.sub(r"<tr[^>]*>", "\n", text)
    text = BREAK.sub("\n", text)
    text = AYAH.sub("\x01\\1\x02", text)
    text = re.sub(r"<[^>]+>", "", text)
    text = html.unescape(text)
    text = text.replace("\x01", "<span class='aya'>").replace("\x02", "</span>")
    text = SHARED.sub("", text)
    text = FOLIO.sub("", f" {text} ")
    text = re.sub(r"[^\S\n]+", " ", text)
    text = re.sub(r" ?\n[ \n]*", "\n", text)
    # A line of nothing but a number is a page's stray heading.
    return STRAY.sub("", text.strip()).strip()


def letters(text):
    """Bare Arabic letters, to find an ayah's words in a passage."""
    text = re.sub(r"<[^>]+>", " ", text)
    text = re.sub(r"[ً-ٰٟۖ-ۭـ]", "", text)
    for pattern, letter in (("[أإآٱ]", "ا"), ("ى", "ي"), ("ة", "ه"), ("[ؤئء]", "")):
        text = re.sub(pattern, letter, text)
    text = re.sub(r"[^ء-ي]+", " ", text)
    # The Mushaf's own spellings and the usual ones differ in their alefs.
    return " ".join(word.replace("ا", "") for word in text.split())


def quran():
    """The words of every ayah, by surah."""
    surahs = {}
    for line in QURAN.read_text(encoding="utf-8").splitlines():
        parts = line.split("|")
        if len(parts) != 3:
            continue
        surahs.setdefault(int(parts[0]), []).append(parts[2])
    # The file writes the basmala ahead of a surah's first ayah.
    basmala = surahs[1][0]
    for surah, ayahs in surahs.items():
        if surah != 1 and ayahs[0].startswith(basmala + " "):
            ayahs[0] = ayahs[0][len(basmala) + 1 :]
    return surahs


def quotes(passage, ayah):
    """Whether [passage] quotes the start of [ayah]."""
    words = letters(ayah).split()[:3]
    return bool(words) and " ".join(words) in letters(passage)


def dump(book, cache):
    """The book's dump, fetched once into [cache] and checked."""
    path = cache / f"tafsir-book-{book['quranpedia']}.json.gz"
    if not path.exists():
        urllib.request.urlretrieve(DUMP.format(book["quranpedia"]), path)
    data = path.read_bytes()
    actual = hashlib.sha256(data).hexdigest()
    if actual != book["sha256"]:
        raise SystemExit(f"{path.name}: SHA-256 {actual}, not {book['sha256']}")
    return json.loads(gzip.decompress(data).decode("utf-8"))


def build(book, data, surahs, out):
    """Writes the book's files; returns its catalogue entry."""
    passages = {}
    for entry in data["ayahs"]:
        pages = [
            item["text"]
            for item in entry["content"]
            if not is_front(item, book["firstPage"])
        ]
        numbers = footnotes(pages)
        text = ""
        for source in pages:
            page = clean(source, book["marks"], numbers)
            if page:
                text = f"{text} {page}" if text else page
        if text:
            passages[(entry["surah"], entry["ayah"])] = text

    files, silent = [], 0
    for surah in sorted(surahs):
        ayahs = surahs[surah]
        own = [passages.get((surah, n + 1)) for n in range(len(ayahs))]
        if book["inherit"]:
            # Under the ayah before first, as a group is usually begun there.
            for index, text in enumerate(own):
                if text is None and index and own[index - 1]:
                    if quotes(own[index - 1], ayahs[index]):
                        own[index] = own[index - 1]
            for index in range(len(own) - 2, -1, -1):
                if own[index] is None and own[index + 1]:
                    if quotes(own[index + 1], ayahs[index]):
                        own[index] = own[index + 1]
        texts, of = [], []
        for text in own:
            if text is None:
                of.append(-1)
                silent += 1
                continue
            if text not in texts:
                texts.append(text)
            of.append(texts.index(text))
        raw = json.dumps(
            {"texts": texts, "ayahs": of}, ensure_ascii=False, separators=(",", ":")
        ).encode("utf-8")
        packed = gzip.compress(raw, 9, mtime=0)
        path = out / "tafsir" / book["id"] / f"{surah}.json.gz"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(packed)
        files.append([len(packed), hashlib.sha256(packed).hexdigest()])

    total = sum(size for size, _ in files)
    print(f"{book['id']}: {total / 1e6:.1f} MB, {silent} ayahs with no passage")
    return {
        key: book[key]
        for key in ("id", "name", "title", "author", "edition", "quranpedia")
    } | {"version": data["license"]["version"], "files": files}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache", required=True, type=pathlib.Path)
    parser.add_argument("--out", required=True, type=pathlib.Path)
    options = parser.parse_args()
    options.cache.mkdir(parents=True, exist_ok=True)
    surahs = quran()
    books = [
        build(book, dump(book, options.cache), surahs, options.out) for book in BOOKS
    ]
    CATALOG.parent.mkdir(parents=True, exist_ok=True)
    CATALOG.write_text(
        json.dumps({"books": books}, ensure_ascii=False, separators=(",", ":")) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
