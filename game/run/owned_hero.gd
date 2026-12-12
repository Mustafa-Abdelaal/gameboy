class_name OwnedHero
extends RefCounted
## A character the player owns in a run: which one, its star level, and its HP.

var data: CharacterData
## 1 for a fresh copy; each merged duplicate adds 1, up to RunConfig.max_star.
var star := 1
## Current HP as a share of max HP (1.0 = full). Only below 1 when HP carries over.
var hp_share := 1.0
