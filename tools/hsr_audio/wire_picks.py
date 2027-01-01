"""Copy a hero's picked Star Rail voice lines and move sounds into the game and write his data files.

The picks are docs/research/2026-12-31/voice-picks-four-heroes.md, typed into HEROES below. Writes
assets/audio/<hero>/, content/audio/sounds/<hero>.tres, content/audio/subtitles/<hero>.tres, the sound
fields of content/skins/<hero>_default.tres and one row per file in docs/assets/<hero>.md. Run it once per
hero: it refuses a skin that already has sounds.

  python3 -I tools/hsr_audio/wire_picks.py <inbox/hsr_exports folder> himeko jingliu acheron kafka

Silver Wolf's picks are only typed in below (her pull is listed in docs/assets/silwolf.md).
"""
import os
import shutil
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ARCHIVE = "Ev_archive_vo_avatar_"
SFX = "Ev_sfx_avatar_"

# Voice entry kinds: volume_db, chance, priority, cooldown.
VOICE = {"attack": (-2, 0.8, 2, 0), "light": (-1, 1, 2, 0), "heavy": (-1, 1, 2, 0), "ult": (0, 1, 3, 0),
         "hurt": (-4, 0.7, 0, 1), "hurt_heavy": (-3, 1, 1, 0.5), "die": (-2, 1, 3, 0)}
MOMENTS = ("turn_start", "ultimate_ready", "battle_won", "battle_start", "weakness_break", "healed", "revived")
# Move sound kinds: volume_db, cooldown.
SOUND = {"basic_swing": (-6, 0.1), "basic_hit": (-2, 0.04), "heavy_swing": (-6, 0.1), "heavy_hit": (-2, 0.04),
         "heavy_hit_strong": (-2, 0.04), "ult_cast": (-1, 0.1), "ult_hit": (-2, 0.04), "die": (0, 0.1),
         "turn_begin": (-8, 0.1),
         "light_swing": (-6, 0.1), "light_hit": (-2, 0.04)}


def takes(name, *numbers, prefix=SFX):
    return ["%s%s_%02d" % (prefix, name, n) for n in numbers]


