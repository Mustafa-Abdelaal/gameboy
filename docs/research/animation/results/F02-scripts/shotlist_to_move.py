#!/usr/bin/env python3
"""F02: turn a short ultimate shot list (JSON, easy for a small AI to write) into a CameraMove .tres
(content/presentation/camera/moves/), the camera format the battle already plays.

    python3 -I shotlist_to_move.py shots.json out.tres

One shot = two or three CameraKeys; the next shot's first key sits on the same frame as the previous
shot's last key, which camera_move.gd plays as a hard cut. Fields per shot (see the F02 report, section 5):
  frames        how long the shot lasts (at the file's fps, 60 unless "fps" says otherwise)
  anchor        ACTOR, TARGET, TARGETS_CENTRE, ENEMIES_CENTRE or PARTY_CENTRE (who the camera is placed from)
  look_at       same names; look_share (0..1) says how far toward it the camera aims (0 = at the anchor)
  size_start    how many screen heights a hero_height tall body fills at the start (8 eyes, 4 face, 2 chest,
  size_end      0.9 full body, 0.3 wide, 0.1 very wide) and at the end
  fov_start     vertical field of view in degrees, start and end (a zoom when they differ)
  fov_end
  angle         degrees around the anchor: 0 = straight in front of it (sees the face), 90 = to its side,
                180 = behind it. Positive = the battle camera's side (side > 0); keep it on one side (rule R6)
  height        camera height in metres (from the feet, or from the head bone with "from_head": true)
  look_height   height of the point it looks at (same reference)
  roll          tilt in degrees, start (and roll_end, optional)
  ease          LINEAR, QUAD_IN_OUT, CUBIC_OUT, EXPO_OUT, BACK_OUT, SINE_IN_OUT, SPRING (how the shot moves)
  hold          optional frames to stay still at the start before moving (a "hold then go" shot)
  orbit         optional true: travel around the anchor instead of in a straight line
  angle_end     optional end angle (for an orbit)
  height_end    optional end height
Distances come from size and field of view: distance = hero_height / (2 tan(fov / 2) x size).
"""
import json
import math
import sys

ANCHORS = {"ACTOR": 0, "TARGET": 1, "TARGETS_CENTRE": 2, "ENEMIES_CENTRE": 3, "PARTY_CENTRE": 4}
EASES = {"LINEAR": 0, "QUAD_IN_OUT": 1, "CUBIC_OUT": 2, "EXPO_OUT": 3, "BACK_OUT": 4, "SINE_IN_OUT": 5, "SPRING": 6}


def key(frame, shot, size, fov, angle, height, roll, ease, path, hero_h):
    d = hero_h / (2 * math.tan(math.radians(fov) / 2) * size)
    rise = height - shot.get("look_height", height)
    flat = math.sqrt(max(d * d - rise * rise, 0.01))
    a = math.radians(angle)
    return dict(frame=frame, anchor=ANCHORS[shot["anchor"]], look_at=ANCHORS[shot.get("look_at", shot["anchor"])],
                back=round(-flat * math.cos(a), 3), side=round(flat * math.sin(a), 3), height=round(height, 3),
                look_height=round(shot.get("look_height", height), 3), look_share=shot.get("look_share", 0.0),
                roll_degrees=round(roll, 2), fov=round(fov, 2), path=path, ease=EASES[ease],
                size_from=1 if shot["anchor"] == "ACTOR" else 2, from_head=shot.get("from_head", False))


def build(doc):
    fps, hero_h = doc.get("fps", 60), doc.get("hero_height", 1.7)
    keys, frame, problems = [], 0, []
    for i, s in enumerate(doc["shots"]):
        ease = s.get("ease", "CUBIC_OUT")
        path = 1 if s.get("orbit") else 0
        start = key(frame, s, s["size_start"], s["fov_start"], s["angle"], s["height"], s.get("roll", 0), "LINEAR", 0, hero_h)
        keys.append(start)
        if s.get("hold"):
            held = dict(start); held["frame"] = frame + s["hold"]
            keys.append(held)
        frame += s["frames"]
        keys.append(key(frame, s, s["size_end"], s["fov_end"], s.get("angle_end", s["angle"]), s.get("height_end", s["height"]),
                        s.get("roll_end", s.get("roll", 0)), ease, path, hero_h))
        if s["frames"] * 60 / fps < 30:
            problems.append("shot %d is shorter than 30 frames at 60/s" % (i + 1))
        if s["angle"] < 0 or s.get("angle_end", 0) < 0:
            problems.append("shot %d is on the far side of the line (negative angle)" % (i + 1))
    return fps, keys, problems


def tres(fps, keys, return_shot):
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]', "",
           '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]', ""]
    for i, k in enumerate(keys):
        out.append('[sub_resource type="Resource" id="key_%d"]' % i)
        out.append('script = ExtResource("2")')
        for name in ("frame", "anchor", "look_at", "back", "side", "height", "look_height", "look_share", "roll_degrees", "fov", "path", "ease", "size_from"):
            out.append("%s = %s" % (name, k[name]))
        if k["from_head"]:
            out.append("from_head = true")
        out.append("")
    out += ["[resource]", 'script = ExtResource("1")', "fps = %d" % fps,
            "keys = Array[ExtResource(\"2\")]([%s])" % ", ".join('SubResource("key_%d")' % i for i in range(len(keys))),
            'return_shot = &"%s"' % return_shot, "holds_camera = true", "heroes_only = true", ""]
    return "\n".join(out)


def main():
    doc = json.load(open(sys.argv[1]))
    fps, keys, problems = build(doc)
    for p in problems:
        print("problem:", p)
    open(sys.argv[2], "w").write(tres(fps, keys, doc.get("return_shot", "idle")))
    print("wrote %d keys, %d frames at %d/s" % (len(keys), keys[-1]["frame"], fps))
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
