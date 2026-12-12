class_name RunNode
extends RefCounted
## One node on the run map. Plain data, made by RunMap.

enum Kind { EASY_FIGHT, HARD_FIGHT, REWARD, BOSS }

var id: int
## 0 for the first layer a player picks from.
var layer: int
var kind: Kind
## Ids of the nodes in the next layer this one leads to (1 or 2; the boss has none).
var next: Array[int] = []
## Reward nodes only: this one also holds the special item shop (decided at map generation).
var has_item_shop := false


func is_fight() -> bool:
	return kind == Kind.EASY_FIGHT or kind == Kind.HARD_FIGHT or kind == Kind.BOSS


## Short text for a map button, e.g. "Easy fight".
func kind_label() -> String:
	return ["Easy fight", "Hard fight", "Reward", "Boss"][kind]


## Map button text: the kind, plus a marker when the node holds the item shop.
func map_label() -> String:
	return kind_label() + ("\n+ Item shop" if has_item_shop else "")
