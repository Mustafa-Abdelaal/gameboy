extends Node
## A battle with one hero who waits with an attack picked, for stills of the waiting poses:
## tools/screenshot.sh out.png res://tools/capture/ready_pose_still.tscn 300 --hero=welt --pick=light

const BATTLE_SCENE := "res://game/battle/battle.tscn"

var _battle: Node3D
var _pick := "basic"
var _settled := 0  # frames since the player could choose


func _ready() -> void:
	var hero := "welt"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--hero="):
			hero = arg.trim_prefix("--hero=")
		elif arg.begins_with("--pick="):
			_pick = arg.trim_prefix("--pick=")
	RunSetup.squad.assign([Content.registry.character(StringName(hero))])
	RunSetup.back_row.clear()
	RunSetup.support.clear()
	_battle = load(BATTLE_SCENE).instantiate()
	_battle.autoplay_actions = -1
	add_child(_battle)


func _process(_delta: float) -> void:
	if not _battle._choosing:
		return
	_settled += 1
	if _settled < 60:  # the hit of an enemy that went first may still be playing
		return
	set_process(false)
	_battle.views[_battle.sim.current_actor().key].begin_ready()
	if _pick == "light":
		_battle._select_skill(_battle.sim.current_actor().move_of_kind(MoveData.Kind.LIGHT))
