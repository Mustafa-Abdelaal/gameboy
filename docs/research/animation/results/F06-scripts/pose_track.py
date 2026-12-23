"""Runs MediaPipe Pose Landmarker (video mode) on every frame. Writes one TSV row per frame:
frame, found, then x,y (pixels) and visibility for 9 joints. Saves overlay jpgs for frames listed in --show.
Usage: pose_track.py model.task video.mp4 out.tsv overlay_dir [frame,frame,...]"""
import sys, os, cv2, numpy as np, mediapipe as mp
from mediapipe.tasks import python as mpt
from mediapipe.tasks.python import vision
model, video, out, odir = sys.argv[1:5]
show = set(int(x) for x in sys.argv[5].split(",")) if len(sys.argv) > 5 else set()
J = {"nose":0,"l_sh":11,"r_sh":12,"l_el":13,"r_el":14,"l_wr":15,"r_wr":16,"l_hip":23,"r_hip":24,"l_kn":25,"r_kn":26,"l_an":27,"r_an":28}
opts = vision.PoseLandmarkerOptions(base_options=mpt.BaseOptions(model_asset_path=model),
        running_mode=(vision.RunningMode.IMAGE if os.environ.get("POSE_IMAGE") else vision.RunningMode.VIDEO), num_poses=1, min_pose_detection_confidence=0.3,
        min_pose_presence_confidence=0.3, min_tracking_confidence=0.3)
lm = vision.PoseLandmarker.create_from_options(opts)
cap = cv2.VideoCapture(video); fps = cap.get(cv2.CAP_PROP_FPS) or 30
os.makedirs(odir, exist_ok=True); i = 0; rows = []
while True:
    ok, f = cap.read()
    if not ok: break
    h, w = f.shape[:2]
    img = mp.Image(image_format=mp.ImageFormat.SRGB, data=cv2.cvtColor(f, cv2.COLOR_BGR2RGB))
    r = lm.detect(img) if os.environ.get("POSE_IMAGE") else lm.detect_for_video(img, int(i * 1000 / fps))
    row = [i, 0]
    if r.pose_landmarks:
        p = r.pose_landmarks[0]; row[1] = 1
        for k, j in J.items(): row += [p[j].x * w, p[j].y * h, p[j].visibility]
        if i in show:
            for a, b in [(11,13),(13,15),(12,14),(14,16),(11,12),(11,23),(12,24),(23,24),(23,25),(25,27),(24,26),(26,28)]:
                cv2.line(f, (int(p[a].x*w), int(p[a].y*h)), (int(p[b].x*w), int(p[b].y*h)), (0,255,0), 3)
    else:
        row += [float("nan")] * (3 * len(J))
    if i in show:
        cv2.putText(f, str(i), (10, 40), cv2.FONT_HERSHEY_SIMPLEX, 1.2, (0,255,255), 3)
        cv2.imwrite(os.path.join(odir, "f%03d.jpg" % i), cv2.resize(f, (640, 360)))
    rows.append(row); i += 1
with open(out, "w") as o:
    o.write("frame\tfound\t" + "\t".join("%s_%s" % (k, c) for k in J for c in "xyv") + "\n")
    for r in rows: o.write("\t".join(str(round(v, 2)) if isinstance(v, float) else str(v) for v in r) + "\n")
print(video, i, "frames, found in", sum(r[1] for r in rows))
