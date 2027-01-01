#!/usr/bin/env python3
"""The check for late sounds (docs/plans/look-and-feel.md, item 3.3).

A hit sound must be heard the moment the hit lands. Some sound files begin with silence or a slow
swell, so their loud part comes late and the hit feels soft. This lists those files.

Run from anywhere:   python3 -I tools/check_sound_onsets.py [--strict | --strict-hits] [--markdown] [--all]
  --strict    exit code 1 when a late sound is found (without it the exit code is 0: report only)
  --strict-hits  exit code 1 only when a HIT sound is late; late swings are listed but don't fail
              (used by tools/verify.sh). With no decoder it prints "SKIPPED: ..." and exits 0.
  --markdown  print the late list as a Markdown table
  --all       also print every file that was measured, with its time

Which sounds are checked (read from the data as text; Godot is not needed):
  hit    the style's hit sound (`kind_sounds`), hit_light, hit_heavy, hit_crit, a skin's own
         `move_hit_sounds`, and any named `sfx` cue at frame 0 (the contact) of a timeline
  swing  swing, swing_heavy (played when a slash move starts) and a skin's `move_swing_sounds`
Layers of a sound are checked too, except layers with a `delay` (those are meant to come later).
A named cue placed before contact (frame below 0) is only late when its loud part comes after the hit.
Voice lines are not checked. The limit and the "loud" share are in content/presentation/sound_check.tres.

.wav is read directly. .ogg and .mp3 are turned into .wav with vgmstream-cli or ffmpeg when one is
there (set VGMSTREAM to its path); otherwise they are listed as "could not measure".
"""
import array
import glob
import os
import re
import shutil
import subprocess
import sys
import tempfile
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VGMSTREAM = "/mnt/c/Users/Mustafa/Downloads/hsr/audio_test/vgmstream/vgmstream-cli"


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


def files(pattern):
    return sorted(os.path.relpath(p, ROOT) for p in glob.glob(os.path.join(ROOT, pattern), recursive=True))


def field(block, name, default=""):
    m = re.search(r"^%s = (.*)$" % name, block, re.M)
    return m.group(1).strip() if m else default


def key_of(text):
    return text.strip().lstrip("&").strip('"')


def table(text, name):
    """A Dictionary of `name = { &"a": &"b", ... }` in a .tres file."""
    m = re.search(r"^%s = \{(.*?)\}" % name, text, re.M | re.S)
    return dict(re.findall(r'&?"(\w+)": &?"(\w+)"', m.group(1))) if m else {}


def load_sounds():
    sounds = {}
    for path in ["content/audio/audio.tres"] + files("content/audio/sounds/*.tres"):
        for block in re.split(r"^\[", read(path), flags=re.M):
            key = key_of(field(block, "key"))
            if not key or not field(block, "path"):
                continue
            paths = re.findall(r'"(res://[^"]+)"', field(block, "path") + field(block, "variants"))
            sounds[key] = {"paths": paths, "layers": re.findall(r'&"(\w+)"', field(block, "layers")),
                    "delay": float(field(block, "delay", "0")), "bus": key_of(field(block, "bus", "SFX"))}
    return sounds


def collect_uses():
    """(sound key, group, seconds it starts before the hit, who uses it)."""
    uses = [("hit_light", "hit", 0.0, "every light or basic hit without an own sound"),
            ("hit_heavy", "hit", 0.0, "every heavy or ultimate hit without an own sound"),
            ("hit_crit", "hit", 0.0, "every critical hit"),
            ("swing", "swing", 0.0, "start of slash basic and light moves without an own swing"),
            ("swing_heavy", "swing", 0.0, "start of slash heavy moves without an own swing")]
    for style, key in table(read("content/audio/audio.tres"), "kind_sounds").items():
        uses.append((key, "hit", 0.0, "every %s-style hit without an own sound" % style.lower()))
    for path in files("content/skins/*.tres"):
        text = read(path)
        for name, group in (("move_hit_sounds", "hit"), ("move_swing_sounds", "swing")):
            for move, key in table(text, name).items():
                uses.append((key, group, 0.0, move))
    for path in files("content/presentation/timelines/*.tres"):
        text = read(path)
        fps = float(field(text, "fps", "30"))
        timeline = os.path.splitext(os.path.basename(path))[0]
        for block in re.split(r"^\[", text, flags=re.M):
            key = key_of(field(block, "name"))
            if key_of(field(block, "kind")) != "sfx" or not key:
                continue
            frame = int(field(block, "frame", "0"))
            group = "swing" if key.startswith("swing") else "hit"
            if frame == 0:
                uses.append((key, group, 0.0, timeline))
            elif frame < 0 and group == "swing":
                uses.append((key, group, -frame / fps, "%s (%.2f s before the hit)" % (timeline, -frame / fps)))
    return uses


def samples(path):
    with wave.open(path) as w:
        width, channels, rate = w.getsampwidth(), w.getnchannels(), w.getframerate()
        raw = w.readframes(w.getnframes())
    if width == 3:  # 24 bit: keep the two high bytes of each sample
        raw = b"".join(raw[i + 1:i + 3] for i in range(0, len(raw), 3))
        width = 2
    if width == 1:  # 8 bit is unsigned
        data = [b - 128 for b in raw]
    else:
        data = array.array({2: "h", 4: "i"}[width], raw)
    return data, channels, rate


