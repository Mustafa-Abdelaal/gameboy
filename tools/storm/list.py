import json, os, re, sys, struct, collections
work = sys.argv[1]
def chunks(p):
    d = open(p, 'rb').read(); off = 28
    tc, ts, pc, ps, nc, ns, mc, ms, ic, rc = struct.unpack('>10I', d[off:off+40]); off += 40
    types = d[off:off+ts].split(b'\0'); off += ts + ps
    names = d[off:off+ns].split(b'\0'); off = (off + ns + 3) & ~3
    for i in range(mc):
        t, _, n = struct.unpack('>3I', d[off+12*i:off+12*i+12])
        yield types[t].decode('latin1')[9:], names[n].decode('latin1')
data = json.load(open(work + '/jobs.json', encoding='utf-8'))
for j in data['jobs']:
    model = False; got = collections.defaultdict(set); forms = False
    for f in j['full'] + j['anim']:
        for t, n in chunks(os.path.join(work, 'jobs', j['id'], f)):
            if t == 'Model' and re.search(r'(bod1|bod1l|awa)\.', f): model = True
            if t != 'Anm' or not re.match(r'^(\d[a-z]{2}[a-z0-9]|jrv\d|mn[rv]\d)', n) or re.match(r'^\def', n) or 'eff' in n: continue
            part, rest = f[4:7], n[4:]
            if 'asianim' in n: continue
            if part == 'spl': k = 'ultimate'
            elif part == 'skl': k = 'jutsu'
            elif part in ('awa', 'aws') or rest.startswith(('awa', 'aws')): k = 'awakening'
            elif rest.startswith(('cmb', 'cma', 'cmr', '_cmb', 'atk', 'ata')): k = 'combo'
            elif rest.startswith('ds'): k = 'dash'
            else: k = 'other'
            got[k].add(n)
    print('%s|%s|%s|%d' % (j['title'], 'yes' if model else 'no', '|'.join(str(len(got[k])) for k in ('combo','dash','jutsu','ultimate','awakening','other')), sum(map(len, got.values()))))
for t, why in data['skipped']: print('SKIP', t, '-', why)
