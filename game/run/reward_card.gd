class_name RewardCard
extends RefCounted
## One card offered after a cleared wave.

enum Kind { HEAL, REVIVE, UPGRADE }

var kind: Kind
var title: String
var description: String
## UPGRADE cards only.
var upgrade: SquadUpgradeData
## REVIVE cards only: the defeated hero that comes back.
var hero: Combatant
