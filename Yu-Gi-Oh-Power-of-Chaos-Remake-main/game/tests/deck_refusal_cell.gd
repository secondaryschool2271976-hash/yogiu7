extends Node
## Deck-refusal cell (2026-12-16): a deck that cannot be loaded must NOT start a duel.
##
## The player's frame that started this: a duel that loaded with an empty board, both players
## at 8000, no hand and "YOU LOSE" over it. Cause: duel/core/duel.gd _load_deck cleared the deck
## area and then returned on a deck naming cards this pack does not bring, so the duel started
## with every pile at zero; a deck that arrives empty from the save path did the same with no
## error at all.
##
## Three arms, and the control is the one that matters:
##   A  a deck naming an id this pack does not bring  -> refusal names the id, nothing dealt
##   B  a deck that arrives empty                     -> refusal, nothing dealt
##   C  CONTROL: a legal deck                          -> no refusal, cards dealt (35 left after
##      the five-card opening hand)
## Run: godot --path . res://tests/deck_refusal_cell.tscn -- --data=<data dir>


func _ready() -> void:
	var data_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data_dir = arg.trim_prefix("--data=").strip_edges()
	var fails := 0

	# A: an id the pack does not bring.
	var da := Duel.create(data_dir)
	if da == null:
		print("DECK_REFUSAL FAIL no duel: data dir %s" % data_dir)
		get_tree().quit(1)
		return
	var bad := _deck()
	bad["main"][3] = 60000
	da.start_normal([bad, _deck()], 0, 1234)
	var da_deck := _deck_count(da, 0)
	print("DECK_REFUSAL A unknown_id refusal=%s deck=%d" % [da.deck_refusal, da_deck])
	if da.deck_refusal == "" or not da.deck_refusal.contains("60000") or da_deck != 0:
		fails += 1

	# B: an empty deck from the save path.
	var db := Duel.create(data_dir)
	db.start_normal([{"main": PackedInt32Array(), "fusion": PackedInt32Array(), "side": PackedInt32Array()}, _deck()], 0, 1234)
	print("DECK_REFUSAL B empty refusal=%s" % db.deck_refusal)
	if db.deck_refusal == "":
		fails += 1

	# C: CONTROL - a legal deck must be untouched by the refusal path.
	var dc := Duel.create(data_dir)
	dc.start_normal([_deck(), _deck()], 0, 1234)
	var dc_deck := _deck_count(dc, 0)
	print("DECK_REFUSAL C control refusal=%s deck=%d" % [dc.deck_refusal, dc_deck])
	if dc.deck_refusal != "" or dc_deck <= 0:
		fails += 1

	print("DECK_REFUSAL %s" % ("OK" if fails == 0 else "FAIL"))
	get_tree().quit(0 if fails == 0 else 1)


func _deck() -> Dictionary:
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521 + (i % 2))
	return {"main": main, "fusion": PackedInt32Array(), "side": PackedInt32Array()}


func _deck_count(duel: Duel, p: int) -> int:
	return int(duel.m.u8(DuelMem.pl(p) + DuelMem.P_DECK_N))
