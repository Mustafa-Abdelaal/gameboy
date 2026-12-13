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
	return out
