#!/usr/bin/env python3
"""Fast first check of the content/ .tres files. Plain Python, no Godot.

A quick first look before anyone queues for the real check, tools/validate_content.gd.
It does NOT replace that check: passing here only means "worth queueing for Godot".

Usage:
  python3 -I tools/check_content_fast.py                 # all of content/
  python3 -I tools/check_content_fast.py content/moves content/characters/welt.tres
  python3 -I tools/check_content_fast.py --changed-only files.txt   # one path per line
  python3 -I tools/check_content_fast.py --warnings      # also list the harmless oddities
  python3 -I tools/check_content_fast.py --json

Exit code: 0 clean (warnings allowed), 1 problems found, 2 the tool itself failed
(including any file it could not read).

Errors it finds:
- A file that does not parse: bad [section] or 'name = value' line, unclosed quote or
  bracket, no header, no single [resource] block, merge-conflict markers, empty file.
- An ext_resource path that does not exist on disk (on the Windows drive a wrong
  upper or lower case letter still passes).
- ExtResource("id") or SubResource("id") that is not declared, a sub-resource used
  above its block, the same id declared twice in one file.
- A header script_class that does not match the script's class_name.
- A field the class script (and its parents) does not @export, and a field set twice
  with two different values.
- The same 'id' in two files of one kind, or an empty id (content_validator.gd:
  _check_duplicate_ids).
- A weapon's signature_owner that is no hero's id (content_validator.gd: _check_weapon_set).
Warnings (Godot loads these fine): unused ext or sub resource, a field set twice with
the same value, an 'id' line on a class with no id field, a skin's move_anims naming no
move, the same entry twice in a flat list, max_stacks above 1.

NOT checked, so the real check is still needed: every other rule in
game/content/content_validator.gd and tools/validate_content.gd. That means numbers out
of range, missing or empty required fields, wrong types, references to the wrong kind of
resource, camera/sound/animation/cue names, kits, encounters and the run, model and floor
checks, whether anything actually loads, and .tscn files.
"""
import argparse
import json
import os
import re
import sys
import traceback
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HEADER_RE = re.compile(r'^\[(gd_resource|ext_resource|sub_resource|resource)\b(.*)\]\s*$')
ATTR_RE = re.compile(r'(\w+)=("(?:[^"\\]|\\.)*"|[^\s\]]+)')
PROP_RE = re.compile(r'^([A-Za-z_][\w/.\-]*) = (.*)$', re.S)
EXT_USE_RE = re.compile(r'ExtResource\(\s*"([^"]*)"\s*\)')
SUB_USE_RE = re.compile(r'SubResource\(\s*"([^"]*)"\s*\)')
EXPORT_VAR_RE = re.compile(r'^@export[\w]*(?:\(.*\))?\s+(?:var\s+(\w+))?')
VAR_RE = re.compile(r'^var\s+(\w+)')
BUILTIN_KEYS = {"script", "resource_name", "resource_local_to_scene", "resource_path"}
# Fields where the same entry twice is normal (two of the same enemy in a fight).
REPEAT_OK = {"enemies", "waves", "party", "pool", "moves"}
# Files opened at the same time. Most of the wait on the Windows drive is per file, not per byte.
THREADS = 16
# Fields holding another file's id as a plain name: field -> script class it names.
NAME_LINKS = {"signature_owner": "CharacterData"}


class Problem:
    def __init__(self, level, path, line, code, msg):
        self.level, self.path, self.line, self.code, self.msg = level, path, line, code, msg

    def as_dict(self):
        return {"level": self.level, "file": self.path, "line": self.line,
                "check": self.code, "message": self.msg}

    def __str__(self):
        return "%s: %s:%d: [%s] %s" % (self.level.upper(), self.path, self.line, self.code, self.msg)


def rel(path):
    return os.path.relpath(path, ROOT).replace(os.sep, "/")


def res_to_disk(res_path):
    return os.path.join(ROOT, res_path[len("res://"):])


