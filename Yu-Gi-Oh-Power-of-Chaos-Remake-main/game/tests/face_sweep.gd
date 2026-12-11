extends Node
## Dev tool: walk every card the game knows and ask the GAME's own resolver for its face.
## The path rule is Assets.resolve() on the same candidates CardDB.card_texture() builds (the
## card's arab_image first, then image, in common/card/ and then common/mini/), so the answer is
## the file the board would load, not a guess of mine. A face counts as bad when:
##   MISSING no candidate resolves to a file that exists
##   BLANK   the file exists but the texture CardDB.card_texture() returns is black or flat
## Prints the totals, one line per bad card with id, name and the resolved candidates, and Ookazi
## 2695 on its own line as the positive control.
##   godot --path game res://tests/face_sweep.tscn -- --data=... [--json=/tmp/faces.json]

var _json := ""
var _ids_arg := ""
var _assert_arg := false


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_json = _arg("json", "")
	_ids_arg = _arg("ids", "")
	_assert_arg = _arg("assert", "") != ""
	_run.call_deferred()


func _ids() -> Array:
	var seen := {}
	var out: Array = []
	for src in [CardDB.cards, CardDB.extra_cards]:
		for c in src:
			var id := int(c.get("internal_id", -1))
			if id >= 0 and not seen.has(id):
				seen[id] = true
				out.append(id)
	for k in CardDB._by_internal_id.keys():
		var id2 := int(k)
		if id2 >= 0 and not seen.has(id2):
			seen[id2] = true
			out.append(id2)
	out.sort()
	return out


## The candidates CardDB.card_texture() would try, resolved through Assets.resolve().
## The pack/face rows extra_cards.json gives cards whose own row is not in the data pack.
func _original_rows() -> Dictionary:
	if not FileAccess.file_exists(CardDB.EXTRA_CARDS_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CardDB.EXTRA_CARDS_PATH))
	if not parsed is Dictionary:
		return {}
	var rows: Variant = parsed.get("original_rows", {})
	return rows if rows is Dictionary else {}


func _candidates(card: Dictionary) -> Array:
	var ordered: Array = []
	var arab := str(card.get("arab_image", "")) if card.get("arab_image", null) != null else ""
	var orig := str(card.get("image", "")) if card.get("image", null) != null else ""
	if arab != "" and arab != "<null>":
		ordered.append(arab)
	if orig != "" and orig != "<null>":
		ordered.append(orig)
	var out: Array = []
	for prefix in ["common/card/", "common/mini/"]:
		for name in ordered:
			out.append(prefix + name)
	return out


## Un id con todo lo que decide si su cara llega: nombres, los campos de arte de la fila, cada
## candidato preguntado como lo pregunta el juego, y la textura que devuelve el resolutor por las
## dos vias (directa y diferida), porque son dos caminos distintos.
func _dump(id: int) -> void:
	var card := CardDB.by_id(id)
	print("ID %d name_en=[%s] name_a=[%s] in_pool=%s" % [id, CardDB.name_of(id, "e"), CardDB.name_of(id, "a"), str(not card.is_empty())])
	print("   fields image=[%s] arab_image=[%s] category=[%s]" % [str(card.get("image", "")), str(card.get("arab_image", "")), str(card.get("category", ""))])
	var cands := _candidates(card)
	for c in cands:
		print("   exists(%s)=%s resolve=[%s]" % [c, str(Assets.exists(c)), Assets.resolve(c)])
	var direct: Texture2D = CardDB.card_texture(id, false, false)
	var deferred: Texture2D = CardDB.card_texture(id, false, true)
	for pair in [["direct", direct], ["deferred", deferred]]:
		var t: Texture2D = pair[1]
		if t == null:
			print("   texture %s NULL" % pair[0])
		else:
			var s := _sample(t)
			print("   texture %s %s mean=%.1f range=%.1f" % [pair[0], str(t.get_size()), float(s.get("mean", 0.0)), float(s.get("range", 0.0))])


func _sample(tex: Texture2D) -> Dictionary:
	var img := tex.get_image()
	if img == null or img.is_empty():
		return {"ok": false, "mean": 0.0, "range": 0.0}
	if img.is_compressed():
		img.decompress()
	img.resize(32, 32, Image.INTERPOLATE_BILINEAR)
	var total := 0.0
	var mn := 255.0
	var mx := 0.0
	for y in 32:
		for x in 32:
			var c := img.get_pixel(x, y)
			var lum := (c.r * 0.299 + c.g * 0.587 + c.b * 0.114) * 255.0
			total += lum
			mn = minf(mn, lum)
			mx = maxf(mx, lum)
	var mean := total / 1024.0
	return {"ok": not (mean < 14.0 or mx - mn < 8.0), "mean": mean, "range": mx - mn}


