#!/usr/bin/env python3
"""Check a filled-in moveset sheet (C08 section 2.9) before any clip is made.
Usage: python3 moveset_check.py <moves.md>
Prints FIX lines (must fix) and LOOK lines (a person should judge), then PASS or FAIL.
It checks words only: that every field is filled, every battle moment has a line,
the three attacks differ from each other, and no move breaks the sheet's 'Never' line.
"""
import re, sys, itertools
FIELDS = ["Who", "Body", "Weapon", "Moves like", "Personality", "Speed class", "After a hit",
          "Stance", "Never", "Habit", "Big moves end with", "Defeat", "Victory", "Entrance"]
NEEDED = ["idle", "basic", "light", "heavy", "light_hit", "heavy_hit", "stagger_start",
          "stagger_loop", "stagger_recover", "defeat", "victory", "entrance"]
ATTACKS = ["basic", "light", "heavy"]
TAGS = ["swing", "lead", "feet", "hits", "height"]
CHOICES = {"Speed class": ["fast", "standard", "heavy"], "After a hit": ["brisk", "normal", "lazy"],
           "Stance": ["open", "closed", "open legs, closed arms"]}
text = open(sys.argv[1], encoding="utf8").read()
fix, look = [], []
sheet = {}
for m in re.finditer(r"^([A-Z][A-Za-z ]+):\s*(.*)$", text, re.M):
    sheet[m.group(1).strip()] = m.group(2).strip()
for f in FIELDS:
    if not sheet.get(f) or sheet[f].startswith("<"):
        fix.append(f"FIX  sheet line '{f}:' is empty. Fill it in plain words.")
for f, ok in CHOICES.items():
    v = sheet.get(f, "").lower()
    if v and v not in ok:
        fix.append(f"FIX  '{f}: {sheet[f]}' must be one of: {', '.join(ok)}.")
moves = {}
for m in re.finditer(r"^-\s*([^|]+)\|\s*([a-z_]+)\s*\|([^\n]*)$", text, re.M):
    name, moment, rest = m.group(1).strip(), m.group(2).strip(), m.group(3)
    parts = [p.strip() for p in rest.split("|")]
    tags = {}
    for p in parts[1:]:
        for t in re.finditer(r"(\w+)=([\w-]+)", p):
            tags[t.group(1)] = t.group(2)
    moves.setdefault(moment, []).append((name, parts[0], tags))
for n in NEEDED:
    if n not in moves:
        fix.append(f"FIX  no line for the moment '{n}'. Add '- <Name> | {n} | <what it looks like>'.")
for a in ATTACKS:
    for name, desc, tags in moves.get(a, []):
        miss = [t for t in TAGS if t not in tags]
        if miss:
            fix.append(f"FIX  {name}: add the tags {', '.join(t + '=' for t in miss)} after a second '|'.")
att = [(n, t) for a in ATTACKS for n, d, t in moves.get(a, [])]
for (n1, t1), (n2, t2) in itertools.combinations(att, 2):
    same = [t for t in TAGS if t in t1 and t in t2 and t1[t] == t2[t]]
    diff = [t for t in TAGS if t in t1 and t in t2 and t1[t] != t2[t]]
    if len(diff) < 2 and len(same) + len(diff) == len(TAGS):
        fix.append(f"FIX  {n1} and {n2} differ only in {diff or 'nothing'}. Change at least two of: {', '.join(TAGS)}.")
h = lambda m: int(moves[m][0][2].get("hits", "1")) if moves.get(m) and moves[m][0][2].get("hits", "1").isdigit() else None
if h("basic") is not None and h("heavy") is not None and h("heavy") < h("basic"):
    look.append("LOOK  the heavy has fewer hits than the basic. Fine only if its one hit is clearly bigger.")
never = [x.strip().lower() for x in re.split(r"[,;]", sheet.get("Never", "")) if x.strip()]
for item in never:
    words = re.findall(r"[a-z]+", item)
    if len(words) == 1:   # one word such as "kicks": look for its stem in every move line
        stem = words[0][:-1] if words[0].endswith("s") and len(words[0]) > 4 else words[0]
        for moment, lst in moves.items():
            for name, desc, tags in lst:
                if re.search(r"\b" + stem, desc.lower()):
                    fix.append(f"FIX  {name} mentions '{stem}', but the sheet says Never: {item}.")
    else:                  # a phrase: only a reader can judge it
        look.append(f"LOOK  check that no move does this: '{item}'.")
for line in fix + look:
    print(line)
print(("PASS" if not fix else "FAIL") + f"  {sys.argv[1]}: {len(fix)} FIX, {len(look)} LOOK")
sys.exit(1 if fix else 0)
