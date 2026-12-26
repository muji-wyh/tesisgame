extends Node

const SCRIPTS := [
	"sanctum/core/sanctum_catalog",
	"sanctum/core/match3_board",
	"sanctum/core/spire_map",
	"sanctum/core/meta_store",
	"sanctum/core/run_state",
	"sanctum/ui/hades_theme",
	"sanctum/ui/sanctum_audio",
	"sanctum/ui/match3_board_view",
	"sanctum/ui/battle_arena_view",
	"sanctum/ui/spire_map_view",
	"sanctum/ui/sanctum_draft_overlay",
	"sanctum/ui/trial_3d_stage",
	"sanctum/ui/sanctum_game"
]


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var loaded: Array[Resource] = []
	for id: String in SCRIPTS:
		var script: Script = load("res://scripts/%s.gd" % id)
		if script == null or not script.can_instantiate():
			_fail("The Sanctum scripts could not load. Please try again.")
			return
		loaded.append(script)
		await get_tree().process_frame
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null or get_tree().change_scene_to_packed(scene) != OK:
		_fail("Sanctum of Runes could not start. Please try again.")


func _fail(message: String) -> void:
	var host = JavaScriptBridge.get_interface("sanctumHost")
	if host != null:
		host.fail(message)
