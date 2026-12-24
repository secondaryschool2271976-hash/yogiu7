extends SceneTree
## Probe: do the eight cards of the 24 Dec Yubel batch load, and does the Yubel ready deck hold them?
##
## Run: xvfb-run -a godot --path . --script res://tests/probe_yubel8_pool.gd -- --data=/tmp/repo
## It reads the same three sources the game reads (CardTables over common/bin + extra_cards.json,
## card_art_b64.json, ready_decks.gd) and prints one line per claim. Exit 0 only when every line is OK.

const IDS := [4011, 4012, 4013, 4014, 4015, 4016, 4017, 4018]
const PWS := ["48130397", "81034083", "29062925", "81945678", "24299458", "80453041", "56673112", "92067220"]

var bad := 0


func _fail(msg: String) -> void:
	bad += 1
	print("!! ", msg)


func _initialize() -> void:
	var data := "/tmp/repo"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data="):
			data = a.substr(7)
	var tables = load("res://duel/core/card_tables.gd").new()
	if not tables.load_from(data):
		_fail("CardTables.load_from(%s) returned false" % data)
		quit(1)
		return
	if not tables.refused_extra_ids.is_empty():
		_fail("refused extra ids: %s" % str(tables.refused_extra_ids.keys()))
	print("== POOL rows loaded, extra ids known: ", tables.extra_id_to_index.size())

	for i in IDS.size():
		var cid: int = IDS[i]
		var idx: int = tables.index_of_exact(cid)
		if idx < 0:
			_fail("id %d (%s) does not resolve to an index" % [cid, PWS[i]])
			continue
		var p: int = tables.prop(idx)
		print("== CARD %d %s index=%d prop=%d type=%d atk=%d def=%d lvl=%d attr=%d" % [
			cid, PWS[i], idx, p, (p >> 20) & 0x1f, ((p >> 9) & 0x1ff) * 10, (p & 0x1ff) * 10,
			(p >> 25) & 0xf, (p >> 29) & 7])

	# Names, from the same JSON the duel reads.
	var pool: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cards/extra_cards.json"))
	var by_pw := {}
	for raw: Variant in (pool as Dictionary).get("cards", []):
		by_pw[str((raw as Dictionary).get("password", ""))] = raw
	for pw: String in PWS:
		if not by_pw.has(pw):
			_fail("pool row for passcode %s is missing" % pw)
			continue
		var row: Dictionary = by_pw[pw]
		print("== NAME %s -> %s / %s (internal_id %d)" % [pw, str(row.get("names", {}).get("eng", "")),
			str(row.get("names", {}).get("ara", "")), int(row.get("internal_id", 0))])

	# Art: decode the embedded base64 and load it as an image.
	var art: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cards/card_art_b64.json"))
	var table: Dictionary = (art as Dictionary).get("art", {})
	for pw: String in PWS:
		var stem := "ad_" + pw
		if not table.has(stem):
			_fail("no embedded art for %s" % stem)
			continue
		var entry: Variant = table[stem]
		var b64 := ""
		if entry is String:
			b64 = entry
		elif entry is Array:
			for part: Variant in entry:
				b64 += str(part)
		var bytes := Marshalls.base64_to_raw(b64)
		var img := Image.new()
		var err := img.load_webp_from_buffer(bytes)
		if err != OK:
			_fail("art %s did not decode as webp (err %d)" % [stem, err])
		elif img.get_width() != 200 or img.get_height() != 290:
			_fail("art %s is %dx%d, not 200x290" % [stem, img.get_width(), img.get_height()])
		else:
			print("== ART %s ok %dx%d %d bytes" % [stem, img.get_width(), img.get_height(), bytes.size()])

	# The ready deck.
	var decks = load("res://scenes/deck_editor/ready_decks.gd")
	var d: Dictionary = decks.deck("yubel")
	var main_cards: Array = d.get("main", [])
	var fusion_cards: Array = d.get("fusion", [])
	print("== DECK yubel main=%d fusion=%d" % [main_cards.size(), fusion_cards.size()])
	if main_cards.size() < 40 or main_cards.size() > 60:
		_fail("main deck is %d cards, outside 40-60" % main_cards.size())
	if fusion_cards.size() > 15:
		_fail("fusion deck is %d cards, over 15" % fusion_cards.size())
	var counts := {}
	for cid: Variant in main_cards + fusion_cards:
		counts[int(cid)] = int(counts.get(int(cid), 0)) + 1
	for cid: Variant in counts.keys():
		if int(counts[cid]) > 3:
			_fail("id %d appears %d times" % [int(cid), int(counts[cid])])
		if tables.index_of_exact(int(cid)) < 0:
			_fail("deck id %d does not resolve in the pool" % int(cid))
	for cid: int in IDS:
		var in_main := main_cards.has(cid)
		var in_fusion := fusion_cards.has(cid)
		if not in_main and not in_fusion:
			_fail("id %d is not in the yubel deck" % cid)
		else:
			print("== IN DECK %d in %s" % [cid, "fusion" if in_fusion else "main"])

	print("== EXIT bad=%d" % bad)
	quit(0 if bad == 0 else 1)
