class_name FeedbackLibrary
extends Resource
## How hard a hit feels, per hit tier: content/presentation/feedback.tres (spec 07, job 1).
## The hit-stop in frames at 30 per second and the camera shake trauma per tier (spec 07 jobs 1 and 3).
##
## Which tier a landed hit is, first match wins:
##   KILL      the blow took the target to 0 HP (DAMAGE_DEALT with value 0)
##   ULTIMATE  the move is an ultimate
##   CRIT      the blow was a critical hit
##   HEAVY     the move is a heavy attack, or its hit_tier (AnimationResolver, hit_tiers.tres) is
##             at least `heavy_min_hit_tier`
##   LIGHT     everything else
## Hit-stop = the attacker's and the target's bodies hold their pose for that many frames.
## Trauma = how much shake the hit adds to the camera (0..1, CameraDirector keeps one capped value);
## the `shake` cue of a move timeline reads it (CuePlayer). The hit effect's own shake in
## EffectStyle is the old path.

enum Tier { LIGHT, HEAVY, CRIT, KILL, ULTIMATE }

## Frames per second the frame numbers below are counted in (the unit of every beat sheet).
const FPS := 30  # tune-ok

## A hit tier (index into hit_tiers.tres) of this or more counts as heavy.
@export var heavy_min_hit_tier: int
## Which side a blow came from, for skins with side hit clips: an attacker within this many degrees of the
## target's forward is in front, within as many of straight behind is at the back, else on the left or right.
@export var hit_front_half_angle_degrees: float
@export_group("Hit-stop frames")
@export var light_frames: int
@export var heavy_frames: int
@export var crit_frames: int
@export var kill_frames: int
@export var ultimate_frames: int
@export_group("Camera shake")
## Trauma (0..1) a hit of this tier adds to the camera's shake (CameraDirector.add_trauma).
@export var light_trauma: float
@export var heavy_trauma: float
@export var crit_trauma: float
@export var kill_trauma: float
@export var ultimate_trauma: float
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

## Hit reaction on the target: it jitters along the blow while the hit-stop holds it, squashes, and is
## knocked back (B12). Shake peaks and knockback are in metres, squash is a share of the height, and
## frames are counted at 30 per second. Squash and knockback are for imported models only.
@export_group("Hit reaction")
## How fast the victim's jitter swings, in times per second (one value for every tier).
@export var victim_shake_frequency: float
## Frames the squash takes to spring back once the body moves again.
@export var squash_recover_frames: int
## Frames the knocked-back body takes to slide home again.
@export var knockback_return_frames: int
## How far the light hit shakes the target sideways at the start of the hit-stop, in metres.
@export var light_victim_shake: float
## How much the light hit squashes the model (0.1 = 10% shorter, a little wider).
@export var light_squash: float
## How far the light hit pushes the model back, in metres.
@export var light_knockback: float
## Frames the light hit takes to push the model back.
@export var light_knockback_frames: int
## How far the heavy hit shakes the target sideways at the start of the hit-stop, in metres.
@export var heavy_victim_shake: float
## How much the heavy hit squashes the model (0.1 = 10% shorter, a little wider).
@export var heavy_squash: float
## How far the heavy hit pushes the model back, in metres.
@export var heavy_knockback: float
## Frames the heavy hit takes to push the model back.
@export var heavy_knockback_frames: int
## How far the crit hit shakes the target sideways at the start of the hit-stop, in metres.
@export var crit_victim_shake: float
## How much the crit hit squashes the model (0.1 = 10% shorter, a little wider).
@export var crit_squash: float
## How far the crit hit pushes the model back, in metres.
@export var crit_knockback: float
## Frames the crit hit takes to push the model back.
@export var crit_knockback_frames: int
## How far the kill hit shakes the target sideways at the start of the hit-stop, in metres.
@export var kill_victim_shake: float
## How much the kill hit squashes the model (0.1 = 10% shorter, a little wider).
@export var kill_squash: float
## How far the kill hit pushes the model back, in metres.
@export var kill_knockback: float
## Frames the kill hit takes to push the model back.
@export var kill_knockback_frames: int
## How far the ultimate hit shakes the target sideways at the start of the hit-stop, in metres.
@export var ultimate_victim_shake: float
## How much the ultimate hit squashes the model (0.1 = 10% shorter, a little wider).
@export var ultimate_squash: float
## How far the ultimate hit pushes the model back, in metres.
@export var ultimate_knockback: float
## Frames the ultimate hit takes to push the model back.
@export var ultimate_knockback_frames: int

