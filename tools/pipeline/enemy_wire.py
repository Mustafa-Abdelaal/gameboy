#!/usr/bin/env python3
"""Put the imported Star Rail enemies (tools/pipeline/enemy_table.json) into the run and endless.
Text edits only, so other people's lines in the same files stay as they are."""
import json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
table = json.load(open(os.path.join(ROOT, "tools/pipeline/enemy_table.json")))
done = [c for c in table if os.path.exists(os.path.join(ROOT, "content/enemies/%s.tres" % c))]
have = [c for c in done if not table[c].get("hold")]  # "hold": why an imported enemy isn't in the game yet
bosses = [c for c in have if table[c].get("boss")]
hard = [c for c in have if table[c].get("stats_from") == "automaton_grizzly"]
normal = ["aml_minion02", "aml_minion03"] + [c for c in have if c not in bosses and c not in hard]


def ext(c):
    return '[ext_resource type="Resource" path="res://content/enemies/%s.tres" id="e_%s"]' % (c, c)


def edit(path, first_wave_hard=None, run=False):
    s = open(os.path.join(ROOT, path)).read()
    # takes out whatever an earlier run of this script put in, so it can be run again
    names = ["aml_minion02", "aml_minion03"] + done
    for c in names:
        s = s.replace(ext(c) + "\n", "")
    s = re.sub(r'\[ext_resource [^\n]*id="e_time_eater"\]\n', "", s)
    at = s.index('[ext_resource type="Resource" path="res://content/enemies/flame_reaver.tres"')
    s = s[:at] + "".join(ext(c) + "\n" for c in normal + hard + bosses) + s[at:]
    rows = []
    for i, c in enumerate(normal + hard):
        wave = 1
        if run:  # the same steps as the four rows before: most from the start, the rest later, hard ones last
            wave = 5 if c in hard else (3 if i % 3 == 2 else 1)
        rows.append('[sub_resource type="Resource" id="row_%s"]\nscript = ExtResource("rowS")\n'
                    'enemy = ExtResource("e_%s")\nfirst_wave = %d\nweight = 1.0\n' % (c, c, wave))
    block = re.compile(r'\[sub_resource type="Resource" id="row_(?:%s)"\]\n(?:[^\[\n][^\n]*\n)+\n' % "|".join(names))
    first = block.search(s).start()
    s = block.sub("", s)
    s = s[:first] + "".join(r + "\n" for r in rows) + s[first:]
    s = re.sub(r'pool = Array\[ExtResource\("rowS"\)\]\(\[[^\n]*\]\)', 'pool = Array[ExtResource("rowS")]([%s])'
               % ", ".join('SubResource("row_%s")' % c for c in normal + hard), s)
    boss_list = ", ".join(['ExtResource("e_tyrant")'] + ['ExtResource("e_%s")' % c for c in bosses])
    s = re.sub(r'((?:bosses|boss_pool) = Array\[ExtResource\("\w+"\)\]\()\[[^\n]*\]\)', lambda m: m.group(1) + "[%s])" % boss_list, s)
    open(os.path.join(ROOT, path), "w").write(s)
    print("wired", path, "normal", len(normal), "hard", len(hard), "bosses", len(bosses))


edit("content/run/run.tres", run=True)
edit("content/endless/endless.tres")
