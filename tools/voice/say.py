"""Speak a list of takes with one voice model. Runs in that model's own environment (tools/voice/voice.sh starts it):
  say.py --model chatterbox|qwen|f5 --jobs <jobs.json>
jobs.json: [{"file": out.wav, "text": "Pop!", "ref": clip.wav, "ref_text": "...", "seed": 3, "lively": 0.7}, ...]
A take that is there already is skipped, so a stopped run goes on where it was."""
import argparse
import json
import os
import random
import sys
import time

import numpy as np
import soundfile as sf
import torch


def seeded(seed):
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)
    torch.cuda.manual_seed_all(seed)


def chatterbox():
    from chatterbox.tts import ChatterboxTTS
    model = ChatterboxTTS.from_pretrained("cuda")
    speak = model.t3.inference
    model.t3.inference = lambda **k: speak(**dict(k, max_new_tokens=200))    # 8 seconds; on a short word it sometimes babbles on for 40

    def say(job):
        # lively: how much the voice acts. Its own advice: more acting wants a lower cfg_weight, or it rushes
        lively = job.get("lively", 0.6)
        wav = model.generate(job["text"], audio_prompt_path=job["ref"], exaggeration=lively, cfg_weight=job.get("cfg", 0.35), temperature=job.get("temperature", 0.8))
        return wav.squeeze().cpu().numpy(), model.sr
    return say


def qwen():
    from qwen_tts import Qwen3TTSModel
    model = Qwen3TTSModel.from_pretrained(os.environ.get("QWEN_MODEL", "Qwen/Qwen3-TTS-12Hz-1.7B-Base"), device_map="cuda:0", dtype=torch.bfloat16, attn_implementation="sdpa")
    known = {}

    def say(job):
        if job["ref"] not in known:
            known[job["ref"]] = model.create_voice_clone_prompt(ref_audio=job["ref"], ref_text=job["ref_text"], x_vector_only_mode=False)
        wavs, sr = model.generate_voice_clone(text=job["text"], language=job.get("language", "English"), voice_clone_prompt=known[job["ref"]], max_new_tokens=400, temperature=job.get("temperature", 0.9))
        return wavs[0], sr
    return say


def f5():
    from f5_tts.api import F5TTS
    model = F5TTS(model="F5TTS_v1_Base", device="cuda")

    def say(job):
        wav, sr, _ = model.infer(ref_file=job["ref"], ref_text=job["ref_text"], gen_text=job["text"], seed=job["seed"], speed=job.get("speed", 1.0), show_info=lambda *a: None, progress=None)
        return wav, sr
    return say


p = argparse.ArgumentParser()
p.add_argument("--model", required=True, choices=["chatterbox", "qwen", "f5"])
p.add_argument("--jobs", required=True)
a = p.parse_args()
jobs = [j for j in json.load(open(a.jobs, encoding="utf-8")) if not os.path.exists(j["file"])]
if not jobs:
    print("NOTHING TO SAY: every take is there")
    sys.exit(0)
begin = time.time()
say = dict(chatterbox=chatterbox, qwen=qwen, f5=f5)[a.model]()
print("loaded in %d s" % (time.time() - begin), flush=True)
failed = 0
for job in jobs:
    t = time.time()
    try:
        seeded(job["seed"])
        with torch.inference_mode():
            wav, sr = say(job)
        os.makedirs(os.path.dirname(job["file"]), exist_ok=True)
        sf.write(job["file"] + ".part.wav", np.asarray(wav, dtype=np.float32), sr, subtype="FLOAT")
        os.replace(job["file"] + ".part.wav", job["file"])
        print("%s %.1f s of sound in %.1f s" % (os.path.basename(job["file"]), len(wav) / sr, time.time() - t), flush=True)
    except Exception as e:  # one bad take must not stop the batch
        failed += 1
        print("FAILED %s: %s: %s" % (os.path.basename(job["file"]), type(e).__name__, str(e)[:300]), flush=True)
print("SAID %d, failed %d, most graphics memory %.1f GB" % (len(jobs) - failed, failed, torch.cuda.max_memory_allocated() / 1e9))
