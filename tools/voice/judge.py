"""Measure takes of a voice line against the hero's real clips, because nobody here can listen.
Runs in the `measure` environment (tools/voice/voice.sh starts it):
  judge.py --real <folder with *_audio.wav> --jobs <jobs.json> --out <report.json>
jobs.json: [{"file": "x.wav", "text": "Pop!", "group": "alice_vo_basic", "model": "f5"}, ...]

For every take:
  like      0..1   how close the voice is to her real clips (two speaker models, mean)
  like_pct  0..100 which share of REAL pieces of the same length it beats. 50 = as much herself as a normal piece of her own speech
  heard, words_ok  what a speech recogniser hears, and whether these are the right words
  seconds, pauses (how much of that is silence that could go), peak, clipped, noise_db (quiet parts under the loud parts), f0 and f0_range (pitch, Hz and semitones), mos (1..5 how natural)
A job with "want" has a longer sentence in "text": the wanted words are found by ear, cut out into <take>.cut.wav beside the report, and the cut is judged.
"""
import argparse
import json
import os
import re
import sys

import librosa
import numpy as np
import soundfile as sf
import torch

RATE = 16000
SAME = {"okay": "ok", "ow": "ow", "ouch": "ow", "oww": "ow", "oh": "oh", "ooh": "oh", "uh": "oh", "ho": "oh", "boop": "boop", "oops": "oops", "whoops": "oops"}


def load(path):
    return librosa.load(path, sr=RATE, mono=True)[0].astype(np.float32)


def kana(text):
    """Japanese as a list of sounds: kanji and katakana become hiragana, so the same words written two ways still match.
    Marks, long-vowel strokes and small っ are left out."""
    import pykakasi
    global _kakasi
    _kakasi = _kakasi or pykakasi.kakasi()
    said = "".join(p["hira"] for p in _kakasi.convert(text))
    return re.findall(r"[\u3041-\u3096a-z0-9]", said.lower().replace("っ", "").replace("ぁ", "あ").replace("ぇ", "え").replace("ぉ", "お"))


_kakasi = None


