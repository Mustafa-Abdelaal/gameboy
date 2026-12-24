"""Which known gesture does a pose sentence of a move form ask for? The gestures and their plain words are data:
`gestures` in move_limits.json. Used by `form` and `find` (they name the gesture of every recipe beat) and by `plan`
(it writes the poses).

A sentence is cut into pieces at commas, "and", "then" and the like. A piece that names a side ("the left hand") is
about that arm, and so are the pieces after it. Pieces that name no side are about the leading hand of the beat.
"""
import difflib
import json
import os
import re

LIB = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "move_limits.json"), encoding="utf-8"))["gestures"]
KNOWN = {k: v for k, v in LIB.items() if isinstance(v, dict) and "role" in v}
BLOWS = ("strike", "toss", "cast")
PART = r"(?:hand|arm|palm|fist|wrist|thumb|elbow|(?:middle |index |first |pointing )?finger(?:tip)?)s?"
SIDED = re.compile(r"\b(left|right)(?: open| raised| flat| cupped)? %s\b" % PART, re.I)
BOTH = re.compile(r"\bboth (?:her |his |open )?%s\b" % PART, re.I)
CUT = re.compile(r"([;.])|[,:]|\b(?:so|and|then|while|as|but|until)\b", re.I)


def forms_of(word):
    """clap -> clap, claps, clapped, clapping ..."""
    out = {word, word + "s", word + "es", word + "ed", word + "d", word + "ing", word + word[-1] + "ed", word + word[-1] + "ing"}
    if word.endswith("e"):
        out.add(word[:-1] + "ing")
    if word.endswith("y"):
        out |= {word[:-1] + "ies", word[:-1] + "ied"}
    return out


PHRASES = {name: [[set().union(*(forms_of(w) for w in part.split("/"))) for part in phrase.split()] for phrase in g["words"]]
           for name, g in list(KNOWN.items()) + [("rest", LIB["rest"])]}


def tokens(text):
    return re.findall(r"[a-z]+", text.lower())


def fits(phrase, words):
    """-> place of the phrase in the words, or None. Small words may stand between its parts."""
    gap = LIB["words_rule"]["max_between"]
    for start in (i for i, w in enumerate(words) if w in phrase[0]):
        at = start
        for part in phrase[1:]:
            at = next((i for i in range(at + 1, min(at + 2 + gap, len(words))) if words[i] in part), None)
            if at is None:
                break
        else:
            return start
    return None


def match(pieces, allowed):
    """The gesture with the longest matching phrase; of two equally long ones the first in the sentence."""
    best = None
    for i, piece in enumerate(pieces):
        words = tokens(piece)
        for name in allowed:
            for phrase in PHRASES[name]:
                at = fits(phrase, words)
                if at is not None and (best is None or (-len(phrase), i, at) < best[0]):
                    best = ((-len(phrase), i, at), name)
    return best[1] if best else None


def nearest(text, allowed, count=2):
    """The gestures whose words look most like the sentence."""
    words = [w for w in tokens(text) if len(w) > 2]

    def like(name):
        return max(sum(max([difflib.SequenceMatcher(None, w, x).ratio() for x in words] or [0]) for w in p.split()) / len(p.split())
                   for phrase in KNOWN[name]["words"] for p in [re.sub(r"/\w+", "", phrase)])
    return sorted(allowed, key=lambda n: (-like(n), n))[:count]


def leads(b):
    return {"both_hands": "RL", "R_": "R", "L_": "L"}.get(b["lead"] if b["lead"] == "both_hands" else b["lead"][:2] if not b["lead"].endswith("foot") else "", "")


def two_sides(piece):
    """"off the left fingertips into the open right palm" -> the part of each hand"""
    found = list(SIDED.finditer(piece))
    other = next((m for m in found if m[1].lower() != found[0][1].lower()), None)
    if not other:
        return [piece]
    small = [m.start() for m in re.finditer(r"\b(?:into|onto|to|with|from|off|on|in|by|against)\b", piece) if found[0].end() <= m.start() < other.start()]
    at = small[-1] if small else other.start()
    return [piece[:at], piece[at:]]


