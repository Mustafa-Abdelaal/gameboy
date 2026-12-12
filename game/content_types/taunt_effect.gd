class_name TauntEffect
extends StatusEffect
## Forces the other side's single-target moves onto the affected character. Moves
## that hit everyone, and hits redirected after a kill, ignore it. Once per move only.


func refresh(active: ActiveStatus, _amount: float, turn: int) -> void:
	active.turns_left = duration
	active.applied_turn = turn
