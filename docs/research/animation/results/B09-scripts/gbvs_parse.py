"""Parse GBVS-FrameTool character data files (JS object literals) without running them.
Usage: python3 -I gbvs_parse.py <data_dir> > out.json"""
import re, sys, json, os

FIELD = re.compile(r"(\w+)\s*:\s*(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")")
OBJ = re.compile(r"const\s+(\w+)\s*=\s*\{(.*?)\n?\};?", re.S)

def parse(path):
    txt = open(path, encoding='utf-8').read()
    out = {'general': {}, 'moves': []}
    g = re.search(r"const\s+general\s*=\s*\{(.*?)\}", txt, re.S)
    if g:
        out['general'] = {m.group(1): (m.group(2) if m.group(2) is not None else m.group(3)) for m in FIELD.finditer(g.group(1))}
    for m in OBJ.finditer(txt):
        name, body = m.group(1), m.group(2)
        if name == 'general':
            continue
        # cut description to avoid nested quotes trouble: fields are simple
        d = {}
        for f in FIELD.finditer(body):
            k = f.group(1)
            if k in d: continue
            d[k] = f.group(2) if f.group(2) is not None else f.group(3)
        if 'moveName' in d:
            d['_var'] = name
            d.pop('description', None)
            out['moves'].append(d)
    return out

res = {}
for fn in sorted(os.listdir(sys.argv[1])):
    if fn.endswith('.js'):
        res[fn[:-3]] = parse(os.path.join(sys.argv[1], fn))
json.dump(res, sys.stdout, indent=1, ensure_ascii=False)
