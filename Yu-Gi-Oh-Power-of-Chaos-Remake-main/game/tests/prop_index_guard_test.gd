extends SceneTree
## Guard cell: CardTables.row_index_refusal() must refuse an index prop() cannot read and accept a legal one.
##
## prop() masks the index with 0x7ff (duel/core/card_tables.gd), so a row at index 0x800 or above would
## answer with the stats of the card 0x800 slots below it - a wrong ATK that looks like a real ATK, with
## no error anywhere. The merge refuses such a row by name; this cell proves the decision itself, which a
## fixture cannot do because the pool file it loads is the real one.
##
## Run: godot --headless --path <game> --script res://tests/prop_index_guard_test.gd
## Exit 0 = the refusal names the row and the legal index is accepted; 1 = the guard is gone or lying.

var _failures := 0


func _init() -> void:
	# 1. Above the mask: refused, and the reason names BOTH the id and the index.
	var bad: String = CardTables.row_index_refusal(3618, 0x800)
	if bad == "":
		_fail("index 0x800 was ACCEPTED: prop() would read another card's stats")
	else:
		if not bad.contains("3618"):
			_fail("the refusal for 0x800 does not name the internal id: %s" % bad)
		if not bad.contains("2048"):
			_fail("the refusal for 0x800 does not name the index: %s" % bad)
		# The reason has to be the prop() one, not the generic MAX_INDEX one: with the mask set wide the
		# MAX_INDEX check still refuses 0x800, and a cell that only asks "was it refused" would stay green
		# while the guard it is meant to prove is gone.
		if not bad.contains("prop()"):
			_fail("the refusal for 0x800 came from the wrong guard - it does not mention prop() and the 11-bit mask, so the prop guard is gone and MAX_INDEX is refusing for its own reason: %s" % bad)
		print("  refused 0x800: ", bad)

	# 2. The top slot MAX_INDEX still allows (2047) is above the mask as well, so it is refused too.
	var top: String = CardTables.row_index_refusal(3618, 0x7ff)
	if top == "":
		_fail("index 0x7ff was accepted, but prop() masks at 0x7ff: the row would read index 0")
	print("  refused 0x7ff: ", top)

	# 3. A legal index is accepted silently.
	var ok: String = CardTables.row_index_refusal(3618, 1911)
	if ok != "":
		_fail("index 1911 was refused: %s" % ok)
	else:
		print("  accepted 1911")

	# 4. Index 0 and a non-positive id are refused (the empty slot and the unloadable row).
	if CardTables.row_index_refusal(3618, 0) == "":
		_fail("index 0 was accepted: it is the empty slot")
	if CardTables.row_index_refusal(0, 1911) == "":
		_fail("internal_id 0 was accepted")

	if _failures == 0:
		print("GUARD OK: row_index_refusal refuses what prop() cannot read and accepts what it can")
		quit(0)
	else:
		printerr("GUARD FAILED: %d problem(s)" % _failures)
		quit(1)


func _fail(why: String) -> void:
	_failures += 1
	printerr("  !! " + why)