HEROES = {
    "himeko": {
        "speaker": "Himeko", "colour": "0.98, 0.45, 0.3",
        "voice": {
            "attack": [("atk_cast_himeko_01_01", "One at a time!")],
            "light": [("skill_maze_himeko_01", "Burn it all to ash.")],
            "heavy": [("skill_cast_himeko_02_01", "Of course. I don't mind who it is.")],
            "ult": [("ultra_skill_cast_himeko_01", "Humans never hide their hunger to seize the stars... and neither do I.")],
            "hurt": [("hit_light_himeko_01_01", "Just a scratch.")],
            "hurt_heavy": [("hit_heavy_himeko_01_01", "You've got some nerve.")],
            "die": [("die_himeko_01_01", "And I was... only just getting started...")],
            "turn_start": [("turn_begin_himeko_02_01", "Combat is a finely crafted design."),
                           ("turn_begin_himeko_03_01", "I'll have to fix this properly.")],
            "ultimate_ready": [("ultra_skill_select_himeko_01", "You still don't get it, do you...")],
            "battle_won": [("battle_victory_maze_himeko_01", "That's one step closer to the stars.")],
        },
        "sound": {
            "basic_swing": takes("atk_cast_himeko", 1),
            "heavy_swing": takes("skill_cast_himeko", 1, 2, 3, 4, 5),
            "heavy_hit": takes("skill_hit_himeko", 1, 2, 3),
            "heavy_hit_strong": takes("skill_hit_hvy_himeko", 1, 2),
            "ult_cast": takes("ultra_skill_cast_himeko", 1, 2),
            "die": takes("die_himeko", 1, 2),
            "turn_begin": takes("turn_begin_himeko", 1, 2, 3, 4),
        },
        # move -> (swing sound, hit sound); she has no hit sound for the basic or the ultimate
        "moves": {"basic": ("basic_swing", "heavy_hit"), "light": ("basic_swing", "heavy_hit"),
                  "heavy": ("heavy_swing", "heavy_hit_strong"), "ultimate": ("ult_cast", "heavy_hit_strong")},
        "layers": {"heavy_hit_strong": "heavy_hit"},
    },
    "jingliu": {
        "speaker": "Jingliu", "colour": "0.66, 0.82, 1",
        "voice": {
            "attack": [("atk_cast_jingliu_01_01", "The sword's point does not turn back!")],
            "light": [("skill_maze_jingliu_01", "Ride the moon, return to truth.")],
            "heavy": [("skill_cast_jingliu_01_01", "Flying light, pierce!")],
            "ult": [("ultra_skill_cast_jingliu_01", "...I will light up all things!")],
            "hurt": [("hit_light_jingliu_01_01", "No harm done.")],
            "hurt_heavy": [("hit_heavy_jingliu_01_01", "You cannot kill me!")],
            "die": [("die_jingliu_01_01", "Release... at last...")],
            "turn_start": [("turn_begin_jingliu_02_01", "Withdraw now, and I will let you go."),
                           ("turn_begin_jingliu_01_01", "Pointless.")],
            "ultimate_ready": [("ultra_skill_select_jingliu_01", "With this moonlight...")],
            "battle_won": [("battle_victory_maze_jingliu_01", "Winning and losing are not worth a thought.")],
        },
        "sound": {
            "basic_swing": takes("skill01_cast_jingliu", 1, 2, 3, 4),
            "basic_hit": takes("Skill01_Hit_01_Jingliu", 1, 2, 3),
            "heavy_swing": takes("skill02_cast_jingliu", 1, 2, 3, 4),
            "heavy_hit": takes("Skill02_Hit_Jingliu", 1, 2, 3),
            "ult_cast": takes("ultra_skill_cast_jingliu", 1, 2, 3, 4, 5, 6),
            "ult_hit": takes("ultra_skill_hit_jingliu", 1),
            "die": takes("die_01_jingliu", 1, 2),
            "turn_begin": takes("turn_begin_jingliu", 1, 2),
        },
        "moves": {"basic": ("basic_swing", "basic_hit"), "light": ("basic_swing", "basic_hit"),
                  "heavy": ("heavy_swing", "heavy_hit"), "ultimate": ("ult_cast", "ult_hit")},
        "layers": {},
    },
    "acheron": {
        "speaker": "Acheron", "colour": "0.7, 0.55, 1",
        "voice": {
            "attack": [("atk_cast_acheron_01_01", "Where are you going?")],
            "light": [("skill_maze_acheron_01", "Surge forth... lightning of days past.")],
            "heavy": [("skill_cast_acheron_01_01", "That life has vanished like the morning dew."),
                      ("skill_cast_acheron_02_01", "On the still river of the dead, I will send you on your way.")],
            "ult": [("ultra_skill_cast_acheron_01", "...pour down, and flood the river of the dead...")],
            "hurt": [("hit_light_acheron_01_01", "Again?")],
            "hurt_heavy": [("hit_heavy_acheron_01_01", "How familiar...")],
            "die": [("die_acheron_01_01", "Dust... returns to the earth in time...")],
            "turn_start": [("turn_begin_acheron_02_01", "Time to set out."),
                           ("turn_begin_acheron_01_01", "What brought you here... your own will, or fate's?")],
            "ultimate_ready": [("ultra_skill_select_acheron_01", "Rain of tears...")],
            "battle_won": [("battle_victory_maze_acheron_01", "I've taken on yet another sin.")],
        },
        "sound": {
            "basic_swing": takes("Skill01_Acheron", 1, 2),
            "basic_hit": takes("Skill01_Hit_Acheron", 1, 2, 3),
            "heavy_swing": takes("Skill02_Acheron", 1, 2),
            "ult_cast": takes("Skill03_Acheron", 1, 2),
            # only the short takes: a hit sound plays once per blow, and the others run 5 to 12 seconds
            "ult_hit": (takes("Skill03_Hit_01_Acheron", 3, 4) + takes("Skill03_Hit_02_Acheron", 3, 4)
                        + takes("Skill03_Hit_03_Acheron", 3, 4) + takes("Skill03_Hit_Acheron", 1)),
            "die": takes("Die_Acheron", 1, 2),
        },
        # she has no hit sound for the heavy: it uses the ultimate's
        "moves": {"basic": ("basic_swing", "basic_hit"), "light": ("basic_swing", "basic_hit"),
                  "heavy": ("heavy_swing", "ult_hit"), "ultimate": ("ult_cast", "ult_hit")},
        "layers": {},
    },
    "kafka": {
        "speaker": "Kafka", "colour": "0.95, 0.35, 0.65",
        "voice": {
            "attack": [("atk_cast_kafka_01_01", "This won't take long.")],
            "light": [("skill_maze_kafka_01", "Does that hurt?")],
            # an in-fight take: the game has no words for it, so no subtitle until someone listens
            "heavy": [("Ev_vo_avatar_skill_cast_kafka_01", "")],
            "ult": [("ultra_skill_cast_kafka_01", "Time to say goodbye... Bang!")],
            "hurt": [("hit_light_kafka_01_01", "That didn't hurt.")],
            "hurt_heavy": [("hit_heavy_kafka_01_01", "Interesting.")],
            "die": [("die_kafka_01_01", "This... isn't the end.")],
            "turn_start": [("turn_begin_kafka_01_01", "I'll kill every last one of you."),
                           ("turn_begin_kafka_02_01", "Remember how it feels to breathe.")],
            "ultimate_ready": [("ultra_skill_select_kafka_01", "Wonderful times... always pass.")],
            "battle_won": [("battle_victory_maze_kafka_01", "Every human body is beautiful because it is so fragile.")],
        },
        "sound": {
            "basic_swing": takes("atk_cast_kafka", 1, 2, 3, 4, 5, 6),
            "basic_hit": takes("atk_cast_hit_kafka", 1, 2, 3, prefix="EV_sfx_avatar_"),
            "heavy_swing": takes("skill_cast_kafka", 1, 2),
            "heavy_hit": takes("skill_cast_hit_kafka", 1, 2, prefix="EV_sfx_avatar_"),
            "ult_cast": takes("ultra_skill_cast_kafka", 1, 2),
            "ult_hit": takes("ultra_skill_hit_kafka", 1, 2, 3),
            "die": takes("die_kafka", 1, 2),
            "turn_begin": takes("turn_begin_kafka", 1, 2),
        },
        "moves": {"basic": ("basic_swing", "basic_hit"), "light": ("basic_swing", "basic_hit"),
                  "heavy": ("heavy_swing", "heavy_hit"), "ultimate": ("ult_cast", "ult_hit")},
        "layers": {},
    },
    "silwolf": {
        "speaker": "Silver Wolf", "colour": "0.72, 0.6, 1",
        # the subtitles are our own translations of the game's Japanese text
        "note": " (own translation, unchecked)",
        "voice": {
            "light": [("skill_maze_silverwolf_01", "A hundred percent weakness break.")],
            "heavy": [("skill_cast_silverwolf_01_01", "Let's go with one that really hits.")],
            "ult": [("ultra_skill_cast_silverwolf_01", "Hmph, at that speed? Way too slow!")],
            "hurt": [("hit_light_silverwolf_01_01", "Hm?")],
            "hurt_heavy": [("hit_heavy_silverwolf_01_01", "This is bad.")],
            "die": [("die_silverwolf_01_01", "I... I...")],
            "turn_start": [("turn_begin_silverwolf_01_01", "Will you let me have some fun this time?"),
                           ("turn_begin_silverwolf_02_01", "Huh, the enemies respawned.")],
            "ultimate_ready": [("ultra_skill_select_silverwolf_01", "This battle experience needs fixing.")],
            "battle_won": [("battle_victory_maze_silverwolf_01", "Okay, let's go again once you've powered up.")],
            "battle_start": [("high_threat_silverwolf_01", "Looks like a pain.")],
            "weakness_break": [("advantage_silverwolf_01", "You took the bait that fast?")],
            "healed": [("healing_silverwolf_01", "Nice healing.")],
            "revived": [("revive_silverwolf_01", "All right, game on again.")],
        },
        "sound": {
            "basic_swing": takes("atk_cast_silverwolf", 1, 2, 3, 4, 5, 6),
            "basic_hit": takes("atk_hit_hvy_silverwolf", 1, 2, 3),
            "light_swing": takes("atk_maze_silverwolf", 1, 2, 3),
            "light_hit": takes("atk_maze_hit_silverwolf", 1, 2),
            "heavy_swing": takes("skill_cast_silverwolf", 1, 2),
            # the game's event holds 16 takes; four are enough
            "heavy_hit": takes("skill_cast_hit_silverwolf", 1, 2, 3, 4),
            # the second take runs 8.8 seconds, so only the 4.5 second one
            "ult_cast": takes("ultra_skill_cast_silverwolf", 1),
            "die": takes("die_silverwolf", 1, 2),
            "turn_begin": takes("turn_begin_silverwolf", 1, 2),
        },
        # no hit sound was found for the ultimate: it keeps the shared one
        "moves": {"basic": ("basic_swing", "basic_hit"), "light": ("light_swing", "light_hit"),
                  "heavy": ("heavy_swing", "heavy_hit"), "ultimate": ("ult_cast", None)},
        "layers": {},
    },
}


