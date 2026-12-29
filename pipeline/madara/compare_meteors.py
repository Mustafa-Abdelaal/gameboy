"""Puts the stills of film_meteor.gd beside the anime's own pictures.

  uv run --with opencv-python-headless python pipeline/madara/compare_meteors.py <folder with the stills> <out.png>
"""
import os
import sys

import cv2
import numpy as np

CLIPS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "inbox", "madara", "footage", "clips")
# what, clip, second in it, our still
PAIRS = [
    ("From far: the second one through the clouds", "meteor_second_anime", 42.4, "anime_1353"),
    ("The first hole in the clouds", "meteor_second_anime", 40.67, "clouds_b"),
    ("The clouds give way", "meteor_second_anime", 41.0, "clouds_c"),
    ("From near: both", "meteor_second_anime", 46.0, "both"),
    ("From below, filling the picture", "meteor_first_anime", 12.0, "below"),
    ("From very close", "meteor_second_anime", 52.6, "close"),
    ("Cracks", "meteor_second_anime", 49.2, "cracks"),
    ("Breaks into blocks", "meteor_second_anime", 54.8, "broken_near"),
    ("From far, whole", "meteor_second_anime", 56.0, "far"),
]
W, H, BAR = 800, 450, 34


def label(text):
    bar = np.full((BAR, W, 3), 28, np.uint8)
    cv2.putText(bar, text, (10, 24), cv2.FONT_HERSHEY_SIMPLEX, 0.62, (235, 235, 235), 1, cv2.LINE_AA)
    return bar


rows = []
for what, clip, second, still in PAIRS:
    film = cv2.VideoCapture(os.path.join(CLIPS, clip + ".mp4"))
    film.set(cv2.CAP_PROP_POS_FRAMES, int(second * film.get(cv2.CAP_PROP_FPS)))
    found, theirs = film.read()
    ours = cv2.imread(os.path.join(sys.argv[1], still + ".png"))
    if not found or ours is None:
        sys.exit("missing: %s %s or %s.png" % (clip, second, still))
    rows.append(np.hstack([np.vstack([label("ANIME - " + what), cv2.resize(theirs, (W, H), interpolation=cv2.INTER_AREA)]), np.zeros((H + BAR, 6, 3), np.uint8),
                           np.vstack([label("OURS - " + what), cv2.resize(ours, (W, H), interpolation=cv2.INTER_AREA)])]))
if not cv2.imwrite(sys.argv[2], np.vstack(rows)):
    sys.exit("could not write " + sys.argv[2])
print("wrote", sys.argv[2])
