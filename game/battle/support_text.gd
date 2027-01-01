class_name SupportText
extends RefCounted
## Plain-words text for support skills, built from the data (never per character).

const SOURCE_WORDS := ["", "hits landed", "Basic moves used", "Light moves used", "Heavy moves used",
	"damage dealt", "enemies defeated"]
const BUFF_WORDS := ["attack", "defense", "max HP"]
## By HealEffect.ScaleWith: what a number grows from. Attack, the usual one, goes unsaid.
const SCALE_WORDS := ["", " of the target's health", " of own health", " of defense"]


## One short line: "+10% attack to the squad" or "charges from hits landed (10): heals an ally 5%".
static func describe(skill: MoveData) -> String:
	if skill == null:
		return "no support skill"
	if not skill.is_charging_support():
		var parts := PackedStringArray(buff_parts([skill]))
		return "%s to the squad" % ", ".join(parts) if not parts.is_empty() else "permanent buff"
	var fires := PackedStringArray()
	for effect in skill.effects:
		fires.append(effect_words(effect))
	return "charges from %s (%d), fires: %s" % [SOURCE_WORDS[skill.charge_source], skill.charge_needed, ", ".join(fires)]


## A tiny label for the support card, e.g. "Hit heal" or "Attack up".
static func short_label(skill: MoveData) -> String:
	var text := skill.display_name.trim_prefix("Support: ")
	var paren := text.find(" (")
	return text.substr(0, paren) if paren > 0 else text


## "+10% attack" style pieces for every permanent buff in the given support skills.
static func buff_parts(skills: Array) -> Array[String]:
	var parts: Array[String] = []
	for skill: MoveData in skills:
		if skill == null or skill.is_charging_support():
			continue
		for effect in skill.effects:
			var buff := effect as SupportBuff
			if buff != null:
				parts.append("+%d%% %s" % [roundi(buff.share * 100.0), BUFF_WORDS[buff.stat]])  # tune-ok
	return parts


static func effect_words(effect: EffectData) -> String:
	if effect is DamageEffect:
		var damage := effect as DamageEffect
		return "damage x%.1f%s" % [damage.multiplier, SCALE_WORDS[damage.scale_with]]
	if effect is HealEffect:
		var heal := effect as HealEffect
		return "heals %d%%%s" % [roundi(heal.multiplier * 100.0), SCALE_WORDS[heal.scale_with]]  # tune-ok
	if effect is SkillPointsEffect:
		return "%+d skill point" % (effect as SkillPointsEffect).amount
	if effect is ShieldEffect:
		return "shield%s" % SCALE_WORDS[(effect as ShieldEffect).scale_with]
	if effect is StatChangeEffect:
		return "stat change"
	return "an effect"
