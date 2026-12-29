#!/usr/bin/env python3
"""Cuts the real game sounds that replace the fake ones into assets/audio/ and writes docs/plans/real-sounds.md.

  <python with numpy and soundfile> -I tools/hsr_audio/real_sounds.py [download folder]

Run from the repo root. The download folder (default: inbox/sounds_2026-12-29 of the main checkout) holds
hsr/wav (resolve_event.py + vgmstream), nuns1/wav (Naruto Storm 1 rip) and jojo/seg + jojo/jojo (cut videos).
Sources: H = Star Rail event take, N = Naruto Storm 1 file, J = JoJo file, R = a real file already in the game.
Every output is mono .ogg, silence trimmed, peak -3 dBFS. Balancing loudness is content/audio's job."""
import os, re, sys
import numpy as np
import soundfile as sf

IN = sys.argv[1] if len(sys.argv) > 1 else "/mnt/f/Projects/gameboy/inbox/sounds_2026-12-29"


def H(name, *takes, cap=2.5):
    return [("H", "Ev_sfx_%s_%02d" % (name, t), cap) for t in takes or (1,)]


def A(name, *takes, cap=2.5):
    return H("avatar_" + name, *takes, cap=cap)


def U(name, cap=1.0):
    return H("ui_" + name, cap=cap)


def N(*names, cap=2.5):
    return [("N", n, cap) for n in names]


def J(*names, cap=2.0):
    return [("J", n, cap) for n in names]


def R(*paths):
    return [("R", p, 0) for p in paths]


def W(name, *takes):
    return R(*["welt/sfx/Ev_sfx_avatar_%s_%02d.wav" % (name, t) for t in takes or (1,)])


def E(name):
    return R("sfx/enemies/Ev_sfx_monster_%s.wav" % name)


GROUPS = []


def group(title, folder, rows):
    GROUPS.append((title, folder, rows))


group("Menus and battle screen", "sfx/ui", [
    ("ui_click", "any button in menus and battle", U("global_common_click")),
    ("ui_hover", "pointer or cursor moves onto a button", U("common_gamepad_focus_transfer")),
    ("ui_back", "back and close buttons", U("click_common_cancel")),
    ("ui_confirm", "confirm buttons", U("click_common_confirm")),
    ("ui_error", "something that cannot be done", U("maze_warning")),
    ("ui_denied", "battle: skill that cannot be used now", U("click_common_unselect")),
    ("ui_select", "battle: picking a target or skill", U("click_common_select")),
    ("ui_tick", "battle and options: sliders, cursor steps", U("click_common_slider_plus")),
    ("ui_open", "a window opens (options, pause, chooser)", U("common_popup_open")),
    ("ui_screen", "the wipe between screens", U("common_gamepad_scene_open", 1.5)),
    ("node_select", "run map: picking a place", U("common_gamepad_item_select")),
    ("shop_buy", "shop: buying", H("common_unlock", cap=1.5)),
    ("swap", "battle: swapping hero", U("common_gamepad_roulette_select")),
    ("turn_start", "battle: a turn starts", H("combat_common_mode_check_start", cap=1.5)),
    ("wave_start", "battle: a wave starts", U("combat_start", 3.0)),
    ("skill_point", "battle: skill point gained", U("common_word_click")),
    ("victory", "battle won", U("combat_win", 5.0)),
    ("defeat", "battle lost", U("combat_lose", 5.0)),
    ("ult_ready", "battle: an ultimate becomes ready", U("click_battlePass_lightCone_select", 1.5)),
])

group("Alice", "alice/sfx", [
    ("alice_boop", "Alice's skill: soft ping", U("feedback_phoneMessage_receiveMessage")),
    ("alice_lockon", "Alice marks a target", U("click_battlePass_lightCone_select", 1.5)),
    ("alice_stamp", "Alice's stamp lands", A("skill_cast_hit_clara", 3, cap=1.2)),
])

