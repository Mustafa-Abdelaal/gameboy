"""The moments of Archer's ultimate, in game seconds (Star Rail's film second = ours + 1.40). The one place to change them: build.py (camera,
schedules, timeline) and tools/fx/make_archer_ult.py (the effect scenes) both read them."""
FPS = 60
FULL = 1.25            # his long body clip and the recorded camera start
FACE_ENDS = 2.133      # the dome opens
BEHIND = 2.667         # cut to the low camera behind him
SKY_CUT = 3.283            # cut up to the swords in the sky
TREMBLE, DROP = 4.90, 5.86   # the hanging swords start to shake, and fall
ARM = 6.05           # his arm
ENEMY = 6.80           # the camera comes round to the enemy
HIT1 = 424 / FPS       # 7.067: the last of the five single blades, damage of round one
WAVE2, WAVE3 = 7.32, 7.66    # the middle of each wave's landing
HUSH = 7.80            # silence; the tip of the huge blade shows
FALL = 8.033           # it lets go
HIT2 = 488 / FPS       # 8.133: it lands, damage of round two
FIRE = HIT2 + 0.15     # the fire starts, under the glare
HOME = HIT2 + 1.32     # back to the arena, under a blink of black

# Each wave stops the picture for a moment, longer from wave to wave: (when, pictures it stands still). The camera and the falling
# blades both follow held(), so nothing moves while it holds, and it catches up right after.
HOLDS = [(HIT1, 2), (WAVE2, 4), (WAVE3, 6)]
CATCH_UP = 0.08


def held(second):
    """The moment the picture shows at `second`."""
    for at, pictures in HOLDS:
        a = at + 1 / FPS
        b = a + pictures / FPS
        if a <= second < b:
            return a
        if b <= second < b + CATCH_UP:
            return a + (second - b) / CATCH_UP * (b + CATCH_UP - a)
    return second
