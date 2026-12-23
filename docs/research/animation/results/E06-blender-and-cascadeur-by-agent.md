# E06: Driving Blender or Cascadeur from an AI agent

Research date: 2026-12-23. Web pages were opened on that date (some through a stored copy; the copy's date is given where the tool showed one). Tests were run on that date with repo files from `main` at commit `d77c3d5` and Blender 5.3.1 as the `bpy` Python package on a Linux machine with no graphics card. Cascadeur could not be run here (it needs an account and a desktop with a screen). Frame counts are at 60 frames per second.

This report builds on brief 14 ([`../../results/14-animation-sources-and-motion-generation.md`](../../results/14-animation-sources-and-motion-generation.md)) for Cascadeur's plans and import formats, and on E03 ([`E03-ai-motion-tools.md`](E03-ai-motion-tools.md)) for the Blender import route into Godot. Those are not repeated.

## 1. Read this first

1. **The answer:** no, not for ordinary moves. Keep the small model writing **recipes**. Both tools can now be driven by an agent through MCP, but what they add (Blender's curve shapes, Cascadeur's physics and AI in-betweening) either already exists in recipes, needs a person looking at a screen, or does not work for weapon attacks. Writing raw Blender rotations is worse than a recipe: the same arm raise needs different numbers on every rig we have (section 2.3). Use Blender only as a hidden helper the agent calls headless (for pictures or file work), and try Cascadeur by hand only for jumps and heavy landings.
2. **How sure:** high on what each tool's scripting and MCP can do, prices, limits and export (read in the makers' own pages, or run here). Medium on the overall judgment. **Low on Cascadeur's quality on our moves**: nobody ran it on our characters.
3. **Try this first:** nothing new for the agent. If the owner wants to test Cascadeur, take the 14-day Pro trial on the Windows PC, rig one character with fewer than 120 joints in the scene, key one heavy attack from its recipe's poses, press AutoPhysics, export FBX, import it with `tools/anim/import_clip.sh`, and compare its `sheet.sh` strip with the recipe's.

**How to read the marks**

