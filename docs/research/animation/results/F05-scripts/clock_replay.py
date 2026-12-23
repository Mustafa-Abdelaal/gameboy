"""Replays the clocks of Welt's ultimate (welt_ultimate.tres, 60 fps sheet) the way the engine runs them,
from code read in the repo and in Godot 4.8's scene_tree.cpp. No Godot run: a model, so the numbers are
what the code does on paper.

Clocks:
  sheet  - CuePlayer.opening(): one SceneTreeTimer per distinct cue frame, each awaited before the next
           is made. Godot drops a timer's overshoot (scene_tree.cpp process_timers: time_left -= delta,
           fires when <= 0, then erased) and a timer made inside a timeout starts counting next frame.
  fx     - FxSchedulePlayer: _t += scaled delta from the frame the schedule cue fired (accurate, no chain).
  body   - the attacker's clip: game time, but held by freeze_body during a hit-stop.
  sound  - one AudioStreamPlayer started by the sfx cue: plays on the sound card's clock at
           AudioServer.playback_speed_scale, which BattleClock sets to time_scale / cinematic, i.e. 1.0
           during an ultimate's short replay or skip.
Run: python3 -I clock_replay.py"""
import random

FPS = 60
CONTACT = 267
GAP = 372                 # fallback_hit_gap_frames, hits_in_rounds: round 2 lands GAP after round 1
OPENING = sorted({-267, -216, -207, -150, -146, -67, 0})   # distinct MOVE-cue frames in the opening
SFX_FRAME = -216          # welt_ult_demo, the baked 10.61 s mix (game = video + 0.85)
MIX_HIT2 = 9.8            # second big hit inside the mix file (video seconds, docs/plans/welt-ultimate-demo-match.md)
FX_HIT2 = 10.65           # welt_ultimate_slash entry meant for hit 2 (seconds from the move start)
HITSTOP = 8 / 30          # feedback.tres ultimate_frames = 8 at FeedbackLibrary.FPS 30
TOTAL = 699               # MoveTimeline.total_frames()
SHORT_SECONDS = 2.0       # ultimate_takeover short_seconds


def run(display_hz, time_scale=1.0, jitter=0.0, seed=1):
    rnd = random.Random(seed)
    real = 0.0
    game = 0.0
    fired = {}
    at = 0                     # sheet frame (from move start) the chain has reached
    queue = [CONTACT + f for f in OPENING]
    timer_left = None
    pending = queue.pop(0)     # first cue frame is 0: fires at once
    fired[pending - CONTACT] = (game, real)
    at = pending
    while queue:
        nxt = queue.pop(0)
        timer_left = (nxt - at) / FPS
        # The new timer is made inside the old one's timeout (this frame); scene_tree.cpp stops its loop at
        # the element that was last when the loop began, so the new timer is first counted next frame.
        while True:
            dt_real = 1.0 / display_hz * (1.0 + rnd.uniform(-jitter, jitter))
            real += dt_real
            game += dt_real * time_scale
            timer_left -= dt_real * time_scale
            if timer_left <= 0:
                break
        fired[nxt - CONTACT] = (game, real)
        at = nxt
    round1_game, round1_real = fired[0]
    sfx_game, sfx_real = fired[SFX_FRAME]
    # round 2: one timer of (round_at + gap - _t), made right away -> accurate to one frame
    round2_game = round1_game + GAP / FPS
    round2_real = round1_real + (GAP / FPS) / time_scale
    mix_hit2_real = sfx_real + MIX_HIT2
    fx_hit2_real = fired[-267][1] + FX_HIT2 / time_scale
    return {
        "sheet late at contact (game ms)": (round1_game - CONTACT / FPS) * 1000,
        "sound vs sheet at hit 2 (ms, + = sound late)": (mix_hit2_real - round2_real) * 1000,
        "fx vs sheet at hit 2 (ms, + = fx late)": (fx_hit2_real - round2_real) * 1000,
        "body vs sheet after hit 1 (ms, body late)": HITSTOP / time_scale * 1000,
    }


def show(title, r):
    print(title)
    for k, v in r.items():
        print("   %-48s %8.1f" % (k, v))


show("Full, 60 Hz display, steady frames", run(60))
show("Full, 60 Hz display, +-10% frame jitter", run(60, jitter=0.10))
show("Full, 144 Hz display", run(144))
show("Full, 30 Hz (a slow PC)", run(30))
rate = (TOTAL / FPS) / SHORT_SECONDS
show("Short replay (second ultimate in a battle), time_scale %.2f, 60 Hz" % rate, run(60, time_scale=rate))
show("Skip pressed at once, time_scale 12, 60 Hz", run(60, time_scale=12.0))
