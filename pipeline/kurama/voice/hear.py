import sys, glob, os, numpy as np, librosa
from faster_whisper import WhisperModel
ears = WhisperModel("large-v3-turbo", device="cpu", compute_type="int8", download_root=sys.argv[1], local_files_only=True)
S = sys.argv[2]
db = lambda x: 10*np.log10(np.mean(x**2)+1e-12)
for p in sorted(glob.glob("/mnt/f/Projects/gameboy/inbox/kurama/references/voice/*.wav")):
    n = os.path.basename(p)[:-4]
    v = librosa.load(f"{S}/sep/htdemucs/{n}/vocals.wav", sr=16000)[0]
    r = librosa.load(f"{S}/sep/htdemucs/{n}/no_vocals.wav", sr=16000)[0]
    for label, src in (("raw", p), ("voice", f"{S}/sep/htdemucs/{n}/vocals.wav")):
        seg, _ = ears.transcribe(src, language="ja", beam_size=5)
        print(n, label, "".join(s.text for s in seg))
    print(n, "seconds %.2f  voice %.1f dB  rest %.1f dB  voice-over-rest %.1f dB" % (len(v)/16000, db(v), db(r), db(v)-db(r)), flush=True)
