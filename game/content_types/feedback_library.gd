class_name FeedbackLibrary
extends Resource
## How hard a hit feels, per hit tier: content/presentation/feedback.tres (spec 07, job 1).
## The hit-stop in frames at 30 per second and the camera shake per tier (spec 07 jobs 1 and 3).
##
## Which tier a landed hit is, first match wins:
##   KILL      the blow took the target to 0 HP (DAMAGE_DEALT with value 0)
##   ULTIMATE  the move is an ultimate
##   CRIT      the blow was a critical hit
##   HEAVY     the move is a heavy attack, or its hit_tier (AnimationResolver, hit_tiers.tres) is
##             at least `heavy_min_hit_tier`
##   LIGHT     everything else
## Hit-stop = the attacker's and the target's bodies hold their pose for that many frames.
## Shake = how far the camera jolts (world units) and for how long (seconds); the `shake` cue of a
## move timeline reads it (CuePlayer). The hit effect's own shake in EffectStyle is the old path.

enum Tier { LIGHT, HEAVY, CRIT, KILL, ULTIMATE }

## Frames per second the frame numbers below are counted in (the unit of every beat sheet).
const FPS := 30  # tune-ok

## A hit tier (index into hit_tiers.tres) of this or more counts as heavy.
@export var heavy_min_hit_tier: int
@export_group("Hit-stop frames")
@export var light_frames: int
@export var heavy_frames: int
@export var crit_frames: int
@export var kill_frames: int
@export var ultimate_frames: int
@export_group("Camera shake")
@export var light_shake: float
@export var light_shake_time: float
@export var heavy_shake: float
@export var heavy_shake_time: float
@export var crit_shake: float
@export var crit_shake_time: float
@export var kill_shake: float
@export var kill_shake_time: float
@export var ultimate_shake: float
@export var ultimate_shake_time: float
## Wobbles per second, and the share (0..1) of the wobble that goes up and down instead of along
## the blow: a light hit is a small sideways micro-jolt, a heavy one or a kill a vertical rumble.
@export var light_shake_frequency: float
@export var light_shake_vertical: float
@export var heavy_shake_frequency: float
@export var heavy_shake_vertical: float
@export var crit_shake_frequency: float
@export var crit_shake_vertical: float
@export var kill_shake_frequency: float
@export var kill_shake_vertical: float
@export var ultimate_shake_frequency: float
@export var ultimate_shake_vertical: float
## Hit flash: how white the body goes (overlay alpha 0..1), how many frames it holds at full, then
## how many frames it fades back. `flash_brightness` multiplies the flash colour (over 1 = HDR, so AgX
## still shows white).
@export_group("Hit flash")
@export var flash_brightness: float = 1.0
@export var light_flash_alpha: float
@export var light_flash_hold_frames: int
@export var light_flash_fade_frames: int
@export var heavy_flash_alpha: float
@export var heavy_flash_hold_frames: int
@export var heavy_flash_fade_frames: int
@export var crit_flash_alpha: float
@export var crit_flash_hold_frames: int
@export var crit_flash_fade_frames: int
@export var kill_flash_alpha: float
@export var kill_flash_hold_frames: int
@export var kill_flash_fade_frames: int
@export var ultimate_flash_alpha: float
@export var ultimate_flash_hold_frames: int
@export var ultimate_flash_fade_frames: int


## The tier of one landed hit (see the order in the class comment).
func tier_for(is_kill: bool, is_ultimate: bool, is_crit: bool, is_heavy_move: bool, hit_tier: int) -> Tier:
	if is_kill:
		return Tier.KILL
	if is_ultimate:
		return Tier.ULTIMATE
	if is_crit:
		return Tier.CRIT
	if is_heavy_move or hit_tier >= heavy_min_hit_tier:
		return Tier.HEAVY
	return Tier.LIGHT


func hitstop_frames(tier: Tier) -> int:
	match tier:
		Tier.HEAVY:
			return heavy_frames
		Tier.CRIT:
			return crit_frames
		Tier.KILL:
			return kill_frames
		Tier.ULTIMATE:
			return ultimate_frames
	return light_frames


