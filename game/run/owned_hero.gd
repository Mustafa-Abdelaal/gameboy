class_name OwnedHero
extends RefCounted
## A character the player owns in a run (on the bench or the board): which one, its rank, and its HP.

var data: CharacterData
## 1 for a fresh copy; each merge adds 1, up to RunConfig.max_rank.
var rank := 1
## Current HP as a share of max HP (1.0 = full). Only below 1 when HP carries over.
var hp_share := 1.0
## The weapon this hero holds (spec 05), or null.
var weapon: OwnedWeapon


static func make(character: CharacterData, hero_rank := 1) -> OwnedHero:
	var hero := OwnedHero.new()
	hero.data = character
	hero.rank = hero_rank
	return hero
