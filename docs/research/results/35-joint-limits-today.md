# 35. Joint limits on finished clips, today

Made by `tools/anim/clip_report.py` (run it again after clips change). A clip is one finished animation. Each one was played on
its hero's model and measured 60 times a second against the limits in `tools/anim/move_limits.json` ("joints"): how far the
elbows, knees, neck, back, wrists and shoulders may go. Angles are in degrees, times in seconds from the start of the clip.

- **Played** means the hero's skin (the file that says which clip the game uses for what) names the clip. Only those can fail
  the ready check.
- **FAIL** means something of ours made or changed the clip and a joint is well past its limit.
- **Warn** means only a little past, or the clip is the game's own, unchanged. Real game animators go past these limits in
  falls, deaths and big swings, so those are not mistakes of ours.
- The check reads bones only. It does not see the body mesh, so it can't say how bad a fault looks. Nobody has looked at
  these clips one by one.

## Summary, worst first

| Hero | Clips checked | Played and failing | Played, warned | Not played, failing |
|---|---|---|---|---|
| madara | 101 | 8 | 5 | 43 |
| shirou | 86 | 6 | 4 | 37 |
| kenshiro | 74 | 6 | 6 | 33 |
| gintoki | 134 | 5 | 3 | 62 |
| mash | 87 | 3 | 4 | 54 |
| kiana | 47 | 2 | 0 | 23 |
| welt | 43 | 2 | 10 | 5 |
| sonic | 58 | 2 | 1 | 25 |
| raiden_mei | 59 | 2 | 3 | 27 |
| star_platinum | 66 | 2 | 0 | 31 |
| archer | 38 | 1 | 11 | 5 |
| mydei | 40 | 1 | 9 | 5 |
| alice | 93 | 1 | 3 | 39 |
| jotaro | 82 | 1 | 8 | 34 |
| phainon | 26 | 1 | 11 | 1 |
| gilgamesh | 20 | 1 | 5 | 0 |
| raiden_shogun | 50 | 1 | 0 | 29 |
| lasignora | 17 | 1 | 0 | 5 |
| raiden_mei_acheron | 59 | 0 | 0 | 29 |
| raidenmei2 | 59 | 0 | 0 | 29 |
| kianahi | 48 | 0 | 0 | 25 |
| kianahi2 | 48 | 0 | 0 | 25 |
| saber | 37 | 0 | 12 | 5 |
| aml_minion02 | 16 | 0 | 14 | 0 |
| aml_minion03 | 17 | 0 | 13 | 0 |
| flame_reaver | 21 | 0 | 15 | 0 |


## madara

- **FAIL** `custom/Madara_Entrance`: left elbow bent the wrong way 87 deg (limit 12) at 0.63s, over for 0.4s; right wrist bent 142 deg (limit 60) at 0.00s, over for 0.8s; neck leaning forward 46 deg (limit 40) at 0.60s, over for 0.6s
- **FAIL** `custom/Madara_Light_GreatFire`: right elbow bent the wrong way 60 deg (limit 12) at 4.35s, over for 1.6s; right wrist bent 89 deg (limit 60) at 2.15s, over for 2.4s; neck bent to the side 33 deg (limit 30) at 1.23s, over for 0.1s (and 2 more)
- **FAIL** `custom/Madara_Heavy_SusanooSweep`: left elbow bent the wrong way 38 deg (limit 12) at 4.12s, over for 0.3s
- **FAIL** `custom/Madara_Victory`: right wrist bent 124 deg (limit 60) at 0.72s, over for 2.1s
- **FAIL** `custom/Madara_Basic_GunbaiStrike`: left shoulder turned 77 deg (limit 40) at 1.70s, over for 0.4s; right shoulder turned 44 deg (limit 40) at 1.32s, over for 0.5s
- **FAIL** `custom/Madara_Defeat`: neck leaning forward 71 deg (limit 40) at 2.20s, over for 1.6s; right wrist bent 85 deg (limit 60) at 0.43s, over for 1.3s
- **FAIL** `custom/Madara_Hit_Heavy`: neck leaning forward 58 deg (limit 40) at 0.58s, over for 0.5s; right wrist bent 62 deg (limit 60) at 0.25s, over for 0.3s
- **FAIL** `custom/Madara_Idle_GunbaiShift`: neck leaning forward 47 deg (limit 40) at 1.17s, over for 1.2s; right wrist bent 60 deg (limit 60) at 1.37s, over for 0.4s
- warn `imported/Shared_mydei_stagger_loop` (game's own): neck leaning forward 52 deg (limit 40) at 0.30s, over for 2.5s
- warn `imported/Shared_mydei_stagger_start` (game's own): neck leaning forward 52 deg (limit 40) at 1.23s, over for 0.9s
- warn `imported/Shared_mydei_stagger_recover` (game's own): neck leaning forward 51 deg (limit 40) at 0.00s, over for 0.1s
- warn `custom/Madara_Idle_ArmsCrossed`: right shoulder turned 47 deg (limit 40) at 1.97s, over for 7.8s
- warn `custom/Madara_Ultimate_TengaiShinsei`: right shoulder turned 47 deg (limit 40) at 6.97s, over for 15.8s
- Not played by the game but over a limit (43, left-over clips): `imported/Shared_mar_7th_Ani_Skill11_Alt` (left elbow bent the wrong way 60), `imported/Shared_ual2_Sword_Heavy_Combo` (right elbow bent the wrong way 39), `imported/Shared_saber_basic` (right shoulder turned 108), `imported/Shared_saber_defeat` (neck leaning forward 103), `stock/Stock_Flip_Kick` (neck leaning back 82), `imported/Shared_saber_heavy_hit` (neck leaning forward 92), `imported/Shared_saber_light` (left shoulder turned 89), `imported/Shared_mydei_light` (back twisted 74), `imported/Shared_mydei_heavy` (right shoulder turned 80), `stock/Stock_Victory_Idle` (neck leaning back 69), `stock/Stock_Standing_Death_Right_02` (neck bent to the side 59), `stock/Stock_Defeated` (neck leaning back 68), `stock/Stock_Butterfly_Twirl` (right shoulder turned 77), `imported/Shared_mydei_basic` (right elbow bent the wrong way 23), `imported/Shared_ual2_Sword_Regular_A_Rec` (left shoulder turned 71), `stock/Stock_Getting_Smashed` (neck leaning forward 67), `imported/Shared_saber_ultimate` (right shoulder turned 64), `stock/Stock_Martelo_2` (neck bent to the side 48), `stock/Stock_Standing_Death_Right_01` (neck leaning forward 64), `stock/Stock_Standing_Melee_Attack_Horizontal` (right shoulder turned 63), `stock/Stock_Brutal_Assassination` (neck leaning back 55), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 54), `custom/SpinDash` (back leaning forward 90), `stock/Stock_Chapa_Giratoria` (neck bent to the side 45), `stock/Stock_Hit_Reaction` (neck leaning back 52), `imported/Shared_saber_heavy` (right shoulder turned 59), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 51), `custom/AliceCastGrand` (back leaning back 36), `imported/Shared_mydei_heavy_hit` (neck bent to the side 43), `stock/Stock_Victory_Idle_2` (left shoulder turned 56), `custom/AliceCastSigil` (back leaning back 34), `custom/HomingAttack` (back leaning forward 81), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 47), `stock/Stock_Shoulder_Hit_And_Fall` (neck bent to the side 40), `custom/BoostRun` (left upper arm behind the body 71), `stock/Stock_Dying` (neck leaning back 45), `custom/AliceCastGrandPulse` (back leaning back 32), `custom/Defeat` (neck leaning back 44), `stock/Stock_Flying_Kick` (back bent to the side 31), `stock/Stock_Sword_Fight_One` (neck bent to the side 37), `custom/AliceCastTwin` (back twisted 42), `stock/Stock_Mma_Kick` (neck leaning forward 48), `stock/Stock_Sword_And_Shield_Casting` (neck leaning forward 45)

