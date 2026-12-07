extends Node
## Dev tool: names the difference between the cells the card list actually builds and the ids the
## gate probe counts as reachable, and prints whether the first card of a search is owned (the grid
## draws the back for a card the profile does not have: card_list.gd _shown_at returns 0 when
## _owned() is false).

func _ready() -> void:
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	Game.open_card_list("yugi")
	var list: Node = null
	for i in 120:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_rebuild") and n.has_method("_set_page"):
				list = n
				break
		if list != null:
			break
	if list == null:
		printerr("!! GATE_DIFF card list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	var cards: Array = list.get("_cards")
	var listed := {}
	for c: Dictionary in cards:
		listed[int(c.get("internal_id", 0))] = c
	var reachable := {}
	for c: Dictionary in CardDB.cards:
		if int(c.get("index", 0)) >= 1 and c.get("image") != null and (int(c.get("pack", 0)) & CardDB.ALL_PACK_BITS) != 0:
			reachable[int(c.get("internal_id", 0))] = c
	var in_list_not_gate: Array[int] = []
	for iid: int in listed:
		if not reachable.has(iid):
			in_list_not_gate.append(iid)
	var in_gate_not_list: Array[int] = []
	for iid: int in reachable:
		if not listed.has(iid):
			in_gate_not_list.append(iid)
	print("GATE_DIFF cells=%d gate=%d list_not_gate=%s gate_not_list=%s" % [
		cards.size(), reachable.size(), str(in_list_not_gate), str(in_gate_not_list)])
	for iid: int in in_list_not_gate:
		var c: Dictionary = listed[iid]
		print("GATE_DIFF only_in_list %d index=%s image=%s pack=%s owned=%d" % [iid,
			str(c.get("index")), str(c.get("image")), str(c.get("pack")),
			SaveData.card_count(iid)])
	for iid: int in in_gate_not_list:
		var c: Dictionary = reachable[iid]
		print("GATE_DIFF only_in_gate %d index=%s image=%s pack=%s" % [iid,
			str(c.get("index")), str(c.get("image")), str(c.get("pack"))])
	# Ownership of the card the search frame showed as a back.
	print("GATE_DIFF owned351=%d owned_count=%d" % [SaveData.card_count(351), SaveData.card_count(1)])
	var shown := 0
	for c: Dictionary in CardDB.cards:
		var iid := int(c.get("internal_id", 0))
		if shown >= 5:
			break
		if SaveData.card_count(iid) > 0 and c.get("image") != null:
			var names: Dictionary = c.get("names", {})
			print("OWNED_ART %d %s" % [iid, str(names.get("eng", ""))])
			shown += 1
	get_tree().quit(0)