- **verified**: I read the original source (the maker's own page, documentation or code) or ran it myself. My tests are T1 and T2 (section 2.2).
- **reported**: someone else says so (news sites, other people's tools, other reports in this folder when I did not redo their work).
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Clip | One saved movement, like a slash or an idle. |
| Key, key pose | A pose set at one moment. The tool fills in the frames between keys. |
| Recipe | This project's small JSON file of key poses that the build turns into a clip. Angles are written in **model space**: about the character's own left-right, up and forward axes, the same on every rig. |
| Rig, skeleton | The bones a clip moves. Every bone has its own **local axes**, which differ from model to model. |
| Script, scripting | A small program that drives a tool instead of a person clicking. Blender and Cascadeur both run Python scripts. |
| Headless | Running a program with no window, from a command. Blender can do this; Cascadeur cannot (as far as its documents say). |
| MCP (Model Context Protocol) | A standard plug that lets an AI assistant such as Claude call a program's functions, for example "run this Python in Blender". |
| F-curve | Blender's curve for one number over time (say the arm's rotation). Each key on it has an **interpolation** (how the curve goes to the next key) and, for some types, an **easing** (whether it speeds up at the start, the end or both). |
| Back easing | A Blender curve shape that goes a little past the target and comes back: overshoot and settle in one setting. |
| AutoPhysics | A Cascadeur tool that works out a physically believable version of your motion (body balance, jumps, weight) and shows it as a "ghost" you can snap the character to. |
| AutoPosing | A Cascadeur tool: drag one hand or foot and the rest of the body follows in a believable way. |
| AI in-betweening | Filling the frames between keys with a trained model instead of a plain curve. |
| Bake, baking | Turning curves into one stored value per frame. |
| GLB, FBX | The two 3D file types our importer (`tools/anim/import_clip.sh`) reads. |

### 2.2 What I tested, and how far to trust it

| Test | What it is | Files (in `E06-scripts/`) | Mark |
|---|---|---|---|
| T1 | Imported six of our models into Blender 5.3.1 and worked out, for each, the Blender bone rotation a script must type to raise the right upper arm 90° forward. This is what an agent writing Blender keys directly would have to know. | `arm_raise.py`, `t1_arm_raise.json`, `mixamo_colon_names.json` | verified |
| T2 | An "agent-style" Blender script, headless: import Saber, key a 5-key right-arm slash, put Blender's Back easing on the strike, export GLB at 60 fps, re-import it and measure the wrist path, and render one picture without a graphics card. | `t2_roundtrip.py`, `t2_check.py`, `t2_wrist_path.txt`, `images/t2_saber_frame26_cycles.png` | verified (one move, two bones) |
| T3 | Reading only: Blender Lab's MCP tool list, the community "MCP for Blender", Cascadeur's 2026.3 notes, Python API, action list, AutoPhysics and in-betweening help, plans page, and a community Cascadeur MCP. | (sources) | as marked |

Limits: Cascadeur was not run. The exported GLB from T2 was not run through Godot here; E03 already checked that Blender-made GLB files import with `import_clip.sh`. No small model wrote the scripts: I wrote them, acting as the agent would.

### 2.3 Writing Blender rotations directly is harder than writing a recipe

Recipes say "rotate the right upper arm by [x, y, z] about the character's own axes", and `tools/anim/pose_lib.gd` turns that into each rig's bone rotations. A Blender script has no such layer: it types rotations in each bone's own axes. T1 shows how different those are for one and the same move, "right upper arm 90° forward" (Blender XYZ angles, degrees) [T1, verified]:

| Model | Skeleton family | Bone | Blender angles a script must type |
|---|---|---|---|
| Saber | Star Rail export (`hsr_unity`) | `Shoulder_R` | 55.9, −25.4, 57.2 |
| Welt | Star Rail export (`hsr_unity`) | `Shoulder_R` | 44.2, −25.9, 66.8 |
| Kiana (`kiana_rigged.glb`) | Mixamo | `mixamorig:RightArm` | −42.7, 61.4, −87.5 |
| Gintoki | J-Stars | `SHOULDER_R` | 90.0, 0.0, 0.0 |
| Raiden Shogun | 3ds Max Biped (`bip001`) | `Bip001 R UpperArm` | 64.5, −37.1, −84.7 |

Even two Star Rail models with the same bone names differ by 11.7° and 9.6° on two of the three angles. So a small model cannot reuse numbers between characters in Blender; it would have to rebuild what `pose_lib.gd` already does. The repo's own bone maps also did not match Blender's names for Kiana (Blender keeps `mixamorig:` with a colon; `mixamo.json` has bare names), which needed a fix file [T1, verified].

### 2.4 The Blender route

**Agent connection (MCP).**

- **Blender Lab MCP server** (made by the Blender Foundation's Blender Lab, in Claude's connector list since April 2026, needs Blender 5.1 or newer) [S1, S2, verified page; S3, reported]. It has 27 tools [S4, verified tool list]. Two run any Python: `execute_blender_code` (in the open Blender) and `execute_blender_code_for_cli` (in a **background Blender with no window**). Others read the scene, search the Python and manual docs, take screenshots of Blender's window, and render. **None is about animation**: keys, bones and clips are reached only by writing Python. Blender's page warns that the server "runs LLM-generated code in Blender with no safeguards" against deleting or sending away data, and advises a separate machine or a copy [S2, verified].
- **MCP for Blender** (community, formerly `blender-mcp`, MIT licence, about 36k GitHub stars) also runs any Python (`execute_blender_code`), captures the viewport and imports assets; its socket has no password, so it must stay on the local machine [S5, reported].
- The background tool fits this repo's rule "never open a window on the owner's desktop" (`CLAUDE.md`), and the repo already runs Blender headless for file work (`tools/blender/run_blender.sh`) [verified].

**What Blender adds over a recipe.**

- **Curve shapes per key.** Bezier, Linear, Constant and easing types such as Back (overshoot) [T2, verified in code]. Recipes already have seven per-key eases (`linear, in, out, inout, snap, over, hold`) in `pose_lib.gd`, so the brief's line "cannot yet set easing per key" is out of date [verified in code]. The new part is fine control (Back's amount, handle shapes), not a missing feature.
- **Bone stretch.** Blender can key bone scale; recipes cannot (brief). That is the one real gap, for squash and stretch.
- **Secondary motion add-ons.** Wiggle 2 (GPL, version 2.2.5 of 21 June 2026, Blender 4.2 and newer) adds spring motion to bone chains such as hair [S6, verified page]. Godot already does this at run time, and E02 found springs on arms swing 57° to 174° too far, so this is for hair and cloth only (see D01).
- **No auto-physics for a body and no AI in-betweening** built in. The only AI in-betweener for Blender is ML Motion Inbetweener, whose weights may not be used in anything sold (E03) [reported from E03].

