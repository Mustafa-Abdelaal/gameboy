class_name FeedbackLibrary
extends Resource
## How hard a hit feels, per hit tier: content/presentation/feedback.tres (spec 07, job 1).
## For now only the hit-stop, in frames at 30 per second; job 4 adds the shake numbers here.
##
## Which tier a landed hit is, first match wins:
##   KILL      the blow took the target to 0 HP (DAMAGE_DEALT with value 0)
##   ULTIMATE  the move is an ultimate
##   CRIT      the blow was a critical hit
##   HEAVY     the move is a heavy attack, or its hit_tier (AnimationResolver, hit_tiers.tres) is
##             at least `heavy_min_hit_tier`
##   LIGHT     everything else
## Hit-stop = the attacker's and the target's bodies hold their pose for that many frames.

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


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if heavy_min_hit_tier < 0:
		out.append("feedback: heavy_min_hit_tier must not be negative")
	for tier in Tier.values():
		if hitstop_frames(tier) < 0:
			out.append("feedback: hit-stop frames of tier %s must not be negative" % Tier.keys()[tier])
	return out
