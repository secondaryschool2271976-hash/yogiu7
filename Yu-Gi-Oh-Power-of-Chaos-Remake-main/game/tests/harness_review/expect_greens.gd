extends Node
## Test-only demo: calls the REAL duel_harness.gd comparison helpers (no data pack needed) with values that must be red.
func _ready() -> void:
	var h = load("res://tests/duel_harness/duel_harness.gd").new()   # not added to the tree: _ready (scenario run) does not fire
	print("SAME want=2636 got=2636.99      -> ", h._same(2636.99, 2636), "   (red expected)")
	print("SAME want=0 got=0.9 (e.g. a frac) -> ", h._same(0.9, 0), "   (red expected)")
	print("SAME want=true got=1             -> ", h._same(1, true), "   (info)")
	print("SAME want='0x200' got=512        -> ", h._same(512, "0x200"), "   (info: hex literal never equals int)")
	print("SAME want=1000 got='1000 ' str   -> ", h._same("1000 ", 1000), "   (info)")
	var n: Dictionary = h._norm_expect(["p0.lp = 4000", "p0.lp=>4000", "p0.up.0 == true"])
	print("NORM typo'd single '=' list items kept: ", n, "  (2 of 3 silently dropped)")
	var n2: Dictionary = h._norm_expect(["p0.lp = 4000"])
	print("NORM expect list of only typos -> empty=", n2.is_empty(), " (scenario then asserts nothing; only --strict makes that red)")
	print("FLIP bool:", h._flip(true), " int:", h._flip(5), " str:", h._flip("x"), " float:", h._flip(0.4), " null:", h._flip(null))
	get_tree().quit()
