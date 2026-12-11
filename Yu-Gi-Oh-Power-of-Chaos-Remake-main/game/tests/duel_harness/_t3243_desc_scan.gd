extends Node
## Scan of the printed TEXT of a card pool, read through the game's own loader.
##
## card_desceng.bin is not an id-ordered string table (2807 NUL-separated parts against 1114 ids), so nothing here is
## aligned by hand: CardDB.text_of() is the function the game renders a description with, and it is the oracle for
## which text belongs to which id. An alignment guessed to make a count fit would read as complete and not be.
##
## THE LOADER IS PINNED AND ITS PROVENANCE IS PRINTED. Two runs of the first version of this scan disagreed - one read
## the pool (1114 ids, 1105 with text) and one answered "" for all 1114 - because CardDB only holds rows when it
## resolves the data pack, and a run without --data= silently loads nothing. A zero from an empty database is not a
## zero, so this probe prints the data dir, the resolved cards.json, its md5 and the row counts, and it REFUSES to
## report any count unless the database actually holds rows. Two runs are the same measurement only when this line
## matches on both.
##
## RUN: godot --headless --path game res://tests/duel_harness/_t3243_desc_scan.tscn -- --data=<pack> --ids=<file>

## Below this many rows the database did not load. The base pool is 1114 ids and the extra pool 888.
const MIN_ROWS := 500

var pats := [
	["name-copy", "becomes the name|name becomes|its name is treated|same name as"],
	["effect-copy", "gains the effects|gain the effects|gains that monster|copy the effect|copies the effect|use the effects of"],
	["stat-copy", "(atk|def) becomes the (atk|def)|equal to the (atk|def) of|gains atk equal"],
]

func _ready() -> void:
	var idsp := ""
	var datap := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--ids="): idsp = str(a).substr(6)
		if str(a).begins_with("--data="): datap = str(a).substr(7)
	if idsp == "" or datap == "":
		print("== DESC SCAN REFUSED no --ids= or no --data=: without a data pack the loader holds nothing and every id would read as empty")
		get_tree().quit(2)
		return
	var db = get_node_or_null("/root/CardDB")
	if db == null:
		print("== DESC SCAN REFUSED no CardDB autoload, so there is no oracle and this scan did not run")
		get_tree().quit(2)
		return
	var cards_path: String = str(Assets.resolve("common/db/cards.json"))
	var md5 := "-"
	if cards_path != "" and FileAccess.file_exists(cards_path):
		md5 = FileAccess.get_md5(cards_path)
	var rows: Array = db.cards
	var extras: Array = db.extra_cards
	print("== DESC SCAN data_dir=%s cards_json=%s md5=%s rows=%d extra_rows=%d" % [
		str(Paths.data_dir), cards_path, md5, rows.size(), extras.size()])
	if rows.size() < MIN_ROWS:
		print("== DESC SCAN REFUSED rows=%d below %d: the database did not load, and an empty database answers \"\" for every id, which is not a zero" % [rows.size(), MIN_ROWS])
		get_tree().quit(3)
		return
	var ids: Array = []
	for line in FileAccess.get_file_as_string(idsp).split("\n"):
		var s := str(line).strip_edges()
		if s.is_valid_int():
			ids.append(int(s))
	var extra_json := _extra_json_ids()
	var scanned := 0
	var empty := 0
	var not_in_pool := 0
	var hits := {}
	print("-- EMPTY rows: id|name_eng|name_ara|text_ara|image|pack|atk|def|lv|in_extra_json")
	for id in ids:
		var t: String = str(db.text_of(int(id), "eng"))
		scanned += 1
		if t.strip_edges() == "":
			empty += 1
			var row: Dictionary = db.by_id(int(id))
			if row.is_empty():
				not_in_pool += 1
			print("   EMPTY %d|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [int(id),
				str(db.name_of(int(id), "eng")),
				str(db.name_of(int(id), "ara")),
				str(db.text_of(int(id), "ara")).replace("\n", " ").substr(0, 60),
				str(row.get("image", "-")),
				str(row.get("pack", "-")),
				str(row.get("atk", "-")),
				str(row.get("defense", "-")),
				str(row.get("level", "-")),
				"yes" if extra_json.has(int(id)) else "no"])
			continue
		var low: String = t.to_lower()
		for pair in pats:
			var rx := RegEx.new()
			rx.compile(str(pair[1]))
			if rx.search(low) != null:
				var nm: String = str(db.name_of(int(id), "eng"))
				if not hits.has(str(pair[0])): hits[str(pair[0])] = []
				(hits[str(pair[0])] as Array).append([int(id), nm, t.replace("\n", " ").substr(0, 140)])
	print("== DESC SCAN ids=%d with_text=%d empty=%d empty_not_in_pool=%d" % [scanned, scanned - empty, empty, not_in_pool])
	# SAMPLE: without this, a zero-hit scan cannot be told from a reader that returns flavor text for everything.
	var shown := 0
	for id in ids:
		var t2: String = str(db.text_of(int(id), "eng"))
		if t2.strip_edges() == "":
			continue
		print("   SAMPLE %d|%s|%s" % [int(id), str(db.name_of(int(id), "eng")), t2.replace("\n", " ").substr(0, 110)])
		shown += 1
		if shown >= 6:
			break
	for k in ["name-copy", "effect-copy", "stat-copy"]:
		var v: Array = hits.get(k, [])
		print("== %s %d" % [k, v.size()])
		for r in v:
			print("   ", r[0], "|", r[1], "|", r[2])
	get_tree().quit(0)


## internal_id -> true for every row in assets/cards/extra_cards.json, so an empty base row can be told from a card
## that exists only in the extra pack.
func _extra_json_ids() -> Dictionary:
	var out := {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CardDB.EXTRA_CARDS_PATH))
	if not (parsed is Dictionary):
		return out
	var list: Variant = (parsed as Dictionary).get("cards", [])
	if list is Array:
		for raw: Variant in list:
			if raw is Dictionary:
				out[int((raw as Dictionary).get("internal_id", 0))] = true
	return out
