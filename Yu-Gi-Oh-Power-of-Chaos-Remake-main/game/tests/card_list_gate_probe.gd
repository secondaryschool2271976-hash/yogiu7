extends Node
## Dev tool: answers the card-list question with the product's own data and the product's own
## gate. CardDB.cards is the pool; card_list.gd _rebuild() keeps a card only when
## index >= 1 and image != null and (pack & ALL_PACK_BITS) != 0. This walks the same fields and
## prints what the list can reach, what it cannot, and why.

func _ready() -> void:
	var pool := CardDB.cards
	var reachable: Array[int] = []
	var no_image: Array[int] = []
	var no_pack: Array[int] = []
	var no_index: Array[int] = []
	var both: Array[int] = []
	for card: Dictionary in pool:
		var iid := int(card.get("internal_id", 0))
		var has_img: bool = card.get("image") != null
		var has_pack: bool = (int(card.get("pack", 0)) & CardDB.ALL_PACK_BITS) != 0
		var has_idx: bool = int(card.get("index", 0)) >= 1
		if has_idx and has_img and has_pack:
			reachable.append(iid)
			continue
		if not has_img:
			no_image.append(iid)
		if not has_pack:
			no_pack.append(iid)
		if not has_idx:
			no_index.append(iid)
		if not has_img and not has_pack:
			both.append(iid)
	print("GATE pool=%d reachable=%d no_image=%d no_pack=%d no_index=%d no_image_and_no_pack=%d" % [
		pool.size(), reachable.size(), no_image.size(), no_pack.size(), no_index.size(), both.size()])
	var unreachable: Array[int] = []
	for iid: int in no_image:
		unreachable.append(iid)
	for iid: int in no_pack:
		if not unreachable.has(iid):
			unreachable.append(iid)
	for iid: int in no_index:
		if not unreachable.has(iid):
			unreachable.append(iid)
	unreachable.sort()
	print("GATE unreachable=%d ids=%s" % [unreachable.size(), str(unreachable)])
	var meo: Dictionary = CardDB.by_id(211)
	print("GATE 211 present=%s image=%s pack=%d index=%d name_ara=%s name_cur=%s" % [
		not meo.is_empty(), str(meo.get("image", null)), int(meo.get("pack", 0)), int(meo.get("index", 0)),
		CardDB.text(meo, "names", "ara"), CardDB.text(meo, "names")])
	var q := CardDB.normalize_search_text("ميتوكو")
	print("GATE search_ara_211_haystack_hit=%s matches=%s" % [
		str(CardDB._card_search_haystack(meo).contains(q)), str(CardDB.matches_search(meo, q))])
	# Aceptacion del arreglo del arte: la lista debe quedar en 1917 (1922 del pool menos los 5
	# tokens, que no son obtenibles y deben seguir fuera). Un recuento menor es medio arreglo:
	# se distingue arte sin pack de pack sin arte para decir cual de los dos falta.
	var tokens := [1920, 1921, 1922, 1923, 1924]
	var tokens_in := 0
	for iid: int in tokens:
		if reachable.has(iid):
			tokens_in += 1
	var art_no_pack := 0
	var pack_no_art := 0
	for card: Dictionary in pool:
		var iid := int(card.get("internal_id", 0))
		if int(card.get("index", 0)) < 1 or tokens.has(iid):
			continue
		var has_img: bool = card.get("image") != null
		var has_pack: bool = (int(card.get("pack", 0)) & CardDB.ALL_PACK_BITS) != 0
		if has_img and not has_pack:
			art_no_pack += 1
		if has_pack and not has_img:
			pack_no_art += 1
	var expected := pool.size() - tokens.size()
	print("GATE ACCEPT expected=%d actual=%d tokens_in_list=%d art_without_pack=%d pack_without_art=%d verdict=%s" % [
		expected, reachable.size(), tokens_in, art_no_pack, pack_no_art,
		"PASS" if reachable.size() == expected and tokens_in == 0 else "FAIL"])
	print("GATE RESULT done")
	get_tree().quit(0)
