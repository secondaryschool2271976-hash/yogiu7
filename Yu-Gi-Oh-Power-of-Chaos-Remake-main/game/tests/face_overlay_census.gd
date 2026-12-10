extends SceneTree
## Fit census for the face overlay: for every id in assets/cards/face_text_candidates.json, composite the pack row into
## the face's own text box and report whether it fits, at which size, and which cards are left alone. Writes
## assets/cards/face_text_census.json, and checks that assets/cards/face_text_stale.json (the list the overlay actually
## reads) is exactly the set measured to draw: the list is the safety boundary, so it may not hold a card that was
## never measured to fit, and it may not miss one that was.
##   xvfb-run -a godot --path . --script res://tests/face_overlay_census.gd -- --data=... --storage=...
##
## Refuses with exit 1 and writes nothing when its input is missing, empty or unparseable, or when it
## measured nothing while the shipping list holds ids. A census that runs on no input prints drawn=0 and
## names every shipping id as drifted: it looks like a fresh result and is not one.

const CANDIDATES_PATH := "res://assets/cards/face_text_candidates.json"
const STALE_PATH := "res://assets/cards/face_text_stale.json"
const CENSUS_PATH := "res://assets/cards/face_text_census.json"


func _init() -> void:
	_run.call_deferred()


func _refuse(why: String) -> void:
	printerr("CENSUS REFUSED: ", why)
	printerr("CENSUS REFUSED: wrote nothing")
	quit(1)

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var assets: Node = root.get_node("/root/Assets")
	var ov = load("res://core/card_face_overlay.gd")
	var font: Font = assets.ui_font()
	var candidates_text := FileAccess.get_file_as_string(CANDIDATES_PATH)
	if candidates_text.strip_edges() == "":
		_refuse("%s is missing or empty, so there is no id to measure" % CANDIDATES_PATH)
		return
	var raw: Variant = JSON.parse_string(candidates_text)
	if not raw is Dictionary or not raw.get("ids") is Array or (raw["ids"] as Array).is_empty():
		_refuse("%s does not hold a non-empty ids array (parsed as %s)" % [CANDIDATES_PATH, type_string(typeof(raw))])
		return
	var ids: Array = raw["ids"]
	var ok := 0
	var drawn := []
	var skipped := []
	var sizes := {}
	for cid in ids:
		var card: Dictionary = db.by_id(int(cid))
		if card.is_empty():
			skipped.append([int(cid), "not in the card db"])
			continue
		var text: String = db.text(card, "descriptions", "ara")
		if text.strip_edges() == "":
			skipped.append([int(cid), "no Arabic row"])
			continue
		var tex: Texture2D = db.call("_card_texture_raw", int(cid))
		if tex == null:
			skipped.append([int(cid), "no face"])
			continue
		var img: Image = tex.get_image()
		if img == null:
			skipped.append([int(cid), "face has no image"])
			continue
		img = img.duplicate()
		img.convert(Image.FORMAT_RGBA8)
		var res: Dictionary = ov.composite(img, text, font, TextServer.DIRECTION_RTL)
		if bool(res.get("ok", false)):
			ok += 1
			var s := int(res.get("size", 0))
			sizes[s] = int(sizes.get(s, 0)) + 1
			drawn.append({"id": int(cid), "size": s, "lines": int(res.get("lines", 0))})
		else:
			skipped.append([int(cid), str(res.get("reason", "?")), text.length()])
	print("CENSUS ids=", ids.size(), " drawn=", ok, " skipped=", skipped.size(), " by_size=", sizes)
	for s in skipped:
		print("CENSUS SKIP ", s)
	# the list the overlay reads must be exactly the set that draws, or the boundary has drifted from the measurement
	var stale_text := FileAccess.get_file_as_string(STALE_PATH)
	if stale_text.strip_edges() == "":
		_refuse("%s is missing or empty, so there is nothing to compare the measurement against" % STALE_PATH)
		return
	var stale_raw: Variant = JSON.parse_string(stale_text)
	if not stale_raw is Dictionary or not stale_raw.get("ids") is Array:
		_refuse("%s does not hold an ids array (parsed as %s)" % [STALE_PATH, type_string(typeof(stale_raw))])
		return
	var stale := []
	for id in stale_raw["ids"]:
		stale.append(int(id))
	var drawn_ids := []
	for d in drawn:
		drawn_ids.append(int(d["id"]))
	# Nothing drawn against a list that ships ids is not a measurement, it is a census that read no text.
	if drawn_ids.is_empty() and not stale.is_empty():
		_refuse("drawn is empty while %s holds %d ids" % [STALE_PATH, stale.size()])
		return
	var extra := []
	for id in stale:
		if not drawn_ids.has(int(id)):
			extra.append(int(id))
	var missing := []
	for id in drawn_ids:
		if not stale.has(int(id)):
			missing.append(int(id))
	print("CENSUS LIST stale=", stale.size(), " drawn=", drawn_ids.size(), " extra=", extra, " missing=", missing)
	var out := {
		"note": "Written by tests/face_overlay_census.gd. drawn = the ids the overlay composites inside the box (this is the set assets/cards/face_text_stale.json must equal). skipped = the ids it leaves alone, with the reason, so a deliberate skip cannot be mistaken for a card the overlay forgot.",
		"candidates": ids.size(),
		"drawn": drawn,
		"skipped": skipped,
		"by_size": sizes,
		"list_extra": extra,
		"list_missing": missing,
	}
	var f := FileAccess.open(CENSUS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, " ", false))
		f.close()
		print("CENSUS WROTE ", CENSUS_PATH)
	else:
		print("CENSUS WROTE nothing: ", error_string(FileAccess.get_open_error()))
	quit(0)
