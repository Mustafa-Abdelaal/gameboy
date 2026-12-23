# Catalogue of real clips on Gintoki

Opened by step 2, when the character is Gintoki. (Other characters: only what `find` prints.) To use a
clip write `{"clip": "imported/<name>"}`. Ready-made moves are in [gintoki-formulas](gintoki-formulas.md).

- **Travel:** no clip here moves him across the floor. The battle does that.
- **Times** are seconds in the clip, read from 9 pictures each: check them on your own pictures.
  "Pose" is a good moment to hold.
- **Swords:** *hip* = both at the hip; *katana* = steel sword in the right hand; *stick* = wooden one in the
  right hand; *both* = katana right, wooden left.
- All start and end standing unless it says otherwise. His black trousers sometimes poke through the robe:
  that is the model.

## Do not use

The names of these are wrong, or the clip is broken: `HSR_Resheath` (no sheathing), `HSR_Guard_Push` (no
guard push), `HSR_Idle_Welt` (frozen, arm held out).

## What does not exist

- A sheathing clip from Star Rail: only `Mix_Sheathe`.
- A true low quick-draw with a clear grip: `HSR_Saber_LowReady` is low, but the grip is unclear.
- A Star Rail idle that breathes: use `Mix_Idle`.
- A big clear X cut with two swords.

## Idle (hip)

- `Mix_Idle` (8.33, loops) relaxed, faint breathing. **The base idle.**
- `HSR_Idle_HandOnHip` (4.43) right fist on the hip from 0.6 to 2.8. Pose 1.6.
- `HSR_Idle_HeadScratch` (11.0) hand to face and brow, 1.4 to 7. Cut at 4.8; later the arm looks stretched.
- `HSR_Idle_ChestHand` (6.75) hand to chest, chin, then out in front at 4.5.
- `HSR_Idle_OpenHand` (2.0) almost still, left hand open at the chest.

## One-handed hits

- `HSR_Phainon_Basic` (2.25, stick) sword high overhead 0.3, chop into a deep lunge held 0.6 to 1.05, hop
  1.3, stands from 1.7. **Best one-handed hit.**
- `HSR_Basic_LeapCut` (2.58, stick) jumping crouch, stick overhead by 0.12, very fast strike down. Best wind-up.
- `Mix_HorizontalSlash` (2.40, stick) clear sideways wind-up, low finish. Turns the hips a lot.
- `HSR_Basic_StickThrust` (2.50, stick) swings back low, straight out in front 0.62, up over the head 0.94.
- `HSR_Basic_StickTwirl` (3.62, stick) twirl beside the head. Casual, not a hit.
- `HSR_Basic_KneelCut` (2.40, stick) onto a knee 0.3 to 0.9, sweeps up 1.2. No readable hit. Pose 0.6.
- `HSR_Saber_Basic` (2.77, katana) very low slide 0.2 to 0.4, wide stance held 0.75 to 1.5, hop 1.9.
- `HSR_Acheron_Basic` (2.83, katana) back to us, low twist 0.4 to 0.6, sword arm high behind 0.75 to 1.3.
- `HSR_Cut_Crouch` (2.80, katana) low hunched crouch 0.35 to 1.4, draws across 1.75, relaxed from 2.1.
- `HSR_Cut_KneelBack` (2.25, katana) lunge 0.3, kneels 0.6 to 1.1 with his back to us, hop 1.4. Pose 0.85.
- `HSR_Cut_SpinDraw` (2.83, katana) back to us, turning cut 0.7 to 1.1, knee up. Pose 1.77.
- `HSR_AfterCut` (1.60, katana) sword comes down, stands half turned away.

## Ready poses