## shirou

- **FAIL** `custom/Shirou_Light_KanshouBakuya`: left knee bent the wrong way 160 deg (limit 12) at 1.02s, over for 0.9s; right knee bent the wrong way 154 deg (limit 12) at 0.87s; right elbow bent the wrong way 119 deg (limit 12) at 0.60s, over for 0.5s (and 6 more)
- **FAIL** `custom/Shirou_Basic_PipeStrike`: right elbow bent the wrong way 151 deg (limit 12) at 2.03s, over for 0.7s; left elbow bent the wrong way 107 deg (limit 12) at 2.67s; back twisted 57 deg (limit 35) at 2.18s, over for 0.2s (and 3 more)
- **FAIL** `custom/Shirou_Basic_ReinforcedPipe`: right elbow bent the wrong way 151 deg (limit 12) at 2.03s, over for 0.7s; left elbow bent the wrong way 107 deg (limit 12) at 2.67s; back twisted 57 deg (limit 35) at 2.18s, over for 0.2s (and 4 more)
- **FAIL** `custom/Shirou_Basic_TraceOn`: back twisted 75 deg (limit 35) at 2.30s, over for 0.6s; right wrist bent 70 deg (limit 60) at 2.27s, over for 0.2s; left shoulder turned 45 deg (limit 40) at 2.02s (and 2 more)
- **FAIL** `custom/Shirou_Ultimate_UnlimitedBladeWorks`: right shoulder turned 66 deg (limit 40) at 5.02s, over for 1.6s; back bent to the side 34 deg (limit 25) at 5.32s, over for 1.0s; back leaning forward 79 deg (limit 60) at 5.82s, over for 1.0s (and 3 more)
- **FAIL** `custom/Shirou_Heavy_UnbendingStrike`: back twisted 46 deg (limit 35) at 2.50s, over for 0.8s; right shoulder turned 47 deg (limit 40) at 1.53s, over for 0.7s; neck leaning back 35 deg (limit 35) at 1.18s
- warn `imported/Shared_mydei_defeat`: back leaning forward 110 deg (limit 60) at 0.00s, over for 1.0s
- warn `imported/Shared_mydei_light_hit` (game's own): back twisted 57 deg (limit 35) at 0.03s, over for 0.2s
- warn `imported/Shared_mydei_stagger_start` (game's own): back leaning forward 74 deg (limit 60) at 0.05s
- warn `imported/Shared_mydei_heavy_hit` (game's own): back leaning forward 67 deg (limit 60) at 0.00s
- Not played by the game but over a limit (37, left-over clips): `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 81), `stock/Stock_Flip_Kick` (neck leaning back 79), `imported/Shared_mydei_heavy` (back twisted 78), `imported/Shared_ual1_Sword_Attack` (back twisted 78), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `imported/Shared_mydei_basic` (back twisted 65), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Butterfly_Twirl` (right shoulder turned 68), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `custom/Shirou_Light_TraceAgain` (right shoulder turned 66), `imported/Shared_saber_Ani_Skill03` (right shoulder turned 66), `stock/Stock_Flying_Kick` (back bent to the side 41), `stock/Stock_Getting_Smashed` (neck leaning forward 63), `custom/SpinDash` (back leaning forward 90), `stock/Stock_Victory_Idle_2` (left shoulder turned 60), `custom/AliceCastGrand` (back leaning back 36), `stock/Stock_Sword_Fight_One` (neck bent to the side 43), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 42), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `custom/AliceCastSigil` (back leaning back 34), `stock/Stock_Victory_Idle_1` (back bent to the side 34), `custom/HomingAttack` (back leaning forward 81), `stock/Stock_Shoulder_Hit_And_Fall` (neck bent to the side 40), `custom/Hit` (back leaning back 33), `imported/Shared_ual2_Sword_Block` (back twisted 46), `stock/Stock_Martelo_2` (neck bent to the side 39), `custom/Defeat` (neck leaning back 45), `imported/Shared_stock_Stock_Standing_Melee_Attack_Horizontal` (back twisted 45), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 45), `custom/AliceCastGrandPulse` (back leaning back 32), `stock/Stock_Dying` (neck leaning back 44), `stock/Stock_Chapa_Giratoria` (neck bent to the side 37), `custom/AliceCastTwin` (back twisted 42), `stock/Stock_Sheathing_Sword` (neck leaning back 40)

## kenshiro

- **FAIL** `imported/Shared_mydei_basic`: right shoulder turned 86 deg (limit 40) at 0.50s, over for 1.0s; right upper arm behind the body 84 deg (limit 55) at 0.23s, over for 0.3s; neck leaning forward 54 deg (limit 40) at 0.53s, over for 0.4s (and 4 more)
- **FAIL** `imported/Shared_mydei_light`: back twisted 74 deg (limit 35) at 0.00s, over for 0.3s; right shoulder turned 52 deg (limit 40) at 0.23s, over for 0.2s; left shoulder turned 50 deg (limit 40) at 0.00s (and 5 more)
- **FAIL** `imported/Shared_mydei_heavy`: right shoulder turned 81 deg (limit 40) at 1.55s, over for 0.7s; left shoulder turned 74 deg (limit 40) at 0.63s, over for 0.6s; right upper arm behind the body 82 deg (limit 55) at 1.58s, over for 0.9s (and 5 more)
- **FAIL** `imported/Shared_mydei_defeat`: neck leaning forward 64 deg (limit 40) at 0.03s, over for 0.3s; neck bent to the side 41 deg (limit 30) at 0.10s, over for 0.1s; right shoulder turned 53 deg (limit 40) at 0.03s (and 4 more)
- **FAIL** `imported/Shared_mydei_heavy_hit`: right shoulder turned 59 deg (limit 40) at 0.03s, over for 0.1s; neck bent to the side 43 deg (limit 30) at 0.07s; neck leaning forward 57 deg (limit 40) at 0.10s, over for 0.1s (and 1 more)
- **FAIL** `imported/Shared_mydei_ultimate`: right wrist bent 81 deg (limit 60) at 6.17s, over for 0.2s; neck leaning forward 53 deg (limit 40) at 5.57s, over for 2.9s; right shoulder turned 43 deg (limit 40) at 5.95s, over for 2.0s (and 1 more)
- warn `imported/Shared_mydei_light_hit`: neck leaning forward 65 deg (limit 40) at 0.00s, over for 0.1s
- warn `imported/Shared_mydei_stagger_loop` (game's own): neck leaning forward 52 deg (limit 40) at 0.30s, over for 2.5s
- warn `imported/Shared_mydei_stagger_start`: neck leaning forward 52 deg (limit 40) at 1.23s, over for 0.9s
- warn `imported/Shared_mydei_stagger_recover`: neck leaning forward 51 deg (limit 40) at 0.00s, over for 0.1s
- warn `imported/Shared_mydei_idle`: left shoulder turned 40 deg (limit 40) at 0.00s, over for 2.3s
- warn `imported/Shared_mydei_victory`: left shoulder turned 40 deg (limit 40) at 0.00s, over for 2.3s
- Not played by the game but over a limit (33, left-over clips): `imported/Dance_SenteMais_1` (left elbow bent the wrong way 62), `stock/Stock_Flip_Kick` (neck leaning back 82), `stock/Stock_Victory_Idle` (neck leaning back 69), `stock/Stock_Standing_Death_Right_02` (neck bent to the side 59), `stock/Stock_Defeated` (neck leaning back 68), `stock/Stock_Butterfly_Twirl` (right shoulder turned 69), `stock/Stock_Getting_Smashed` (neck leaning forward 67), `stock/Stock_Victory_Idle_2` (left shoulder turned 66), `stock/Stock_Martelo_2` (neck bent to the side 48), `stock/Stock_Standing_Death_Right_01` (neck leaning forward 64), `stock/Stock_Standing_Melee_Attack_Horizontal` (right shoulder turned 63), `stock/Stock_Brutal_Assassination` (neck leaning back 55), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 54), `custom/SpinDash` (back leaning forward 90), `stock/Stock_Chapa_Giratoria` (neck bent to the side 45), `stock/Stock_Hit_Reaction` (neck leaning back 52), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 51), `custom/AliceCastGrand` (back leaning back 36), `stock/Stock_Victory_Idle_1` (right shoulder turned 56), `custom/AliceCastSigil` (back leaning back 34), `custom/HomingAttack` (back leaning forward 81), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 47), `stock/Stock_Shoulder_Hit_And_Fall` (neck bent to the side 40), `custom/BoostRun` (left upper arm behind the body 71), `custom/Defeat` (neck leaning back 45), `stock/Stock_Dying` (neck leaning back 45), `custom/AliceCastGrandPulse` (back leaning back 32), `stock/Stock_Flying_Kick` (back bent to the side 31), `stock/Stock_Sword_Fight_One` (neck bent to the side 37), `custom/AliceCastTwin` (back twisted 42), `stock/Stock_Mma_Kick` (neck leaning forward 48), `stock/Stock_Sword_And_Shield_Casting` (neck leaning forward 45), `imported/Dance_SenteMais_2` (left elbow bent too far 157)