## Hit-stop length of a tier in seconds of game time.
func hitstop_seconds(tier: Tier) -> float:
	return float(hitstop_frames(tier)) / float(FPS)


## Camera shake distance of a tier.
func shake_strength(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_shake
		Tier.CRIT:
			return crit_shake
		Tier.KILL:
			return kill_shake
		Tier.ULTIMATE:
			return ultimate_shake
	return light_shake


## Camera shake length of a tier in seconds.
func shake_time(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_shake_time
		Tier.CRIT:
			return crit_shake_time
		Tier.KILL:
			return kill_shake_time
		Tier.ULTIMATE:
			return ultimate_shake_time
	return light_shake_time


## Camera shake wobbles per second of a tier.
func shake_frequency(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_shake_frequency
		Tier.CRIT:
			return crit_shake_frequency
		Tier.KILL:
			return kill_shake_frequency
		Tier.ULTIMATE:
			return ultimate_shake_frequency
	return light_shake_frequency


## Share (0..1) of a tier's shake that goes up and down.
func shake_vertical(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_shake_vertical
		Tier.CRIT:
			return crit_shake_vertical
		Tier.KILL:
			return kill_shake_vertical
		Tier.ULTIMATE:
			return ultimate_shake_vertical
	return light_shake_vertical


## Hit-flash overlay alpha of a tier (1.0 = fully white).
func flash_alpha(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_flash_alpha
		Tier.CRIT:
			return crit_flash_alpha
		Tier.KILL:
			return kill_flash_alpha
		Tier.ULTIMATE:
			return ultimate_flash_alpha
	return light_flash_alpha


## Frames the hit flash holds at full strength.
func flash_hold_frames(tier: Tier) -> int:
	match tier:
		Tier.HEAVY:
			return heavy_flash_hold_frames
		Tier.CRIT:
			return crit_flash_hold_frames
		Tier.KILL:
			return kill_flash_hold_frames
		Tier.ULTIMATE:
			return ultimate_flash_hold_frames
	return light_flash_hold_frames


## Frames the hit flash takes to fade back after the hold.
func flash_fade_frames(tier: Tier) -> int:
	match tier:
		Tier.HEAVY:
			return heavy_flash_fade_frames
		Tier.CRIT:
			return crit_flash_fade_frames
		Tier.KILL:
			return kill_flash_fade_frames
		Tier.ULTIMATE:
			return ultimate_flash_fade_frames
	return light_flash_fade_frames


func flash_hold_seconds(tier: Tier) -> float:
	return float(flash_hold_frames(tier)) / float(FPS)


func flash_fade_seconds(tier: Tier) -> float:
	return float(flash_fade_frames(tier)) / float(FPS)


## The tier called `tier_name` (light, heavy, crit, kill, ultimate), or -1.
static func tier_from_name(tier_name: StringName) -> int:
	return Tier.keys().find(String(tier_name).to_upper())


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if heavy_min_hit_tier < 0:
		out.append("feedback: heavy_min_hit_tier must not be negative")
	for tier in Tier.values():
		if hitstop_frames(tier) < 0:
			out.append("feedback: hit-stop frames of tier %s must not be negative" % Tier.keys()[tier])
		if shake_strength(tier) < 0.0 or shake_time(tier) < 0.0:
			out.append("feedback: shake of tier %s must not be negative" % Tier.keys()[tier])
		if shake_frequency(tier) <= 0.0 or shake_vertical(tier) < 0.0 or shake_vertical(tier) > 1.0:
			out.append("feedback: shake frequency of tier %s must be above 0 and its vertical share between 0 and 1" % Tier.keys()[tier])
	if flash_brightness < 1.0:
		out.append("feedback: flash_brightness must be at least 1")
	for tier in Tier.values():
		if flash_alpha(tier) < 0.0 or flash_alpha(tier) > 1.0:
			out.append("feedback: flash alpha of tier %s must be between 0 and 1" % Tier.keys()[tier])
		if flash_hold_frames(tier) < 0 or flash_fade_frames(tier) < 0:
			out.append("feedback: flash hold and fade frames of tier %s must not be negative" % Tier.keys()[tier])
	return out