def read_text(path):
    """The file's text, or the error that stopped us reading it."""
    try:
        with open(path, "r", encoding="utf-8", newline="") as fh:
            return fh.read()
    except (OSError, UnicodeDecodeError) as err:
        return err


_EXISTS = {}


def exists(path):
    """os.path.exists, remembered: the same scripts are named by hundreds of files and the disk is slow."""
    if path not in _EXISTS:
        _EXISTS[path] = os.path.exists(path)
    return _EXISTS[path]


def strip_strings(text):
    """Returns text with the inside of every "..." string blanked, and whether a
    string is still open at the end. Keeps bracket counting honest."""
    out = []
    in_str = False
    i = 0
    while i < len(text):
        c = text[i]
        if in_str:
            if c == "\\":
                i += 2
                continue
            if c == '"':
                in_str = False
                out.append(c)
        else:
            out.append(c)
            if c == '"':
                in_str = True
        i += 1
    return "".join(out), in_str


def balance(text, depth=0, in_str=False):
    """Carries on counting brackets through text. Returns (depth, open_string, went_negative).
    Strings are skipped. Called once per line, so long values stay fast."""
    negative = False
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if in_str:
            if c == "\\":
                i += 2
                continue
            if c == '"':
                in_str = False
        elif c == '"':
            in_str = True
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
            if depth < 0:
                negative = True
        i += 1
    return depth, in_str, negative


class Section:
    def __init__(self, kind, attrs, line):
        self.kind, self.attrs, self.line = kind, attrs, line
        self.props = []  # (key, value text, line)

    def get(self, key):
        for k, v, _ in self.props:
            if k == key:
                return v
        return None


class TresFile:
    def __init__(self, path):
        self.path = path
        self.rel = rel(path)
        self.sections = []
        self.problems = []
        self.unreadable = False

    def add(self, level, line, code, msg):
        self.problems.append(Problem(level, self.rel, line, code, msg))

    def parse(self, text):
        if isinstance(text, Exception):
            err = text
            self.unreadable = True
            self.add("error", 1, "unreadable", "could not read this file (%s). Nothing in it was checked." % err)
            return
        lines = text.replace("\r\n", "\n").split("\n")
        if not text.strip():
            self.add("error", 1, "parse", "the file is empty.")
            return
        current = None
        i = 0
        n = len(lines)
        while i < n:
            raw = lines[i]
            lineno = i + 1
            if raw.startswith(("<<<<<<<", ">>>>>>>", "=======", "|||||||")):
                self.add("error", lineno, "conflict-marker",
                         "merge-conflict marker '%s'. Pick one side and delete the marker lines." % raw[:7])
                i += 1
                continue
            stripped = raw.strip()
            if not stripped or stripped.startswith(";"):
                i += 1
                continue
            m = HEADER_RE.match(stripped)
            if m:
                attrs = {k: v.strip('"') for k, v in ATTR_RE.findall(m.group(2))}
                current = Section(m.group(1), attrs, lineno)
                self.sections.append(current)
                i += 1
                continue
            if stripped.startswith("[") and stripped.endswith("]") and "=" not in stripped.split(" ")[0] \
                    and re.match(r'^\[\w+( |\])', stripped):
                self.add("error", lineno, "parse", "unknown section header %s." % stripped[:60])
                current = None
                i += 1
                continue
            m = PROP_RE.match(raw)
            if not m:
                self.add("error", lineno, "parse",
                         "this line is not 'name = value' and not a [section] header: %r" % raw[:80])
                i += 1
                continue
            key, value = m.group(1), m.group(2)
            start = lineno
            depth, in_str, neg = balance(value)
            while (depth > 0 or in_str) and i + 1 < n:
                nxt = lines[i + 1]
                if nxt.startswith(("<<<<<<<", ">>>>>>>", "=======")):
                    break
                i += 1
                value += "\n" + nxt
                depth, in_str, neg2 = balance(nxt, depth, in_str)
                neg = neg or neg2
            if depth != 0 or in_str or neg:
                what = "a string is never closed" if in_str else "brackets do not match up"
                self.add("error", start, "parse", "value of '%s': %s (check quotes, [ ], ( ) and { })." % (key, what))
            if value.strip() == "":
                self.add("error", start, "parse", "'%s' has no value after the '='." % key)
            if current is None or current.kind in ("gd_resource", "ext_resource"):
                self.add("error", start, "parse", "'%s = ...' sits outside a [sub_resource] or [resource] block." % key)
            else:
                current.props.append((key, value, start))
            i += 1
        kinds = [s.kind for s in self.sections]
        if not kinds or kinds[0] != "gd_resource":
            self.add("error", 1, "parse", "the first line must be the [gd_resource ...] header.")
        if kinds.count("resource") != 1:
            self.add("error", 1, "parse", "expected exactly one [resource] block, found %d." % kinds.count("resource"))

    @property
    def header(self):
        return self.sections[0] if self.sections and self.sections[0].kind == "gd_resource" else None

    @property
    def main(self):
        for s in self.sections:
            if s.kind == "resource":
                return s
        return None


