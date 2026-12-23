"""Runs PySceneDetect's detectors on a video and prints the first frame of each new shot. Usage: sd_test.py video.mp4"""
import sys
from scenedetect import open_video, SceneManager, ContentDetector, AdaptiveDetector, HistogramDetector, HashDetector
for name, det in [("content t27", ContentDetector()), ("content t15", ContentDetector(threshold=15)),
                  ("adaptive", AdaptiveDetector()), ("histogram", HistogramDetector()), ("hash", HashDetector())]:
    v = open_video(sys.argv[1]); sm = SceneManager(); sm.add_detector(det); sm.detect_scenes(v)
    print("%-12s" % name, [s[0].get_frames() for s in sm.get_scene_list()][1:])
