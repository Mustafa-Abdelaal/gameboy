"""What a clip is (walk, run, dash, stop, turn, launch, air, land, get_up, hit, fall, draw, sheathe, idle, entrance) and what its hero holds
(one_hand, two_hand, big, bare, caster, bow, or any: fits every hand). Worked out from the clip's name and its index numbers, when an index is
loaded, so old index files need no rebuild. find_clip.py, index_export.py and move.py use it."""
import glob
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = json.load(open(os.path.join(HERE, "clip_sources.json"), encoding="utf-8"))
WEAPONS = ("one_hand", "two_hand", "big", "bare", "caster", "bow", "any")
NAMES = [("walk", r"walk(?!ie|.*stop)|crouch_fwd"), ("dash", r"fastrun(?!stop|_turn)|sprint|sword_dash|shield_dash"), ("run", r"(?<!fast)run(?!stop|_turn|_bs)|jog"),
         ("start", r"run_bs"), ("stop", r"runstop|slide_exit"), ("walk_stop", r"walkstop"), ("turn", r"(?:^|_)turn_?(?:\d|left|right)|run_turn"), ("launch", r"hit_throw|die_fly|knockback|getting smashed"),
         ("get_up", r"revive|laytoidle|get_?up"), ("hit", r"hit|behit|react|break_occur"), ("fall", r"(?:^|_| )(?:die|death|dying|defeat)"), ("jump", r"jump|(?:^|_)roll\b|butterfly|flip kick"),
         ("draw", r"draw(?!ing sword|.*loop)|withdrawing"), ("sheathe", r"sheath"), ("idle", r"standby|idle|_ready|_loop$"), ("entrance", r"appear|entry")]
FREE = {"walk", "run", "dash", "start", "stop", "walk_stop", "turn", "launch", "get_up", "hit", "fall", "jump"}      # the hands do nothing a weapon would change


KINDS = ("punch", "kick", "sword", "cast", "bow", "run", "hurt", "idle", "death", "other")
# Tried in this order on the clip name alone, so "Hit_L" is a reaction before anything else looks at it.
KIND_NAMES = (
    ("death", r"\bdie\b|death|defeat|dying|\bdead\b"),
    ("hurt", r"\bhit\b(?! combo)|hit react|be ?hit|hurt|\bstun|react|stagger|knock|smashed|\bdamage|\bdmg"),
    ("idle", r"stand ?by|idle|waiting|stance|\bready\b|breathing"),
    ("run", r"run|walk|sprint|\bdash|\bdsh|\bjog"),
    ("bow", r"\bbow\b|arrow|shoot"),
    ("kick", r"kick|chapa|giratoria|roundhouse"),
    ("punch", r"punch|\bhook|\bjab|upper ?cut|fist|elbow"),
    ("sword", r"sword|slash|blade|katana|iaido|\bstab|sheath|\bdraw"),
    ("cast", r"\bcast|magic|spell|summon|\bbuff"),
)
ATTACK = r"attack|skill|\batk|combo|ultra|\bult\b"
HELD_KIND = {"one_hand": "sword", "two_hand": "sword", "big": "sword", "bare": "punch", "caster": "cast", "bow": "bow"}


def name_words(name):
    """"Ani_Skill01_HitL" -> "ani skill 01 hit l": a clip name as separate small words."""
    s = re.sub(r"([a-z])([A-Z])", r"\1 \2", name)
    s = re.sub(r"([A-Za-z])(\d)", r"\1 \2", s)
    return re.sub(r"[^A-Za-z0-9]+", " ", s).strip().lower()


def kind(name, held=None):
    """What a clip most likely is, guessed from its name. held: what the hero holds, which only decides for a plain attack or skill."""
    words = name_words(name)
    for k, rx in KIND_NAMES:
        if re.search(rx, words):
            return k
    return HELD_KIND.get(held, "other") if re.search(ATTACK, words) else "other"


def tags(e):
    """The kinds one index entry belongs to, most telling first."""
    name = e["id"].split("/")[-1].lower(); out = [t for t, rx in NAMES if re.search(rx, name)]
    if re.search(r"drawweapon\w*as$", name): out = ["draw"]
    if re.search(r"drawweapon\w*bs$", name): out = ["sheathe"]
    if e.get("air"):
        last = e["air"][-1]; out.append("air")
        if last["t1"] < e["length"] - .1: out.append("land")
    if e["start"]["height"] == "lying" and e["end"]["height"] in ("upright", "bent knees"): out.append("get_up")
    if e["start"]["height"] != "lying" and e["end"]["height"] == "lying" and "fall" not in out: out.append("fall")
    if "dash" in out and "run" in out: out.remove("run")
    if {"walk", "run", "dash"} & set(out): out = [t for t in out if t not in ("idle", "land")]
    return list(dict.fromkeys(out))


