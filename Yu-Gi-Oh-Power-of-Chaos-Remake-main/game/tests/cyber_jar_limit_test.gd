extends SceneTree
## Cyber Jar (1106) is limited to 1 copy in all three versions; the second copy is refused.
## Same list in Joey as Yugi/Kaiba: no special case. limit_flags bit 1 lifts the list for Yugi/Kaiba only (unchanged).

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok: fails += 1

func _initialize() -> void:
	await process_frame
	await process_frame
	var cdb: Node = root.get_node("CardDB")
	var L := load("res://core/native_card_limits.gd")
	var imp := load("res://core/native_deck_import.gd")
	var collection := {"1106": 3, "1010": 3}
	for game in ["yugi", "kaiba", "joey"]:
		var native := {}
		var lim: int = L.copy_limit(game, 1106, native)
		check("%s: Cyber Jar limit is 1" % game, lim == 1)
		var limit := func(id: int) -> int: return L.copy_limit(game, id, native)
		var one: Dictionary = imp.filter({"main": [1106], "side": [], "fusion": []}, game, collection, limit, L.COPY_VARIANTS, cdb.by_id)
		check("%s: one Cyber Jar kept" % game, one.deck.main.count(1106) == 1)
		var two: Dictionary = imp.filter({"main": [1106, 1106], "side": [], "fusion": []}, game, collection, limit, L.COPY_VARIANTS, cdb.by_id)
		check("%s: second Cyber Jar refused" % game, two.deck.main.count(1106) == 1 and int(two.removed.get(1106, 0)) == 1)
		var split: Dictionary = imp.filter({"main": [1106], "side": [1106], "fusion": []}, game, collection, limit, L.COPY_VARIANTS, cdb.by_id)
		check("%s: main + side counts together" % game, split.deck.main.count(1106) + split.deck.side.count(1106) == 1)
	check("CONTROL: Pot of Greed (limited) is 1 in joey", L.copy_limit("joey", 1010, {}) == 1)
	check("CONTROL: Morphing Jar is still 2", L.copy_limit("joey", 590, {}) == 2 and L.copy_limit("yugi", 590, {}) == 2)
	check("CONTROL: a still-forbidden Joey card (id 1071) stays forbidden-1", L.copy_limit("joey", 1071, {}) == 1)
	check("yugi/kaiba: limit_flags bit 1 lifts Cyber Jar to 3", L.copy_limit("yugi", 1106, {"limit_flags": 1}) == 3 and L.copy_limit("kaiba", 1106, {"limit_flags": 1}) == 3)
	print("cyber_jar_limit_test fails=%d" % fails)
	quit(1 if fails > 0 else 0)
