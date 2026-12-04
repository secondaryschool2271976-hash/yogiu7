extends SceneTree
## Stub-driven red/green for DuelHarness._pump_choices (the list/dialog answer pump).
## A fake UI records what the pump did. Run both ways:
##   godot --headless --path game -s res://tests/duel_harness/pump_stub_test.gd -- --case=<n>
##   xvfb-run -a godot --path game -s res://tests/duel_harness/pump_stub_test.gd -- --case=<n> [--strict]
## Prints: CASE n calls=[...] failures=<harness failures after pump> warn=<unconsumed notes>

class FakeEng extends RefCounted:
	var recording_owner = null
	var m = null
	func f5b9170() -> void: pass   # makes CustomDuelOps.is_joey() true, so the pump uses the adapter UI

class FakeUI extends RefCounted:
	var m = null
	var dialog_open := {}
	var list_open := {}
	var calls: Array = []
	var lists_to_open := 0       # how many list windows the fake presents, one after another
	var never_closes := false    # the window ignores list_close (a real "list stays open" bug)
	var rows := 5
	func f4073e0() -> int: return rows   # matches the real UI, which returns the row count
	func f407540(r: int, m: int) -> void: calls.append("sel(%d,%d)" % [r, m])
	func list_close(a: int) -> void:
		calls.append("close(%d)" % a)
		if not never_closes: list_open = {}
	func list_gone() -> void:
		calls.append("FORCED list_gone")
		list_open = {}
	func frame() -> bool: return true
	func run_until_idle(_n: int) -> void: pass
	func answer_dialog(a: int) -> void:
		calls.append("dlg(%d)" % a); dialog_open = {}
	func _next_custom_prompt() -> void:
		if lists_to_open > 0:
			lists_to_open -= 1
			list_open = {"loc": 11, "mode": 1}

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var h: Node = load("res://tests/duel_harness/duel_harness.gd").new()
	var case := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="): case = int(a.substr(7))
		if a == "--strict": h.set("_strict", true)
	var ui := FakeUI.new()
	var sc := {}
	match case:
		1: sc = {"list_picks": [3]}                         # the pick the cell declares
		2: sc = {"list_picks": [3]}; ui.lists_to_open = 1   # a 2nd list window is queued behind the first
		3: sc = {"list_picks": [3]}; ui.never_closes = true # window never closes by itself
		4: sc = {"list_picks": [99]}                        # row outside the list (5 rows)
		5: sc = {"list_picks": [3, 1]}                      # declared two picks, engine only opens one
	# the pump finds the UI through duel.get("dialog_open"); CustomDuelOps.is_joey(fake) must be false
	ui.list_open = {"loc": 11, "mode": 1}   # a list window is already open when the pump starts
	var eng := FakeEng.new()
	eng.recording_owner = weakref(ui)
	h.call("_pump_choices", eng, sc)
	print("CASE %d display=%s calls=%s list_still_open=%s queued_lists_left=%d failures=%d" % [case, DisplayServer.get_name(), str(ui.calls), str(not ui.list_open.is_empty()), ui.lists_to_open, int(h.get("failures"))])
	quit(0)
