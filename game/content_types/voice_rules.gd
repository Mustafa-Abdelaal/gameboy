class_name VoiceRules
extends Resource
## When heroes speak at battle moments: content/presentation/voice_rules.tres, read by VoiceDirector.
## Which line a hero says is on the skin (SkinData.moment_voice_sounds).

## The moments the battle offers.
const MOMENTS: Array[StringName] = [
	&"battle_start", &"turn_start", &"ultimate_ready", &"weakness_break", &"healed", &"revived", &"battle_won",
	&"opening_answer", &"boss_answer", &"phase_answer",
]
## What a row with `answers` may answer: the heroes' opening line, or a line of the enemy's.
const ANSWERABLE: Array[StringName] = [&"battle_start", &"entrance", &"phase_change", &"broken"]
## The moments an enemy speaks at. They play at once, without a rule here: who wins is the sound's priority.
const FOE_MOMENTS: Array[StringName] = [&"entrance", &"phase_change", &"broken"]

@export var id: StringName
@export var moments: Array[VoiceMomentRule] = []
## Quiet seconds after one moment line before the next may start.
@export var gap: float = 0.0  # tune-ok


func rule(moment: StringName) -> VoiceMomentRule:
	for row in moments:
		if row != null and row.moment == moment:
			return row
	return null


## The row that answers `leading` (one of ANSWERABLE), or null.
func answer_to(leading: StringName) -> VoiceMomentRule:
	for row in moments:
		if row != null and row.answers == leading:
			return row
	return null


func validate() -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for row in moments:
		if row == null:
			out.append("voice rules: a row is empty")
			continue
		if not MOMENTS.has(row.moment):
			out.append("voice rules: unknown moment %s" % row.moment)
		if seen.has(row.moment):
			out.append("voice rules: moment %s twice" % row.moment)
		seen[row.moment] = true
		if not row.answers.is_empty() and (not ANSWERABLE.has(row.answers) or not MOMENTS.has(row.line_moment) or row.pause < 0.0):
			out.append("voice rules: %s: an answer needs a known line to answer, a known line_moment and no negative pause" % row.moment)
		if row.chance <= 0.0 or row.chance > 1.0 or row.cooldown < 0.0 or row.wait < 0.0:
			out.append("voice rules: %s: chance must be above 0 and at most 1, cooldown and wait not negative" % row.moment)
	if gap < 0.0:
		out.append("voice rules: gap must not be negative")
	return out
