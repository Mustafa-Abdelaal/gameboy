"""Read the plain fields of a Godot .tres data file from Python (no Godot needed).

    from tres_data import load_limits;  lim = load_limits()      # content/clip_marks/hsr_guess_limits.tres
    fields = read_tres("content/clip_marks/fit_limits.tres")      # {"plant_height_m": 0.05, ...}

Understands what the pipeline's data files use: numbers, true/false, "text", &"name", PackedStringArray(...),
Packed*Array(...), Vector3(...), Array[...]([...]) and Dictionary[...]({...}) (the type words are dropped).
Anything else raises ValueError, so a new kind of value is noticed instead of silently misread. Standard library only.
"""
import json
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
LIMITS_PATH = os.path.join(ROOT, "content", "clip_marks", "hsr_guess_limits.tres")
_WRAP = re.compile(r"^(Array|Dictionary)(\[[^\]]*\])?$")
_LIST = re.compile(r"^(Packed\w*Array|Vector[234]i?|Color)$")


def _to_json(text):
    """Godot value text -> JSON text."""
    out, stack, i, n = [], [], 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':  # a string, copied as it is
            j = i + 1
            while text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1])
            i = j + 1
        elif c == "&" and text[i + 1:i + 2] == '"':
            i += 1
        elif c.isalpha() or c == "_":
            m = re.match(r"[A-Za-z_][A-Za-z_0-9]*(\[[^\]]*\])?", text[i:])
            word = m.group(0)
            after = text[i + len(word):i + len(word) + 1]
            if after == "(":
                if _WRAP.match(word):
                    stack.append("")
                elif _LIST.match(word):
                    stack.append("]")
                    out.append("[")
                else:
                    raise ValueError("unknown value type %s(...)" % word)
                i += len(word) + 1
            elif word in ("true", "false", "null"):
                out.append(word)
                i += len(word)
            else:
                raise ValueError("cannot read the word '%s'" % word)
        elif c == ")":
            out.append(stack.pop())
            i += 1
        else:
            out.append(c)
            i += 1
    return "".join(out)


def parse_value(text):
    return json.loads(_to_json(text.strip()))


def read_tres(path):
    """The fields under [resource] as {name: value}."""
    text = open(path).read()
    body = text.split("[resource]", 1)[1]
    fields, cur, buf = {}, None, []
    for line in body.splitlines():
        m = re.match(r"^([A-Za-z_][A-Za-z_0-9]*) = (.*)$", line)
        if m and (cur is None or _balanced("\n".join(buf))):
            if cur is not None and cur != "script":
                fields[cur] = parse_value("\n".join(buf))
            cur, buf = m.group(1), [m.group(2)]
        elif cur is not None:
            buf.append(line)
    if cur is not None and cur != "script":
        fields[cur] = parse_value("\n".join(buf))
    return fields


def _balanced(text):
    """True when every bracket and quote in the text is closed (the value is complete)."""
    depth, instr, i = 0, False, 0
    while i < len(text):
        c = text[i]
        if instr:
            i += 2 if c == "\\" else 1
            instr = not (c == '"')
            continue
        if c == '"':
            instr = True
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        i += 1
    return depth == 0 and not instr


def load_limits(path=None):
    return read_tres(path or LIMITS_PATH)