## How the push and the lean move. The body shoots away, slides to a stop by friction, and springs home past its
## place and back (slide_share and spring_back). The lean turns the body around its feet, away from the blow.
@export_group("Push and lean")
## How hard friction bites: higher covers more of the way in the first frames. 0 would be an even pace.
@export var push_drag: float
## Frames the pushed body stands at the far end before it comes home.
@export var push_hold_frames: int
## How far past its place the spring carries the body (and the lean), as a share of the push. Above 0, below 1.
@export var push_overshoot: float
@export var lean_overshoot: float
## How many half swings the spring makes before it lies still.
@export var spring_swings: float
## Frames the lean takes to its furthest, and to swing upright again.
@export var lean_frames: int
@export var lean_return_frames: int
## A basic attack pushes this share of its tier, and every blow of a move before its last one this share.
@export var basic_blow_share: float
@export var early_blow_share: float
## A body that a move already sends somewhere (a launch, a throw) takes this share of the push and lean on top.
@export var on_path_share: float
## How far the body leans away from a hit of this tier, in degrees.
@export var light_lean_degrees: float
@export var heavy_lean_degrees: float
@export var crit_lean_degrees: float
@export var kill_lean_degrees: float
@export var ultimate_lean_degrees: float

## A short push on the hair, coat and scarf of the body that is hit, so they whip and settle: the strength along the
## blow per tier, a lift as a share of it, how long it blows and the share of that time it swells.
@export_group("Cloth kick")
@export var cloth_kick_frames: int
@export var cloth_kick_lift: float
@export var cloth_kick_rise_share: float
## How hard a hit of this tier pushes the loose parts.
@export var light_cloth_kick: float
@export var heavy_cloth_kick: float
@export var crit_cloth_kick: float
@export var kill_cloth_kick: float
@export var ultimate_cloth_kick: float

## The attacker of a close blow goes on into it for a moment and settles back (the push's own friction and spring).
@export_group("Follow-through")
## Frames the attacker takes forward, and to settle back.
@export var follow_through_frames: int
@export var follow_through_return_frames: int
## The attacker's body must be this close to the target's (metres): whoever strikes from afar does not lunge.
@export var follow_through_reach: float
## How far the attacker goes on into a hit of this tier, in metres.
@export var light_follow_through: float
@export var heavy_follow_through: float
@export var crit_follow_through: float
@export var kill_follow_through: float
@export var ultimate_follow_through: float

## Dust under the feet of a body that slides, and a ring on the floor under the biggest hits. Only for the last blow of a
## move and a body that stands on the floor. A size of 0 = none.
@export_group("Slide dust")
@export var slide_dust: FxPreset
@export var slide_ring: FxPreset
## A puff at the start and one for every this many metres of the slide.
@export var dust_every_metres: float
## A body this high above the floor or higher raises none.
@export var dust_highest: float
## How big the puffs of a hit of this tier are (1 = as the effect was made).
@export var light_dust_size: float
@export var heavy_dust_size: float
@export var crit_dust_size: float
@export var kill_dust_size: float
@export var ultimate_dust_size: float
## How big the ring on the floor is for a hit of this tier.
@export var light_ring_size: float
@export var heavy_ring_size: float
@export var crit_ring_size: float
@export var kill_ring_size: float
@export var ultimate_ring_size: float

## Impact frame (B25): black fighters on white paper for a moment, on the biggest hits. ImpactFrame draws it.
@export_group("Impact frame")
@export var impact_on_crit: bool = true
@export var impact_on_kill: bool = true
## The last hit of an ultimate.
@export var impact_on_ultimate_finisher: bool = true
## How many frames it shows.
@export_range(1, 6) var impact_frames: int = 2  # tune-ok
@export var impact_ink: Color = Color.BLACK  # tune-ok
@export var impact_paper: Color = Color.WHITE  # tune-ok
## Radial lines around the hit. Distances are shares of the screen height, widths shares of one line's slot.
@export_range(0, 300) var impact_line_count: int  # tune-ok
## How far from the hit the nearest lines start, and how much further a line may start at random.
@export_range(0.0, 1.0) var impact_line_inner: float
@export_range(0.0, 1.0) var impact_line_start_spread: float
## The thinnest line, and how much wider a line may be at random.
@export_range(0.0, 1.0) var impact_line_width: float
@export_range(0.0, 1.0) var impact_line_width_spread: float
## The length over which a line's inner end fades in.
@export_range(0.01, 1.0) var impact_line_fade: float = 0.08  # tune-ok

