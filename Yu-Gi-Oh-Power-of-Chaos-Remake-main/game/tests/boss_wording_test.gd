extends SceneTree
## English "Boss" wording and Arabic "zaim" wording: no God/Goddess/Deity/Divine left in English text,
## no word for god left in the Arabic strings. Run: godot --headless --path . -s res://tests/boss_wording_test.gd

var _fail := 0
const BAD_EN := "\\b(gods?|goddess(es)?|deity|deities|divine|divinity)\\b"


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


## Deck THEME names the project keeps on purpose in BOTH languages: they label a category of decks built
## around the actual Egyptian God cards, which are still in the game under that name. A label naming a
## real category is not a renamed card, so these exact strings are exempt from the wording rule, in both
## languages. Exact strings, not a looser regex, so nothing else gets through.
const EXEMPT_DECK_NAMES := ["Egyptian Gods: Tribute", "الآلهة المصرية: التسخير"]


## The source with the exempt names cut out, so an exempt deck name cannot make a file look dirty.
func _strip(src: String) -> String:
	var out := src
	for x in EXEMPT_DECK_NAMES:
		out = out.replace(x, "")
	return out


## What the regex actually caught, so a failing file names its own match instead of printing a bare
## " -> ". Returns "" when there is no match.
func _hit(re: RegEx, src: String) -> String:
	var m: RegExMatch = re.search(src)
	if m == null:
		return ""
	var line: int = src.substr(0, m.get_start()).count("\n") + 1
	var a: int = maxi(0, m.get_start() - 40)
	var b: int = mini(src.length(), m.get_end() + 40)
	return "line %d: ...%s..." % [line, src.substr(a, b - a).replace("\n", " ")]


func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var re := RegEx.new()
	re.compile("(?i)" + BAD_EN)
	var hits: PackedStringArray = []
	var bosses := 0
	# What the player reads: CardDB.text goes through the display override (pack cards 108/428 stay
	# "Goddess ..." in the untouched pack file on purpose and read "Boss ..." here).
	for card: Dictionary in db.cards:
		for field in ["names", "descriptions"]:
			var en: String = db.text(card, field, "eng")
			if re.search(en) != null:
				hits.append("%d %s" % [int(card.get("internal_id", 0)), field])
			if en.contains("Boss"):
				bosses += 1
	_check("no God/Goddess/Deity/Divine in any DISPLAYED English card name or text", hits.is_empty(), ", ".join(hits))
	_check("English text now reads Boss (extra cards)", bosses >= 15, "bosses=%d" % bosses)
	_check("2554 name", db.name_of(2554, "eng") == "Egyptian Boss Slime", db.name_of(2554, "eng"))
	_check("2519 name", db.name_of(2519, "eng") == "Blue-Eyes Ultimate Dragon, the Boss-Surpassing Servant", db.name_of(2519, "eng"))
	var ct: Node = root.get_node("/root/CardTranslations")
	_check("pack card 108 English display name", ct.text({"internal_id": 108}, "names", "eng") == "Boss with the Third Eye")
	_check("pack card 428 English display name", ct.text({"internal_id": 428}, "names", "eng") == "Boss of Whim")
	# Four pack rows ship with no name at all; the display override is what gives them one, and
	# without it they cannot be found by name in the card list.
	_check("pack card 1250 has an English name", ct.text({"internal_id": 1250}, "names", "eng") == "Swift Gaia the Fierce Knight")
	_check("pack card 1251 has an English name", ct.text({"internal_id": 1251}, "names", "eng") == "Obnoxious Celtic Guard")
	_check("pack card 1257 has an English name", ct.text({"internal_id": 1257}, "names", "eng") == "Masked Beast Des Gardius")
	_check("pack card 1258 has an English name", ct.text({"internal_id": 1258}, "names", "eng") == "The Mask of Remnants")
	_check("other pack names untouched", ct.text({"internal_id": 1504}, "names", "eng") == "")
	var loc := load("res://translations/english_boss.gd")
	_check("dialog type string", loc.localize("Divine-Beast") == "Boss-Beast")
	_check("dialog attribute string", loc.localize("DIVINE") == "BOSS")
	_check("dialog other strings untouched", loc.localize("LIGHT") == "LIGHT")
	var found_boss_attr := false
	for o: Dictionary in db.attribute_filter_options("e"):
		if str(o.get("label", "")) == "BOSS":
			found_boss_attr = true
		_check("attribute label %s clean" % o.get("id"), re.search(str(o.get("label", ""))) == null, str(o.get("label", "")))
	_check("English attribute filter has BOSS", found_boss_attr)
	var rd := load("res://scenes/deck_editor/ready_decks.gd")
	var src := FileAccess.get_file_as_string("res://scenes/deck_editor/ready_decks.gd")
	_check("ready deck names", src.contains('"en": "Egyptian Bosses"') and src.contains('"ar": "الزعماء المصريون"'), "en_bosses=%s ar_zouama=%s" % [src.contains('"en": "Egyptian Bosses"'), src.contains('"ar": "الزعماء المصريون"')])
	# Arabic: no word for god, and the replacement is present
	var ar := RegEx.new()
	ar.compile("(^|[^\\x{0621}-\\x{064A}])(\\x{0627}?\\x{0644})?[\\x{0625}\\x{0623}\\x{0627}\\x{0622}]\\x{0644}\\x{0647}([\\x{0629}\\x{064A}]|\\x{0647})?($|[^\\x{0621}-\\x{064A}])")
	var ar_files := ["res://translations/arabic-cards.json", "res://translations/arabic_dialogs.gd", "res://autoload/card_db.gd", "res://scenes/deck_editor/ready_decks.gd"]
	for f in ar_files:
		var asrc := _strip(FileAccess.get_file_as_string(f))
		_check("Arabic file clean: " + f, ar.search(asrc) == null, _hit(ar, asrc))
	var db_ar := FileAccess.get_file_as_string("res://autoload/card_db.gd")
	_check("Arabic type table", db_ar.contains('24: "زعيم"'), "has_24_zaim=%s" % db_ar.contains('24: "زعيم"'))
	# Deck names are checked in BOTH languages by ONE rule, so neither side can drift on its own. The
	# old shape checked one deck in English (contains) while the Arabic side regex-scanned the whole
	# file: that asymmetry is what made an exempt theme name look like a bug. A deck whose English or
	# Arabic name keeps the old wording must be one of the exempt theme names, and BOTH of its names
	# must be exempt - one language keeping it while the other renames it is the drift this catches.
	var deck_bad: PackedStringArray = []
	var decks_seen := 0
	var consts: Dictionary = rd.get_script_constant_map()
	for dm in [consts.get("DECKS", {}), consts.get("LOCKED_DECKS", {})]:
		for k in dm:
			var entry: Dictionary = dm[k]
			var den := str(entry.get("en", ""))
			var dar := str(entry.get("ar", ""))
			if den == "" or dar == "":
				continue
			decks_seen += 1
			if re.search(den) == null and ar.search(dar) == null:
				continue
			if EXEMPT_DECK_NAMES.has(den) and EXEMPT_DECK_NAMES.has(dar):
				continue
			deck_bad.append("%s en='%s' ar='%s'" % [str(k), den, dar])
	_check("deck names clean in both languages (%d decks)" % decks_seen, deck_bad.is_empty(), ", ".join(deck_bad))
	# false control: the checker must catch a bad string
	_check("CONTROL: English checker sees the old wording", re.search("Egyptian God Slime") != null)
	_check("CONTROL: Arabic checker sees the old word", ar.search("بطاقة إله شمس") != null)
	print("boss wording: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
