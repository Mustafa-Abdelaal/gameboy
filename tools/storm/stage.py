# Copies each character's files into its own folder and writes jobs.json. Reads the pack only.
import os, re, sys, json, hashlib, shutil, zipfile, collections
pack, out = sys.argv[1], sys.argv[2]
PART = re.compile(r'^([0-9a-z]{4})(bod1[lcsa]?|awa|aws|skl\d|spl\d)\.xfbin$')
jobs, seen, skipped = [], {}, []

def add(title, parts):
    # parts: {filename: bytes}; one job = one character
    codes = collections.Counter(PART.match(n).group(1) for n in parts)
    code = codes.most_common(1)[0][0]
    key = hashlib.sha1(b''.join(n.encode() + hashlib.sha1(d).digest() for n, d in sorted(parts.items()))).hexdigest()
    if key in seen:
        skipped.append((title, 'same files as ' + seen[key])); return
    model = code + 'bod1.xfbin' if code + 'bod1.xfbin' in parts else code + 'bod1l.xfbin'
    full = [model] if model in parts else []
    full += sorted(n for n in parts if PART.match(n).group(2) in ('awa', 'aws') and n not in full)
    if not full:
        skipped.append((title, 'no model file')); return
    seen[key] = title
    n = len(jobs); d = os.path.join(out, 'jobs', '%02d' % n); os.makedirs(d)
    for name, data in parts.items():
        open(os.path.join(d, name), 'wb').write(data)
    rest = sorted(x for x in parts if x not in full)
    jobs.append(dict(id='%02d' % n, title=title, code=code, full=full, anim=rest))

for folder in sorted(os.listdir(pack)):
    top = os.path.join(pack, folder)
    if not os.path.isdir(top): continue
    nice = folder.replace(' [NSC Characters]', '').replace(' [Skin]', '')
    nsc = [f for f in os.listdir(top) if f.endswith('.nsc')]
    if nsc:
        z = zipfile.ZipFile(os.path.join(top, nsc[0])); parts = {}
        for i in z.infolist():
            name = i.filename.rsplit('/', 1)[-1]
            if '/data/spc/' in i.filename and PART.match(name) and i.file_size < 40_000_000:
                parts[name] = z.read(i)
        add(nice, parts); continue
    by = collections.defaultdict(dict)
    spc = os.path.join(top, 'data_win32', 'spc')
    for f in sorted(os.listdir(spc)) if os.path.isdir(spc) else []:
        m = PART.match(f)
        if m: by[m.group(1)][f] = open(os.path.join(spc, f), 'rb').read()
    if not by:
        skipped.append((nice, 'no model or animation files, only move settings'))
    for code, parts in sorted(by.items()):
        add(nice + (' [%s]' % code if len(by) > 1 else ''), parts)
json.dump(dict(jobs=jobs, skipped=skipped), open(os.path.join(out, 'jobs.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for j in jobs: print(j['id'], j['title'], j['full'], len(j['anim']))
print('skipped', len(skipped), collections.Counter(r.split(' ')[0] for _, r in skipped))
