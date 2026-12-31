#!/usr/bin/env python3
"""Put the imported Star Rail enemies (tools/pipeline/enemy_table.json) into the run, endless and two encounters,
in place of the five placeholder enemies. Text edits only, so other people's lines in the same files stay as they are."""
import json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OLD = ["mire_gnawer", "hollow_sentinel", "bog_spitter", "marsh_brute"]
table = json.load(open(os.path.join(ROOT, "tools/pipeline/enemy_table.json")))
have = [c for c in table if os.path.exists(os.path.join(ROOT, "content/enemies/%s.tres" % c))]
bosses = [c for c in have if table[c].get("boss")]
hard = [c for c in have if table[c]["stats_from"] == "marsh_brute"]
normal = ["aml_minion02", "aml_minion03"] + [c for c in have if c not in bosses and c not in hard]


def ext(c):
    return '[ext_resource type="Resource" path="res://content/enemies/%s.tres" id="e_%s"]' % (c, c)


def edit(path, first_wave_hard=None, run=False):
    s = open(os.path.join(ROOT, path)).read()
    lines = [ext(c) for c in normal + hard + bosses]
    s = s.replace(ext(OLD[0]), "\n".join(lines))
    for c in OLD[1:]:
        s = s.replace(ext(c) + "\n", "")
    s = re.sub(r'\[ext_resource [^\n]*id="e_time_eater"\]\n', "", s)
    rows = []
    for i, c in enumerate(normal + hard):
        wave = 1
        if run:  # the same steps as the four rows before: most from the start, the rest later, hard ones last
            wave = 5 if c in hard else (3 if i % 3 == 2 else 1)
        rows.append('[sub_resource type="Resource" id="row_%s"]\nscript = ExtResource("rowS")\n'
                    'enemy = ExtResource("e_%s")\nfirst_wave = %d\nweight = 1.0\n' % (c, c, wave))
    block = re.compile(r'(\[sub_resource type="Resource" id="row_(?:%s)"\]\n(?:[^\[\n][^\n]*\n)+\n)+' % "|".join(OLD))
    s = block.sub(lambda m: "\n".join(rows) + "\n", s, count=1)
    s = re.sub(r'pool = Array\[ExtResource\("rowS"\)\]\(\[[^\n]*\]\)', 'pool = Array[ExtResource("rowS")]([%s])'
               % ", ".join('SubResource("row_%s")' % c for c in normal + hard), s)
    boss_list = ", ".join(['ExtResource("e_tyrant")'] + ['ExtResource("e_%s")' % c for c in bosses])
    s = re.sub(r'((?:bosses|boss_pool) = Array\[ExtResource\("\w+"\)\]\()\[[^\n]*\]\)', lambda m: m.group(1) + "[%s])" % boss_list, s)
    open(os.path.join(ROOT, path), "w").write(s)
    print("wired", path, "normal", len(normal), "hard", len(hard), "bosses", len(bosses))


edit("content/run/run.tres", run=True)
edit("content/endless/endless.tres")
for path, swap in (("content/encounters/bog_ambush.tres", {"mire_gnawer": "silvermane_soldier", "hollow_sentinel": "automaton_grizzly"}),
                   ("content/encounters/five_enemies.tres", {"mire_gnawer": "automaton_spider", "bog_spitter": "silvermane_gunner",
                                                             "hollow_sentinel": "silvermane_soldier", "marsh_brute": "automaton_grizzly"})):
    s = open(os.path.join(ROOT, path)).read()
    for old, new in swap.items():
        if new in have:
            s = s.replace("res://content/enemies/%s.tres" % old, "res://content/enemies/%s.tres" % new)
    open(os.path.join(ROOT, path), "w").write(s)
    print("wired", path)