## An `impact` cue only (a move that has the drawing on its main hit): how much farther out the lines begin.
## They run in to their places while the drawing shows.
@export_range(0.0, 2.0) var impact_line_travel: float  # tune-ok

## Photosensitivity limits. FlashLimiter holds them to a safe range in code as well.
@export_group("Flash safety")
## Real seconds from the end of one large flash (impact frame, full-screen flash, big burst) to the start of the next.
@export_range(0.34, 2.0) var flash_min_gap: float = 0.34  # tune-ok
## How strong a white body flash is when the last one began less than that gap ago (a share of its full strength).
@export_range(0.0, 0.5) var flash_repeat_strength: float  # tune-ok
## How strong the hit pops and the bursts are when the player switched flashes off, and how strong a big burst
## is when the limit refuses it (a share of their full strength).
@export_range(0.0, 0.5) var flash_off_strength: float  # tune-ok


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


## The skin moment for a blow from a side: &"hit_back", &"hit_left", &"hit_right", or empty for the front.
## `to_attacker` is the direction from the target to the attacker in the target's own space
## (-Z forward, +X right; height ignored). A zero direction counts as the front.
func hit_side_moment(to_attacker: Vector3) -> StringName:
	if Vector2(to_attacker.x, to_attacker.z).is_zero_approx():
		return &""
	var degrees := rad_to_deg(atan2(to_attacker.x, -to_attacker.z))  # 0 = ahead, positive = right
	if absf(degrees) <= hit_front_half_angle_degrees:
		return &""
	if absf(degrees) >= 180.0 - hit_front_half_angle_degrees:  # tune-ok
		return &"hit_back"
	return &"hit_right" if degrees > 0.0 else &"hit_left"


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


