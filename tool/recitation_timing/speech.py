"""Meta's MMS_FA speech model: where given words are said in a sound, and what
is heard in it.

Its weights are under CC BY-NC 4.0. They only measure, on the maker's machine;
nothing of the model or of what it writes down is in the app."""

from __future__ import annotations

import itertools
import pathlib

import numpy as np
import openvino
import torch
import torchaudio

from common import APP

RATE = 16000
BASMALA = 'بسم الله الرحمن الرحيم'

_LETTERS = dict(zip(
    'ابتثجحخدذرزسشصضطظعغفقكلمنهويىةأإآؤئءٱ',
    ['a', 'b', 't', 'th', 'j', 'h', 'kh', 'd', 'dh', 'r', 'z', 's', 'sh', 's', 'd', 't',
     'z', "'", 'gh', 'f', 'q', 'k', 'l', 'm', 'n', 'h', 'w', 'y', 'a', 'h',
     "'", "'", "'", "'", "'", "'", 'a']))

#: The letters only the printed Mushafs of the readings write.
READING_LETTERS = {'ٰ': 'a', 'ۥ': 'w', 'ۦ': 'y', 'ی': 'y', 'ک': 'k', 'ھ': 'h',
                   'ہ': 'h', 'ۨ': 'n'}


def romanize(word: str, extra: dict[str, str] | None = None) -> str:
    table = {**_LETTERS, **(extra or {})}
    return ''.join(table.get(c, '') for c in word)


def quran_text(name: str) -> dict[str, str]:
    """`assets/quran/<name>.txt` by `SSSAAA`."""
    text = {}
    for line in (APP / f'assets/quran/{name}.txt').read_text(encoding='utf-8').split('\n'):
        parts = line.split('|')
        if len(parts) == 3:
            text[f'{int(parts[0]):03d}{int(parts[1]):03d}'] = parts[2]
    return text


class Model:
    """The model over a window of [seconds], built once into [work]."""

    def __init__(self, work: pathlib.Path, seconds: int) -> None:
        self.size = RATE * seconds
        self.vocabulary = torchaudio.pipelines.MMS_FA.get_dict(star='*')
        self._letters = {v: k for k, v in self.vocabulary.items()}
        path = work / f'mms{seconds}.xml'
        if not path.exists():
            self._convert(work, path)
        self._compiled = openvino.Core().compile_model(
            str(path), 'CPU',
            {'INFERENCE_PRECISION_HINT': 'bf16', 'PERFORMANCE_HINT': 'THROUGHPUT'})

    def _convert(self, work: pathlib.Path, path: pathlib.Path) -> None:
        model = torchaudio.pipelines.MMS_FA.get_model(
            with_star=False,
            dl_kwargs={'model_dir': str(work), 'file_name': 'mms.pt'}).eval()

        class Emission(torch.nn.Module):
            def __init__(self) -> None:
                super().__init__()
                self.model = model

            def forward(self, wave):
                return self.model(wave)[0]

        with torch.no_grad():
            exported = torch.export.export(Emission().eval(), (torch.zeros(1, self.size),))
            openvino.save_model(openvino.convert_model(exported), str(path))

    def _emission(self, window: np.ndarray) -> np.ndarray:
        return self._compiled.create_infer_request().infer([window[None]])[0]

    def heard(self, samples: np.ndarray, *, from_end: bool = False) -> str:
        """The letters heard in the start of [samples], or with [from_end] in
        its end."""
        window = np.zeros(self.size, np.float32)
        if from_end:
            part = samples[-self.size:]
            window[self.size - len(part):] = part
            frames = None
        else:
            count = min(len(samples), self.size)
            window[:count] = samples[:count]
            frames = max(1, count // 320)
        ids = self._emission(window)[0][:frames].argmax(-1)
        return ''.join(self._letters[i] for i, _ in itertools.groupby(ids.tolist()) if i)

    def align(self, samples: np.ndarray, parts: list[list[str]],
              extra: dict[str, str] | None = None) -> list[tuple[float, float, float]]:
        """For each list of words in [parts], said one after the other in
        [samples]: where it starts and ends in seconds, and how sure that is.
        Anything may be said before and after them."""
        count = min(len(samples), self.size)
        window = np.zeros(self.size, np.float32)
        window[:count] = samples[:count]
        emission = torch.from_numpy(self._emission(window).copy()).float().log_softmax(-1)
        frames = max(1, int(emission.shape[1] * count / self.size))
        emission = torch.cat([emission[:, :frames], torch.zeros(1, frames, 1)], -1)
        tokens = [self.vocabulary['*']]
        spans = []
        for words in parts:
            first = len(tokens)
            for word in words:
                tokens += [self.vocabulary[c] for c in romanize(word, extra)
                           if c in self.vocabulary]
            spans.append((first, len(tokens)))
        tokens.append(self.vocabulary['*'])
        path, scores = torchaudio.functional.forced_align(
            emission, torch.tensor([tokens], dtype=torch.int32), blank=0)
        found = torchaudio.functional.merge_tokens(path[0], scores[0].exp())
        second = count / RATE / frames
        result = []
        for first, last in spans:
            span = found[first:last]
            result.append((span[0].start * second, span[-1].end * second,
                           float(np.mean([t.score for t in span]))))
        return result
