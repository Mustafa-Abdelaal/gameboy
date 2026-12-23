"""Mean absolute grey difference between the same frame of two videos (finds where they differ). Usage: pair_diff.py a.mp4 b.mp4"""
import sys, cv2, numpy as np
a, b = cv2.VideoCapture(sys.argv[1]), cv2.VideoCapture(sys.argv[2]); i = 0
while True:
    ok1, f1 = a.read(); ok2, f2 = b.read()
    if not (ok1 and ok2): break
    d = np.abs(cv2.cvtColor(f1, cv2.COLOR_BGR2GRAY).astype(int) - cv2.cvtColor(f2, cv2.COLOR_BGR2GRAY).astype(int)).mean()
    print(i, round(float(d), 2)); i += 1
