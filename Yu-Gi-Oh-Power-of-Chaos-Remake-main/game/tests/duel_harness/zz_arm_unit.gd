extends SceneTree
# UNIT PROOF for the prompt-list arm (2026-12-10). No duel, no engine: a fake object carrying the two dialog shapes the
# arm has to tell apart, so both answers are shown directly instead of inferred from a run whose prompt the pump ate.
class FakeDuel:
	var dialog_open: Dictionary = {}
	var list_open: Dictionary = {}

func _initialize() -> void:
	var H = load("res://tests/duel_harness/duel_harness.gd").new()
	var yes := func() -> void: pass
	var engine_shape := FakeDuel.new()
	engine_shape.dialog_open = {"type": 1, "literal": "Choose a card", "buttons": 2, "custom_yes": yes, "custom_no": Callable(),
		"declare_mode": "list", "declare_options": ["Cyber Dragon", "Blue-Eyes White Dragon", "Electric Snake"]}
	print("ENGINE-SHAPED  open=%d kind=%d count=%d loc=%d row0=%d src=%s" % [
		H._list_live(engine_shape, 0, "open"), H._list_live(engine_shape, 0, "kind"), H._list_live(engine_shape, 0, "count"),
		H._list_live(engine_shape, 0, "loc"), H._list_live(engine_shape, 0, "row", 0), H._list_src])
	var injected := FakeDuel.new()
	injected.dialog_open = {"response_prompt": true, "declare_mode": "list", "declare_options": ["alpha", "beta"]}
	print("INJECTED       open=%d kind=%d count=%d src=%s" % [
		H._list_live(injected, 0, "open"), H._list_live(injected, 0, "kind"), H._list_live(injected, 0, "count"), H._list_src])
	var none := FakeDuel.new()
	print("NO DIALOG      open=%d kind=%d src=%s" % [H._list_live(none, 0, "open"), H._list_live(none, 0, "kind"), H._list_src])
	quit(0)
