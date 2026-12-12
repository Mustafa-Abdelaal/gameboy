class_name EffectData
extends Resource
## One thing a move does (deal damage, heal, ...). Each effect names who it
## applies to and when it fires.
##
## To add a new kind of effect (a buff, a shield), make a subclass that overrides
## apply() and validate(). Existing moves and the battle code don't change.

## PICKED: the unit chosen for the move. The others are every living enemy of
## the caster, every living ally of the caster, or the caster.
enum Target { PICKED, ALL_ENEMIES, ALL_ALLIES, CASTER }
## PER_HIT: fires on every hit of the move. ONCE: fires once, after the last hit.
enum Timing { PER_HIT, ONCE }

@export var target: Target = Target.PICKED
@export var timing: Timing = Timing.PER_HIT


## How many hits this effect spans (damage effects only; 0 for the others).
func hit_count() -> int:
	return 0


## Applies the effect. `ctx` knows the caster, the targets (ctx.targets_for(self)),
## the balance numbers and the random generator, and it records the events.
## `hit_index` is 0 for once-per-move effects.
func apply(_ctx: EffectContext, _hit_index: int) -> void:
	pass


## Returns a list of problems with this effect's data, empty when it is fine.
func validate() -> PackedStringArray:
	return PackedStringArray()
