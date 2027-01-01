class_name MetaProfile
extends RefCounted
## The tiny saved player profile: which difficulties were won (so the next one unlocks), and the squad and
## run length picked last time. No currency, no collection. Saved as JSON by SaveStore.save_profile(profile.to_dict()).
## The characters you can pick from are a fixed list in content/meta/meta.tres (MetaConfig.starting_roster).
##
##   var p := MetaProfile.from_dict(SaveStore.load_profile())   # empty or old data gives a new profile
##   p.difficulty_unlocked(difficulty) ; p.record_win(difficulty_id)

## Difficulty id (text) -> runs won.
var wins: Dictionary = {}
## Ids of the squad picked last time.
var last_squad: PackedStringArray = []
## Difficulty id of the run length picked last time, "" before the first run.
var last_length := ""


func to_dict() -> Dictionary:
	return {"version": 2, "wins": wins.duplicate(), "last_squad": Array(last_squad),  # tune-ok: save format version
			"last_length": last_length}


## Rebuilds a profile. Unknown or extra keys (from older saves) are ignored; damaged data gives a new profile.
static func from_dict(data: Dictionary) -> MetaProfile:
	var p := MetaProfile.new()
	var w: Variant = data.get("wins", {})
	if w is Dictionary:
		for k in w:
			p.wins[str(k)] = int(w[k])
	var ls: Variant = data.get("last_squad", [])
	if ls is Array:
		for id in ls:
			p.last_squad.append(str(id))
	p.last_length = str(data.get("last_length", ""))
	return p


func record_win(difficulty_id: StringName) -> void:
	wins[str(difficulty_id)] = int(wins.get(str(difficulty_id), 0)) + 1


func difficulty_unlocked(difficulty: RunDifficulty) -> bool:
	return difficulty.unlock_requires == &"" or int(wins.get(str(difficulty.unlock_requires), 0)) > 0