def kana_of_words(said):
    """The sounds of all the heard words together, and which word each sound came from. A recogniser cuts Japanese into
    pieces of words, and a kanji read on its own reads differently, so the whole sentence is read at once."""
    owner = [i for i, w in enumerate(said) for _ in w]
    kana("")
    flat, at, here = [], [], 0
    for part in _kakasi.convert("".join(said)):
        sounds = kana(part["orig"]) if part["orig"].isascii() else kana(part["hira"])
        for n, k in enumerate(sounds):
            flat.append(k)
            at.append(owner[min(here + n * len(part["orig"]) // len(sounds), len(owner) - 1)])
        here += len(part["orig"])
    return flat, at


def words(text, language="English"):
    if language == "Japanese":
        return kana(text)
    found = re.findall(r"[a-z']+", text.lower().replace("’", "'"))
    out = []
    for w in found:
        if re.fullmatch(r"(h[ae]+h*)+|e?he(he)+", w):
            w = "hehe"
        w = SAME.get(w, w)
        if not (out and out[-1] == w == "hehe"):
            out.append(w)
    return out


def trim(x, db=38):
    y, _ = librosa.effects.trim(x, top_db=db, frame_length=512, hop_length=128)
    return y


class Likeness:
    def __init__(self, real, device):
        from speechbrain.inference.speaker import EncoderClassifier
        home = os.environ["VOICE_MODELS"]
        self.models = [EncoderClassifier.from_hparams("speechbrain/" + n, savedir=os.path.join(home, n), run_opts={"device": device})
                       for n in ("spkrec-ecapa-voxceleb", "spkrec-resnet-voxceleb")]
        self.device = device
        self.real = [trim(x) for x in real]
        self.whole = [self.embed(x) for x in self.real]
        self.cache = {}

    @torch.no_grad()
    def embed(self, x):
        t = torch.from_numpy(np.ascontiguousarray(x))[None].to(self.device)
        return [torch.nn.functional.normalize(m.encode_batch(t).squeeze(), dim=0).cpu().numpy() for m in self.models]

    def against(self, e, skip=None):
        out = []
        for k in range(len(self.models)):
            mean = np.mean([w[k] for i, w in enumerate(self.whole) if i != skip], axis=0)
            out.append(float(e[k] @ mean / np.linalg.norm(mean)))
        return float(np.mean(out))

    def yardstick(self, seconds):
        """Real pieces of this length against all her OTHER clips."""
        key = min((0.4, 0.6, 0.8, 1.1, 1.5, 2.0, 3.0), key=lambda s: abs(s - seconds))
        if key not in self.cache:
            n, rng, got = int(key * RATE), np.random.default_rng(1), []
            for i, x in enumerate(self.real):
                if len(x) <= n:
                    continue
                for at in rng.integers(0, len(x) - n, 3):
                    piece = x[at:at + n]
                    if np.sqrt(np.mean(piece ** 2)) > 0.35 * np.sqrt(np.mean(x ** 2)):
                        got.append(self.against(self.embed(piece), i))
            self.cache[key] = np.sort(got)
        return self.cache[key]


def pauses(x, keep=0.14):
    """How many seconds of silence between the words could go, if every pause stayed at least `keep` long (sound.py takes them out)."""
    level = librosa.feature.rms(y=x, frame_length=320, hop_length=80)[0]
    runs = re.finditer("0+", "".join("1" if v > level.max() * 0.02 else "0" for v in level))
    return sum(max((m.end() - m.start()) * 0.005 - keep, 0) for m in runs)


def hear(ears, x, language="English"):
    padded = np.concatenate([np.zeros(RATE // 2, np.float32), x / max(np.abs(x).max(), 1e-6) * 0.7, np.zeros(RATE, np.float32)])
    segs = list(ears.transcribe(padded, language="ja" if language == "Japanese" else "en", beam_size=5, condition_on_previous_text=False, word_timestamps=True)[0])
    return padded, segs, [[w.word.strip(), round(w.start - 0.5, 2), round(w.end - 0.5, 2)] for s in segs for w in s.words]


def cut_out(ears, path, want, out, language="English"):
    """The wanted words out of a longer sentence, cut where the voice is quietest between two words. None if they are not in it.
    `0.0-0.62s` instead of words cuts by the clock: a speech recogniser writes down no laughs."""
    clock = re.fullmatch(r"([\d.]+)-([\d.]+)s", want)
    if clock:
        y, sr = sf.read(path, always_2d=True)
        sf.write(out, y.mean(axis=1)[int(float(clock[1]) * sr):int(float(clock[2]) * sr)], sr, subtype="FLOAT")
        return out
    x = load(path)
    _, _, said = hear(ears, x, language)
    flat, at = [], []
    if language == "Japanese":
        flat, at = kana_of_words([w[0] for w in said])
    else:
        for i, w in enumerate(said):
            for k in words(w[0]):
                flat.append(k)
                at.append(i)
    want = words(want, language)
    hit = next((i for i in range(len(flat) - len(want) + 1) if flat[i:i + len(want)] == want), None)
    if hit is None:
        return None
    first, last = at[hit], at[hit + len(want) - 1]
    level = librosa.feature.rms(y=x, frame_length=320, hop_length=80)[0]

    def quiet(a, b):
        a, b = max(int(a * 200), 0), min(int(b * 200) + 1, len(level))
        return (a + int(np.argmin(level[a:b]))) / 200 if b > a else a / 200
    begin = 0.0 if first == 0 else quiet(said[first - 1][2] - 0.08, said[first][1] + 0.12)
    end = len(x) / RATE if last == len(said) - 1 else quiet(said[last][2] - 0.08, said[last + 1][1] + 0.1)
    if end - begin < 0.12:
        return None
    y, sr = sf.read(path, always_2d=True)
    sf.write(out, y.mean(axis=1)[int(begin * sr):int(end * sr)], sr, subtype="FLOAT")
    return out


def join(ears, job, now, out):
    """A piece of a real clip (a laugh, which no model does as well as she does) in front of a spoken take."""
    laugh = cut_out(ears, job["before"]["file"], job["before"]["want"], out, job.get("language", "English"))
    if laugh is None:
        return None
    y, sr = sf.read(now, always_2d=True)
    parts = [librosa.load(f, sr=sr, mono=True)[0] for f in (laugh, now)]
    parts = [trim(x) for x in parts]
    level = [np.sqrt(np.mean(x ** 2)) for x in parts]
    fade = np.linspace(0, 1, int(0.02 * sr))
    for x in parts:
        x[:len(fade)] *= fade
        x[-len(fade):] *= fade[::-1]
    sf.write(out, np.concatenate([parts[0] * level[1] / level[0] * 0.8, np.zeros(int(0.1 * sr)), parts[1]]), sr, subtype="FLOAT")
    return out


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--real", required=True)
    p.add_argument("--jobs", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--no-mos", action="store_true")
    a = p.parse_args()
    device = "cuda" if torch.cuda.is_available() else "cpu"
    names = sorted(f for f in os.listdir(a.real) if f.endswith(".wav"))
    like = Likeness([load(os.path.join(a.real, f)) for f in names], device)
    from faster_whisper import WhisperModel
    ears = WhisperModel("large-v3-turbo", device=device, compute_type="int8_float16" if device == "cuda" else "int8", download_root=os.path.join(os.environ["VOICE_MODELS"], "whisper"))
    mos = None
    if not a.no_mos:
        try:
            mos = torch.hub.load("tarepan/SpeechMOS:v1.2.0", "utmos22_strong", trust_repo=True).to(device).eval()
        except Exception as e:  # a nice-to-have number
            print("no naturalness score:", e, file=sys.stderr)
    out = []
    for job in json.load(open(a.jobs, encoding="utf-8")):
        row, piece = dict(job, whole=job["file"]), os.path.join(os.path.dirname(os.path.abspath(a.out)), job["take"] + ".cut.wav")
        lang = job.get("language", "English")
        if job.get("want") or job.get("before"):
            cut = cut_out(ears, job["file"], job["want"], piece, lang) if job.get("want") else job["file"]
            if cut and job.get("before"):
                cut = join(ears, job, cut, piece[:-4] + ".joined.wav")
            if cut is None:
                out.append(dict(row, seconds=0, words_ok=False, heard="(the wanted words are not in it)", like=0, like_pct=0))
                continue
            row.update(file=cut, text=job["line"] if job.get("before") else job["want"])
        raw, sr = sf.read(row["file"], always_2d=True)
        raw = raw.mean(axis=1)
        full = load(row["file"])
        x = trim(full)
        if len(x) < RATE * 0.12:
            out.append(dict(row, seconds=len(x) / RATE, words_ok=False, heard="", like=0, like_pct=0))
            continue
        row["seconds"] = round(len(x) / RATE, 2)
        row["pauses"] = round(pauses(x), 2)
        row["like"] = round(like.against(like.embed(x)), 3)
        yard = like.yardstick(len(x) / RATE)
        row["like_pct"] = int(round(100 * np.searchsorted(yard, row["like"]) / max(len(yard), 1)))
        row["real_median"] = round(float(np.median(yard)), 3)
        padded, segs, row["words"] = hear(ears, x, lang)
        row["heard"] = ("" if lang == "Japanese" else " ").join(s.text.strip() for s in segs)
        row["sure"] = round(float(np.exp(np.mean([s.avg_logprob for s in segs]))), 2) if segs else 0.0
        row["words_ok"] = words(row["heard"], lang) == words(row["text"], lang)
        if job.get("before"):       # the laugh in front is often not written down, or in its own way
            now, heard = words(job.get("want") or job["text"], lang), words(row["heard"], lang)
            row["words_ok"] = heard[-len(now):] == now and len(heard) <= len(now) + 2
        row["peak"] = round(float(np.abs(raw).max()), 3)
        row["clipped"] = int((np.abs(raw) >= 0.999).sum())
        level = 20 * np.log10(librosa.feature.rms(y=full, frame_length=512, hop_length=128)[0] + 1e-7)
        row["noise_db"] = round(float(np.percentile(level, 5) - np.percentile(level, 95)), 1)
        f0 = librosa.yin(x, fmin=110, fmax=700, sr=RATE, frame_length=1024)
        loud = librosa.feature.rms(y=x, frame_length=1024, hop_length=256)[0][:len(f0)]
        f0 = f0[:len(loud)][loud > 0.25 * loud.max()]
        row["f0"] = int(np.median(f0))
        row["f0_range"] = round(float(12 * np.log2(np.percentile(f0, 90) / np.percentile(f0, 10))), 1)
        if mos is not None:
            with torch.no_grad():
                row["mos"] = round(float(mos(torch.from_numpy(padded)[None].to(device), RATE)), 2)
        out.append(row)
    json.dump(out, open(a.out, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    print("JUDGED %d takes, right words in %d" % (len(out), sum(r["words_ok"] for r in out)))


main()