## Trauma a hit of this tier adds to the camera shake.
func trauma_add(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_trauma
		Tier.CRIT:
			return crit_trauma
		Tier.KILL:
			return kill_trauma
		Tier.ULTIMATE:
			return ultimate_trauma
	return light_trauma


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


## Peak sideways jitter of the target during the hit-stop, in metres.
func victim_shake(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_victim_shake
		Tier.CRIT:
			return crit_victim_shake
		Tier.KILL:
			return kill_victim_shake
		Tier.ULTIMATE:
			return ultimate_victim_shake
	return light_victim_shake


## How much the model squashes (share of its height).
func squash_amount(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_squash
		Tier.CRIT:
			return crit_squash
		Tier.KILL:
			return kill_squash
		Tier.ULTIMATE:
			return ultimate_squash
	return light_squash


## How far the model is pushed back, in metres.
func knockback_metres(tier: Tier) -> float:
	match tier:
		Tier.HEAVY:
			return heavy_knockback
		Tier.CRIT:
			return crit_knockback
		Tier.KILL:
			return kill_knockback
		Tier.ULTIMATE:
			return ultimate_knockback
	return light_knockback


## Frames the push-back takes.
func knockback_frames_of(tier: Tier) -> int:
	match tier:
		Tier.HEAVY:
			return heavy_knockback_frames
		Tier.CRIT:
			return crit_knockback_frames
		Tier.KILL:
			return kill_knockback_frames
		Tier.ULTIMATE:
			return ultimate_knockback_frames
	return light_knockback_frames


## How far the body leans away from the blow.
func lean_degrees(tier: Tier) -> float:
	return [light_lean_degrees, heavy_lean_degrees, crit_lean_degrees, kill_lean_degrees, ultimate_lean_degrees][tier]


func push_hold_seconds() -> float:
	return float(push_hold_frames) / float(FPS)


func lean_seconds() -> float:
	return float(lean_frames) / float(FPS)


func lean_return_seconds() -> float:
	return float(lean_return_frames) / float(FPS)


## Which share of its tier a blow pushes: less for a basic attack and for a blow that has others after it. A kill is whole.
func blow_share(tier: Tier, is_basic: bool, is_last: bool) -> float:
	if tier == Tier.KILL:
		return 1.0
	return (basic_blow_share if is_basic else 1.0) * (1.0 if is_last else early_blow_share)


## Where a body that was shot away and brakes by friction is, as a share of its way, at the share `t` of its time.
static func slide_share(t: float, drag: float) -> float:
	return (1.0 - exp(-drag * t)) / (1.0 - exp(-drag)) if t < 1.0 else 1.0


## A damped spring let go at 1 that comes to rest at 0: its place at the share `t` of its time. It makes `swings` half
## swings; the first one carries it `overshoot` past its rest. Exactly 0 at the end.
static func spring_back(t: float, overshoot: float, swings: float) -> float:
	if t >= 1.0:
		return 0.0
	var damping := -log(overshoot)
	var turned := swings * t
	return exp(-damping * turned) * (cos(PI * turned) + damping / PI * sin(PI * turned))


## How hard the blow pushes hair and cloth.
func cloth_kick(tier: Tier) -> float:
	return [light_cloth_kick, heavy_cloth_kick, crit_cloth_kick, kill_cloth_kick, ultimate_cloth_kick][tier]


func cloth_kick_seconds() -> float:
	return float(cloth_kick_frames) / float(FPS)


## How far the attacker goes on into the blow, in metres.
func follow_through(tier: Tier) -> float:
	return [light_follow_through, heavy_follow_through, crit_follow_through, kill_follow_through, ultimate_follow_through][tier]


func follow_through_seconds() -> float:
	return float(follow_through_frames) / float(FPS)


func follow_through_return_seconds() -> float:
	return float(follow_through_return_frames) / float(FPS)


## How big the dust under the sliding feet is, 0 = none.
func dust_size(tier: Tier) -> float:
	return [light_dust_size, heavy_dust_size, crit_dust_size, kill_dust_size, ultimate_dust_size][tier]


## How big the ring on the floor is, 0 = none.
func ring_size(tier: Tier) -> float:
	return [light_ring_size, heavy_ring_size, crit_ring_size, kill_ring_size, ultimate_ring_size][tier]


func squash_recover_seconds() -> float:
	return float(squash_recover_frames) / float(FPS)


func knockback_seconds(tier: Tier) -> float:
	return float(knockback_frames_of(tier)) / float(FPS)


func knockback_return_seconds() -> float:
	return float(knockback_return_frames) / float(FPS)


## True when a landed hit of this sort gets an impact frame.
func wants_impact(is_kill: bool, is_ultimate_finisher: bool, is_crit: bool) -> bool:
	return (is_kill and impact_on_kill) or (is_ultimate_finisher and impact_on_ultimate_finisher) or (is_crit and impact_on_crit)


func impact_seconds() -> float:
	return float(impact_frames) / float(FPS)


## The tier called `tier_name` (light, heavy, crit, kill, ultimate), or -1.
static func tier_from_name(tier_name: StringName) -> int:
	return Tier.keys().find(String(tier_name).to_upper())


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if heavy_min_hit_tier < 0:
		out.append("feedback: heavy_min_hit_tier must not be negative")
	if not (hit_front_half_angle_degrees > 0.0 and hit_front_half_angle_degrees < 90.0):  # tune-ok
		out.append("feedback: hit_front_half_angle_degrees must be above 0 and below 90")
	for tier in Tier.values():
		if hitstop_frames(tier) < 0:
			out.append("feedback: hit-stop frames of tier %s must not be negative" % Tier.keys()[tier])
		if trauma_add(tier) < 0.0 or trauma_add(tier) > 1.0:
			out.append("feedback: trauma of tier %s must be between 0 and 1" % Tier.keys()[tier])
	if flash_brightness < 1.0:
		out.append("feedback: flash_brightness must be at least 1")
	for tier in Tier.values():
		if flash_alpha(tier) < 0.0 or flash_alpha(tier) > 1.0:
			out.append("feedback: flash alpha of tier %s must be between 0 and 1" % Tier.keys()[tier])
		if flash_hold_frames(tier) < 0 or flash_fade_frames(tier) < 0:
			out.append("feedback: flash hold and fade frames of tier %s must not be negative" % Tier.keys()[tier])
	if victim_shake_frequency <= 0.0:
		out.append("feedback: victim_shake_frequency must be above 0")
	if squash_recover_frames < 1 or knockback_return_frames < 1:
		out.append("feedback: squash_recover_frames and knockback_return_frames must be at least 1")
	for tier in Tier.values():
		var tn: String = Tier.keys()[tier]
		if victim_shake(tier) < 0.0:
			out.append("feedback: victim shake of tier %s must not be negative" % tn)
		if squash_amount(tier) < 0.0 or squash_amount(tier) >= 0.5:  # tune-ok
			out.append("feedback: squash of tier %s must be at least 0 and below 0.5" % tn)
		if knockback_metres(tier) < 0.0:
			out.append("feedback: knockback of tier %s must not be negative" % tn)
		if knockback_frames_of(tier) < 1:
			out.append("feedback: knockback frames of tier %s must be at least 1" % tn)
	if push_drag <= 0.0 or push_hold_frames < 0 or lean_frames < 1 or lean_return_frames < 1:
		out.append("feedback: push_drag must be above 0, lean_frames and lean_return_frames at least 1, push_hold_frames not negative")
	for share: float in [push_overshoot, lean_overshoot]:
		if not (share > 0.0 and share < 1.0):
			out.append("feedback: push_overshoot and lean_overshoot must be above 0 and below 1")
	if spring_swings < 1.0:
		out.append("feedback: spring_swings must be at least 1")
	for share: float in [basic_blow_share, early_blow_share, on_path_share]:
		if not (share >= 0.0 and share <= 1.0):
			out.append("feedback: basic_blow_share, early_blow_share and on_path_share must be between 0 and 1")
	for tier in Tier.values():
		if lean_degrees(tier) < 0.0 or lean_degrees(tier) > 60.0:  # tune-ok
			out.append("feedback: lean of tier %s must be between 0 and 60 degrees" % Tier.keys()[tier])
	if cloth_kick_frames < 1 or cloth_kick_lift < 0.0 or not (cloth_kick_rise_share > 0.0 and cloth_kick_rise_share < 1.0):
		out.append("feedback: cloth_kick_frames must be at least 1, cloth_kick_lift not negative, cloth_kick_rise_share above 0 and below 1")
	for tier in Tier.values():
		if cloth_kick(tier) < 0.0:
			out.append("feedback: cloth kick of tier %s must not be negative" % Tier.keys()[tier])
	if follow_through_frames < 1 or follow_through_return_frames < 1 or follow_through_reach < 0.0:
		out.append("feedback: follow_through_frames and follow_through_return_frames must be at least 1, follow_through_reach not negative")
	for tier in Tier.values():
		if follow_through(tier) < 0.0:
			out.append("feedback: follow-through of tier %s must not be negative" % Tier.keys()[tier])
	if dust_every_metres <= 0.0 or dust_highest < 0.0:
		out.append("feedback: dust_every_metres must be above 0 and dust_highest not negative")
	for tier in Tier.values():
		if dust_size(tier) < 0.0 or ring_size(tier) < 0.0:
			out.append("feedback: dust and ring size of tier %s must not be negative" % Tier.keys()[tier])
		if (dust_size(tier) > 0.0 and slide_dust == null) or (ring_size(tier) > 0.0 and slide_ring == null):
			out.append("feedback: tier %s has a dust or ring size but there is no slide_dust or slide_ring" % Tier.keys()[tier])
	if impact_frames < 1:
		out.append("feedback: impact_frames must be at least 1")
	if not flash_min_gap >= FlashLimiter.SAFE_GAP:
		out.append("feedback: flash_min_gap must be at least %s seconds (photosensitivity limit)" % FlashLimiter.SAFE_GAP)
	for strength: float in [flash_repeat_strength, flash_off_strength]:
		if not (strength >= 0.0 and strength <= FlashLimiter.SAFE_SOFT):
			out.append("feedback: flash_repeat_strength and flash_off_strength must be between 0 and %s (photosensitivity limit)" % FlashLimiter.SAFE_SOFT)
	if impact_ink.a < 1.0 or impact_paper.a < 1.0:
		out.append("feedback: impact_ink and impact_paper must be opaque")
	if impact_ink.get_luminance() >= impact_paper.get_luminance():
		out.append("feedback: impact_ink must be darker than impact_paper")
	if impact_line_count < 0 or impact_line_inner < 0.0 or impact_line_start_spread < 0.0 or impact_line_width < 0.0 or impact_line_width_spread < 0.0 or impact_line_travel < 0.0:
		out.append("feedback: the impact_line numbers must not be negative")
	if impact_line_fade <= 0.0:
		out.append("feedback: impact_line_fade must be above 0")
	return out
