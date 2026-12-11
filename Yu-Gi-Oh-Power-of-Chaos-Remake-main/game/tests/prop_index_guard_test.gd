extends SceneTree
## Guard cell: CardTables.row_index_refusal() must refuse an index prop() cannot read and accept a legal one.
##
## prop() masks the index with CardTables.PROP_INDEX_MASK (duel/core/card_tables.gd), so a row whose index
## the mask cannot carry would answer with the stats of a card one mask-width below it - a wrong ATK that
## looks like a real ATK, with no error anywhere. Since 2026-12-09 the mask is twelve bits (0xfff) and
## MAX_INDEX is 0xffe, one below it, so the two disagree only above 0x1000. The merge refuses such a row by name; this cell proves the decision itself, which a
## fixture cannot do because the pool file it loads is the real one.
##
## Run: godot --headless --path <game> --script res://tests/prop_index_guard_test.gd
## Exit 0 = the refusal names the row and the legal index is accepted; 1 = the guard is gone or lying.

var _failures := 0


func _init() -> void:
	# 1. Above the mask: refused, and the reason names BOTH the id and the index.
	var bad: String = CardTables.row_index_refusal(3618, 0x1000)
	if bad == "":
		_fail("index 0x1000 was ACCEPTED: the engine's card reference is twelve bits, so prop() would read the stats of the card one mask-width below it")
	else:
		if not bad.contains("3618"):
			_fail("the refusal for 0x1000 does not name the internal id: %s" % bad)
		if not bad.contains("4096"):
			_fail("the refusal for 0x1000 does not name the index: %s" % bad)
		# The reason has to be the prop() one, not the generic MAX_INDEX one: with the mask set wide the
		# MAX_INDEX check still refuses 0x1000, and a cell that only asks "was it refused" would stay green
		# while the guard it is meant to prove is gone.
		if not bad.contains("prop()"):
			_fail("the refusal for 0x1000 came from the wrong guard - it does not mention prop() and the twelve-bit mask, so the prop guard is gone and MAX_INDEX is refusing for its own reason: %s" % bad)
		print("  refused 0x1000: ", bad)

	# 2. The top slot MAX_INDEX still allows is 0xffe (4094); 0xfff is above it and is refused, so no legal
	# row can reach a value the twelve-bit reference would truncate.
	var top: String = CardTables.row_index_refusal(3618, 0xfff)
	if top == "":
		_fail("index 0xfff was accepted, but MAX_INDEX is 0xffe: the ceiling is supposed to stop one below the last representable index")
	if CardTables.row_index_refusal(3618, 0xffe) != "":
		_fail("index 0xffe (MAX_INDEX) was refused: the widened ceiling does not admit its own top slot")
	print("  refused 0xfff: ", top)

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

	# 5. A second row on an index another card already holds is refused, and the reason names both cards.
	# MEASURED 2026-12-08: six rows placed at 2030-2034 evicted the five Legendary Knights that held those slots;
	# the engine answered "UNKNOWN CARD 3504" and pytest, ship_check and the scene gate all stayed green.
	var dup: String = CardTables.row_index_refusal(3687, 2030, 3500)
	if dup == "":
		_fail("a row at index 2030 was ACCEPTED while internal_id 3500 already holds it: the second row would evict the first with no error")
	else:
		if not dup.contains("3687") or not dup.contains("3500"):
			_fail("the duplicate refusal does not name both cards: %s" % dup)
		print("  refused duplicate 2030: ", dup)

	# 6. The same card on its own index is not a duplicate, and no holder means no complaint.
	if CardTables.row_index_refusal(3500, 2030, 3500) != "":
		_fail("a row was refused against itself: index 2030 held by 3500")
	if CardTables.row_index_refusal(3500, 2030) != "":
		_fail("a row with no holder was refused as a duplicate")

	if _failures == 0:
		print("GUARD OK: row_index_refusal refuses what prop() cannot read and accepts what it can")
		quit(0)
	else:
		printerr("GUARD FAILED: %d problem(s)" % _failures)
		quit(1)


func _fail(why: String) -> void:
	_failures += 1
	printerr("  !! " + why)