group("Archer", "archer/sfx", [
    ("archer_light_hit", "Archer light attack lands", A("archer_Skill01_Hit", 1, cap=1.2)),
    ("archer_heavy_hit", "Archer heavy attack lands", A("archer_Skill01_Hit", 4, cap=1.2)),
    ("archer_layer_heavy_metal", "metal ring on the heavy hit", A("saber_Skill02_Hit", 1, cap=1.2)),
    ("archer_ult_draw", "Archer ultimate: the bow is drawn", A("archer_Skill01", 1)),
    ("archer_ult_pierce", "ultimate: the arrow pierces", A("archer_Skill02", 1, cap=2.0)),
    ("archer_layer_pierce", "crack on the pierce", A("archer_Skill01_Hit", 5, cap=1.2)),
    ("archer_ult_hit", "ultimate: final hit", A("archer_Skill01_Hit", 6, cap=1.2)),
    ("archer_ult_converge", "ultimate: blades close in", A("archer_Skill02", 2, cap=3.0)),
    ("archer_ult_mark", "ultimate: target marked", U("click_battlePass_lightCone_select", 1.5)),
    ("archer_layer_mark_glass", "glassy tick on the mark", A("skill_cast_hit_yanqing", 1, cap=1.2)),
])

group("Jotaro", "jotaro/sfx", [
    ("jotaro_stand_appear", "Star Platinum appears", J("wmbM_263")),
    ("jotaro_stand_leave", "Star Platinum leaves", J("wmbM_274")),
    ("jotaro_punch_1", "punch, light", J("wmbM_280", cap=1.0)),
    ("jotaro_punch_2", "punch, medium", J("wmbM_160", cap=1.0)),
    ("jotaro_punch_3", "punch, heavy", J("wmbM_231", cap=1.2)),
    ("jotaro_arm_move", "arm swings", J("wmbM_290", cap=1.0)),
    ("jotaro_time_stop_build", "time stop begins", J("Uu_Z_001", cap=2.5)),
    ("jotaro_time_stop_hit", "punch inside stopped time", J("YG7z_014")),
    ("jotaro_stopped_world_tone", "low drone while time is stopped", J("YG7z_009", cap=7.0)),
    ("jotaro_time_resume", "time starts again", J("Uu_Z_002")),
])

group("Madara", "madara/sfx", [
    ("madara_susanoo_rise", "ultimate: Susanoo rises", N("hugebtl (21)", cap=3.5)),
    ("madara_layer_rise_stone", "stone breaking under the rise", N("battle (127)")),
    ("madara_blade_flare", "ultimate: the blade flares", N("hugebtl (27)")),
    ("madara_blade_1", "ultimate: first blade", N("hugebtl (31)")),
    ("madara_blade_2", "ultimate: second blade", N("hugebtl (6)")),
    ("madara_blade_3", "ultimate: third blade", N("hugebtl (3)")),
    ("madara_layer_boom_1", "boom under blade 1", N("battle (125)")),
    ("madara_layer_boom_2", "boom under blade 2", N("battle (87)")),
    ("madara_layer_boom_3", "boom under blade 3", N("hugebtl (17)")),
    ("madara_layer_deep_1", "low boom under blade 1", N("hugebtl")),
    ("madara_layer_deep_2", "low boom under blade 2", N("battle (12)")),
    ("madara_rocks_fall", "rocks fall back", N("hugebtl (5)", "battle (63)", cap=3.0)),
    ("fr_cast_sweep", "Madara light attack: fiery sweep", N("hugebtl (7)", cap=2.0)),
    ("fr_hit_fall", "Madara light attack: heavy fire hit", N("hugebtl (32)", cap=2.0)),
])

