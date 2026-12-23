"""F01: list the shots in the project's baked Star Rail ultimate camera tracks.
Usage: python3 -I shots.py <tracks_dir> <name> ...  Prints each shot's frames, field of view and camera distance to a point 1 m above the feet."""
import sys, re, math
for name in sys.argv[2:]:
    t = open(f'{sys.argv[1]}/{name}_ultimate.tres').read()
    arr = lambda k, T=float: [T(x) for x in re.search(k + r' = Packed\w+Array\(([^)]*)\)', t).group(1).split(',') if x.strip()]
    pos = arr('positions'); fov = arr('fovs'); cuts = arr('cuts', int); end = int(re.search(r'end_frame = (\d+)', t).group(1))
    n = len(pos) // 3
    P = [pos[3*i:3*i+3] for i in range(n)]
    bounds = [0] + cuts + [n]
    print(f'== {name}: {n} frames sampled ({(n-1)/60:.2f} s), end_frame {end}, cuts {cuts}')
    for a, b in zip(bounds, bounds[1:]):
        d = [math.dist(P[i], (0, 1.0, 0)) for i in range(a, b)]
        f = fov[a:b] if len(fov) == n else fov
        mv = math.dist(P[a], P[b-1])
        print(f'  shot {a:4d}-{b-1:4d} ({a/60:5.2f}-{(b-1)/60:5.2f} s, {b-a:3d} f): fov {min(f):5.1f}-{max(f):5.1f} deg, distance {min(d):5.2f}-{max(d):5.2f} m, camera travel {mv:5.2f} m')