## gintoki

- **FAIL** `custom/Gintoki_Light_VanishCut`: back twisted 107 deg (limit 35) at 1.12s, over for 0.5s; back bent to the side 64 deg (limit 25) at 1.17s, over for 0.4s; left wrist bent 116 deg (limit 60) at 1.40s, over for 2.4s (and 3 more)
- **FAIL** `custom/Gintoki_Ultimate_WhiteDemon`: back twisted 105 deg (limit 35) at 2.97s, over for 0.7s; back bent to the side 61 deg (limit 25) at 2.97s, over for 0.3s; neck leaning back 63 deg (limit 35) at 2.97s, over for 0.6s (and 4 more)
- **FAIL** `imported/HSR_Two_CrossCut`: left elbow bent the wrong way 29 deg (limit 12) at 0.00s; back twisted 72 deg (limit 35) at 1.53s, over for 0.6s; right wrist bent 97 deg (limit 60) at 1.22s, over for 0.6s (and 4 more)
- **FAIL** `custom/Gintoki_Heavy_KickAndSend`: left wrist bent 113 deg (limit 60) at 2.90s, over for 0.3s; back bent to the side 45 deg (limit 25) at 2.62s, over for 0.4s; back twisted 52 deg (limit 35) at 2.62s, over for 0.2s (and 6 more)
- **FAIL** `custom/Defeat`: neck leaning back 46 deg (limit 35) at 1.22s, over for 0.3s
- warn `imported/HSR_Hit_Heavy` (game's own): back leaning forward 82 deg (limit 60) at 0.03s, over for 0.6s
- warn `imported/HSR_Hit_Light` (game's own): back leaning forward 73 deg (limit 60) at 0.03s
- warn `custom/Gintoki_Basic_OneCut`: right shoulder turned 48 deg (limit 40) at 2.30s, over for 0.2s
- Not played by the game but over a limit (62, left-over clips): `imported/Set_Defeat` (left elbow bent the wrong way 93), `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `imported/HSR_March_Basic` (right elbow bent the wrong way 60), `imported/HSR_TwoSword_String` (right elbow bent the wrong way 60), `imported/HSR_Two_AirSpin` (right elbow bent the wrong way 60), `custom/Gintoki_Heavy` (right elbow bent the wrong way 57), `imported/Set_Heavy` (right elbow bent the wrong way 56), `imported/HSR_March_Enhanced` (left elbow bent the wrong way 45), `imported/HSR_Two_CockedLunge` (left elbow bent the wrong way 45), `imported/HSR_Acheron_Basic` (left elbow bent the wrong way 41), `imported/HSR_Cut_SpinDraw` (left elbow bent the wrong way 41), `imported/HSR_Follow_WideToStand` (right elbow bent the wrong way 40), `imported/HSR_Saber_Basic` (back twisted 108), `imported/Shared_saber_basic` (back twisted 108), `imported/HSR_Saber_LowReady` (back twisted 107), `imported/HSR_Follow_LongLunge` (left wrist bent 153), `imported/Shared_mydei_Ani_Skill01` (right elbow bent the wrong way 28), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 81), `custom/Gintoki_Light` (left wrist bent 137), `stock/Stock_Flip_Kick` (neck leaning back 79), `imported/HSR_Draw_Stand` (left wrist bent 132), `imported/HSR_Saber_BasicReady` (left wrist bent 132), `custom/Gintoki_Basic` (back twisted 75), `imported/HSR_Cut_KneelBack` (back twisted 75), `imported/HSR_Phainon_Basic` (back twisted 75), `imported/HSR_Cut_Crouch` (back twisted 71), `imported/HSR_Draw_Crouch` (back twisted 71), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `imported/HSR_Follow_LungeToStand` (left wrist bent 114), `imported/Shared_ual2_Melee_Hook` (back bent to the side 46), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Butterfly_Twirl` (right shoulder turned 73), `imported/HSR_Stance_Kneel` (left wrist bent 108), `imported/Shared_aml_minion02_Ani_Skill02` (neck leaning back 61), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `imported/Shared_aml_minion02_Ani_Skill03` (back leaning back 41), `imported/HSR_Basic_KneelCut` (back twisted 57), `imported/Shared_aml_minion02_Ani_Skill01` (neck leaning back 56), `stock/Stock_Flying_Kick` (back bent to the side 40), `stock/Stock_Getting_Smashed` (neck leaning forward 63), `stock/Stock_Sword_Fight_One` (neck bent to the side 43), `imported/Shared_ual2_Sword_Regular_Combo` (back twisted 49), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 49), `stock/Stock_Victory_Idle_2` (left shoulder turned 56), `stock/Stock_Standing_Death_Right_01` (neck leaning forward 55), `imported/Set_Light` (back twisted 48), `stock/Stock_Shoulder_Hit_And_Fall` (neck bent to the side 41), `stock/Stock_Victory_Idle_1` (back bent to the side 34), `custom/Hit` (back leaning back 33), `imported/Set_Block` (back twisted 46), `stock/Stock_Martelo_2` (neck bent to the side 39), `imported/Mix_HorizontalSlash` (back twisted 45), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 45), `stock/Stock_Dying` (neck leaning back 44), `stock/Stock_Chapa_Giratoria` (right shoulder turned 50), `imported/Set_Attack` (back twisted 41), `imported/Mix_Sheathe` (neck leaning back 40), `stock/Stock_Sheathing_Sword` (neck leaning back 40), `imported/Dance_SenteMais_2` (left elbow bent too far 157)

## mash