**What happened in T2** [verified]:

1. Import, keying and export took about 1.1 s; a 320×320 picture took 0.3 s with the Cycles renderer on the processor. The Workbench and EEVEE renderers **crashed** the process here because the machine has no `libEGL` graphics library, so a cloud agent must use Cycles, or have that library installed.
2. Blender 4.4 and later keep a clip's curves inside "slots"; the old `action.fcurves` call fails and the script must use `bpy_extras.anim_utils.action_get_channelbag_for_slot`. Older tutorials, and small models trained on them, use the old call.
3. glTF stores time in seconds. A re-import into a scene still at Blender's default 24 frames per second gave frame numbers 2.5 times too small for the same moments; setting the scene to 60 before import fixed it.
4. Because one curve mixed Bezier and Back, the exporter **baked** the clip to one value per frame ("Baking animation because there are keyframes with different interpolation methods in one channel"). That is fine for Godot, but the clip arrives with no editable keys.
5. Back easing (amount 1.2) on the strike made the wrist go 1.7 cm past the contact position two frames after the strike and settle by the contact key. That is small; E02 suggests about 9° of overshoot on the arm, which needs a larger setting or an extra key.
6. On the first try I put the contact pose **behind** the character, because I mixed up which way she faces once Blender turns the file upright (she faces −Y in Blender). The script ran without any error. A recipe has a lint step (`pose_lib.validate_recipe`) and frame strips (`sheet.sh`); a raw Blender script has neither unless we write them.

### 2.5 The Cascadeur route

**Agent connection.**

- **Official MCP since 2026.3** (current build 2026.3.2, 15 December 2026) [S7, S8, verified]. The release notes say only that MCP servers are registered with **Scripts → MCP → Register MCP**, and that it ignores requests from web pages; they list no tools [S8, verified]. The release post names Claude Code and says you give instructions in plain words, then refine by hand [S7, verified]. The plans page says MCP is included on every plan, Free too [S9, verified].
- **Python API** (`csc` module; 2026.3 switched to Python 3.14) [S8, S10, verified]. It has classes for AutoPhysics (`csc.tools.AutoPhysicTool`), AutoPosing (`csc.tools.AutoPosingTool`), keys and intervals (`csc.layers.layer.Key`, `Interval`, `Interpolation`) and FBX export (`csc.fbx.FbxSceneLoader`) [S10, verified]. Menu commands, including **`AutoPhysicsTool.Snap to Auto Physics`**, AI in-betweening (`Scene.Inbetween interpolation switcher`), interpolation types and `File.Export.Glb`, can be run by name with `call_action`; the page says this method "will be gradually removed" [S11, verified].
- Scripts run **inside the open program**: from its Python console or as items in its Commands menu [S12, verified]. No page I found describes a headless mode. A community MCP (`ysk424/cascadeur-mcp`) works by starting `cascadeur.exe --run-script` on Windows with the window open, and lists AutoPhysics and AutoPosing as "deferred" because it found no clean public way to apply them [S13, reported]. The `call_action` names above suggest a way exists (**guess**: untested).
- One reviewer: an assistant can "set up a rig, name controls and block out a walk cycle"; "whether it can animate with any feeling is a separate question, and the answer for now is no" [S14, reported].

