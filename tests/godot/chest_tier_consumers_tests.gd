extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Catalog = preload("res://scripts/chest_tier_catalog.gd")
const Chest = preload("res://scripts/chest_view.gd")
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)


func _run() -> void:
	var data := Data.new()
	check(data.load_all(), "Reward consumers use the real acquired chest catalog")
	for tier: int in [1, 28, 29, 99]:
		var chest := Chest.new()
		root.add_child(chest)
		chest.configure_tier(tier, Data.theme("spring"), data.chests)
		chest.set_process(false)
		var state: Dictionary = chest.hold_effect_snapshot()
		var style: Dictionary = Catalog.style(tier, data.chests)
		check(int(state.chest_tier) == tier and state.preset_id == Catalog.preset(tier).id
			and state.live_model.source == "res://" + str(style.model),
			"The shared consumer retains independent Lv%d identity and its actual Atelier geometry" % tier)
		if tier >= 28:
			check(str(style.model).ends_with("/aether-vault/aether-vault.glb"),
				"The last material continues through Lv%d without wrapping or selecting old art" % tier)
		chest.free()
	await process_frame
	print("Chest tier consumers: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
