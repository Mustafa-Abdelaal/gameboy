class_name KitTrigger
extends Resource
## One thing that happens in a fight, and the points it gives. New entries go at the end: files save an
## entry as its place in the list.

## ATTACK_USED: a move that hit an enemy at least once, counted once (a follow-up attack is one too).
## LIGHT_USED, HEAVY_USED, ULTIMATE_USED: once per use. HIT_LANDED: every hit on every enemy.
## HURT_BY_ATTACK: once per enemy attack, however many hits it has. ENEMY_LAYERS_BROKEN: once per enemy whose
## last shield layer breaks. ENEMY_DEFEATED: once per enemy a move defeats. SKILL_POINTS_CHANGED: once per point
## really spent or earned; nobody's name is on it, so `by` must be ANY_HERO.
## What a supporter does never counts (except skill points it gives), and neither does damage over time.
enum Event { ATTACK_USED, LIGHT_USED, HEAVY_USED, ULTIMATE_USED, HIT_LANDED, HURT_BY_ATTACK, ENEMY_LAYERS_BROKEN,
	ENEMY_DEFEATED, SKILL_POINTS_CHANGED }
## Who has to do it, seen from the hero that owns the trigger (for HURT_BY_ATTACK: who has to be hurt).
## TEAMMATE is every other hero, front row and back row.
enum By { SELF, TEAMMATE, ANY_HERO }

@export var event: Event = Event.ATTACK_USED
@export var by: By = By.SELF
@export var points: int = 0
