#!/usr/bin/env python3
"""Takes the voice off the music and game noise with demucs. Run with the voice tools' "demucs" environment and HF_HUB_OFFLINE=1:
    $VOICE_HOME/envs/demucs/bin/python pipeline/raiden_mei/voice/separate.py <model> <out folder> <wav>...
Writes <out folder>/<name>.wav (the voice alone).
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
    sf.write(os.path.join(out, os.path.basename(path)), parts[vocals].numpy().T, rate, subtype="PCM_16")
    print("done", os.path.basename(path), flush=True)
