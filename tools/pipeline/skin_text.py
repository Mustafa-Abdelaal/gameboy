"""Small edits of a skin .tres as text, for the one-command Star Rail import (toon step, weapon step). Standard library only.

    add_ext(text, "Resource", "res://x.tres", "toon")  adds an [ext_resource ...] line (nothing when that id exists)
    set_field(text, "toon_preset", 'ExtResource("toon")')  replaces the line `toon_preset = ...` or adds it at the end
    get_field(text, "weapon_offset")                   the text after `=` or None
"""
import re


def add_ext(text, kind, path, rid):
    if re.search(r'\[ext_resource [^\]]*id="%s"\]' % re.escape(rid), text):
        return text
    line = '[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, rid)
    lines = text.split("\n")
    last = max((i for i, l in enumerate(lines) if l.startswith("[ext_resource")), default=0)
    lines.insert(last + 1, line)
    return "\n".join(lines)


def get_field(text, name):
    m = re.search(r"^%s = (.*)$" % re.escape(name), text, re.M)
    return m.group(1) if m else None


def set_field(text, name, value):
    line = "%s = %s" % (name, value)
    if re.search(r"^%s = .*$" % re.escape(name), text, re.M):
        return re.sub(r"^%s = .*$" % re.escape(name), lambda _: line, text, count=1, flags=re.M)
    return text.rstrip("\n") + "\n" + line + "\n"