group("Mydei", "mydei/sfx", [
    ("mydei_light_hit", "Mydei light attack lands", A("mydeimos_Skill01_Hit", 1, cap=1.0)),
    ("mydei_heavy_hit", "Mydei heavy attack lands", A("mydeimos_Skill02_Hit", 1, cap=1.0)),
    ("mydei_layer_heavy_stone", "stone under the heavy hit", A("skill_cast_hit_clara", 1, cap=1.2)),
    ("mydei_ult_hit", "ultimate: blows land", A("mydeimos_Skill01_Hit", 2, cap=1.0)),
    ("mydei_ult_heat", "ultimate: heat builds", A("mydeimos_Skill02", 1)),
    ("mydei_layer_heat_rise", "heat swelling", A("mydeimos_Skill02", 2)),
    ("mydei_ult_plates", "ultimate: armour plates", A("mydeimos_Skill01", 1, cap=2.0)),
    ("mydei_layer_plate_b", "second plate", A("mydeimos_Skill01", 2, cap=1.5)),
    ("mydei_layer_plate_c", "third plate", H("boss_hit_w2_xuanlu_01_common", 2, cap=1.2)),
    ("mydei_ult_press", "ultimate: the press down", A("skill_cast_clara", 1)),
    ("mydei_ult_quake", "ultimate: ground quake", H("boss_hit_w2_xuanlu_01_common", 1, cap=1.5)),
    ("mydei_layer_quake_blast", "blast under the quake", A("ultra_skill_hit_welt", 8, cap=1.5)),
    ("knuckle_crack", "Mydei basic: knuckles crack", A("turn_begin_luka", 1, cap=1.0)),
    ("layer_knuckle_b", "second crack", A("turn_begin_luka", 2, cap=1.0)),
    ("layer_knuckle_c", "third crack", A("turn_begin_luka", 3, cap=1.0)),
    ("layer_knuckle_d", "fourth crack", A("turn_begin_luka", 4, cap=1.0)),
])

group("Saber", "saber/sfx", [
    ("saber_light_hit", "Saber light attack lands", A("saber_Skill01_Hit", 1, cap=1.2)),
    ("saber_layer_light_slash", "slash on the light hit", A("saber_Skill01", 1, cap=1.2)),
    ("saber_heavy_hit", "Saber heavy attack lands", A("saber_Skill02_Hit", 1, cap=1.2)),
    ("saber_layer_heavy_metal", "metal on the heavy hit", A("saber_Skill02_Hit", 2, cap=1.2)),
    ("saber_ult_hit", "ultimate: hit", A("saber_Skill02_Hit", 3, cap=1.2)),
    ("saber_ult_gather", "ultimate: light gathers", A("saber_Skill02", 1, cap=4.0)),
    ("saber_layer_gather_tone", "tone under the gather", A("saber_Skill02", 2, cap=3.0)),
    ("saber_ult_crescents", "ultimate: crescent slashes", A("saber_Skill01", 2)),
    ("saber_layer_cres_b", "second crescent", A("saber_Skill01_Hit", 5, cap=1.2)),
    ("saber_layer_cres_c", "third crescent", A("saber_Skill01_Hit", 6, cap=1.2)),
    ("saber_ult_eye", "ultimate: eye flash", U("click_battlePass_lightCone_select", 1.5)),
    ("saber_ult_scatter", "ultimate: the light scatters", A("saber_Skill01_Hit", 7, cap=1.2)),
    ("saber_layer_scatter_blast", "blast under the scatter", A("ultra_skill_hit_seele", 2, cap=2.0)),
])

group("Welt", "welt/sfx", [
    ("welt_lattice_gather", "Welt ultimate: the lattice gathers", W("skill_cast_welt", 1)),
    ("welt_lattice_rise", "lattice rises", W("atk_cast_welt", 2)),
    ("welt_lattice_collapse", "lattice collapses", W("skill_cast_welt", 2)),
    ("welt_lattice_break", "lattice breaks", W("ultra_skill_hit_welt", 7)),
])

