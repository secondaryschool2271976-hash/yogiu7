extends Node
## Probe, 2026-12-19: the base table's God rows 1910/1911/1912 must be hidden from the collection and from the
## deck editor's search in EVERY game (his decision, 11 Dec by voice: keep the original printing, hide the fake),
## while the pack's own rows 2500/2501/2502 stay visible and deckable.
##
## WHAT THIS SANDBOX CAN AND CANNOT SEE: the base table lives in the data pack's common/db/cards.json, which is not
## in this checkout, so CardDB.by_id(1910) is EMPTY here and the real base rows cannot be walked. The filter itself
## is exercised with the id alone, which is all is_holdable reads off the row, so the answer below is the filter's
## answer and not a data-pack answer. The first line says whether the base table was loaded at all, so nobody reads
## this probe's numbers as a measurement of the shipped pool.

func _ready() -> void:
	print("GODHIDE base_table_loaded=%s" % str(not CardDB.by_id(1910).is_empty()))
	for g in ["yugi", "kaiba", "joey"]:
		var line := "GODHIDE game=%s" % g
		for id in [1910, 1911, 1912, 2500, 2501, 2502]:
			line += " %d=%s" % [int(id), "shown" if CardDB.is_holdable({"internal_id": int(id)}, g, {}) else "HIDDEN"]
		print(line)
	var reach := 0
	for card: Dictionary in CardDB.cards:
		if CardDB.is_holdable(card, "joey", {}) and card.get("image") != null and int(card.get("index", 0)) >= 1 \
				and (int(card.get("pack", 0)) & CardDB.ALL_PACK_BITS) != 0:
			reach += 1
	print("GODHIDE joey_reachable_pool=%d of %d rows" % [reach, CardDB.cards.size()])
	get_tree().quit()