def decoder():
    """The program that turns .ogg and .mp3 into .wav ("" when there is none)."""
    tool = os.environ.get("VGMSTREAM", VGMSTREAM)
    if os.access(tool, os.X_OK):
        return tool
    return "ffmpeg" if shutil.which("ffmpeg") else ""


def onset(path, share, scratch):
    """Seconds until the level first reaches `share` of the file's own peak; else why it can't be told."""
    if not os.path.isfile(path):
        return None, "file is missing"
    try:
        try:
            data, channels, rate = samples(path) if path.lower().endswith(".wav") else (None, 0, 0)
        except (wave.Error, KeyError, EOFError):
            data = None  # a .wav packed in a way Python can't read: decode it like the others
        if data is None:
            out = os.path.join(scratch, "decoded.wav")
            tool = decoder()
            if not tool:
                return None, "no decoder"
            if tool == "ffmpeg":
                command = ["ffmpeg", "-y", "-v", "error", "-i", path, "-c:a", "pcm_s16le", out]
            else:
                command = [tool, "-i", "-o", out, path]
            subprocess.run(command, check=True, capture_output=True)
            data, channels, rate = samples(out)
    except Exception as error:  # one unreadable file must not stop the list
        return None, "could not be read (%s)" % type(error).__name__
    peak = max(max(data), -min(data)) if len(data) else 0
    if peak == 0:
        return None, "silent"
    limit = peak * share
    first = next(i for i, v in enumerate(data) if v >= limit or -v >= limit)
    return first / channels / rate, ""


def main():
    if "--strict-hits" in sys.argv and not decoder():
        print("SKIPPED: late-sound check, no sound decoder (no vgmstream-cli at VGMSTREAM or its usual path, no ffmpeg).")
        return 0
    settings = read("content/presentation/sound_check.tres")
    limit = float(field(settings, "metadata/onset_limit_seconds"))
    share = float(field(settings, "metadata/loud_share_of_peak"))
    sounds = load_sounds()
    checked = {}  # (file, sound name, group) -> [(seconds before the hit, extra delay, user)]
    unknown = set()

    def add(key, group, lead, user, delay, seen):
        entry = sounds.get(key)
        if entry is None:
            unknown.add(key)
            return
        if entry["bus"] == "Voice":
            return
        for path in entry["paths"]:
            found = checked.setdefault((path, key, group), [])
            if (lead, delay, user) not in found:
                found.append((lead, delay, user))
        for layer in entry["layers"]:
            if layer not in seen and sounds.get(layer, {}).get("delay", 0.0) == 0.0:
                add(layer, group, lead, user, delay, seen | {layer})

    for key, group, lead, user in collect_uses():
        add(key, group, lead, user, sounds.get(key, {}).get("delay", 0.0), {key})

    measured, late, failed = {}, [], {}
    with tempfile.TemporaryDirectory() as scratch:
        for (path, key, group), found in sorted(checked.items()):
            if path not in measured:
                measured[path] = onset(os.path.join(ROOT, path.replace("res://", "")), share, scratch)
            seconds, why = measured[path]
            if seconds is None:
                failed[path] = why
                continue
            behind = [(seconds + delay - lead, user) for lead, delay, user in found]
            behind = [(b, user) for b, user in behind if b > limit]
            if behind:
                takes = sounds[key]["paths"]
                late.append((max(b for b, _ in behind), path, key, group, seconds,
                        "%d of %d" % (takes.index(path) + 1, len(takes)), [user for _, user in behind]))
    late.sort(key=lambda row: (-row[0], row[1]))

    groups = {g: len({p for p, _, gg in checked if gg == g}) for g in ("hit", "swing")}
    print("Checked %d sound files (%d hit, %d swing). Late: %d files. Could not measure: %d. Limit %.2f s, loud = %d%% of peak."
            % (len(measured), groups["hit"], groups["swing"], len({r[1] for r in late}), len(failed), limit, round(share * 100)))
    markdown = "--markdown" in sys.argv
    if markdown:
        print("\n| Late by (seconds) | Sound file | Sound name (take) | Kind | Where it plays late |\n|---|---|---|---|---|")
    for behind, path, key, group, seconds, take, users in late:
        shown = ", ".join(users[:5]) + (" and %d more" % (len(users) - 5) if len(users) > 5 else "")
        name = os.path.basename(path)
        if markdown:
            print("| %.2f | `%s` | `%s` (%s) | %s | %s |" % (behind, name, key, take, group, shown))
        else:
            print("%5.2f s  %-5s  %-28s %s (take %s)\n                used by: %s" % (behind, group, key, name, take, shown))
    for path, why in sorted(failed.items()):
        print("could not measure (%s): %s" % (why, path))
    for key in sorted(unknown):
        print("no sound of this name: %s" % key)
    if "--all" in sys.argv:
        for path, (seconds, why) in sorted(measured.items()):
            print("%s  %s" % ("  ?  " if seconds is None else "%.3f" % seconds, path))
    late_hit = any(row[3] == "hit" for row in late)
    return 1 if ("--strict" in sys.argv and late) or ("--strict-hits" in sys.argv and late_hit) else 0


if __name__ == "__main__":
    sys.exit(main())