**What its physics and in-betweening add.**

- **AutoPhysics** builds a physically believable version of the motion and shows it as a ghost; you then snap to it. Frames you mark as **priority** keep their pose; red frames mean no believable solution exists and must be fixed by hand. It needs a centre of mass joined to the mesh [S15, verified page, copy of 2026-10-25]. It changes position and rotation of the body, not the timing [S15, verified]. It suits jumps, landings, leaps and heavy swings that shift the body's weight (**guess**). Our attacks mostly stand in place, so the gain there is smaller (**guess**).
- **AI in-betweening** runs on your own PC, needs at least two keys no more than 120 frames apart, and only works on a Cascadeur rig that supports AutoPosing. It "can't" do actions with props, which it lists as guns, melee weapons and tools; it does locomotion well and combat only "semi-successfully" [S16, verified page, copy of 2026-10-25]. Almost every move we need holds a weapon, so this tool does not fit them.
- **Cloud AI tools** (test phase, paid in credits): text-to-motion with NVIDIA's Kimodo (about 5 credits a try), video motion capture (SAM 3D, 70 credits) and mesh making. Free gets 100 credits a month (about 20 tries), Indie 1,000 [S9, verified]. This is a way to try Kimodo (E03) without the 6 GB card, but only Free's `.casc` export is free.

**Limits that hit our models** [S9, verified page; T1, verified bone counts]:

- The Free plan allows **120 joints and 300 frames per scene** and exports only `.casc`. Saber has 294 bones, Archer 251 and Welt 194 (hair, cloth and shoelace bones included), so our Star Rail models do not fit the Free plan as they are. Kiana's Mixamo rig (65 bones) would.
- A character needs Cascadeur's own rig (Quick Rigging Tool) before AutoPosing and AI in-betweening work, and entering Rig mode deletes any rig already set up in Cascadeur and resets the pose [S17, verified].
- Cascadeur does not import BVH [brief 14, reported].

### 2.6 Cost, setup, export to Godot

| | Blender | Cascadeur |
|---|---|---|
| Price | Free | Free (non-commercial, `.casc` only, 120 joints, 300 frames); Indie $19 a month or $96 a year, revenue under $100k; Pro $49 a month; Pro has a 14-day trial with 250 credits. The cards show a sale ($6 and $20 a month yearly) [S9, verified] |
| Agent link | Blender Lab MCP (Blender 5.1+) or MCP for Blender; or plain headless scripts, as the repo does now | Official MCP from 2026.3 (all plans); Python API inside the open program |
| Runs on | Windows, Linux, Mac; headless | Windows 10/11, Ubuntu 20.04+, Apple Silicon Macs; with a window [S9, verified] |
| Export to Godot | GLB, already the repo route (`tools/blender/anim_to_glb.py`) [verified] | FBX, GLB/glTF, DAE, USD on Indie and up; then `import_clip.sh` [S9, S11, verified]; a bone map for Cascadeur's names may be needed (**guess**) |
| Setup work | Already installed and used by the repo | Install, register, rig each character, learn the tool. Brief 14 guessed a day or two to be comfortable [reported] |

## 3. Rules table

| Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| Write every ordinary move as a recipe, not as Blender or Cascadeur key values. | Same arm raise = (55.9, −25.4, 57.2) on Saber, (44.2, −25.9, 66.8) on Welt, (90, 0, 0) on Gintoki | All but ultimates | Script: `pose_lib.validate_recipe`, then `sheet.sh` | T1 | verified |
| Never copy Blender rotation numbers from one character to another. | Up to 11.7° apart even within one skeleton family | All | Script: T1's `arm_raise.py` on both models | T1 | verified |
| When a Blender script is needed, run it headless (`run_blender.sh` or the MCP's `execute_blender_code_for_cli`), on a copy of the files. | | Tooling | Eye: no window opens | S2, S4, `CLAUDE.md` | verified |
| In Blender 4.4 and later, reach curves through `action_get_channelbag_for_slot`, not `action.fcurves`. | | Tooling | Script fails with an AttributeError otherwise | T2 | verified |
| Set Blender's scene to 60 frames per second before importing or exporting a clip. | Default is 24; glTF stores seconds | All | Script: print `scene.render.fps` | T2 | verified |
| For a picture from a cloud machine with no graphics card, render with Cycles on the processor. | 320×320, 16 samples, 0.3 s | Checking poses | Script: the PNG exists and is not black (add a light) | T2 | verified |
| Expect the glTF export to bake a clip whose curves mix interpolation types. | One value per frame | All | Log line "Baking animation because…" | T2 | verified |
| Blender's Back easing at amount 1.2 gives only a small overshoot; use an extra key or the recipe's `over` ease for a visible settle. | 1.7 cm at the wrist, settled by the next key | Attacks | Script: wrist path, `t2_wrist_path.txt` | T2, E02 | verified (one move) |
| Do not use Cascadeur's AI in-betweening for moves with a weapon. | Keys at most 120 frames apart | Every weapon attack | Eye | S16 | verified |
| Use Cascadeur's AutoPhysics only for moves where the body's weight moves: jumps, landings, leaps, heavy overheads. Mark the hit frame and the key poses as priority frames so they stay. | | Jumps, heavy attacks, dash-in | Eye: no red frames; `sheet.sh` strip | S15 | verified (tool); guess (which moves) |
| Before Cascadeur Free, check the bone count. | Free: 120 joints, 300 frames, `.casc` only | Star Rail models (194 to 294 bones) | Script: count bones (T1 prints them) | S9, T1 | verified |
| Bring Cascadeur clips into the game as FBX or GLB through `import_clip.sh`, never BVH. | Indie or higher to export | All | Script: `import_clip.sh` runs | S9, brief 14 | verified |
| Let a person, not the agent, judge any Cascadeur or Blender clip by eye before it replaces a recipe clip. | | All | Eye | S14 | reported |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A pose that looks right on one model twists the arm on another | Blender angles copied between rigs | Write the move as a recipe; `pose_lib.gd` converts per rig |
| The strike lands behind or beside the body, script ran fine | Wrong idea of which way the character faces after Blender turns the file upright (−Y) | Check with a picture or a wrist position print before export |
| Script stops with an error about `fcurves` | Blender 4.4+ slotted actions | Use `action_get_channelbag_for_slot` |
| Clip plays 2.5 times too fast or too slow after a Blender round trip | Scene left at 24 frames per second | Set `scene.render.fps = 60` first |
| Rendered picture is black | No light or world in a fresh scene | Add a sun and a grey world (see `t2_roundtrip.py`) |
| Blender crashes when rendering on a server | Workbench or EEVEE need a graphics library (`libEGL`) | Use Cycles on the processor |
| Clip from Blender has no editable keys in Godot | Export baked it | Keep the source script or `.blend` if you will edit again |
| Cascadeur shows red frames after AutoPhysics | The key poses cannot be balanced | Change the poses or timing by hand (S15) |
| Weapon hand drifts during an AI in-between | Tool does not handle props | Key those frames by hand, or use the recipe |
| Cascadeur will not load the model on Free | More than 120 joints | Use a paid plan or a model with fewer bones |

## 5. Worked example: T2's slash, the same keys as a recipe would need

T2 keyed only the right upper arm and forearm of Saber (frames at 60 per second). The wrist positions are measured from the re-imported GLB (`t2_wrist_path.txt`).

| Frame | Pose | What the curve does | Measured |
|---|---|---|---|
| 0 | Idle | Bezier | Wrist at rest |
| 14 | Wind-up, arm raised | Bezier into the pose | Wrist up by 0.32 m |
| 20 | End of the loaded wait (held since 14) | Back easing out on this segment | Wrist does not move from 14 to 20 |
| 22 | (in-between) | | Wrist moved 0.69 m in 2 frames, about 21 m/s |
| 24 | Overshoot | | 1.7 cm past the contact position |
| 26 | Contact | Bezier out | Settled |
| 48 | Back to idle | | Wrist at rest |

The same move as a recipe is five keys per channel in model space with the `over` ease on the contact key. It runs through the lint, mirrors to the left hand, and works on every model with a bone map. The Blender script needed 88 lines (pictures included) for two bones and was tied to Saber.

## 6. What is unknown or disputed

- **Cascadeur's MCP tool list** is not published in anything I could read. Whether it can press AutoPhysics directly, or only through Python's `call_action`, is untested.
- **Whether Cascadeur runs headless.** No page says so; the community MCP opens the program each call.
- **Whether AutoPhysics improves a planted sword attack.** Nekki's pages show jumps and walks; nobody has tried it on our moves.
- **Indie's joint limit.** The plans page states limits only for Free.
- **Plan prices on the plans page disagree with each other** (sale prices on the cards, $96 and $396 a year in its FAQ) [S9].
- **Cascadeur's FAQ** (last revised October 2024) says GLB export is not supported, while the action list and plans page include it [S9, S11, S18]. The newer pages are more likely right (**guess**).
- **Blender Lab MCP's licence and source** could not be read: its main page refused my tool.

## 7. Sources

- **S1** Claude connector page, Blender (Blender Lab). https://claude.com/connectors/blender — verified (copy of 2026-12-17)
- **S2** Blender Lab, MCP server documentation. https://www.blender.org/?p=96198 — verified (stored copy); https://www.blender.org/lab/mcp-server/ refused my tool
- **S3** MCP Playground, "Blender MCP Server: Official Blender Lab vs MCP for Blender (2026)". https://mcpplaygroundonline.com/blog/blender-mcp-server — reported (copy of 2026-12-22)
- **S4** Blender Lab MCP tool list. https://projects.blender.org/lab/blender_mcp/raw/branch/main/readme_tools.rst — verified
- **S5** Same as S3, section on MCP for Blender — reported
- **S6** Wiggle 2 on Blender Extensions. https://extensions.blender.org/add-ons/wiggle-2/ — verified (stored copy)
- **S7** Cascadeur 2026.3 release post. https://cascadeur.com/blog/view/cascadeur-2026-3-mcp-facial-animation-creature-animation — verified
- **S8** Cascadeur help, 2026.3 release notes. https://cascadeur.com/help/category/327 — verified; download page with build 2026.3.2 of 15 December 2026: https://cascadeur.com/download — verified
- **S9** Cascadeur plans and system requirements. https://cascadeur.com/plans — verified
- **S10** Cascadeur Python API reference. https://cascadeur.com/python-api/csc.html — verified (copy of 2026-12-23)
- **S11** Cascadeur help, Python API action ID list. https://cascadeur.com/help/category/301 — verified
- **S12** Cascadeur help, Python scripting. https://cascadeur.com/help/tools/animation_tools/python_scripting_in_cascadeur — verified
- **S13** `ysk424/cascadeur-mcp` README. https://github.com/ysk424/cascadeur-mcp/blob/main/README.md — reported (copy of 2026-10-26)
- **S14** zko.world, "Cascadeur 2026.3 adds an MCP server…", 2 December 2026. https://zko.world/blog/cascadeur-2026-3-mcp-metahuman-facial-animation-ik-chains — reported
- **S15** Cascadeur help, AutoPhysics. https://cascadeur.com/help/tools/physics_tools/autophysics — verified (copy of 2026-10-25)
- **S16** Cascadeur help, Inbetweening. https://cascadeur.com/help/category/278 — verified (copy of 2026-10-25)
- **S17** Cascadeur help, Rigging tools. https://cascadeur.com/help/rig/rig_mode/rigging_tools — verified
- **S18** Cascadeur FAQ. https://cascadeur.com/help/faq — verified

Repo files read: `tools/anim/pose_lib.gd` (eases, model-space conversion), `tools/anim/bonemaps/*.json`, `tools/anim/recipes/HeavySlash.json`, `tools/blender/run_blender.sh`, `CLAUDE.md`, brief 14, E02, E03.
