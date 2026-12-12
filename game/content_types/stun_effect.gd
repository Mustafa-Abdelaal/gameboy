class_name StunEffect
extends StatusEffect
## The holder loses its turns while this lasts (it cannot act; ultimates the player
## queues still work). `duration` counts the holder's own turns, and a skipped turn
## counts. Once per move only; applying again just resets the timer.


func refresh(active: ActiveStatus, _amount: float, turn: int) -> void:
	active.turns_left = duration
	active.applied_turn = turn
