"""boxes picked by eye on a still: prints L* percentiles. measure_still.py IMG name x0 y0 x1 y1 ..."""
import sys, numpy as np
from PIL import Image
im = np.asarray(Image.open(sys.argv[1]).convert("RGB"), float)/255
l = np.where(im <= .04045, im/12.92, ((im+.055)/1.055)**2.4) @ [.2126, .7152, .0722]
L = np.where(l > .008856, 116*np.cbrt(l)-16, 903.3*l)
print(sys.argv[1].split("/")[-1], im.shape)
a = sys.argv[2:]
for i in range(0, len(a), 5):
    x0, y0, x1, y1 = map(int, a[i+1:i+5]); b = L[y0:y1, x0:x1]
    print("  %-12s L* 2%%=%.0f 25%%=%.0f median=%.0f 75%%=%.0f 98%%=%.0f  mean rgb %s" % (a[i], *np.percentile(b, (2, 25, 50, 75, 98)), (im[y0:y1, x0:x1].mean((0, 1))*255).astype(int)))
