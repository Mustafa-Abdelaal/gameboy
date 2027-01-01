class_name BattlePresentationConfig
extends Resource
## How the battle scene looks and moves: positions, camera, animation times,
## colors and text sizes. Presentation only: nothing here changes the rules.
## The values live in content/presentation/battle_presentation.tres, so they
## can be tweaked (and hot-reloaded with F9) without touching code.

@export var id: StringName

@export_group("Battle positions")
## Where the middle of the party's line stands.
@export var party_center: Vector3
## Where the middle of the enemies' line stands.
@export var enemy_center: Vector3
## Step from one party slot to the next.
@export var party_slot_spacing: Vector3
## Step from one enemy slot to the next.
@export var enemy_slot_spacing: Vector3

@export_group("Back row")
## Added to the party position of a back-row slot (the back row is spaced like the front row).
@export var back_row_offset: Vector3
## Size of a back-row model compared to a front-row one.
@export var back_row_scale: float
## Seconds two heroes take to trade places.
@export var swap_duration: float
## Card size of a back-row hero in the strip under the front-row cards.
@export var back_card_size: Vector2
## Width the whole strip may take before it meets the action buttons: more heroes than fit get narrower cards.
@export var back_row_room: float
## A back-row hero's chip: inside it, the face, the HP bar and where the status chips start.
@export var back_card_face: Rect2
@export var back_card_bar: Rect2
@export var back_card_chips_at: Vector2
## A supporter's round icon and the width of the charge ring round it (pixels).
@export var support_icon_size: float
@export var support_ring_width: float
@export var support_card_font_size: int
@export var support_charge_color: Color
@export var support_flash_time: float

@export_group("Camera")
@export var camera_position: Vector3
## The point the fixed camera looks at.
@export var camera_look_at: Vector3
@export var camera_fov: float

@export_group("HSR camera")
## On: the camera stands behind the acting hero and only that hero (plus the heroes an action
## touches) is shown; back-row heroes are never shown. Off: the old fixed camera, everyone shown.
@export var only_actor_visible := true
## With only_actor_visible on: the whole front row shows outside a single hero's turn (battle
## start, enemy turns, wave change, victory). Off: only heroes an action touches show there too.
@export var team_visible_outside_hero_turns := true
## The named camera shots and the sway, shake and field-of-view layers (CameraDirector).
@export var camera_rig: CameraRig
## The screen takeover of a hero's ultimate (the `takeover` cue).
@export var ultimate_takeover: UltimateTakeover
## Faces in close-up: brows through the fringe, their own light on a cut (FaceCloseUp). Null = off.
@export var close_up: CloseUpLook
## Seconds a hero takes to pop in when it appears, and the size it starts at (share of full size).
@export var actor_fade_time: float
@export var actor_pop_scale: float

@export_group("Placeholder capsules")
@export var capsule_height: float
@export var capsule_radius: float
## Height above a unit's feet where its name and HP bar are drawn.
@export var status_height: float
## Pixels each party front-row slot's name tag is raised per slot index, so neighbouring tags do not overlap.
@export var party_tag_stagger: float = 0.0
## Back-row name tags: moved this many pixels up (negative = down), and every odd slot this much higher again, so neighbours do not touch.
@export var back_tag_lift: float = 0.0
@export var back_tag_stagger: float = 0.0
## Height above a unit's feet where damage numbers appear.
@export var number_height: float
## Where the visor (the box that shows which way a capsule faces) sits, as a
## share of the capsule's height (0 = feet, 1 = top).
@export var visor_height_share: float
## The visor's width, height and depth, as shares of the capsule's radius.
@export var visor_size_shares: Vector3

@export_group("Models and animation clips")
## Scale applied to a skin's model_scene so it matches capsule_height.
@export var model_scale: float
## Turn of the model around the up axis, in degrees (glTF models face +Z, the battle treats -Z as forward).
@export var model_yaw_degrees: float
## Clip names inside the model's AnimationPlayer.
@export var anim_idle: StringName
@export var anim_attack: StringName
@export var anim_hit: StringName
@export var anim_defeat: StringName
## Seconds to blend from one clip into the next.
@export var anim_blend: float
## Strength of the skin-color tint on a model (0 = untinted, 1 = fully the skin color).
@export var model_tint_strength: float

@export_group("Timing (seconds)")
## Share of the way to the target the actor travels when it lunges (0 to 1).
@export var lunge_fraction: float
@export var lunge_duration: float
@export var lunge_return_duration: float
@export var hit_flash_duration: float
@export var hp_bar_duration: float
@export var number_float_time: float
@export var defeat_duration: float
## Share of the death clip after which a skin's defeat_drop starts (0..1, below 1).
@export var defeat_drop_start_share: float
## After its death clip an enemy's body dissolves for this long, then it is hidden.
@export var dissolve_duration: float
## The glow along the edge of the dissolve.
@export var dissolve_edge_color: Color
## How wide that glow is, as a share of the whole dissolve (above 0, at most 1).
@export var dissolve_edge_width: float
## Size in metres of one blob of the dissolve noise.
@export var dissolve_cell_size: float
## Pause before an enemy acts on its own.
@export var enemy_turn_delay: float
## Pause before a back-row hero's own turn, which the computer plays.
@export var assist_turn_delay: float
## Short pause after each action so the player can read it.
@export var after_action_pause: float
@export var toast_duration: float

