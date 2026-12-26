class_name HeroLooks
extends RefCounted
## Which look (skin) each hero wears into a fight. The player's choice is kept in the save
## (SaveStore.load_look); a saved id the hero no longer has means the default look.


static func has_choice(hero: CharacterData) -> bool:
	return hero != null and hero.skins.size() > 1


static func chosen(hero: CharacterData) -> SkinData:
	if not has_choice(hero):
		return hero.default_skin if hero != null else null
	var id := SaveStore.load_look(hero.id)
	for skin in hero.skins:
		if skin != null and skin.id == id:
			return skin
	return hero.default_skin


static func choose(hero: CharacterData, skin: SkinData) -> void:
	SaveStore.save_look(hero.id, skin.id)


## The look `step` places after the chosen one (wraps round). It becomes the chosen one.
static func step_look(hero: CharacterData, step: int) -> SkinData:
	if not has_choice(hero):
		return chosen(hero)
	var skin := hero.skins[posmod(hero.skins.find(chosen(hero)) + step, hero.skins.size())]
	choose(hero, skin)
	return skin


## Puts the chosen looks on fresh hero units, before their views are built. A hero on the default
## look is left as Combatant.from_character() made it.
static func dress(units: Array) -> void:
	for unit: Combatant in units:
		var hero := unit.data as CharacterData
		if hero != null and chosen(hero) != hero.default_skin:
			unit.skin = chosen(hero)