group("Enemies", "sfx/enemies", [
    ("enemy_bite", "enemy bite attack", A("atk_cast_hit_serval", 1, 2, 3, cap=1.2)),
    ("layer_enemy_bite", "bite body", A("atk_cast_hit_serval", 1, cap=1.2)),
    ("enemy_spit", "enemy spit attack", A("atk_cast_serval", 1, cap=1.5)),
    ("enemy_stomp", "enemy stomp; also under Madara's blades and Mydei's quake", H("boss_hit_w2_xuanlu_01_common", 1, 2, 3, cap=1.5)),
    ("layer_enemy_stomp", "stomp body", H("boss_hit_w2_xuanlu_01_common", 3, cap=1.5)),
    ("enemy_growl", "enemy growls", H("monster_appear_aml_elite01", cap=2.0)),
    ("enemy_defeat", "enemy dies", H("monster_die_aml_minion01_black", 1, cap=2.0) + H("monster_die_aml_minion01_white", 1, cap=2.0)),
    ("layer_enemy_defeat", "death body", H("monster_die_aml_minion01_black", 2, cap=2.0)),
    ("boss_arrive", "the boss arrives", H("monster_appear_aml_elite01", cap=4.0)),
    ("m2_cast_slash", "minion 2: slash cast", E("skill_01_aml_minion02_01")),
    ("m2_cast_rend", "minion 2: rend cast", E("skill_02_aml_minion02_01")),
    ("m2_hit_slash", "minion 2: slash lands", E("skill_01_hit_aml_minion02_01")),
    ("m2_hit_rend", "minion 2: rend lands", E("skill_02_hit_aml_minion02_01")),
    ("m2_appear", "minion 2 appears", H("monster_appear_aml_minion02", cap=3.0)),
    ("m2_die", "minion 2 dies", E("die_aml_minion02_01")),
    ("m3_cast_pulse", "minion 3: pulse cast", E("skill_01_aml_minion03_01")),
    ("m3_cast_warp", "minion 3: warp cast", E("skill_02_aml_minion03_04")),
    ("m3_hit_pulse", "minion 3: pulse lands", E("skill_01_hit_aml_minion03_01")),
    ("m3_hit_warp", "minion 3: warp lands", E("skill_01_hit_aml_minion03_04")),
    ("m3_appear", "minion 3 appears", H("monster_appear_aml_minion03", cap=3.0)),
    ("m3_die", "minion 3 dies", E("die_aml_minion03_01")),
])

