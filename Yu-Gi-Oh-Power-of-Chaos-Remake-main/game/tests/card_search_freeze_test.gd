extends SceneTree
## Measures the first-search stall on a synthetic ~3200-card database built from the real
## Arabic and Spanish packs (names and Arabic text are real; the rest is filler).
## Prints: FIRST_SEARCH_BLOCK_MS (longest single UI-thread block), NORM_MS and a result hash.
## Run: godot --headless --path game -s res://tests/card_search_freeze_test.gd

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var ar: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://translations/arabic-cards.json"))["cards"]
	var cards: Array[Dictionary] = []
	var eng := "When this card is Normal Summoned, you can discard 1 card from your hand to destroy 1 monster your opponent controls. This effect can only be used once per turn."
	for k: String in ar:
		var e: Dictionary = ar[k]
		cards.append({"internal_id": 90000 + cards.size(), "password": str(e["password"]), "category": "monster",
			"names": {"eng": str(e["english_name"]), "spa": str(e["english_name"])},
			"descriptions": {"eng": eng, "spa": eng}})
	while cards.size() < 3200:
		cards.append({"internal_id": 90000 + cards.size(), "category": "spell",
			"names": {"eng": "Filler Card %d" % cards.size(), "spa": "Carta %d" % cards.size()},
			"descriptions": {"eng": eng + " %d" % cards.size(), "spa": eng}})
	db.cards = cards
	var engine_script: GDScript = load("res://core/card_search_engine.gd")
	var queries := ["discard 1 card from your hand", "dark magician", "blue-eyes", "filler card 77", "التنين الأبيض", "2500", "steal opponent"]
	var block_max := 0.0
	var t0 := Time.get_ticks_usec()
	if engine_script.has_method("prepare"):
		var last := Time.get_ticks_usec()
		var prep_done := [false]
		var runner := func() -> void:
			await engine_script.prepare(self)
			prep_done[0] = true
		runner.call()
		var frames := 0
		while not prep_done[0]:
			await process_frame
			var now := Time.get_ticks_usec()
			block_max = maxf(block_max, (now - last) / 1000.0)
			last = now
			frames += 1
		print("prepare frames=%d total_ms=%.1f longest_frame_gap_ms=%.1f" % [frames, (Time.get_ticks_usec() - t0) / 1000.0, block_max])
		# the search itself after prepare
		var ts := Time.get_ticks_usec()
		engine_script.search(queries[0], 12)
		block_max = maxf(block_max, (Time.get_ticks_usec() - ts) / 1000.0)
	else:
		var ts := Time.get_ticks_usec()
		engine_script.search(queries[0], 12)
		block_max = (Time.get_ticks_usec() - ts) / 1000.0
	print("FIRST_SEARCH_BLOCK_MS=%.1f" % block_max)
	var h := ""
	for q: String in queries:
		var ids := []
		for c: Dictionary in engine_script.search(q, 12):
			ids.append(int(c["internal_id"]))
		h += "%s=%s;" % [q, str(ids)]
	print("RESULT_HASH=%s" % h.sha256_text().substr(0, 16))
	print("RESULT_N=%d" % h.length())
	var ts2 := Time.get_ticks_usec()
	engine_script.search(queries[0], 12)
	print("WARM_SEARCH_MS=%.1f" % ((Time.get_ticks_usec() - ts2) / 1000.0))
	quit(0)
