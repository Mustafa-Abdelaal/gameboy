class_name StunEffect
extends StatusEffect
## The holder loses its turns while this lasts. It cannot act at all: no swap and no
## ultimate either (owner, 31 December 2026). `duration` counts the holder's own turns, and a
## skipped turn counts. Once per move only; applying again just resets the timer.


func refresh(active: ActiveStatus, _amount: float, turn: int) -> void:
	active.turns_left = duration
	active.applied_turn = turn
