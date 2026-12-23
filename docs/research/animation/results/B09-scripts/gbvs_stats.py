import json, re, sys, statistics as st
d = json.load(open(sys.argv[1]))
def num(s):
    if s is None: return None
    m = re.match(r"\s*(\d+)", str(s))
    return int(m.group(1)) if m else None
def active_total(s):
    # '3' or '2,9' or '2(3)2' -> sum of digits groups ignoring parentheses gaps? keep first-to-last span
    if s is None: return None
    s = str(s)
    nums = [int(x) for x in re.findall(r"\d+", s.split('[')[0])]
    return sum(nums) if nums else None
want = ['Close Light','Close Medium','Close Heavy','Auto Combo 2nd hit','Auto Combo 3rd hit','Far Heavy','Crouch Heavy','Overdrive','Overhead']
rows = {}
for c, v in d.items():
    name = v['general'].get('char', c)
    r = {}
    for m in v['moves']:
        mn = m['moveName'].strip()
        if mn in want and mn not in r:
            r[mn] = (num(m.get('startup')), active_total(m.get('active')), num(m.get('recovery')), num(m.get('clash')))
    rows[name] = r
def tot(t):
    s,a,rc,_ = t
    if None in (s,a,rc): return None
    return s-1+a+rc
print("char | cL s/a/r | cM s/a/r | cH s/a/r lv | auto2 s | auto3 s | fH s | OD s | cH total | cL total")
for n, r in sorted(rows.items(), key=lambda kv: (kv[1].get('Close Heavy',(99,))[0] or 99)):
    def f(k):
        t = r.get(k); return '-' if not t else f"{t[0]}/{t[1]}/{t[2]}"
    cH = r.get('Close Heavy'); cL = r.get('Close Light')
    print(n, '|', f('Close Light'), '|', f('Close Medium'), '|', f('Close Heavy'), (cH[3] if cH else '-'), '|',
          (r.get('Auto Combo 2nd hit') or ['-'])[0], '|', (r.get('Auto Combo 3rd hit') or ['-'])[0], '|', (r.get('Far Heavy') or ['-'])[0], '|', (r.get('Overdrive') or ['-'])[0], '|', tot(cH) if cH else '-', '|', tot(cL) if cL else '-')
def med(key, idx):
    vals = [r[key][idx] for r in rows.values() if key in r and r[key][idx] is not None]
    return st.median(vals), min(vals), max(vals), len(vals)
for k in want:
    print(k, 'startup med/min/max/n', med(k,0), 'recovery', med(k,2))
# ratios per character
rat = []; rat_rec=[]; rat_tot=[]
for n, r in rows.items():
    if 'Close Heavy' in r and 'Close Light' in r and r['Close Light'][0]:
        rat.append(r['Close Heavy'][0]/r['Close Light'][0])
        if r['Close Light'][2] and r['Close Heavy'][2]: rat_rec.append(r['Close Heavy'][2]/r['Close Light'][2])
        a,b = tot(r['Close Heavy']), tot(r['Close Light'])
        if a and b: rat_tot.append(a/b)
print('cH/cL startup ratio median', round(st.median(rat),2), 'range', round(min(rat),2), round(max(rat),2), 'n', len(rat))
print('cH/cL recovery ratio median', round(st.median(rat_rec),2), 'n', len(rat_rec))
print('cH/cL total ratio median', round(st.median(rat_tot),2), 'n', len(rat_tot))
# recovery vs startup in cH
rs = [r['Close Heavy'][2]/r['Close Heavy'][0] for r in rows.values() if 'Close Heavy' in r and r['Close Heavy'][2] and r['Close Heavy'][0]]
print('cH recovery/startup median', round(st.median(rs),2))