class Scripts:
    """Reads .gd class scripts: class name, parent, and the fields a .tres may set."""

    def __init__(self):
        self.by_path = {}
        self.by_class = {}
        self.read_errors = []
        types_dir = os.path.join(ROOT, "game", "content_types")
        if os.path.isdir(types_dir):
            for name in sorted(os.listdir(types_dir)):
                if name.endswith(".gd"):
                    self.load(os.path.join(types_dir, name))

    def load(self, path):
        path = os.path.normpath(path)
        if path in self.by_path:
            return self.by_path[path]
        info = {"path": path, "class": None, "extends": None, "fields": set(), "ok": True}
        self.by_path[path] = info
        try:
            with open(path, "r", encoding="utf-8") as fh:
                lines = fh.read().split("\n")
        except (OSError, UnicodeDecodeError) as err:
            info["ok"] = False
            self.read_errors.append((path, str(err)))
            return info
        pending = False
        for line in lines:
            s = line.rstrip()
            if s.startswith("class_name "):
                info["class"] = s.split()[1]
            elif s.startswith("extends "):
                info["extends"] = s.split()[1].strip('"')
            elif s.startswith("@export"):
                m = EXPORT_VAR_RE.match(s)
                mv = re.search(r'\bvar\s+(\w+)', s)
                if mv and not s.startswith(("@export_group", "@export_category", "@export_subgroup")):
                    info["fields"].add(mv.group(1))
                    pending = False
                elif m and not s.startswith(("@export_group", "@export_category", "@export_subgroup")):
                    pending = True
            elif pending and s.strip():
                mv = VAR_RE.match(s.strip())
                if mv:
                    info["fields"].add(mv.group(1))
                if not s.strip().startswith(("#", "@")):
                    pending = False
        if info["class"]:
            self.by_class[info["class"]] = info
        return info

    def fields_of(self, path):
        """All settable fields including parents', or None when the chain can't be followed."""
        info = self.load(path)
        fields = set()
        seen = set()
        while True:
            if not info["ok"] or info["path"] in seen:
                return None
            seen.add(info["path"])
            fields |= info["fields"]
            parent = info["extends"]
            if parent in ("Resource", "RefCounted", "Object"):
                return fields
            if parent is None:
                return None
            if parent.startswith("res://"):
                info = self.load(res_to_disk(parent))
            elif parent in self.by_class:
                info = self.by_class[parent]
            else:
                return None

    def chain(self, path):
        names = []
        info = self.load(path)
        seen = set()
        while info and info["path"] not in seen:
            seen.add(info["path"])
            if info["class"]:
                names.append(info["class"])
            info = self.by_class.get(info["extends"])
        return names


def closest(word, options):
    import difflib
    hit = difflib.get_close_matches(word, sorted(options), n=1, cutoff=0.75)
    return " Did you mean '%s'?" % hit[0] if hit else ""