- **FAIL** `custom/Mash_Ultimate_Camelot`: neck twisted 125 deg (limit 75) at 4.75s, over for 6.7s
- **FAIL** `custom/Mash_Basic_ShieldStrike`: back twisted 54 deg (limit 35) at 1.58s, over for 0.4s; neck leaning back 50 deg (limit 35) at 1.62s, over for 0.7s; back leaning forward 75 deg (limit 60) at 1.58s, over for 0.1s (and 3 more)
- **FAIL** `custom/Mash_Light_CombatTechnique`: back twisted 47 deg (limit 35) at 1.32s; back leaning forward 79 deg (limit 60) at 1.85s, over for 0.3s; back bent to the side 32 deg (limit 25) at 0.27s (and 4 more)
- warn `imported/Shared_mydei_defeat` (game's own): back leaning forward 110 deg (limit 60) at 0.00s, over for 1.0s
- warn `imported/Shared_mydei_light_hit` (game's own): back twisted 58 deg (limit 35) at 0.03s, over for 0.2s
- warn `imported/Shared_mydei_stagger_start` (game's own): back leaning forward 74 deg (limit 60) at 0.05s
- warn `imported/Shared_mydei_heavy_hit` (game's own): back leaning forward 67 deg (limit 60) at 0.00s
- Not played by the game but over a limit (54, left-over clips): `stock/Stock_Butterfly_Twirl` (back leaning back 180), `stock/Stock_Flip_Kick` (back leaning back 175), `stock/Stock_Standing_Death_Right_02` (back leaning back 162), `stock/Stock_Brutal_Assassination` (back twisted 180), `stock/Stock_Entry` (back twisted 180), `stock/Stock_Hip_Hop_Dancing` (back twisted 180), `stock/Stock_Mma_Kick` (back twisted 173), `stock/Stock_Chapa_Giratoria` (back twisted 171), `custom/Mash_Light_ShieldFlurry` (right elbow bent the wrong way 52), `imported/Shared_ual2_OverhandThrow` (right elbow bent the wrong way 50), `stock/Stock_Sword_Fight_One` (back twisted 143), `stock/Stock_Standing_Death_Backward_01` (back leaning back 95), `stock/Stock_Hook_Punch` (back twisted 124), `stock/Stock_Shoulder_Hit_And_Fall` (back leaning back 85), `stock/Stock_Flying_Kick` (back twisted 113), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 112), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 111), `stock/Stock_Standing_Death_Right_01` (back twisted 111), `stock/Stock_Hit_Reaction` (back twisted 108), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 100), `stock/Stock_Shooting_Arrow` (back twisted 99), `stock/Stock_Magic_Spell_Casting` (back twisted 89), `stock/Stock_Martelo_2` (back leaning back 63), `stock/Stock_Getting_Smashed` (back bent to the side 61), `imported/Shared_mydei_heavy` (back twisted 77), `imported/Shared_mydei_basic` (right elbow bent the wrong way 24), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle` (neck leaning back 64), `imported/Shared_ual2_NinjaJump_Start` (neck leaning back 63), `stock/Stock_Sword_And_Shield_Block_Idle` (back twisted 62), `imported/Shared_aml_minion02_Ani_Skill02` (neck leaning back 61), `stock/Stock_Standing_React_Small_From_Right` (back twisted 59), `stock/Stock_Withdrawing_Sword` (back twisted 59), `stock/Stock_Sheathing_Sword` (back twisted 58), `stock/Stock_Dying` (back leaning forward 98), `stock/Stock_Sword_And_Shield_Casting` (back twisted 56), `stock/Stock_Standing_Block_Start` (back twisted 55), `custom/Mash_Heavy_ShieldSlam` (back leaning forward 93), `custom/SpinDash` (back leaning forward 90), `stock/Stock_Victory_Idle_1` (back twisted 52), `stock/Stock_Kicking` (back twisted 51), `custom/AliceCastGrand` (back leaning back 36), `stock/Stock_Victory_Idle_2` (left shoulder turned 55), `imported/Shared_ual2_Shield_Dash` (neck leaning back 48), `imported/Shared_ual2_Sword_Dash` (back twisted 48), `custom/AliceCastSigil` (back leaning back 34), `custom/HomingAttack` (back leaning forward 81), `custom/Hit` (back leaning back 33), `custom/Defeat` (neck leaning back 45), `custom/Mash_Basic_ShieldBash` (neck leaning back 45), `custom/AliceCastGrandPulse` (back leaning back 32), `stock/Stock_Block` (back twisted 44), `custom/AliceCastTwin` (back twisted 42), `stock/Stock_Taunt` (back twisted 42)

## kiana

- **FAIL** `custom/Kiana_Defeat`: right knee bent the wrong way 67 deg (limit 12) at 1.25s, over for 0.4s; left knee bent the wrong way 51 deg (limit 12) at 1.40s, over for 0.3s; neck bent to the side 32 deg (limit 30) at 1.22s, over for 0.2s
- **FAIL** `custom/Kiana_Hit`: back leaning back 32 deg (limit 25) at 0.12s, over for 0.1s
- Not played by the game but over a limit (23, left-over clips): `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Victory_Idle_2` (left shoulder turned 70), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 41), `stock/Stock_Butterfly_Twirl` (neck leaning back 56), `stock/Stock_Getting_Smashed` (neck leaning forward 62), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 45), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `imported/Dance_SenteMais_2` (left wrist bent 82), `stock/Stock_Sword_Fight_One` (neck bent to the side 40), `stock/Stock_Victory_Idle_1` (back bent to the side 33), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 44), `stock/Stock_Martelo_2` (neck bent to the side 37), `stock/Stock_Dying` (neck leaning back 43), `stock/Stock_Chapa_Giratoria` (back twisted 41)

## welt

- **FAIL** `imported/Run_In`: left knee bent the wrong way 62 deg (limit 12) at 0.57s, over for 0.3s; right knee bent the wrong way 25 deg (limit 12) at 0.18s
- **FAIL** `imported/Ani_Skill02`: back twisted 60 deg (limit 35) at 0.73s, over for 0.6s; left shoulder turned 50 deg (limit 40) at 1.03s
- warn `imported/Ani_Die`: back leaning forward 125 deg (limit 60) at 1.10s, over for 0.7s
- warn `imported/Ani_Hit_H` (game's own): back leaning forward 110 deg (limit 60) at 0.03s, over for 0.1s
- warn `imported/Ani_MazeSkill01` (game's own): back twisted 62 deg (limit 35) at 0.17s, over for 0.3s
- warn `imported/Ani_State_Stun` (game's own): neck leaning forward 63 deg (limit 40) at 0.02s, over for 0.1s
- warn `imported/Ani_Skill01`: back twisted 52 deg (limit 35) at 0.55s, over for 0.1s
- warn `imported/Ani_Revive` (game's own): back leaning forward 75 deg (limit 60) at 0.00s, over for 0.1s
- warn `imported/Ani_Hit_L`: right wrist bent 65 deg (limit 60) at 0.35s, over for 0.2s
- warn `imported/Ani_Skill01_Ready`: left wrist bent 64 deg (limit 60) at 0.50s, over for 0.2s
- warn `imported/Ani_Skill03_Full` (game's own): right wrist bent 64 deg (limit 60) at 4.82s, over for 0.2s
- warn `imported/Ani_Skill03_End` (game's own): neck leaning back 36 deg (limit 35) at 0.83s, over for 0.1s
- Not played by the game but over a limit (5, left-over clips): `custom/SpinDash` (back leaning forward 90), `custom/HomingAttack` (back leaning forward 81), `custom/Hit` (back leaning back 33), `custom/BoostRun` (left upper arm behind the body 72), `custom/Defeat` (neck leaning back 43)

## sonic

- **FAIL** `custom/Defeat`: back leaning back 80 deg (limit 25) at 1.22s, over for 0.4s; neck leaning back 45 deg (limit 35) at 1.22s, over for 0.3s
- **FAIL** `custom/BoostRun`: left upper arm behind the body 72 deg (limit 55) at 0.30s, over for 0.6s; right upper arm behind the body 72 deg (limit 55) at 0.00s, over for 0.6s
- warn `custom/Sonic_Idle_Impatient`: neck twisted 78 deg (limit 75) at 4.50s, over for 1.1s
- Not played by the game but over a limit (25, left-over clips): `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Flip_Kick` (neck leaning back 82), `stock/Stock_Victory_Idle` (neck leaning back 69), `stock/Stock_Standing_Death_Right_02` (neck bent to the side 59), `stock/Stock_Defeated` (neck leaning back 68), `stock/Stock_Butterfly_Twirl` (right shoulder turned 77), `stock/Stock_Getting_Smashed` (neck leaning forward 67), `stock/Stock_Standing_Melee_Attack_Horizontal` (right shoulder turned 66), `stock/Stock_Martelo_2` (neck bent to the side 48), `stock/Stock_Standing_Death_Right_01` (neck leaning forward 64), `stock/Stock_Brutal_Assassination` (neck leaning back 55), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 54), `stock/Stock_Chapa_Giratoria` (neck bent to the side 46), `stock/Stock_Hit_Reaction` (neck leaning back 52), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 51), `stock/Stock_Shoulder_Hit_And_Fall` (neck bent to the side 41), `imported/Dance_SenteMais_2` (left wrist bent 81), `stock/Stock_Stable_Sword_Inward_Slash` (right shoulder turned 54), `stock/Stock_Victory_Idle_2` (left shoulder turned 54), `stock/Stock_Dying` (neck leaning back 45), `stock/Stock_Sword_Fight_One` (neck bent to the side 38), `stock/Stock_Flying_Kick` (back bent to the side 31), `stock/Stock_Mma_Kick` (neck leaning forward 48), `stock/Stock_Hip_Hop_Dancing` (neck bent to the side 35), `stock/Stock_Sword_And_Shield_Casting` (neck leaning forward 45)

## raiden_mei

- **FAIL** `custom/Hit`: back leaning back 33 deg (limit 25) at 0.12s, over for 0.1s
- **FAIL** `custom/Defeat`: neck leaning back 42 deg (limit 35) at 1.22s, over for 0.3s
- warn `stock/Stock_Sword_And_Shield_Casting`: right shoulder turned 48 deg (limit 40) at 1.30s, over for 1.0s
- warn `imported/Set_Attack`: left shoulder turned 42 deg (limit 40) at 0.03s, over for 0.2s
- warn `stock/Stock_Magic_Spell_Casting`: right wrist bent 62 deg (limit 60) at 0.83s
- Not played by the game but over a limit (27, left-over clips): `imported/Set_Defeat` (left elbow bent the wrong way 93), `imported/Set_Heavy` (right elbow bent the wrong way 67), `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Victory_Idle_2` (left shoulder turned 71), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 42), `stock/Stock_Butterfly_Twirl` (left shoulder turned 65), `stock/Stock_Getting_Smashed` (neck leaning forward 62), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 44), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `imported/Dance_SenteMais_2` (left wrist bent 82), `stock/Stock_Victory_Idle_1` (back bent to the side 34), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Sword_Fight_One` (neck bent to the side 39), `stock/Stock_Sheathing_Sword` (right shoulder turned 51), `stock/Stock_Martelo_2` (neck bent to the side 38), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 44), `stock/Stock_Dying` (neck leaning back 43), `stock/Stock_Chapa_Giratoria` (neck bent to the side 36), `imported/Set_Block` (back twisted 41)