def source(clip_id):
    """The row of clip_sources.json a clip comes from, or {} for one that is only in a hero's own library."""
    return SOURCES["sources"].get(clip_id.split("/")[0], {})


def weapon(e):
    """What the hero of this clip holds."""
    hero, name = e["id"].split("/", 1); row = SOURCES["weapons"].get(hero, {})
    for rx, w in row.get("clips", {}).items():
        if re.search(rx, name, re.I): return w
    if FREE & set(tags(e)) and not e.get("blows"): return "any"
    if {"walk", "run", "dash", "start", "stop", "walk_stop", "turn", "get_up", "fall", "hit", "launch"} & set(tags(e)): return "any"
    w = row.get("is", "any")
    return "two_hand" if w == "one_hand" and e.get("hands", 1) < SOURCES["two_hand_gap"] else w


def fits(clip, wanted):
    """1 = made for this weapon, .5 = close enough or free hands, 0 = made for something else."""
    if not wanted or wanted == clip: return 1
    if clip == "any" or {clip, wanted} <= {"one_hand", "two_hand"} or {clip, wanted} <= {"two_hand", "big"} or {clip, wanted} <= {"bare", "caster"}: return .5
    return 0


ROOT = os.path.dirname(os.path.dirname(HERE))


PREFIX = r"^(?:Avatar_[A-Za-z0-9]+?_\d+_|Avatar_(?:Male|Lady|Girl|Boy|Lad|Miss|Maid|Kid)_|Monster_.+?_\d\d_)"


def name_of(path, src):
    """The clip name of a raw Star Rail file: without the hero's own prefix."""
    return re.sub(src.get("strip", PREFIX), "", os.path.splitext(os.path.basename(path))[0])


def raw_files(src):
    return sorted(p for f in src.get("files", []) for p in glob.glob(os.path.join(ROOT, f), recursive=True))


def in_library(clip_id):
    """The clip's hero is in the game with its imported clips."""
    hero = clip_id.split("/", 1)[0]
    return os.path.isfile(os.path.join(ROOT, "assets/characters", hero, hero + "_imported.res"))


def in_game_ids():
    with open(os.path.join(HERE, "index", "star_rail_in_game.json"), encoding="utf-8") as f:
        return {e["id"] for e in json.load(f)}


def raw(e):
    """This entry was measured on a file outside the game."""
    return "loop" in e


def stock_files(_seen={}):
    """{clip of stock/: (its row in the catalog, its file)}. The files have finger bones; the library the clips are measured from was made without."""
    if not _seen:
        for hero, src in SOURCES["sources"].items():
            if "catalog" in src and os.path.isfile(os.path.join(ROOT, src["catalog"])):
                with open(os.path.join(ROOT, src["catalog"]), encoding="utf-8") as f:
                    rows = json.load(f)["clips"]
                for row in rows:
                    path = "%s/%s" % (src["folder"], row["file"])
                    if os.path.isfile(os.path.join(ROOT, path)):
                        _seen["%s/%s" % (hero, row["id"])] = (row, path)
    return _seen


def can_fetch(e, _seen={}):
    """Can `bring` put this clip on a hero? Only then may find and plan name it."""
    hero = e["id"].split("/", 1)[0]
    if (hero, raw(e)) not in _seen:
        src = source(e["id"])
        _seen[hero, raw(e)] = in_library(e["id"]) if not raw(e) else bool(src) and all(os.path.exists(os.path.join(ROOT, p)) for p in (
            [src["library"]] if src["kind"] == "stock" else [src["rig"], src["bonemap"]] + [os.path.dirname(f.split("*")[0]) for f in src.get("files", [])]))
    return _seen[hero, raw(e)]


def suits(e, hero):
    """The shared runs and turns of Star Rail come once for men and once for women: a hero is offered only his own."""
    body = (source(e["id"]) or {}).get("body") if raw(e) else None
    return body is None or (body == "woman") == (hero in SOURCES["women"])


def wanted(weapon):
    """What a form's WEAPON line puts in the hands. weapon: the line, or none."""
    text = (weapon or "none").lower()
    if text.startswith("none"): return "bare"
    for w, rx in (("bow", r"\bbow\b"), ("big", r"great|\bbig\b|huge|giant|heavy|hammer|\baxe\b"), ("two_hand", r"two[- ]hand|both hands"), ("caster", r"staff|wand|cane|book|orb")):
        if re.search(rx, text): return w
    return "one_hand"