group("Shared combat", "sfx/shared", [
    ("hit_light", "light hit, every unit without its own", A("saber_Skill01_Hit", 1, 2, 3, cap=1.0) + A("atk_cast_hit_sushang", 1, 2, 3, cap=1.0)),
    ("hit_heavy", "heavy hit", A("saber_Skill02_Hit", 1, 2, 3, cap=1.2) + A("mydeimos_Skill02_Hit", 1, cap=1.2)),
    ("hit_heavy_body", "body thud (Gintoki, Mash, layers)", A("skill_cast_hit_clara", 1, cap=1.2)),
    ("layer_hit_heavy", "thud layer", A("skill_cast_hit_clara", 2, cap=1.2)),
    ("hit_crit", "critical hit", A("skill_cast_hit_yanqing", 1, 2, 3, cap=1.2)),
    ("layer_hit_crit", "crit sparkle layer", A("atk_cast_hit_mar7th", 2, cap=1.0)),
    ("hit_shield", "hit on a shield (also Mash)", A("atk_cast_hit_mar7th", 1, 2, 3, cap=1.0)),
    ("buff_up", "a unit is strengthened", A("skill_cast_bronya", 1, 2, cap=2.0)),
    ("debuff_down", "a unit is weakened", A("skill_cast_pela", 1, 2, cap=2.0)),
    ("status_apply", "a status is put on a unit", A("skill_cast_hit_silverwolf", 1, 2, cap=1.2)),
    ("heal", "healing", A("skill_cast_natasha", 1, 2, cap=1.5)),
    ("layer_heal", "heal shimmer", A("skill_cast_hit_tingyun", 2, cap=1.8)),
    ("bleed_tick", "bleed damage ticks", A("atk_cast_hit_luka", 1, cap=0.8)),
    ("swing", "light weapon swing", A("atk_cast_sushang", 1, 2, cap=0.8) + A("atk_cast_danheng", 1, cap=0.8)),
    ("swing_heavy", "heavy swing (also Gintoki)", A("skill_cast_clara", 1, 2, cap=1.5) + A("skill_cast_danheng", 1, cap=1.5)),
    ("slash", "blade slash effect", A("saber_Skill01", 1, 2, cap=1.0) + A("atk_cast_danheng", 2, cap=1.0)),
    ("pistol_shot", "gun shot", H("monster_skill_01_soldiergun", 2, cap=1.0)),
    ("pistol_reload", "gun reload", []),
    ("hero_defeat", "a hero falls", A("Die_natasha", 1, cap=2.0) + A("Die_arlan", 1, cap=2.0)),
    ("layer_hero_defeat", "fall body", A("Die_arlan", 2, cap=2.0)),
    ("ultimate_charge", "any ultimate winds up", A("ultra_skill_cast_asta", 1) + A("ultra_skill_cast_natasha", 1) + A("ultra_skill_cast_asta", 2)),
    ("layer_ultimate_charge", "wind-up layer", A("ultra_skill_cast_natasha", 2)),
    ("ultimate_blast", "any ultimate lands", A("ultra_skill_hit_danheng", 1, cap=1.5) + A("ultra_skill_hit_welt", 7, cap=1.5)),
    ("layer_ultimate_blast", "blast layer (also Gintoki, Madara)", A("ultra_skill_hit_seele", 1, cap=2.0)),
    ("glass_001", "glass tinkle (buff, screen change)", A("atk_cast_hit_mar7th", 3, cap=1.0)),
    ("boss_break", "the boss's guard shatters", A("atk_cast_hit_mar7th", 1, cap=1.5) + A("skill_cast_hit_yanqing", 2, cap=1.5) + A("skill_cast_mar7th", 1)),
    ("layers_break", "the screen shatters between scenes", A("skill_cast_mar7th", 1) + A("skill_cast_hit_yanqing", 3, cap=1.5)),
    ("break_layer_crit", "crack under a break", A("skill_cast_hit_yanqing", 2, cap=1.2)),
    ("break_layer_blast", "blast under a break", A("ultra_skill_hit_welt", 8, cap=1.5)),
    ("layer_lattice_hum", "low hum (ultimates of Welt, Madara)", W("ultra_skill_loop_welt", 1)),
    ("layer_lattice_ring_a", "ringing layer a", A("skill_cast_hit_tingyun", 1, cap=2.0)),
    ("layer_lattice_ring_b", "ringing layer b", A("skill_cast_hit_tingyun", 3, cap=2.0)),
    ("layer_lattice_bell_a", "bell, low", A("skill_cast_fuxuan", 1, cap=3.0)),
    ("layer_lattice_bell_b", "bell, middle", A("skill_cast_fuxuan", 2, cap=2.5)),
    ("layer_lattice_bell_c", "bell, high", A("atk_cast_fuxuan", 2, cap=1.5)),
    ("layer_lattice_suck", "inward suck", A("atk_cast_seele", 1, cap=1.5)),
    ("layer_lattice_glass_a", "glass burst a", A("skill_cast_hit_yanqing", 1, cap=1.2)),
    ("layer_lattice_glass_b", "glass burst b", A("atk_cast_hit_mar7th", 1, cap=1.2)),
    ("layer_lattice_thud", "heavy thud", A("ultra_skill_hit_welt", 7, cap=1.5)),
    ("layer_lattice_chime", "chime tail", A("skill_cast_hit_tingyun", 2, cap=2.0)),
])

SOURCE = {"H": "Star Rail", "N": "Naruto Storm 1", "J": "JoJo Heritage for the Future", "R": "Star Rail, already in the game"}


def source_path(kind, name):
    if kind == "H":
        return os.path.join(IN, "hsr/wav", name + ".wav")
    if kind == "N":
        return os.path.join(IN, "nuns1/wav", name + ".wav")
    folder = "jojo" if name.startswith("Uu_") else "jojo/seg"
    for p in (os.path.join(IN, folder, name + ".wav"), os.path.join(IN, "jojo/seg", name + ".wav")):
        if os.path.exists(p):
            return p
    return os.path.join(IN, "jojo", name + ".wav")