## The boss's arrival in a fixed fight's later wave (same arena): it plays its entrance moment while the
## camera rig's `boss_move` runs. Sound keys of content/audio/; an empty name = none.
@export var boss_music_key: StringName  # replaces the battle music until the battle restarts or is left
@export var boss_arrival_sound: StringName
@export var boss_phase_music_key: StringName  # takes over from boss_music_key when the boss enters a later phase
## Seconds before the boss bar starts sliding in, how long the slide takes, and from how many pixels above.
@export var boss_bar_slide_delay: float
@export var boss_bar_slide_time: float
@export var boss_bar_slide_distance: float
## The first wave's opening (the camera rig's `opening_move`): seconds from its start until the enemies'
## entrance moments, the first hero's, the gap between heroes, and until the HUD slides on.
@export var opening_enemy_delay: float
@export var opening_hero_delay: float
@export var opening_hero_stagger: float
@export var opening_hud_delay: float
## How long the HUD takes to slide on, and from how many pixels off its place.
@export var opening_hud_slide_time: float
@export var opening_hud_slide_distance: float
## How much faster everything runs during --autoplay (and in the scene test).
@export var autoplay_time_scale: float
## The debug slow-motion key cycles through these speed factors; the first is normal speed (1).
@export var slow_motion_steps: PackedFloat32Array
## A shield break slows the whole fight to this speed factor (above 0, 1 = no slow motion)...
@export var break_slow_scale: float
## ...for this many seconds of game time (real time is this divided by the factor). 0 = none.
@export var break_slow_time: float
## The blow that drops the last enemy of a wave slows the fight to this speed factor (above 0, 1 = none)...
@export var kill_slow_scale: float
## ...for this many seconds of game time. 0 = none. Never while autoplaying.
@export var kill_slow_time: float

@export_group("Numbers and text")
## How far damage numbers float up, in pixels of the 1920x1080 design size.
@export var number_rise: float
@export var number_font_size: int
@export var crit_font_size: int
@export var number_outline_size: int
## Units shown in the turn-order strip.
@export var turn_preview_count: int
## Seconds the move total stays on screen after the last hit lands.
@export var move_total_hold: float

@export_group("Statuses")
## Font size of the BROKEN / layers words on a unit's tag.
@export var chip_font_size: int
## Gap between status icons.
@export var chip_spacing: int
## Size of the short text pop ("Bleed", "Shield") when a status lands.
@export var status_pop_font_size: int
## Size of the damage-over-time and shield numbers (a bit smaller than hits).
@export var dot_font_size: int

@export_group("Colors")
## Status icon background for a buff and for a debuff, and the numbers on it.
@export var status_good_color: Color
@export var status_bad_color: Color
@export var status_text_color: Color
## Text pop colors when a buff / debuff lands.
@export var status_good_pop_color: Color
@export var status_bad_pop_color: Color
## Outline thickness of the status pop text, so it reads on any background.
@export var status_pop_outline_size: int
## Number for a damage-over-time tick.
@export var dot_color: Color
## Number for damage a shield soaked.
@export var shield_number_color: Color
@export var visor_color: Color
## Capsule color for a unit whose skin is missing.
@export var missing_skin_color: Color
## Turn-order box color for a unit whose skin is missing.
@export var turn_strip_fallback_color: Color
## Outline around damage and heal numbers.
@export var number_outline_color: Color
@export var damage_color: Color
@export var crit_color: Color
@export var heal_color: Color
@export var hit_flash_color: Color
@export var party_hp_color: Color
@export var enemy_hp_color: Color
@export var energy_color: Color
## Hero card color when the ultimate is ready.
@export var ult_ready_color: Color
## How much darker than the skin color a turn-order box is (0 to 1), so its text stays readable.
@export var turn_strip_darken: float
@export var bar_background_color: Color
## Ring under the unit whose turn it is.
@export var actor_ring_color: Color
## Ring under units the chosen action can target.
@export var target_ring_color: Color
## Ring under the target that Enter (or Confirm) will hit.
@export var selected_ring_color: Color
@export var victory_color: Color
@export var defeat_color: Color

@export_group("Effects")
## Used when a skin names no effect style (Kiana, capsules).
@export var default_hero_style: EffectStyle
@export var default_enemy_style: EffectStyle
## Where the muzzle is, relative to the feet, for a hero without a weapon scene.
@export var fallback_muzzle: Vector3
## Height above the feet that shots and hits aim at.
@export var chest_height: float
## Time between shots is the hit flash; this pause before the first shot lets the aim pose show.
@export var shot_windup: float
## Frames the load warm-up (ShaderWarmup) draws every effect behind its cover, before the first turn.
@export var shader_warmup_frames: int

## The anime-style effect look (star bursts, ultimate cinematic, status effects): content/presentation/vfx.tres.
@export var vfx: VfxConfig

## How hard hits feel per tier (hit-stop frames, later shake): content/presentation/feedback.tres.
@export var feedback: FeedbackLibrary

## Limits and looks of the timeline cues path, speed, react and finisher: content/presentation/body_cues.tres.
@export var body_cues: BodyCueConfig

## How the things of a prop cue are held, fly and vanish: content/presentation/prop_cues.tres.
@export var prop_cues: PropCueConfig
## What all companions of skins share: content/presentation/companions.tres.
@export var companions: CompanionConfig

## Limits and looks of the timeline cues impact, light, dim and gust: content/presentation/stage_cues.tres.
@export var stage_cues: StageCueConfig

## The look of stopped time (the world_stop cue): content/presentation/world_stop.tres.
@export var world_stop: WorldStopConfig

## The 2D HUD look (turn rail, cards, action bar, pips, target marks, banners): content/presentation/battle_hud.tres.
@export var hud: HudConfig

## The light of the flat default look, used when a fight has no stage: content/lighting/plain.tres.
@export var plain_lighting: LightingPreset
