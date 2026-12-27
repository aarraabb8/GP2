"""Text normalisation and tokeniser shared by training and evaluation.

lib/features/assistant/data/search_model.dart is a line-by-line port: change both together.
"""
import re

_AR = {'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي', 'ئ': 'ي', 'ؤ': 'و', 'ة': 'ه', 'گ': 'ك', 'چ': 'ج', 'ک': 'ك', 'ی': 'ي'}
_LAT = dict(zip('àáâãäåçèéêëìíîïñòóôõöùúûüýÿ', 'aaaaaaceeeeiiiinooooouuuuyy'))
_MARKS = re.compile('[\u064b-\u065f\u0670\u0640\u200c-\u200f]')
_OTHER = re.compile('[^a-z0-9\u0621-\u064a]+')


def normalise(s):
    s = _MARKS.sub('', s.lower())
    s = ''.join(_AR.get(c) or _LAT.get(c) or (str(ord(c) - 0x660) if '\u0660' <= c <= '\u0669' else c) for c in s)
    s = s.replace("'", '').replace('\u2019', '')
    return _OTHER.sub(' ', s).strip()


class Tokeniser:
    """Unigram (Viterbi) segmentation of each word, with a leading '_' as the word start."""

    def __init__(self, scores):
        self.scores = scores
        self.index = {t: i for i, t in enumerate(scores)}
        self.longest = max(len(t) for t in scores)

    def word(self, w):
        w = '_' + w
        n = len(w)
        best = [0.0] + [-1e9] * n
        back = [None] * (n + 1)
        for i in range(n):
            if best[i] <= -1e8:
                continue
            for j in range(i + 1, min(n, i + self.longest) + 1):
                s = self.scores.get(w[i:j])
                if s is not None and best[i] + s > best[j]:
                    best[j], back[j] = best[i] + s, i
            if best[i] - 30 > best[i + 1]:
                best[i + 1], back[i + 1] = best[i] - 30, i
        out, j = [], n
        while j > 0:
            i = back[j]
            k = self.index.get(w[i:j])
            if k is not None:
                out.append(k)
            j = i
        return out[::-1]

    def ids(self, text):
        return [t for w in normalise(text).split() for t in self.word(w)][:128]
