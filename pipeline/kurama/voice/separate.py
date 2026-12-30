#!/usr/bin/env python3
"""Takes the voice off the music and game noise with demucs. Run with the voice tools' "demucs" environment and HF_HUB_OFFLINE=1:
    $VOICE_HOME/envs/demucs/bin/python pipeline/kurama/voice/separate.py <model> <out folder> <wav>...
Writes <out folder>/<name>/vocals.wav (the voice alone) and no_vocals.wav (the rest). `python -m demucs` itself does not start here: it
wants the package `sphn`, which is not installed.
"""
import os
import sys

import librosa
import numpy as np
import soundfile as sf
import torch
from demucs.apply import apply_model
from demucs.pretrained import get_model

name, out, files = sys.argv[1], sys.argv[2], sys.argv[3:]
os.makedirs(out, exist_ok=True)
model = get_model(name)
model.eval()
vocals, rate = model.sources.index("vocals"), model.samplerate
for path in files:
    x, _ = librosa.load(path, sr=rate, mono=False)
    if x.ndim == 1:
        x = np.stack([x, x])
    t = torch.tensor(x, dtype=torch.float32)
    mean, spread = t.mean(0).mean(), t.mean(0).std() + 1e-8
    torch.manual_seed(0)  # the random shifts, so the same file comes out twice
    with torch.no_grad():
        parts = apply_model(model, ((t - mean) / spread)[None], device="cpu", shifts=2, split=True)[0] * spread + mean
    folder = os.path.join(out, os.path.splitext(os.path.basename(path))[0])
    os.makedirs(folder, exist_ok=True)
    sf.write(os.path.join(folder, "vocals.wav"), parts[vocals].numpy().T, rate, subtype="PCM_16")
    sf.write(os.path.join(folder, "no_vocals.wav"), (t - parts[vocals]).numpy().T, rate, subtype="PCM_16")
    print("done", os.path.basename(path), flush=True)