def check_file(tf, scripts):
    exts = {}
    used_ext = set()
    subs = {}
    used_sub = set()
    for s in tf.sections:
        if s.kind == "ext_resource":
            eid = s.attrs.get("id")
            path = s.attrs.get("path")
            if eid is None or path is None:
                tf.add("error", s.line, "parse", "[ext_resource] needs both path=\"...\" and id=\"...\".")
                continue
            if eid in exts:
                tf.add("error", s.line, "duplicate-id",
                       "ext_resource id \"%s\" is declared twice (first on line %d). Give one a new id." % (eid, exts[eid].line))
            exts[eid] = s
            if not path.startswith("res://"):
                tf.add("error", s.line, "bad-path", "path \"%s\" must start with res://." % path)
            elif not exists(res_to_disk(path)):
                tf.add("error", s.line, "missing-file",
                       "\"%s\" does not exist on disk. Fix the path or add the file." % path)
        elif s.kind == "sub_resource":
            sid = s.attrs.get("id")
            if sid is None:
                tf.add("error", s.line, "parse", "[sub_resource] needs id=\"...\".")
                continue
            if sid in subs:
                tf.add("error", s.line, "duplicate-id",
                       "sub_resource id \"%s\" is declared twice (first on line %d)." % (sid, subs[sid].line))
            subs[sid] = s
    declared_so_far = set()
    for s in tf.sections:
        if s.kind not in ("sub_resource", "resource"):
            continue
        seen_keys = {}
        for key, value, line in s.props:
            if key in seen_keys:
                first_line, first_value = seen_keys[key]
                tf.add("warning" if value == first_value else "error", line, "duplicate-field",
                       "'%s' is set twice in this block (first on line %d). Godot keeps only one." % (key, first_line))
            seen_keys[key] = (line, value)
            bare, _ = strip_strings(value)
            # ids sit inside quotes, so search the raw text but only where the call itself is outside strings
            for m in EXT_USE_RE.finditer(value):
                used_ext.add(m.group(1))
                if m.group(1) not in exts:
                    tf.add("error", line, "undeclared-ext",
                           "'%s' uses ExtResource(\"%s\") but no [ext_resource] line has that id.%s"
                           % (key, m.group(1), closest(m.group(1), exts)))
            for m in SUB_USE_RE.finditer(value):
                used_sub.add(m.group(1))
                if m.group(1) not in subs:
                    tf.add("error", line, "undeclared-sub",
                           "'%s' uses SubResource(\"%s\") but no [sub_resource] block has that id.%s"
                           % (key, m.group(1), closest(m.group(1), subs)))
                elif m.group(1) not in declared_so_far:
                    tf.add("error", line, "sub-order",
                           "'%s' uses SubResource(\"%s\") before its block (line %d). Move that block above this one."
                           % (key, m.group(1), subs[m.group(1)].line))
            if key not in REPEAT_OK and value.startswith("Array[") and "](" in value:
                body = value.split("](", 1)[1]
                # only a flat list: in a list of dictionaries the same name repeating is normal
                if "{" not in bare:
                    items = re.findall(r'(?:Ext|Sub)Resource\("[^"]*"\)|&"[^"]*"', body)
                    dup = sorted({x for x in items if items.count(x) > 1})
                    if dup:
                        tf.add("warning", line, "duplicate-entry",
                               "list '%s' holds %s more than once. Remove the repeat if it is not meant."
                               % (key, ", ".join(dup)))
            if key == "max_stacks":
                try:
                    if float(value.strip()) > 1:  # 1 is a status that simply does not stack
                        tf.add("warning", line, "stack-cap",
                               "max_stacks = %s caps this stacking effect. The owner wants no caps on stacking effects." % value.strip())
                except ValueError:
                    pass
        if s.kind == "sub_resource":
            declared_so_far.add(s.attrs.get("id"))
        # the class script and its fields
        script = s.get("script")
        script_path = None
        if script:
            m = EXT_USE_RE.search(script)
            if m and m.group(1) in exts:
                script_path = exts[m.group(1)].attrs.get("path")
        if s.kind == "resource":
            want = tf.header.attrs.get("script_class") if tf.header else None
            if want and not script_path:
                tf.add("error", s.line, "script-class",
                       "header says script_class=\"%s\" but [resource] has no 'script = ExtResource(...)' line." % want)
            if script_path and script_path.endswith(".gd") and exists(res_to_disk(script_path)):
                info = scripts.load(res_to_disk(script_path))
                if info["ok"] and want and info["class"] != want:
                    tf.add("error", s.line, "script-class",
                           "header says script_class=\"%s\" but %s declares class_name %s." % (want, script_path, info["class"]))
            if want and want not in scripts.by_class and not script_path:
                tf.add("error", 1, "script-class", "no class script named %s was found." % want)
        if script_path and script_path.endswith(".gd") and exists(res_to_disk(script_path)):
            fields = scripts.fields_of(res_to_disk(script_path))
            if fields is not None:
                for key, _, line in s.props:
                    if key in BUILTIN_KEYS or key.startswith("metadata/") or key in fields:
                        continue
                    tf.add("warning" if key == "id" else "error", line, "unknown-field",
                           "'%s' is not a field of %s. Godot drops it silently.%s"
                           % (key, script_path.rsplit("/", 1)[-1], closest(key, fields)))
    for eid, s in exts.items():
        if eid not in used_ext:
            tf.add("warning", s.line, "unused-ext",
                   "ext_resource id \"%s\" (%s) is declared but never used. Delete the line." % (eid, s.attrs.get("path")))
    for sid, s in subs.items():
        if sid not in used_sub:
            tf.add("warning", s.line, "unused-sub", "sub_resource \"%s\" is declared but never used." % sid)


