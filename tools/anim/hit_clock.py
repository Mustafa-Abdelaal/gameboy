"""When things happen in the battle, worked out from a form's rows. Used by wire and plan.

A form counts its frames (60 a second) from its main hit. The game counts a timeline (30 a second) from the hits it plays:
scope MOVE and FIRST_HIT and `contact+N` of an effect from the FIRST hit, scope LAST_HIT from the last one.
A freeze (the short stop of both bodies at a hit) holds the bodies, but not the clock those cues use. So whatever belongs
to a later blow of the body must wait for the freezes before it. A thrown thing needs no such wait.
The game does not add that wait to the hits either: without saved hit times it lands them `fallback_hit_gap_frames` apart, all
the same. So wire writes the freezes into that number (`gap`), and says so when a form's hits are too uneven for it."""
import math
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
FEEDBACK = os.path.join(os.path.dirname(os.path.dirname(HERE)), "content", "presentation", "feedback.tres")
LEVEL = {"L1": "light", "L2": "heavy", "L3": "ultimate", "L4": "ultimate"}    # C row level -> strength in the game


def half(frame):
    """A form frame (60 a second) on the timeline (30 a second), rounded toward 0."""
    return int(frame / 2)


def usual_stop(level):
    """The freeze (timeline frames) the game takes when the form gives none."""
    if level not in LEVEL:
        return 0
    with open(FEEDBACK, encoding="utf-8") as f:
        found = re.search(r"^%s_frames = (\d+)" % LEVEL[level], f.read(), re.M)
    return int(found[1]) if found else 0


def stop(c):
    """The freeze (timeline frames) of one C row."""
    if c[3] != "hit":
        return 0
    own = half(int(c[6])) if c[6].isdigit() else 0
    return own or usual_stop(c[5])


class Clock:
    def __init__(self, rows, limbs):
        """limbs: the leads of a C row that are part of the hero (move_limits.json)."""
        self.hits = sorted((int(c[0]), c) for c in rows["C"] if c[3] in ("hit", "give"))
        self.first, self.last = (self.hits[0][0], self.hits[-1][0]) if self.hits else (0, 0)
        self.by_body = any(c[1] in limbs for _, c in self.hits)
        self.stops = [(half(f - self.first), stop(c)) for f, c in self.hits]
        self.held = self.stops[:-1] if self.by_body else []

    def body_waits(self, frame):
        """How many frames the freezes so far have held back a body that does something at this timeline frame."""
        return sum(n for f, n in self.held if f < frame)

    def body_late(self, frame):
        """The same with the last hit's own freeze: how late the body itself is, as a film shows it."""
        return self.body_waits(frame) + (self.stops[-1][1] if self.by_body and frame > self.stops[-1][0] else 0)

    def waits(self, frame):
        """The same for sounds, effects, light and camera: they belong to the nearest hit, and wait for the freezes before
        that hit, not for its own (dust and noise go on while the bodies stand still)."""
        if not self.held:
            return 0
        near = min((f for f, _ in self.stops), key=lambda f: abs(f - frame))
        return sum(n for f, n in self.held if f < near)

    def gap(self):
        """The frames between two hits the game must use, so that the last one lands with the body. Never sooner: what comes
        after it (hide, the way home) would run ahead of the body. Only for a hero whose own blows are held (`held`)."""
        end = self.stops[-1][0]
        return math.ceil((end + self.body_waits(end)) / (len(self.stops) - 1))

    def uneven(self):
        """[(form frame, timeline frames the game lands this hit after the body gives it; below 0 = before)], without the first hit."""
        return [(f, i * self.gap() - self.at_body(f)) for i, (f, _) in enumerate(self.hits) if i and self.held]

    def at(self, f):
        """A form frame as the frame of a MOVE or FIRST_HIT cue."""
        frame = half(f - self.first)
        return frame + self.waits(frame)

    def at_body(self, f):
        """The same for what must stay in step with the body."""
        frame = half(f - self.first)
        return frame + self.body_waits(frame)

    def at_view(self, f):
        """The same for the camera and the face. After the last blow they wait for its freeze too: the way back starts when the
        body goes on, not while it still stands frozen at the enemy."""
        frame = half(f - self.first)
        return frame + (self.body_late(frame) if self.by_body and f > self.last else self.waits(frame))

    def end(self, f):
        """A form frame as the frame of a LAST_HIT cue."""
        return half(f - self.last)

    def end_body(self, f):
        """The same for what must stay in step with the body: after the last hit it also waits for that hit's own freeze."""
        frame = self.end(f)
        return frame + (self.stops[-1][1] if self.stops and frame > 0 else 0)

    def contact(self, f):
        """A form frame as the `at` of an effect."""
        frames = f - self.first
        frames += 2 * self.waits(half(frames))
        return "contact%+d" % frames if frames else "contact"