def num(x):
    return "%.1f" % x if x == int(x) else "%g" % x


def variants(paths):
    return ['variants = Array[String]([%s])' % ", ".join('"%s"' % p for p in paths)] if paths else []


def resource(cls, map_script, entry_script, hero, array, blocks):
    head = ('[gd_resource type="Resource" script_class="%s" format=3]\n\n'
            '[ext_resource type="Script" path="res://game/content_types/%s" id="1_map"]\n'
            '[ext_resource type="Script" path="res://game/content_types/%s" id="2_ent"]\n\n') % (cls, map_script, entry_script)
    body = "".join('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("2_ent")\n%s\n\n' % (i, "\n".join(rows)) for i, rows in blocks)
    ids = ", ".join('SubResource("%s")' % i for i, _ in blocks)
    return head + body + '[resource]\nscript = ExtResource("1_map")\nid = &"%s"\n%s = Array[ExtResource("2_ent")]([%s])\n' % (hero, array, ids)


def table(name, rows):
    return "%s = {\n%s\n}\n" % (name, ",\n".join('&"%s": &"%s"' % r for r in rows))


def write(path, text):
    full = os.path.join(REPO, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def wire(source, hero):
    h = HEROES[hero]
    skin = "content/skins/%s_default.tres" % hero
    with open(os.path.join(REPO, skin), encoding="utf-8") as f:
        old_skin = f.read()
    if "move_swing_sounds" in old_skin or "move_voice_sounds" in old_skin:
        sys.exit("%s already has sounds" % skin)
    asset_rows = []

    def copy(name, folder, what):
        rel = "assets/audio/%s/%s/%s.wav" % (hero, folder, name)
        os.makedirs(os.path.dirname(os.path.join(REPO, rel)), exist_ok=True)
        shutil.copyfile(os.path.join(source, hero, "audio", name + ".wav"), os.path.join(REPO, rel))
        kind = "game audio, local learning use only, not for distribution"
        asset_rows.append("| `%s` | %s | Honkai: Star Rail game files (owner's own install, `tools/hsr_audio/pull_sounds.py`, converted with vgmstream) | HoYoverse (game owner) | %s | 2027-01-01 |" % (rel, what, kind))
        return "res://" + rel

    sounds, subtitles = [], []
    for kind, files in h["sound"].items():
        key = "%s_%s" % (hero, kind)
        volume, cooldown = SOUND[kind]
        paths = [copy(n, "sfx", "Move sound: %s" % kind.replace("_", " ")) for n in files]
        rows = ['key = &"%s"' % key, 'path = "%s"' % paths[0], "volume_db = %s" % num(volume), "pitch_random = 0.03"] + variants(paths[1:])
        if kind in h["layers"]:
            rows.append('layers = Array[StringName]([&"%s_%s"])' % (hero, h["layers"][kind]))
        sounds.append((key, rows + ["cooldown = %s" % num(cooldown)]))
    for kind, lines in h["voice"].items():
        key = "%s_vo_%s" % (hero, kind)
        block = ("moment_%s_%s" if kind in MOMENTS else "vo_%s_%s") % (hero, kind)
        paths = [copy(n if n.startswith("Ev_") else ARCHIVE + n, "voice",
                      "Japanese voice line (%s): %s" % (kind.replace("_", " "), '"%s"' % text if text else "no written words") + h.get("note", ""))
                 for n, text in lines]
        volume, chance, priority, cooldown = VOICE.get(kind, (-2, 1, 1, 0))
        rows = ['key = &"%s"' % key, 'path = "%s"' % paths[0], "volume_db = %s" % num(volume)] + variants(paths[1:])
        if kind == "die" and "die" in h["sound"]:
            rows.append('layers = Array[StringName]([&"%s_die"])' % hero)
        if kind == "turn_start" and "turn_begin" in h["sound"]:
            rows.append('layers = Array[StringName]([&"%s_turn_begin"])' % hero)
        rows += ["chance = %s" % num(chance), "priority = %d" % priority, "cooldown = %s" % num(cooldown), 'bus = &"Voice"', "pitch_random = 0.0"]
        sounds.append((block, rows))
        said = ",\n".join('"%s": "%s"' % (os.path.basename(p)[:-4], text) for p, (_, text) in zip(paths, lines))
        subtitles.append((block, ['key = &"%s"' % key, 'speaker = "%s"' % h["speaker"], "color = Color(%s, 1)" % h["colour"], "lines = {\n%s\n}" % said]))

    write("content/audio/sounds/%s.tres" % hero, resource("AudioMap", "audio_map.gd", "audio_entry.gd", hero, "sounds", sounds))
    write("content/audio/subtitles/%s.tres" % hero, resource("SubtitleMap", "subtitle_map.gd", "subtitle_entry.gd", hero, "entries", subtitles))

    move = lambda m: "%s_%s" % (hero, m)
    fields = table("move_swing_sounds", [(move(m), move(s)) for m, (s, _) in h["moves"].items()])
    fields += table("move_hit_sounds", [(move(m), move(s)) for m, (_, s) in h["moves"].items() if s])
    fields += 'defeat_sound = &"%s_vo_die"\n' % hero
    fields += table("move_voice_sounds", [(move(m), "%s_vo_%s" % (hero, v)) for m, v in (("basic", "attack"), ("light", "light"), ("heavy", "heavy"), ("ultimate", "ult")) if v in h["voice"]])
    fields += 'hurt_sound = &"%s_vo_hurt"\nhurt_heavy_sound = &"%s_vo_hurt_heavy"\n' % (hero, hero)
    fields += table("moment_voice_sounds", [(m, "%s_vo_%s" % (hero, m)) for m in MOMENTS if m in h["voice"]])
    write(skin, old_skin.rstrip("\n") + "\n" + fields)

    doc = "docs/assets/%s.md" % hero
    with open(os.path.join(REPO, doc), encoding="utf-8") as f:
        text = f.read().split("\n")
    last = max(i for i, line in enumerate(text) if line.startswith("|"))
    text[last + 1:last + 1] = asset_rows
    write(doc, "\n".join(text))
    print(hero, len([1 for r in asset_rows if "/voice/" in r]), "voice files,", len([1 for r in asset_rows if "/sfx/" in r]), "move sound files")


if __name__ == "__main__":
    for name in sys.argv[2:]:
        wire(sys.argv[1], name)
