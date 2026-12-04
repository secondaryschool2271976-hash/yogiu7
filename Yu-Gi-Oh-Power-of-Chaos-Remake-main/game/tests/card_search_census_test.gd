extends SceneTree
## Blank-card census on the real cards.json. Path via env CARDS_JSON.
## Prints per-language empty names, art-less counts, and how many search results are blank
## with and without the pack filter in the engine (pack forced to 7 reproduces the old behaviour).

func _init() -> void:
	_run.call_deferred()

func _blank(db: Node, c: Dictionary, lang: String) -> Array:
	var no_name: bool = db.text(c, "names", lang) == "" and db.text(c, "names", "eng") == "" and db.text(c, "names", "spa") == ""
	return [no_name, not db.has_card_art(c)]

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var base: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CARDS_JSON")))
	var cards: Array[Dictionary] = []
	var by := {}
	for c: Dictionary in base:
		if db.is_card_back_image(c.get("image", null), c):
			c["image"] = null
		cards.append(c); by[int(c["internal_id"])] = true
	for e: Dictionary in db.extra_cards:
		if not by.has(int(e["internal_id"])):
			cards.append(e)
	db.cards = cards
	print("cards=%d (base %d + extras %d)" % [cards.size(), base.size(), cards.size() - base.size()])
	var noart := 0; var noname := 0; var pack0 := 0; var pack0_blank := 0
	var worst: Array = []
	for c: Dictionary in cards:
		var b := _blank(db, c, "ara")
		if b[0]: noname += 1
		if b[1]: noart += 1
		if int(c.get("pack", 7)) == 0:
			pack0 += 1
			if b[0] or b[1]:
				pack0_blank += 1
		if (b[0] or b[1]) and worst.size() < 12:
			worst.append(int(c["internal_id"]))
	print("CENSUS noart=%d noname(ara chain)=%d pack0=%d pack0_and_blank=%d first_blank_ids=%s" % [noart, noname, pack0, pack0_blank, str(worst)])
	var engine: GDScript = load("res://core/card_search_engine.gd")
	# queries: frequent words from English descriptions + Arabic effect phrases
	var freq := {}
	for c: Dictionary in cards:
		for w in str(c["descriptions"].get("eng", "")).to_lower().split(" ", false):
			w = w.strip_edges()
			if w.length() >= 4: freq[w] = int(freq.get(w, 0)) + 1
	var words := freq.keys()
	words.sort_custom(func(a, b): return freq[a] > freq[b])
	var queries: Array = words.slice(0, 150)
	queries.append_array(["يرمي كارت من اليد", "ارمي بطاقة من اليد", "التخلص من بطاقة يد", "discard a card from your hand", "destroy all monsters"])
	for phase in ["OLD (all cards searchable)", "NEW (pack filter)"]:
		if phase.begins_with("NEW"):
			var again: Array[Dictionary] = cards.duplicate()
			again.append({"internal_id": 999999, "pack": 0, "names": {}, "descriptions": {}})
			db.cards = again
		else:
			var forced: Array[Dictionary] = []
			for c: Dictionary in cards:
				var d: Dictionary = c.duplicate()
				d["pack"] = 7
				forced.append(d)
			db.cards = forced
		var shown := 0; var bl_art := 0; var bl_name := 0; var q_with_blank := 0
		for q: String in queries:
			var res: Array[Dictionary] = engine.search(q, 12)
			var qb := false
			for c: Dictionary in res:
				shown += 1
				var orig: Dictionary = by_id(cards, int(c["internal_id"]))
				var b := _blank(db, orig, "ara")
				if b[1]: bl_art += 1; qb = true
				if b[0]: bl_name += 1; qb = true
			if qb: q_with_blank += 1
		print("%s: queries=%d results_shown=%d art-less=%d nameless=%d queries_with_a_blank_result=%d" % [phase, queries.size(), shown, bl_art, bl_name, q_with_blank])
	quit(0)

func by_id(cards: Array, iid: int) -> Dictionary:
	for c: Dictionary in cards:
		if int(c["internal_id"]) == iid: return c
	return {}