## star_platinum

- **FAIL** `custom/Hit`: back leaning back 32 deg (limit 25) at 0.12s, over for 0.1s
- **FAIL** `custom/Defeat`: neck leaning back 42 deg (limit 35) at 1.22s, over for 0.3s
- Not played by the game but over a limit (31, left-over clips): `imported/Shared_mydei_Ani_Skill01` (right elbow bent the wrong way 45), `imported/Punch_Cross` (right elbow bent the wrong way 31), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Butterfly_Twirl` (right shoulder turned 71), `stock/Stock_Hit_Reaction` (neck leaning back 61), `imported/Melee_Hook` (back bent to the side 43), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 42), `stock/Stock_Getting_Smashed` (neck leaning forward 62), `custom/SpinDash` (back leaning forward 90), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 44), `custom/AliceCastGrand` (back leaning back 36), `stock/Stock_Victory_Idle_2` (left shoulder turned 57), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `custom/AliceCastSigil` (back leaning back 34), `custom/HomingAttack` (back leaning forward 81), `custom/BoostRun` (left upper arm behind the body 74), `stock/Stock_Chapa_Giratoria` (right shoulder turned 53), `stock/Stock_Victory_Idle_1` (back bent to the side 33), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Standing_Melee_Attack_Horizontal` (right shoulder turned 52), `stock/Stock_Sword_Fight_One` (neck bent to the side 39), `custom/AliceCastGrandPulse` (back leaning back 32), `stock/Stock_Martelo_2` (neck bent to the side 38), `stock/Stock_Dying` (neck leaning back 43), `custom/AliceCastTwin` (back twisted 41)

## archer

