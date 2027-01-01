class_name QueuedAction
extends RefCounted
## One entry of the BattleSim's action queue.

## TURN_MOVE: the current hero or enemy uses `move` (ends the turn).
## ENEMY_TURN: the current enemy picks its own move when this reaches the front (ends the turn).
## SKIP: the current actor loses its turn.
## ULTIMATE: a hero fires its ultimate; does not use up the turn.
## ASSIST_TURN: the current back-row hero plays its light or heavy by itself (ends the turn).
## SWAP: the current front-row hero swaps with back-row hero `target` (ends the turn).
## REPLACE: back-row hero `target` steps in for a defeated front-row hero (free, no turn).
enum Kind { TURN_MOVE, ENEMY_TURN, SKIP, ULTIMATE, ASSIST_TURN, SWAP, REPLACE }

var kind: Kind
var actor: Combatant
var move: MoveData
var target: Combatant


func _init(action_kind: Kind, who: Combatant, used_move: MoveData = null, picked: Combatant = null) -> void:
	kind = action_kind
	actor = who
	move = used_move
	target = picked
