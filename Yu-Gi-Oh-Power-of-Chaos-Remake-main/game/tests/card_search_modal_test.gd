extends SceneTree
## Scene run of the title card-search modal plus deck-editor search equivalence.
## Run under a display: xvfb-run -a godot --path game -s res://tests/card_search_modal_test.gd

var fails := 0

func _chk(n: String, ok: bool, d := "") -> void:
	print("%s %s %s" % ["ok  " if ok else "FAIL", n, d])
	if not ok: fails += 1

func old_norm(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	if s.is_empty(): return ""
	var out := ""
	for i in s.length():
		var code := s.unicode_at(i)
		if (code >= 0x064b and code <= 0x065f) or code == 0x0670 or code == 0x0640: continue
		if code >= 0x0660 and code <= 0x0669:
			out += String.chr(0x30 + (code - 0x0660)); continue
		if code >= 0x06f0 and code <= 0x06f9:
			out += String.chr(0x30 + (code - 0x06f0)); continue
		match code:
			0x0622, 0x0623, 0x0625, 0x0671: out += "ا"
			0x0629: out += "ه"
			0x0649, 0x0626: out += "ي"
			0x0624: out += "و"
			_: out += s[i]
	return out

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var ar: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://translations/arabic-cards.json"))["cards"]
	var cards: Array[Dictionary] = []
	var eng := "When this card is Normal Summoned, you can discard 1 card from your hand to destroy 1 monster your opponent controls."
	for k: String in ar:
		var e: Dictionary = ar[k]
		cards.append({"internal_id": 90000 + cards.size(), "password": str(e["password"]), "category": "monster",
			"names": {"eng": str(e["english_name"]), "spa": str(e["english_name"])}, "descriptions": {"eng": eng, "spa": eng}})
	if OS.get_environment("CARDS_JSON") != "":
		var base: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CARDS_JSON")))
		cards = []
		var seen := {}
		for c: Dictionary in base:
			if db.is_card_back_image(c.get("image", null), c): c["image"] = null
			cards.append(c); seen[int(c["internal_id"])] = true
		for e: Dictionary in db.extra_cards:
			if not seen.has(int(e["internal_id"])): cards.append(e)
		print("REAL DB cards=%d" % cards.size())
	db.cards = cards
	# --- deck editor: matches_filters (what _sync_search_text drives per keystroke), old vs new normalize
	var queries := ["dark", "Blue-Eyes", "التنين", "التَّنِّين", "أزرق", "ازرق", "٨٩٦٣١١٣٩", "89631139", "magician", "ee", "ساحر", "", "  dark  magician "]
	var diffs := 0
	var total_hits := 0
	for q: String in queries:
		var nq_new: String = db.normalize_search_text(q)
		var nq_old := old_norm(q)
		_chk("query normalize equal [%s]" % q, nq_new == nq_old)
		var hits_new: Array[int] = []
		var hits_old: Array[int] = []
		for c: Dictionary in cards:
			if int(c.get("pack", 7)) == 0: continue
			if db.matches_filters(c, nq_new):
				hits_new.append(int(c["internal_id"]))
			# old path: haystack built with old_norm
			var hay := ""
			var parts: PackedStringArray = []
			for lang in ["ara", "eng", "spa"]:
				var t: String = db.text(c, "names", lang)
				if t != "": parts.append(t)
			parts.append(str(int(c["internal_id"])))
			parts.append(str(c.get("password", "")))
			hay = old_norm(" ".join(parts))
			var ok := true
			for tok in nq_old.split(" ", false):
				if not hay.contains(tok): ok = false; break
			if nq_old.is_empty() or ok:
				hits_old.append(int(c["internal_id"]))
		total_hits += hits_new.size()
		if hits_new != hits_old: diffs += 1
		print("  q=[%s] hits new=%d old=%d" % [q, hits_new.size(), hits_old.size()])
	_chk("deck-editor search: identical hit lists on all queries", diffs == 0, "diffs=%d total_hits=%d" % [diffs, total_hits])
	# --- modal scene run
	var Modal: GDScript = load("res://scenes/title/card_search_assistant.gd")
	var modal: Control = Modal.new()
	modal.size = Vector2(800, 600)
	modal.call("setup", "yugi")
	root.add_child(modal)
	modal.call("open")
	var q: LineEdit = modal.get("_query")
	for qq in ["dark", "التنين الأبيض", "zzzzqqq"]:
		q.text = qq
		var t0 := Time.get_ticks_usec()
		modal.call("_run_search")
		var worst := 0.0
		var last := Time.get_ticks_usec()
		var n := 0
		while bool(modal.get("_searching")) and n < 600:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0); last = now; n += 1
		await process_frame
		await process_frame
		var grid: GridContainer = modal.get("_grid")
		var status: Label = modal.get("_status")
		var blanks := 0
		for box: Node in grid.get_children():
			if box.is_queued_for_deletion(): continue
			var img := box.get_child(0) as TextureRect
			var lab := box.get_child(1) as Label
			if img.texture == null or lab.text == "": blanks += 1
		var live := 0
		for b: Node in grid.get_children():
			if not b.is_queued_for_deletion(): live += 1
		print("  modal q=[%s] frames=%d worst_gap_ms=%.1f cards=%d blanks=%d status=[%s]" % [qq, n, worst, live, blanks, status.text])
		_chk("modal [%s] ran, no blank result cards" % qq, blanks == 0 and (live > 0 or qq == "zzzzqqq"))
	print("FAILS=%d" % fails)
	quit(fails)