- **FAIL** `imported/Run_In`: right knee bent the wrong way 62 deg (limit 12) at 0.57s, over for 0.3s
- warn `imported/Ani_Skill01` (game's own): back twisted 90 deg (limit 35) at 0.15s, over for 0.5s
- warn `imported/Ani_State_Stun` (game's own): back leaning forward 122 deg (limit 60) at 0.05s, over for 1.1s
- warn `imported/Ani_Die` (game's own): back leaning forward 81 deg (limit 60) at 1.18s, over for 0.8s
- warn `imported/Ani_Hit_H` (game's own): back leaning forward 81 deg (limit 60) at 0.00s, over for 0.6s
- warn `imported/Ani_Revive` (game's own): back leaning forward 80 deg (limit 60) at 0.00s, over for 0.2s
- warn `imported/Ani_MazeSkill01` (game's own): neck twisted 84 deg (limit 75) at 0.52s, over for 0.2s
- warn `imported/Ani_Hit_L` (game's own): back leaning forward 67 deg (limit 60) at 0.00s
- warn `custom/Archer_Heavy_Shot`: left shoulder turned 44 deg (limit 40) at 0.15s, over for 0.4s
- warn `imported/Ani_Skill02` (game's own): neck twisted 79 deg (limit 75) at 0.92s
- warn `imported/Ani_State_Stun_Loop` (game's own): back leaning forward 60 deg (limit 60) at 0.10s, over for 1.0s
- warn `imported/Ani_State_Stun_Recover` (game's own): back leaning forward 60 deg (limit 60) at 0.00s
- Not played by the game but over a limit (5, left-over clips): `custom/SpinDash` (back leaning forward 90), `custom/HomingAttack` (back leaning forward 81), `custom/Hit` (back leaning back 33), `custom/BoostRun` (left upper arm behind the body 72), `custom/Defeat` (neck leaning back 43)

## mydei

- **FAIL** `imported/Ani_Strike`: left shoulder turned 86 deg (limit 40) at 0.88s, over for 0.1s; back twisted 72 deg (limit 35) at 1.63s, over for 1.9s; neck leaning back 55 deg (limit 35) at 0.98s, over for 1.4s (and 7 more)
- warn `imported/Ani_Skill02` (game's own): back twisted 76 deg (limit 35) at 1.48s, over for 1.5s
- warn `imported/Ani_MazeAttack01` (game's own): back bent to the side 48 deg (limit 25) at 0.03s
- warn `imported/Ani_Die` (game's own): back leaning forward 110 deg (limit 60) at 0.02s, over for 1.0s
- warn `imported/Ani_Hit_L` (game's own): back twisted 58 deg (limit 35) at 0.03s, over for 0.2s
- warn `imported/Ani_Skill03_Full` (game's own): right wrist bent 84 deg (limit 60) at 5.95s, over for 0.2s
- warn `imported/Ani_Revive` (game's own): back leaning forward 81 deg (limit 60) at 0.18s, over for 0.4s
- warn `imported/Ani_State_Stun` (game's own): back leaning forward 78 deg (limit 60) at 0.05s
- warn `imported/Ani_Hit_H` (game's own): back leaning forward 72 deg (limit 60) at 0.02s
- warn `custom/Mydei_Basic_ColdPunch`: right shoulder turned 46 deg (limit 40) at 0.42s, over for 0.6s
- Not played by the game but over a limit (5, left-over clips): `custom/SpinDash` (back leaning forward 90), `custom/HomingAttack` (back leaning forward 81), `custom/Hit` (back leaning back 33), `custom/BoostRun` (left upper arm behind the body 72), `custom/Defeat` (neck leaning back 43)

## alice

- **FAIL** `custom/Alice_Ultimate_StorybookRewrite`: right shoulder turned 84 deg (limit 40) at 5.90s, over for 1.6s; back twisted 51 deg (limit 35) at 6.80s, over for 0.6s
- warn `imported/Shared_saber_stagger_start` (game's own): back leaning forward 81 deg (limit 60) at 0.03s, over for 0.6s
- warn `custom/Alice_Defeat`: neck leaning forward 42 deg (limit 40) at 1.97s
- warn `imported/Shared_saber_stagger_recover` (game's own): back leaning forward 61 deg (limit 60) at 0.17s, over for 0.2s
- Not played by the game but over a limit (39, left-over clips): `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 81), `stock/Stock_Flip_Kick` (neck leaning back 79), `imported/Shared_flame_reaver_Ani_Skill08` (right shoulder turned 87), `imported/Shared_welt_defeat` (back leaning forward 125), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 70), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Victory_Idle_2` (left shoulder turned 78), `stock/Stock_Defeated` (neck leaning back 66), `imported/Shared_stock_victory` (neck leaning back 65), `stock/Stock_Victory_Idle` (neck leaning back 65), `stock/Stock_Hit_Reaction` (neck leaning back 62), `imported/Shared_welt_light` (right elbow bent the wrong way 21), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Butterfly_Twirl` (left shoulder turned 65), `stock/Stock_Flying_Kick` (back bent to the side 40), `imported/Shared_welt_stagger_start` (right shoulder turned 63), `stock/Stock_Getting_Smashed` (neck leaning forward 63), `custom/SpinDash` (back leaning forward 90), `imported/Shared_flame_reaver_Ani_Skill04_Loop` (right shoulder turned 58), `imported/Shared_welt_ultimate` (left shoulder turned 58), `custom/AliceCastGrand` (back leaning back 36), `stock/Stock_Sword_Fight_One` (neck bent to the side 43), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 42), `stock/Stock_Victory_Idle_1` (right shoulder turned 56), `stock/Stock_Sheathing_Sword` (right shoulder turned 55), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `custom/AliceCastSigil` (back leaning back 34), `custom/HomingAttack` (back leaning forward 81), `stock/Stock_Martelo_2` (neck bent to the side 40), `stock/Stock_Shoulder_Hit_And_Fall` (neck bent to the side 40), `stock/Stock_Standing_Melee_Attack_Horizontal` (right shoulder turned 53), `custom/Defeat` (neck leaning back 45), `custom/AliceCastGrandPulse` (back leaning back 32), `stock/Stock_Dying` (neck leaning back 44), `stock/Stock_Standing_Block_Start` (right shoulder turned 50), `stock/Stock_Chapa_Giratoria` (neck bent to the side 37), `custom/AliceCastTwin` (back twisted 42), `imported/Dance_SenteMais_2` (left elbow bent too far 157)

## jotaro

- **FAIL** `custom/Jotaro_Basic_Punch`: back twisted 63 deg (limit 35) at 2.40s, over for 0.3s; right shoulder turned 41 deg (limit 40) at 2.90s, over for 0.7s; back leaning forward 60 deg (limit 60) at 2.43s
- warn `imported/Shared_mydei_defeat` (game's own): back leaning forward 110 deg (limit 60) at 0.00s, over for 1.0s
- warn `imported/Shared_mydei_light_hit` (game's own): back twisted 58 deg (limit 35) at 0.03s, over for 0.2s
- warn `imported/Shared_mydei_stagger_start` (game's own): neck bent to the side 38 deg (limit 30) at 0.03s
- warn `imported/Shared_mydei_heavy_hit` (game's own): back leaning forward 67 deg (limit 60) at 0.00s
- warn `custom/Jotaro_Heavy_OraUppercut`: right shoulder turned 41 deg (limit 40) at 0.63s, over for 2.8s
- warn `custom/Jotaro_Light_Ora`: right shoulder turned 41 deg (limit 40) at 0.63s, over for 2.2s
- warn `custom/Jotaro_Ultimate_TheWorld`: right shoulder turned 41 deg (limit 40) at 5.28s, over for 7.2s
- warn `imported/Idle_Calm`: right shoulder turned 41 deg (limit 40) at 0.63s, over for 2.5s
- Not played by the game but over a limit (34, left-over clips): `imported/Shared_mydei_basic` (right elbow bent the wrong way 46), `imported/Shared_ual1_Punch_Cross` (right elbow bent the wrong way 31), `imported/Shared_mydei_light` (right elbow bent the wrong way 29), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `imported/Shared_mydei_heavy` (back twisted 74), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Butterfly_Twirl` (right shoulder turned 71), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 42), `stock/Stock_Getting_Smashed` (neck leaning forward 62), `custom/SpinDash` (back leaning forward 90), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 44), `custom/AliceCastGrand` (back leaning back 36), `stock/Stock_Victory_Idle_2` (left shoulder turned 57), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `custom/HomingAttack` (back leaning forward 81), `custom/BoostRun` (left upper arm behind the body 74), `stock/Stock_Chapa_Giratoria` (right shoulder turned 53), `custom/AliceCastSigil` (back leaning back 33), `stock/Stock_Victory_Idle_1` (back bent to the side 33), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Standing_Melee_Attack_Horizontal` (right shoulder turned 52), `stock/Stock_Sword_Fight_One` (neck bent to the side 39), `custom/AliceCastGrandPulse` (back leaning back 32), `custom/Hit` (back leaning back 32), `stock/Stock_Martelo_2` (neck bent to the side 38), `stock/Stock_Dying` (neck leaning back 43), `custom/Defeat` (neck leaning back 42), `custom/AliceCastTwin` (back twisted 41)

## phainon

- **FAIL** `custom/Phainon_Heavy_Skyfall`: back twisted 60 deg (limit 35) at 3.15s, over for 0.7s; neck bent to the side 48 deg (limit 30) at 1.73s, over for 0.3s; back bent to the side 33 deg (limit 25) at 1.65s, over for 0.2s (and 4 more)
- warn `imported/Ani_Skill01` (game's own): back twisted 76 deg (limit 35) at 0.47s, over for 0.7s
- warn `imported/Ani_Skill02` (game's own): back bent to the side 42 deg (limit 25) at 1.77s, over for 1.5s
- warn `imported/Ani_State_Stun` (game's own): back leaning forward 98 deg (limit 60) at 0.00s
- warn `imported/Ani_MazeAttack01` (game's own): back twisted 56 deg (limit 35) at 0.28s, over for 0.2s
- warn `imported/Ani_Skill03` (game's own): back twisted 55 deg (limit 35) at 0.68s, over for 1.0s
- warn `imported/Ani_Die` (game's own): neck leaning back 52 deg (limit 35) at 1.03s
- warn `imported/Ani_Revive` (game's own): back leaning forward 87 deg (limit 60) at 0.00s, over for 0.1s
- warn `imported/Ani_Skill01_Ready` (game's own): back twisted 50 deg (limit 35) at 0.05s, over for 0.1s
- warn `imported/Ani_State_Stun_Recover` (game's own): right wrist bent 85 deg (limit 60) at 0.35s, over for 0.2s
- warn `imported/Ani_MazeSkill01` (game's own): right wrist bent 76 deg (limit 60) at 0.28s, over for 0.4s
- warn `imported/Ani_Hit_H` (game's own): back leaning forward 75 deg (limit 60) at 0.00s
- Not played by the game but over a limit (1, left-over clips): `imported/Shared_aml_minion02_Ani_Appear` (neck leaning back 60)

## gilgamesh

- **FAIL** `imported/Ani_Die`: back twisted 54 deg (limit 35) at 0.57s, over for 0.8s; back leaning forward 83 deg (limit 60) at 1.28s, over for 1.1s; right wrist bent 74 deg (limit 60) at 1.32s, over for 0.8s (and 1 more)
- warn `imported/Ani_State_Stun` (game's own): back leaning forward 100 deg (limit 60) at 0.02s, over for 1.0s
- warn `imported/Ani_Hit_H` (game's own): back leaning forward 95 deg (limit 60) at 0.02s
- warn `imported/Ani_Revive` (game's own): back leaning forward 79 deg (limit 60) at 0.07s, over for 0.3s
- warn `imported/Ani_State_Stun_Loop` (game's own): back leaning forward 62 deg (limit 60) at 2.45s, over for 1.2s
- warn `imported/Ani_State_Stun_Recover` (game's own): back leaning forward 62 deg (limit 60) at 0.00s

## raiden_shogun

- **FAIL** `custom/Defeat`: neck leaning back 45 deg (limit 35) at 1.22s, over for 0.3s
- Not played by the game but over a limit (29, left-over clips): `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Flip_Kick` (neck leaning back 82), `stock/Stock_Victory_Idle` (neck leaning back 70), `stock/Stock_Standing_Death_Right_02` (neck bent to the side 59), `stock/Stock_Defeated` (neck leaning back 68), `stock/Stock_Victory_Idle_2` (left shoulder turned 77), `stock/Stock_Standing_Melee_Attack_Horizontal` (right shoulder turned 73), `stock/Stock_Butterfly_Twirl` (left shoulder turned 72), `stock/Stock_Victory_Idle_1` (right shoulder turned 69), `stock/Stock_Getting_Smashed` (neck leaning forward 67), `stock/Stock_Martelo_2` (neck bent to the side 49), `stock/Stock_Standing_Death_Right_01` (neck leaning forward 64), `stock/Stock_Stable_Sword_Inward_Slash` (right shoulder turned 63), `stock/Stock_Brutal_Assassination` (neck leaning back 55), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 54), `stock/Stock_Chapa_Giratoria` (neck bent to the side 46), `stock/Stock_Hit_Reaction` (neck leaning back 52), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 50), `stock/Stock_Sheathing_Sword` (right shoulder turned 57), `stock/Stock_Shoulder_Hit_And_Fall` (neck bent to the side 41), `stock/Stock_Dying` (neck leaning back 46), `stock/Stock_Standing_Block_Start` (right shoulder turned 52), `stock/Stock_Shooting_Arrow` (right shoulder turned 51), `stock/Stock_Sword_And_Shield_Casting` (right shoulder turned 51), `stock/Stock_Sword_Fight_One` (neck bent to the side 38), `stock/Stock_Flying_Kick` (neck bent to the side 36), `stock/Stock_Mma_Kick` (neck leaning forward 48), `stock/Stock_Hip_Hop_Dancing` (neck bent to the side 35), `imported/Dance_SenteMais_2` (left elbow bent too far 157)

## lasignora

- **FAIL** `custom/Defeat`: neck leaning back 44 deg (limit 35) at 1.22s, over for 0.3s
- Not played by the game but over a limit (5, left-over clips): `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `custom/SpinDash` (back leaning forward 90), `custom/HomingAttack` (back leaning forward 81), `custom/BoostRun` (left upper arm behind the body 71), `imported/Dance_SenteMais_2` (left elbow bent too far 157)

## aml_minion02

No clip the game plays fails.
- warn `imported/Ani_Die_Fly` (game's own): back leaning back 66 deg (limit 25) at 1.35s, over for 0.3s
- warn `imported/Ani_Die` (game's own): back leaning back 65 deg (limit 25) at 1.18s, over for 1.0s
- warn `imported/Ani_Hit_HL` (game's own): neck leaning back 72 deg (limit 35) at 0.05s, over for 0.1s
- warn `imported/Ani_Hit_HR` (game's own): neck leaning back 69 deg (limit 35) at 0.03s
- warn `imported/Ani_Hit_HB` (game's own): neck leaning back 68 deg (limit 35) at 0.00s
- warn `imported/Ani_Break_Recover` (game's own): neck leaning forward 72 deg (limit 40) at 0.15s, over for 0.4s
- warn `imported/Ani_Skill02` (game's own): neck leaning back 63 deg (limit 35) at 0.12s, over for 1.9s
- warn `imported/Ani_Appear` (game's own): neck leaning back 60 deg (limit 35) at 0.07s, over for 0.6s
- warn `imported/Ani_Hit_HF` (game's own): neck leaning back 58 deg (limit 35) at 0.35s, over for 0.5s
- warn `imported/Ani_Skill03` (game's own): back leaning back 41 deg (limit 25) at 1.60s, over for 0.2s
- warn `imported/Ani_Break_Occur` (game's own): back leaning forward 97 deg (limit 60) at 0.07s, over for 0.3s
- warn `imported/Ani_Skill01` (game's own): neck leaning back 56 deg (limit 35) at 1.82s, over for 0.8s
- warn `imported/Ani_StandBy` (game's own): back leaning forward 83 deg (limit 60) at 1.55s, over for 2.0s
- warn `imported/Ani_Break_Loop` (game's own): back leaning forward 65 deg (limit 60) at 0.75s, over for 1.4s

## aml_minion03

No clip the game plays fails.
- warn `imported/Ani_Die` (game's own): left shoulder turned 170 deg (limit 40) at 0.85s, over for 1.8s
- warn `imported/Ani_Die_Fly` (game's own): left shoulder turned 170 deg (limit 40) at 0.90s, over for 1.8s
- warn `imported/Ani_Skill01` (game's own): right elbow bent the wrong way 32 deg (limit 12) at 0.23s
- warn `imported/Ani_Hit_HB` (game's own): back leaning back 46 deg (limit 25) at 0.02s
- warn `imported/Ani_Hit_HL` (game's own): left shoulder turned 72 deg (limit 40) at 0.30s, over for 0.7s
- warn `imported/Ani_Skill05` (game's own): back bent to the side 44 deg (limit 25) at 0.03s, over for 0.2s
- warn `imported/Ani_Hit_HF` (game's own): neck leaning forward 66 deg (limit 40) at 0.47s, over for 0.7s
- warn `imported/Ani_Skill03` (game's own): back twisted 54 deg (limit 35) at 1.55s, over for 0.2s
- warn `imported/Ani_Break_Occur` (game's own): back leaning forward 87 deg (limit 60) at 0.00s
- warn `imported/Ani_Skill02` (game's own): back leaning forward 83 deg (limit 60) at 0.38s, over for 0.7s
- warn `imported/Ani_Skill04` (game's own): back bent to the side 34 deg (limit 25) at 0.08s
- warn `imported/Ani_Hit_HR` (game's own): left shoulder turned 48 deg (limit 40) at 0.93s, over for 0.3s
- warn `imported/Ani_Break_Recover` (game's own): back leaning forward 69 deg (limit 60) at 0.25s, over for 0.2s

## flame_reaver

No clip the game plays fails.
- warn `imported/Ani_Skill02` (game's own): back bent to the side 52 deg (limit 25) at 1.77s, over for 0.5s
- warn `imported/Ani_Skill08` (game's own): right shoulder turned 82 deg (limit 40) at 0.02s, over for 1.3s
- warn `imported/Ani_Skill01` (game's own): back twisted 70 deg (limit 35) at 1.82s, over for 0.5s
- warn `imported/Ani_Skill05_Attack` (game's own): back twisted 66 deg (limit 35) at 2.05s, over for 1.0s
- warn `imported/Ani_Skill06C` (game's own): back bent to the side 45 deg (limit 25) at 3.37s
- warn `imported/Ani_Skill03` (game's own): right wrist bent 99 deg (limit 60) at 0.27s, over for 0.2s
- warn `imported/Ani_ChangePhase` (game's own): back twisted 50 deg (limit 35) at 1.02s
- warn `imported/Ani_Die` (game's own): left shoulder turned 53 deg (limit 40) at 0.53s, over for 1.2s
- warn `imported/Ani_Skill04` (game's own): right shoulder turned 48 deg (limit 40) at 2.92s, over for 2.1s
- warn `imported/Ani_Skill04_Loop` (game's own): right shoulder turned 48 deg (limit 40) at 1.32s, over for 2.7s
- warn `imported/Ani_Break_Occur` (game's own): left upper arm behind the body 59 deg (limit 55) at 0.17s
- warn `imported/Ani_Break_Loop` (game's own): back leaning forward 62 deg (limit 60) at 1.52s, over for 0.9s
- warn `imported/Ani_Hit_HF` (game's own): neck bent to the side 31 deg (limit 30) at 0.08s
- warn `imported/Ani_Appear` (game's own): back twisted 35 deg (limit 35) at 0.17s
- warn `imported/Ani_Hit_HL` (game's own): back bent to the side 25 deg (limit 25) at 0.65s

## kianahi

No clip the game plays fails.
- Not played by the game but over a limit (25, left-over clips): `custom/Kiana_Defeat` (right knee bent the wrong way 67), `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Victory_Idle_2` (left shoulder turned 70), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 42), `stock/Stock_Butterfly_Twirl` (neck leaning back 56), `stock/Stock_Getting_Smashed` (neck leaning forward 62), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 44), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `imported/Dance_SenteMais_2` (left wrist bent 82), `stock/Stock_Victory_Idle_1` (back bent to the side 33), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Sword_Fight_One` (neck bent to the side 39), `custom/Kiana_Hit` (back leaning back 32), `stock/Stock_Martelo_2` (neck bent to the side 38), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 44), `stock/Stock_Dying` (neck leaning back 43), `stock/Stock_Chapa_Giratoria` (back twisted 41)

## kianahi2

No clip the game plays fails.
- Not played by the game but over a limit (25, left-over clips): `custom/Kiana_Defeat` (right knee bent the wrong way 67), `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Victory_Idle_2` (left shoulder turned 70), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 42), `stock/Stock_Butterfly_Twirl` (neck leaning back 56), `stock/Stock_Getting_Smashed` (neck leaning forward 62), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 44), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `imported/Dance_SenteMais_2` (left wrist bent 82), `stock/Stock_Victory_Idle_1` (back bent to the side 33), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Sword_Fight_One` (neck bent to the side 39), `custom/Kiana_Hit` (back leaning back 32), `stock/Stock_Martelo_2` (neck bent to the side 38), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 44), `stock/Stock_Dying` (neck leaning back 43), `stock/Stock_Chapa_Giratoria` (back twisted 41)

## raiden_mei_acheron

No clip the game plays fails.
- Not played by the game but over a limit (29, left-over clips): `imported/Dance_SenteMais_1` (left elbow bent the wrong way 91), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Standing_Death_Right_01` (left elbow bent the wrong way 22), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Victory_Idle_2` (left shoulder turned 72), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 42), `stock/Stock_Butterfly_Twirl` (left shoulder turned 65), `stock/Stock_Getting_Smashed` (neck leaning forward 62), `imported/Set_Defeat` (left shoulder turned 60), `imported/Set_Heavy` (right shoulder turned 58), `imported/Dance_SenteMais_2` (left wrist bent 85), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `stock/Stock_Sword_Fight_One` (neck bent to the side 41), `stock/Stock_Victory_Idle_1` (back bent to the side 34), `custom/Hit` (back leaning back 33), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Sheathing_Sword` (right shoulder turned 51), `stock/Stock_Martelo_2` (neck bent to the side 38), `custom/Defeat` (neck leaning back 44), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 44), `stock/Stock_Dying` (neck leaning back 43), `stock/Stock_Chapa_Giratoria` (neck bent to the side 36), `imported/Set_Block` (back twisted 41)

## raidenmei2

No clip the game plays fails.
- Not played by the game but over a limit (29, left-over clips): `imported/Set_Defeat` (left elbow bent the wrong way 95), `imported/Set_Heavy` (right elbow bent the wrong way 71), `imported/Dance_SenteMais_1` (left elbow bent the wrong way 65), `stock/Stock_Stable_Sword_Outward_Slash` (back twisted 80), `stock/Stock_Flip_Kick` (neck leaning back 79), `stock/Stock_Stable_Sword_Inward_Slash` (back twisted 71), `stock/Stock_Standing_Death_Right_02` (neck leaning back 70), `stock/Stock_Defeated` (neck leaning back 67), `stock/Stock_Victory_Idle_2` (left shoulder turned 74), `stock/Stock_Victory_Idle` (neck leaning back 64), `stock/Stock_Hit_Reaction` (neck leaning back 61), `stock/Stock_Brutal_Assassination` (neck leaning back 59), `stock/Stock_Flying_Kick` (back bent to the side 41), `stock/Stock_Butterfly_Twirl` (left shoulder turned 64), `stock/Stock_Getting_Smashed` (neck leaning forward 63), `stock/Stock_Standing_Death_Right_01` (neck bent to the side 43), `stock/Stock_Sword_Fight_One` (neck bent to the side 42), `stock/Stock_Standing_Death_Backward_01` (neck leaning back 48), `imported/Dance_SenteMais_2` (left wrist bent 82), `stock/Stock_Victory_Idle_1` (back bent to the side 34), `custom/Hit` (back leaning back 33), `stock/Stock_Shoulder_Hit_And_Fall` (neck leaning back 46), `stock/Stock_Standing_Melee_Attack_Horizontal` (back twisted 45), `stock/Stock_Sheathing_Sword` (right shoulder turned 51), `stock/Stock_Martelo_2` (neck bent to the side 38), `custom/Defeat` (neck leaning back 44), `stock/Stock_Dying` (neck leaning back 43), `stock/Stock_Chapa_Giratoria` (neck bent to the side 36), `imported/Set_Block` (back twisted 41)

## saber

No clip the game plays fails.
- warn `imported/Ani_Skill01` (game's own): back twisted 112 deg (limit 35) at 0.35s, over for 0.9s
- warn `imported/Ani_Skill01_V2` (game's own): back twisted 107 deg (limit 35) at 0.92s, over for 1.2s
- warn `imported/Ani_Die` (game's own): back leaning forward 132 deg (limit 60) at 0.02s, over for 1.1s
- warn `imported/Ani_MazeAttack01` (game's own): left shoulder turned 85 deg (limit 40) at 0.15s, over for 0.2s
- warn `imported/Ani_Skill03_Full` (game's own): right shoulder turned 78 deg (limit 40) at 0.93s, over for 5.9s
- warn `imported/Ani_Skill02` (game's own): back twisted 59 deg (limit 35) at 1.25s, over for 0.1s
- warn `imported/Ani_Hit_H` (game's own): back leaning forward 87 deg (limit 60) at 0.00s
- warn `imported/Ani_Revive` (game's own): back leaning forward 84 deg (limit 60) at 0.37s, over for 0.5s
- warn `imported/Ani_State_Stun` (game's own): back leaning forward 81 deg (limit 60) at 0.03s, over for 0.6s
- warn `imported/Ani_MazeSkill01` (game's own): right shoulder turned 45 deg (limit 40) at 0.48s
- warn `imported/Ani_Hit_L` (game's own): back twisted 38 deg (limit 35) at 0.43s, over for 0.1s
- warn `imported/Ani_State_Stun_Recover` (game's own): back leaning forward 62 deg (limit 60) at 0.30s, over for 0.2s
- Not played by the game but over a limit (5, left-over clips): `custom/SpinDash` (back leaning forward 90), `custom/HomingAttack` (back leaning forward 81), `custom/BoostRun` (left upper arm behind the body 73), `custom/Hit` (back leaning back 33), `custom/Defeat` (neck leaning back 43)