def cut(src, dst, cap):
    data, rate = sf.read(src, dtype="float32", always_2d=True)
    mono = data.mean(axis=1)
    peak = float(np.abs(mono).max())
    if peak < 0.001:
        raise ValueError("silent: " + src)
    loud = np.nonzero(np.abs(mono) > peak * 0.01)[0]
    mono = mono[max(loud[0] - int(rate * 0.005), 0):loud[-1] + int(rate * 0.02)]
    if cap and len(mono) > int(cap * rate):
        mono = mono[:int(cap * rate)].copy()
        fade = int(rate * min(0.15, cap / 4))
        mono[-fade:] *= np.linspace(1, 0, fade, dtype="float32")
    mono = mono * (10 ** (-3 / 20) / float(np.abs(mono).max()))
    sf.write(dst, mono, rate, format="OGG", subtype="VORBIS")


def main():
    made, missing, lines, counts = {}, [], [], []
    for title, folder, rows in GROUPS:
        done = 0
        lines += ["", "## " + title, "", "| Entry | Where it plays | Real sound (under `assets/audio/`) | From |", "|---|---|---|---|"]
        for key, where, sources in rows:
            files, origin, bad = [], [], []
            for kind, name, cap in sources:
                if kind == "R":
                    if os.path.exists("assets/audio/" + name):
                        files.append(name)
                        origin.append(SOURCE[kind])
                    else:
                        bad.append(name)
                    continue
                if (name, cap) not in made:
                    src = source_path(kind, name)
                    if not os.path.exists(src):
                        bad.append(name)
                        continue
                    stem = name
                    if kind == "N":
                        stem = "nuns1_" + re.sub(r"\W+", "_", name).strip("_")
                    if kind == "J":
                        stem = "hftf_" + name
                    dst = "%s/%s.ogg" % (folder, stem)
                    if any(dst == v for v in made.values()):
                        dst = "%s/%s_short%d.ogg" % (folder, stem, int(cap * 10))
                    os.makedirs("assets/audio/" + folder, exist_ok=True)
                    cut(src, "assets/audio/" + dst, cap)
                    made[(name, cap)] = dst
                files.append(made[(name, cap)])
                origin.append("%s `%s`" % (SOURCE[kind], name))
            if bad:
                missing.append("%s: no source %s" % (key, ", ".join(bad)))
            done += bool(files)
            lines.append("| `%s` | %s | %s | %s |" % (key, where, "<br>".join("`%s`" % f for f in files) or "MISSING", "<br>".join(origin) or "-"))
        counts.append((title, len(rows), done))
    total = sum(c[1] for c in counts)
    done = sum(c[2] for c in counts)
    head = ["# Real sounds in place of the fake ones", "",
            "Made by `tools/hsr_audio/real_sounds.py` (edit the list there, not this file).",
            "A \"fake\" sound is one built by a script (`tools/make_*_sounds.py`, `pipeline/jotaro/make_sounds.py`) or a",
            "free stock beep from `sfx/kenney/`. The entries are the sound list in `content/audio/audio.tres`.",
            "Wiring them in is a separate job (queue item S2); nothing in the game plays them yet.", "",
            "The Star Rail picks were made mostly from the game's own event names and lengths, the Naruto, JoJo and",
            "glass/bell picks from an AI (Gemini) listening. Nobody has judged them by ear in the game.", "",
            "Missing: `pistol_reload`. The Star Rail event that fits (the soldier gun's stagger recovery) has no sound in",
            "the installed game, and no other real reload sound was collected.", "",
            "| Group | Entries | Replaced | Missing |", "|---|---|---|---|"]
    head += ["| %s | %d | %d | %d |" % (t, n, d, n - d) for t, n, d in counts]
    head += ["| All | %d | %d | %d |" % (total, done, total - done)]
    open("docs/plans/real-sounds.md", "w").write("\n".join(head + lines) + "\n")
    print("entries", total, "replaced", done, "files", len(made))
    print(counts)
    print("\n".join(missing))


main()
