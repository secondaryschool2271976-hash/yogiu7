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
	# Aceptacion del arreglo del arte. El numero esperado NO es una constante: cada id que no puede
	# estar en la lista lleva su razon, y la cuenta sale del pool menos esa lista. Asi el dia que una
	# carta se caiga de la lista fuera de ella, o una de la lista vuelva a entrar, el gate lo dice en
	# vez de callarse con un numero que coincide. 1917 era aritmetica de antes del arte: pool menos los
	# 5 tokens, sin contar las cartas que no tienen fuente de arte. 267 y 693 salieron de esta lista el
	# 2026-12-07 en 221e0a6d (art lane), el dia que sus caras entraron al pack: siguen sin fuente en
	# arab-duelists y sus caras vinieron de YGOPRODeck por passcode. 1903 sigue aqui y se queda: su
	# passcode en el pool es el centinela ffffffff, asi que no hay passcode que buscar y el oraculo no
	# tiene carta con ese nombre. Un id que vuelve a estar reachable sin salir de esta lista pone el
	# verdict en FAIL, que es como se noto que 267 y 693 ya tenian cara.
	var excluded := {
		1903: "no art source anywhere: ffffffff sentinel passcode, no oracle record",
		1920: "token",
		1921: "token",
		1922: "token",
		1923: "token",
		1924: "token",
	}
	var unexpected: Array[int] = []
	for iid: int in unreachable:
		if not excluded.has(iid):
			unexpected.append(iid)
	var came_back: Array[int] = []
	for iid: int in excluded.keys():
		if reachable.has(iid):
			came_back.append(iid)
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
	# MEASURED 2026-12-08: expected used to be pool.size() - excluded.size(), and that is wrong the moment an
	# excluded id is not IN the pool: the five tokens 1920-1924 are base-table rows and only 1924 is a row of this
	# pool, so the probe subtracted six ids and could reach at most one of them. Every run then printed expected 852
	# against actual 857 and FAIL, on the same tree where no card had regressed - a gate that always fails is a gate
	# everybody learns to read past. The count now subtracts only the excluded ids the pool actually holds, so an id
	# that leaves the pool stops lowering the expectation and an id that comes back still raises the verdict to FAIL.
	var excluded_in_pool := 0
	for iid: int in excluded.keys():
		if not CardDB.by_id(iid).is_empty():
			excluded_in_pool += 1
	var expected := pool.size() - excluded_in_pool
	print("GATE ACCEPT expected=%d actual=%d excluded=%d unexpected_unreachable=%s excluded_but_reachable=%s tokens_in_list=%d art_without_pack=%d pack_without_art=%d verdict=%s" % [
		expected, reachable.size(), excluded.size(), str(unexpected), str(came_back), tokens_in, art_no_pack, pack_no_art,
		"PASS" if reachable.size() == expected and unexpected.is_empty() and came_back.is_empty() and tokens_in == 0 else "FAIL"])
	print("GATE RESULT done")
	get_tree().quit(0)