- `HSR_Saber_LowReady` (0.35, katana at the hip) very low, hands by the waist. **The quick-draw stance.** Ends low.
- `HSR_Draw_Stand` (1.33, katana sheathed) side-on, both hands on the hilt, knees slightly bent.
- `HSR_Draw_Crouch` (1.30, katana sheathed) deep low crouch 0.5 to 1.3, hands not on the hilt. Ends low. Pose 0.6.
- `HSR_Stance_TwoSword` (2.33, both) still, katana low, stick level.
- `HSR_Stance_TwoHandGuard` (2.00, katana) sword across the chest, wide feet.
- `HSR_Stance_OneSword` (2.00, katana) katana straight up at shoulder height.
- `HSR_Stance_FightOpenHand` (2.33, hip) wide brawler lean, left hand like a claw.
- `HSR_Stance_Kneel` (2.50, both) on one knee, swords crossed 1.4, stands by 1.9.
- `HSR_Sword_RaiseWide` (1.00, both) on one leg, swords spread wide.
- `HSR_Saber_BasicReady`, `HSR_Acheron_BasicReady` (katana), `HSR_Phainon_BasicReady` (stick) calm side-on
  stand within 0.4.

## After the cut (katana)

- `HSR_Follow_LongLunge` (3.75) sword by the head 0.5 to 0.9, very deep lunge held 1.4 to 3.75. **Ends in the
  lunge.** Pose 1.9.
- `HSR_Follow_LungeToStand` (2.50) starts in that lunge, rises 1.25, stands from 1.6. Follows `LongLunge`.
- `HSR_Follow_ArmBack` (0.95) hop, lands wide with the sword arm behind. Ends low. Pose 0.83.
- `HSR_Follow_DeepLunge` (0.60) very low lunge 0.22 to 0.45. Ends low. Pose 0.3.
- `HSR_Follow_WideToStand` (4.67) lunge 0.6, crouch 1.2, sword overhead 1.8 to 2.9. Ends turned partly away.
- `HSR_Show_BladeLevel` (4.50) blade level before the chest 0.6 to 1.7, then lowers it. A quiet closing pose.

## Draw and sheathe (Mixamo, katana)

- `Mix_Draw` (1.50) hand on the hilt 0.43, blade over his head 0.86, held out from 1.07.
- `Mix_Sheathe` (1.67) lifted 0.5, to the left hip 0.7 to 1.2, in by 1.45. Slow version: speed 0.85 today,
  half speed only if the form's `sheathe` row asks for it.

## Two swords (both)

- `HSR_TwoSword_String` (1.90) swings, a turn, a low lunge. **Ends low.**
- `HSR_Two_CrossCut` (2.00) leap with swords crossed overhead, tumble, deep lunge.
- `HSR_Two_LungeCut` (2.58) low lunge 0.3 to 0.95, low sweep 1.3. Very readable. Pose 0.65.
- `HSR_Archer_Basic` (2.92) turning cuts 0.4 to 0.6, swords spread wide 1.0 to 1.5. **Best finisher.**
- `HSR_March_Basic` (2.50) big flying spin 0.7 to 1.1, second jump 2.0. Showy.
- `HSR_March_Enhanced` (3.67) overhead, knee 0.7, deep lunge held 1.0 to 1.6, hop 2.0.
- `HSR_Two_SpinSpread` (2.92) spin 0.4 to 0.7, wide low stance 1.1 to 1.45, jump 1.8. Pose 1.3.
- `HSR_Two_CockedLunge` (3.67) starts back to us, deep lunge 0.9 to 1.4, knee 1.8. Pose 1.1.
- `HSR_Two_AirSpin` (2.50) spins through the air 0.6 to 2.2.
- `HSR_Two_Guard` (2.17) stick overhead like a block 0.27, katana flick 1.4.

## Back to standing, and being hit

- `HSR_Return_TwoSword` (1.40, both) relaxed by 0.5.
- `HSR_Return_LowerSword` (3.33, katana) stands 0.4, lowers the blade, relaxed from 1.7.
- `HSR_Return_KneelSalute` (2.53, katana) sword upright before the face. Ends on a bent leg.
- `HSR_Hit_Light` (1.67, hip) leans back and twists. `HSR_Hit_Heavy` (2.33, hip) bent over, staggers a step.

## A clip that is not in his library

Importing is not part of this skill. Report "needs import: <clip>". The tool is
`tools/anim/import_clip.sh`; the command used for every clip here is in `pipeline/gintoki/clips.json`, and
which sword is in which hand is in `pipeline/gintoki/clip_weapons.json`.