func _run() -> void:
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if _ids_arg != "":
		if _assert_arg:
			# Batch assertion: name every id asked about and fail loudly if any of them does not
			# render, so a batch can prove THIS passcode instead of proving that nothing broke.
			# A card whose own row is not in this environment's data pack is still provable at the
			# wiring level: extra_cards.json gives it a pack and a face, and that face has to exist
			# in the zip at the game's own asset path, at 200x290, and not be blank. So a batch can
			# name its passcodes here without the pack, and pass a full PASS where the pack exists.
			var orows := _original_rows()
			var failed := 0
			var wired := 0
			for part in _ids_arg.split(",", false):
				var id := int(part.strip_edges())
				var card := CardDB.by_id(id)
				var nm := CardDB.name_of(id, "e")
				var hit := ""
				var reason := ""
				var extra := ""
				if card.is_empty() and orows.has(str(id)):
					var orow: Dictionary = orows[str(id)]
					var oname := str(orow.get("image", ""))
					var opack := int(orow.get("pack", 0))
					var pcode := oname.trim_prefix("ad_").trim_suffix(".webp")
					hit = "common/card/" + oname
					if opack & 7 == 0:
						reason = "NO PACK BIT pack=%d" % opack
					elif not Assets.exists(hit):
						reason = "MISSING row names a face the zip does not hold"
					else:
						var wtex: Texture2D = Assets.texture(hit)
						if wtex == null:
							reason = "MISSING texture null"
						elif wtex.get_size() != Vector2(200.0, 290.0):
							reason = "WRONG SIZE %s" % str(wtex.get_size())
						else:
							var ws := _sample(wtex)
							if not bool(ws.get("ok", false)):
								reason = "BLANK mean=%.1f range=%.1f" % [float(ws.get("mean", 0.0)), float(ws.get("range", 0.0))]
					if reason == "":
						wired += 1
					else:
						failed += 1
					print("ASSERT id=%d name=[?] file=[%s] passcode=%s pack=%d verdict=%s%s" % [id, hit, pcode, opack, "WIRED" if reason == "" else "FAIL", "" if reason == "" else " reason=" + reason])
					continue
				for c in _candidates(card):
					if Assets.exists(c):
						hit = c
						break
				var tex: Texture2D = CardDB.card_texture(id, false, false)
				if hit == "":
					reason = "MISSING no candidate resolves"
				elif tex == null:
					reason = "MISSING texture null"
				else:
					var s := _sample(tex)
					if not bool(s.get("ok", false)):
						reason = "BLANK mean=%.1f range=%.1f" % [float(s.get("mean", 0.0)), float(s.get("range", 0.0))]
				var verdict := "PASS" if reason == "" else "FAIL"
				if reason != "":
					failed += 1
				extra = " passcode=" + hit.get_file().trim_prefix("ad_").trim_suffix(".webp") if hit != "" else ""
				print("ASSERT id=%d name=[%s] file=[%s]%s verdict=%s%s" % [id, nm, hit, extra, verdict, "" if reason == "" else " reason=" + reason])
			print("ASSERT total=%d failed=%d wired=%d" % [_ids_arg.split(",", false).size(), failed, wired])
			get_tree().quit(0 if failed == 0 else 1)
			return
		for part in _ids_arg.split(",", false):
			_dump(int(part.strip_edges()))
		get_tree().quit(0)
		return
	var ids := _ids()
	var counts := {"total": ids.size(), "ok": 0, "missing": 0, "blank": 0}
	var bad: Array = []
	var ook := "OOKAZI 2695: not in the pool"
	for id in ids:
		var card := CardDB.by_id(id)
		var nm := CardDB.name_of(id, "e")
		var cands := _candidates(card)
		var hit := ""
		for c in cands:
			# La misma pregunta que hace card_texture (Assets.exists), para que el instrumento y el
			# juego no puedan discrepar sobre si una cara existe.
			if Assets.exists(c):
				hit = c
				break
		# Se pide SIEMPRE la textura, no solo cuando el fichero aparece: card_texture es el
		# resolutor del juego y su traza de sustituto solo habla si se le pregunta.
		var tex: Texture2D = CardDB.card_texture(id, false, false)
		var reason := ""
		if hit == "":
			reason = "MISSING"
		else:
			if tex == null:
				reason = "MISSING texture null"
			else:
				var s := _sample(tex)
				if not bool(s.get("ok", false)):
					reason = "BLANK mean=%.1f range=%.1f" % [float(s.get("mean", 0.0)), float(s.get("range", 0.0))]
		if reason == "":
			counts["ok"] = int(counts["ok"]) + 1
		else:
			if reason.begins_with("MISSING"):
				counts["missing"] = int(counts["missing"]) + 1
			else:
				counts["blank"] = int(counts["blank"]) + 1
			bad.append({"id": id, "name": nm, "why": reason, "candidates": cands})
		if id == 2695:
			ook = "OOKAZI 2695: name=%s reason=%s candidates=%s hit=%s" % [nm, reason if reason != "" else "OK", str(cands), hit]
	print("SWEEP total=%d ok=%d missing=%d blank=%d" % [counts["total"], counts["ok"], counts["missing"], counts["blank"]])
	print(ook)
	for b in bad:
		print("BAD id=%d name=%s why=%s cands=%s" % [b["id"], b["name"], b["why"], str(b["candidates"])])
	if _json != "":
		var f := FileAccess.open(_json, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"counts": counts, "bad": bad}, "  "))
			f.close()
			print("JSON ", _json)
	get_tree().quit(0)
