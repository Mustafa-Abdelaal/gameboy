class_name BattleTally
extends RefCounted
## Counts what the end screen tells about a battle: the heroes' turns, the damage they dealt and who dealt
## the most. Fed with the simulation's events (`count`), it works nothing out itself. No nodes.
##
## Damage is what the events report as taken off an enemy's HP (what a shield soaked is not in it), by hits
## and by damage over time. Heroes only: enemy turns and enemy damage are left out.

## Turns the heroes started, the extra follow-up turns included.
var turns := 0
var total_damage := 0
## Hero -> damage. A dictionary keeps the order of adding, so on a tie the first to land a hit leads.
var _by_hero: Dictionary[Combatant, int] = {}


func reset() -> void:
	turns = 0
	total_damage = 0
	_by_hero.clear()


func count(events: Array[BattleEvent]) -> void:
	for ev in events:
		if ev.source == null or not ev.source.is_party():
			continue
		match ev.type:
			BattleEvent.Type.TURN_STARTED:
				turns += 1
			BattleEvent.Type.DAMAGE_DEALT, BattleEvent.Type.DOT_TICK:
				if ev.target != null and not ev.target.is_party() and ev.amount > 0:
					total_damage += ev.amount
					_by_hero[ev.source] = damage_of(ev.source) + ev.amount


func damage_of(hero: Combatant) -> int:
	return _by_hero.get(hero, 0)


## The hero who dealt the most damage; on a tie the one who dealt damage first. Null when nobody did any.
func top_hero() -> Combatant:
	var top: Combatant = null
	for hero in _by_hero:
		if top == null or _by_hero[hero] > _by_hero[top]:
			top = hero
	return top
