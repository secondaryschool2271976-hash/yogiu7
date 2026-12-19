extends SceneTree
## The card search reads effect text as well as names, and the related-cards index answers "which
## cards name this one in what they do".
##
## Every claim here is measured against the pool on disk, and the related-cards answer is checked
## against a SECOND implementation written in this file (raw English description contains the raw
## English name, lowercased) so a bug in CardDB cannot agree with itself and pass.

var _fail := 0
var _db: Node = null


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _eng_name(card: Dictionary) -> String:
	return str((card.get("names", {}) as Dictionary).get("eng", ""))


func _eng_text(card: Dictionary) -> String:
	return str((card.get("descriptions", {}) as Dictionary).get("eng", ""))


func _by_eng_name(name: String) -> Dictionary:
	for card: Dictionary in _db.cards:
		if _eng_name(card) == name:
			return card
	return {}


func _search(query: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var q: String = _db.normalize_search_text(query)
	for card: Dictionary in _db.cards:
		if _db.matches_search(card, q):
			out.append(card)
	return out


func _names(cards: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for card: Dictionary in cards:
		out.append(_eng_name(card))
	return out


func _has_name(cards: Array[Dictionary], name: String) -> bool:
	return _names(cards).has(name)


## A card whose own name does not carry the token but whose effect text does: the exact shape the
## ask named ("a Spell or Trap that names Blue-Eyes but has no Blue in its title").
func _text_only_hit(cards: Array[Dictionary], token: String) -> String:
	for card: Dictionary in cards:
		if not _eng_name(card).to_lower().contains(token) and _eng_text(card).to_lower().contains(token):
			return _eng_name(card)
	return ""


## Does this card carry the token anywhere the search reads? Written from the raw fields, so it does
## not go through the same code it is checking.
func _carries(card: Dictionary, token: String) -> bool:
	# Through CardDB.text, because the Arabic text of a base card lives in the translation overlay and
	# not in the row: reading the row alone would report a legitimate hit as a false positive.
	var fields: Array[String] = []
	for key in ["eng", "ara", "spa"]:
		fields.append(_db.text(card, "names", key))
		fields.append(_db.text(card, "descriptions", key))
	fields.append(str(card.get("password", card.get("code", ""))))
	fields.append(str(card.get("internal_id", "")))
	for field: String in fields:
		if field.to_lower().contains(token):
			return true
	return false


func _run() -> void:
	_db = root.get_node_or_null("/root/CardDB")
	_check("card database autoload is available", _db != null)
	if _db == null:
		print("card search + related: FAIL (no CardDB)")
		quit(1)
		return
	_check("the pool on disk is loaded", _db.cards.size() > 1000, "cards=%d" % _db.cards.size())

	var blue: Dictionary = _by_eng_name("Blue-Eyes White Dragon")
	_check("Blue-Eyes White Dragon is in the pool", not blue.is_empty())

	# --- 1. search reaches effect text, not only the name -------------------------------------
	var blues: Array[Dictionary] = _search("blue")
	_check("search 'blue' still finds Blue-Eyes White Dragon", _has_name(blues, "Blue-Eyes White Dragon"), str(_names(blues).slice(0, 8)))
	var blue_text_only := _text_only_hit(blues, "blue")
	_check("search 'blue' also returns a card that only NAMES it in its text", blue_text_only != "", str(_names(blues).slice(0, 12)))

	var thousands: Array[Dictionary] = _search("1000")
	_check("search '1000' returns a real set", thousands.size() >= 5, "count=%d" % thousands.size())
	var thousand_text_only := _text_only_hit(thousands, "1000")
	_check("search '1000' returns cards whose text carries 1000 but whose name does not", thousand_text_only != "", str(_names(thousands).slice(0, 8)))

	# Control for both: every hit has to carry the token in some field the search really reads (the
	# name in any indexed language, a description, the password or the id) - never in none of them.
	var false_positive := ""
	for card: Dictionary in thousands:
		if not _carries(card, "1000"):
			false_positive = _eng_name(card)
			break
	_check("no card without 1000 in any searched field comes back for '1000'", false_positive == "", false_positive)

	# A multi-word query has to hit every word, and still reach text.
	var draws: Array[Dictionary] = _search("draw 2 cards")
	_check("a phrase still matches through effect text", draws.size() >= 1, "count=%d" % draws.size())

	# --- 2. related cards ---------------------------------------------------------------------
	if not blue.is_empty():
		var related: Array[Dictionary] = _db.related_cards(blue)
		_check("Blue-Eyes White Dragon has related cards", related.size() >= 1, "count=%d" % related.size())
		_check("the card itself is not in its own related set", not _has_name(related, "Blue-Eyes White Dragon"), str(_names(related)))
		var names_blue := _names(related)
		_check("a Fusion that names Blue-Eyes White Dragon in its materials is related", names_blue.has("Blue-Eyes Ultimate Dragon"), str(names_blue))
		var every_mentions := true
		var offender := ""
		for card: Dictionary in related:
			if not _eng_text(card).to_lower().contains("blue-eyes white dragon"):
				every_mentions = false
				offender = _eng_name(card)
				break
		_check("every related card's own text names the card", every_mentions, offender)

	# The cross-check: the whole pool, by a second implementation, has to agree exactly.
	var cases: Array[String] = ["Blue-Eyes White Dragon", "Red-Eyes Black Dragon", "Dark Magician", "Polymerization", "Monster Reborn"]
	for target: String in cases:
		var card: Dictionary = _by_eng_name(target)
		if card.is_empty():
			continue
		var got := _names(_db.related_cards(card))
		var want: Array[String] = []
		var needle := target.to_lower()
		for other: Dictionary in _db.cards:
			if _eng_name(other) == target:
				continue
			if _eng_text(other).to_lower().contains(needle):
				want.append(_eng_name(other))
		got.sort()
		want.sort()
		_check("related set for %s matches a raw scan of every description" % target, got == want, "got=%d want=%d" % [got.size(), want.size()])

	# A Fusion material is named by the Fusions that use it: Mystical Elf -> Kamionwizard.
	var elf: Dictionary = _by_eng_name("Mystical Elf")
	if not elf.is_empty():
		var elf_related := _names(_db.related_cards(elf))
		_check("a Fusion material is related to the Fusions that name it", elf_related.has("Kamionwizard"), str(elf_related))

	# And the negative: a card no other text names answers with nothing, not with the pool.
	var loner_name := ""
	var loner: Dictionary = {}
	for card: Dictionary in _db.cards:
		var nm := _eng_name(card)
		if nm.length() < 6:
			continue
		var named := false
		for other: Dictionary in _db.cards:
			if _eng_name(other) != nm and _eng_text(other).to_lower().contains(nm.to_lower()):
				named = true
				break
		if not named:
			loner_name = nm
			loner = card
			break
	if not loner.is_empty():
		_check("a card no other text names (%s) has an empty related set" % loner_name, _db.related_cards(loner).is_empty(), str(_names(_db.related_cards(loner))))
	else:
		_check("found a card no other text names, for the negative control", false, "every card is named by some other card")

	# --- 3. cost ------------------------------------------------------------------------------
	_db._search_cache.clear()
	_db._text_cache.clear()
	var t0 := Time.get_ticks_usec()
	var all_hit := 0
	for card: Dictionary in _db.cards:
		if _db.matches_search(card, _db.normalize_search_text("a")):
			all_hit += 1
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	print("info  first full search over %d cards, effect text included: %.1f ms (%d hits)" % [_db.cards.size(), ms, all_hit])
	_check("a first search over the whole pool stays under 2.5 s", ms < 2500.0, "%.1f ms" % ms)

	print("card search + related: %s (%d failures)" % ["GREEN" if _fail == 0 else "RED", _fail])
	quit(0 if _fail == 0 else 1)