def pieces(b):
    """-> {"R": [pieces], "L": [pieces], "": [pieces that name no side and have no leading hand]}, sides named in the text"""
    out, named, lead = {"R": [], "L": [], "": []}, set(), leads(b)
    now, start = lead, 0
    cuts = [(m.start(), m.end(), bool(m[1])) for m in CUT.finditer(b["pose"])] + [(len(b["pose"]), len(b["pose"]), False)]
    for at, end, full in cuts:
        piece, start = b["pose"][start:at].strip(), end
        for part in two_sides(piece) if piece else []:
            sides = {m[1][0].upper() for m in SIDED.finditer(part)}
            if BOTH.search(part):
                now = "RL"
            elif len(sides) == 1:
                now = sides.pop()
                named.add(now)
            for side in now or [""]:
                out[side].append(part)
        if full:
            now = lead
    return out, named


def acts(b, sentence=""):
    """What each arm does in a beat -> {"R": name, "rest" or None, "L": the same}. A leading hand with a blow and no known word gets None."""
    text, named = pieces(b)
    lead, out = leads(b), {"R": None, "L": None}
    one = [n for n, g in KNOWN.items() if not g.get("both") and n != "cast"]
    two = [n for n, g in KNOWN.items() if g.get("both")]
    ends = [n for n in one if KNOWN[n]["role"] == "end"]
    busy = b["verb"] in BLOWS + ("gesture",)
    if lead == "RL" or (not lead and b["verb"] in ("gesture", "hold")):
        across = match([b["pose"]], [n for n in two if busy and KNOWN[n].get("across")])    # one hand on the other: the sentence is not cut into two sides
        if across:
            return {"R": across, "L": across}
        shared = [p for s in ("R", "L", "") for p in text[s]]
        both = [n for n in two if busy or KNOWN[n]["role"] == "end"] + ["cast"] * (b["verb"] == "cast")
        got = match(shared, both + (one if busy else ends))
        if got in both or (got and lead == "RL" and not named):
            return {"R": got, "L": got}
        if b["verb"] == "cast":
            return {"R": "cast", "L": "cast"}
        if got and not lead and not named:
            return {"R": got, "L": None}
    for side in "RL":
        allowed = one if busy else ends if side in named and (side not in lead or b["verb"] == "hold") else []
        if side in lead or side in named:
            out[side] = match(text[side], allowed) or ("rest" if match(text[side], ["rest"]) else None)
    if b["verb"] in BLOWS and lead in ("R", "L") and out[lead] in (None, "rest"):
        out[lead] = "cast" if b["verb"] == "cast" else match([sentence], [n for n in one if KNOWN[n]["role"] == "strike"])
    return out


SIDE = {"R": "right hand", "L": "left hand"}


def tell(group, sentence, clip_known=False):
    """The lines `form` and `find` print for the beats of one recipe -> [(level, text)]. level: GESTURE, FAIL or WARN"""
    out = []
    for b in group["beats"]:
        lead, got = leads(b), acts(b, sentence)
        busy = b["verb"] in BLOWS + ("gesture",)
        if busy and not lead and not any(v and v != "rest" for v in got.values()):
            out.append(("WARN", "%s: a recipe led by %s. `plan` writes gestures of the hands and arms only" % (b["label"], b["lead"])))
            continue
        gone = [s for s in lead if got[s] in (None, "rest")] if busy else []
        if gone and len(gone) == len(lead):
            near = nearest(b["pose"], [n for n in KNOWN if n != "cast"])
            out.append(("FAIL", 'gesture missing: %s, no known gesture in "%s". Nearest: %s. Fix: say it with words of %s, or ask the main session for a new pose'
                        % (b["label"], b["pose"], " or ".join("%s (%s)" % (n, ", ".join(KNOWN[n]["words"][:3])) for n in near), "one of them")))
            continue
        if len(lead) == 2 and len(gone) == 1 and got[gone[0]] is None:
            has = next(s for s in lead if s != gone[0])
            out.append(("FAIL", 'gesture missing: %s leads with both_hands, but only the %s gets a gesture (%s). Fix: say with known words what the %s does (or that it hangs loose), use words '
                        'for both hands together, or let the row lead with %s_hand' % (b["label"], SIDE[has], got[has], SIDE[gone[0]], has)))
            continue
        said = [(s, v) for s, v in got.items() if v and v != "rest"]
        if said:
            same = len(said) == 2 and said[0][1] == said[1][1]
            out.append(("GESTURE", "%s: %s" % (b["label"], "both hands: " + said[0][1] if same else ", ".join("%s: %s" % (SIDE[s], v) for s, v in said))))
    return out


def gentle(b):
    """Does this strike or toss only let something go (`gentle` of a gesture)? Then it is no blow: nobody asks for speed or a pull-back."""
    return any(KNOWN.get(name, {}).get("gentle") for name in acts(b).values() if name)