def collect(paths):
    out = []
    for p in paths:
        p = p if os.path.isabs(p) else os.path.join(ROOT, p)
        if os.path.isdir(p):
            for base, dirs, files in os.walk(p):
                dirs.sort()
                for name in sorted(files):
                    if name.endswith(".tres"):
                        out.append(os.path.join(base, name))
        elif os.path.isfile(p):
            if p.endswith(".tres"):
                out.append(p)
        else:
            raise FileNotFoundError("no such file or folder: %s" % p)
    return sorted(set(os.path.normpath(x) for x in out))


def main(argv):
    ap = argparse.ArgumentParser(description="Fast first check of content .tres files (no Godot).")
    ap.add_argument("paths", nargs="*", help="files or folders to check (default: content/)")
    ap.add_argument("--changed-only", metavar="FILE_LIST",
                    help="text file with one path per line; report only on those files")
    ap.add_argument("--warnings", action="store_true", help="list the warnings too, not only count them")
    ap.add_argument("--json", action="store_true", help="print the result as JSON")
    args = ap.parse_args(argv)

    content_root = os.path.join(ROOT, "content")
    report_on = collect(args.paths or [content_root])
    if args.changed_only:
        with open(args.changed_only, "r", encoding="utf-8") as fh:
            wanted = [l.strip() for l in fh if l.strip() and not l.startswith("#")]
        report_on = collect([w for w in wanted if w.endswith(".tres") or os.path.isdir(os.path.join(ROOT, w))])
    # Ids are compared across the whole of content/, whatever was asked for.
    everything = sorted(set(collect([content_root]) + report_on))
    scripts = Scripts()
    parsed = {}
    with ThreadPoolExecutor(THREADS) as pool:
        for path, text in zip(everything, pool.map(read_text, everything)):
            parsed[path] = TresFile(path)
            parsed[path].parse(text)
        # look up every linked file at once; check_file then finds the answers remembered
        links = {res_to_disk(s.attrs["path"]) for tf in parsed.values() for s in tf.sections
                 if s.kind == "ext_resource" and s.attrs.get("path", "").startswith("res://")}
        list(pool.map(exists, links))
    for tf in parsed.values():
        if not tf.unreadable:
            check_file(tf, scripts)

    # ids: unique per kind (the class script the file uses)
    ids = {}
    for path, tf in parsed.items():
        main_block = tf.main
        cls = tf.header.attrs.get("script_class") if tf.header else None
        if main_block and not cls:  # a hand-written header may leave script_class out
            m = EXT_USE_RE.search(main_block.get("script") or "")
            path_of = {s.attrs.get("id"): s.attrs.get("path", "") for s in tf.sections if s.kind == "ext_resource"}
            script_path = path_of.get(m.group(1), "") if m else ""
            if script_path.endswith(".gd") and exists(res_to_disk(script_path)):
                cls = scripts.load(res_to_disk(script_path))["class"]
        if not main_block or not cls:
            continue
        raw = main_block.get("id")
        if raw is None:
            continue
        m = re.match(r'^&?"([^"]*)"$', raw.strip())
        if not m:
            continue
        line = [l for k, _, l in main_block.props if k == "id"][0]
        if m.group(1) == "":
            tf.add("error", line, "empty-id", "id is empty. Give it the file's name without .tres.")
        ids.setdefault((cls, m.group(1)), []).append((tf, line))
    for (cls, ident), owners in ids.items():
        if len(owners) > 1:
            names = ", ".join(o[0].rel for o in owners)
            for tf, line in owners:
                tf.add("error", line, "duplicate-id",
                       "id \"%s\" is used by %d %s files: %s. Ids must be unique per kind." % (ident, len(owners), cls, names))
    by_class = {}
    for (cls, ident) in ids:
        by_class.setdefault(cls, set()).add(ident)
    move_ids = by_class.get("MoveData", set())
    for tf in parsed.values():
        for s in tf.sections:
            for key, value, line in s.props:
                if key in NAME_LINKS:
                    m = re.match(r'^&?"([^"]+)"$', value.strip())
                    known = by_class.get(NAME_LINKS[key], set())
                    if m and m.group(1) not in known:
                        tf.add("error", line, "dangling-id",
                               "'%s' names \"%s\" but no %s has that id.%s"
                               % (key, m.group(1), NAME_LINKS[key], closest(m.group(1), known)))
                if key == "move_anims" and tf.header and tf.header.attrs.get("script_class") == "SkinData":
                    for off, entry in enumerate(value.split("\n")):
                        m = re.match(r'^\s*&?"([^"]+)"\s*:', entry)
                        if m and m.group(1) not in move_ids:
                            tf.add("warning", line + off, "dangling-id",
                                   "move_anims names the move \"%s\" but no move file has that id.%s"
                                   % (m.group(1), closest(m.group(1), move_ids)))

    problems = []
    unreadable = 0
    for path in report_on:
        problems.extend(parsed[path].problems)
        unreadable += 1 if parsed[path].unreadable else 0
    for path, err in scripts.read_errors:
        unreadable += 1
        problems.append(Problem("error", rel(path), 1, "unreadable",
                                "could not read this class script (%s). Files using it had no field check." % err))
    problems.sort(key=lambda p: (p.path, p.line, p.code))
    errors = [p for p in problems if p.level == "error"]
    warnings = [p for p in problems if p.level == "warning"]
    code = 2 if unreadable else (1 if errors else 0)
    if not report_on:
        code = 2
        problems.append(Problem("error", "-", 0, "nothing-checked", "no .tres files were found to check."))
    if args.json:
        print(json.dumps({"files_checked": len(report_on), "errors": len(errors), "warnings": len(warnings),
                          "unreadable": unreadable, "exit_code": code,
                          "problems": [p.as_dict() for p in problems]}, indent=1))
    else:
        for p in problems:
            if p.level == "error" or args.warnings:
                print(p)
        verdict = {0: "CLEAN (still run the Godot check before calling it done)",
                   1: "PROBLEMS FOUND", 2: "TOOL FAILED: something could not be read, result is not trustworthy"}[code]
        hint = " (--warnings lists them)" if warnings and not args.warnings else ""
        print("%s: %d files checked, %d errors, %d warnings%s, %d unreadable."
              % (verdict, len(report_on), len(errors), len(warnings), hint, unreadable))
    return code


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except SystemExit:
        raise
    except BaseException:  # the tool itself broke: never look clean
        traceback.print_exc()
        sys.exit(2)
