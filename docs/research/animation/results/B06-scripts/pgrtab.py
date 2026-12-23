"""Load PGR .tab tables (Kengxxiao/Punishing_GrayRaven_Tab, 2020) into dicts."""
import os, glob, csv, sys
csv.field_size_limit(10**9)
ROOT = '/home/claude/kengxxiao/punishing_grayraven_tab/table/share/fight'

def load_dir(path):
    rows = []
    files = sorted(glob.glob(os.path.join(ROOT, path, '*.tab')))
    for f in files:
        with open(f, encoding='utf-8-sig') as fh:
            lines = fh.read().split('\n')
        head = lines[0].split('\t')
        for ln in lines[1:]:
            if not ln.strip():
                continue
            cells = ln.split('\t')
            r = {h: (cells[i] if i < len(cells) else '') for i, h in enumerate(head)}
            r['_file'] = os.path.basename(f)
            rows.append(r)
    return rows

def by_id(rows, key='Id'):
    d = {}
    for r in rows:
        d.setdefault(r[key], r)
    return d

def arr(r, prefix):
    out = []
    i = 1
    while f'{prefix}[{i}]' in r:
        v = r[f'{prefix}[{i}]']
        if v != '':
            out.append(v)
        i += 1
    return out
