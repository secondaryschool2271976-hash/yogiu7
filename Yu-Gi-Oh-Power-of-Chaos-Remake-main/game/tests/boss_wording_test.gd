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
		_check("attribute label %s clean" % o.get("id"), re.search(str(o.get("label", ""))) == null)
	_check("English attribute filter has BOSS", found_boss_attr)
	var rd := load("res://scenes/deck_editor/ready_decks.gd")
	var src := FileAccess.get_file_as_string("res://scenes/deck_editor/ready_decks.gd")
	_check("ready deck names", src.contains('"en": "Egyptian Bosses"') and src.contains('"ar": "الزعماء المصريون"'))
	# Arabic: no word for god, and the replacement is present
	var ar := RegEx.new()
	ar.compile("(^|[^\\x{0621}-\\x{064A}])(\\x{0627}?\\x{0644})?[\\x{0625}\\x{0623}\\x{0627}\\x{0622}]\\x{0644}\\x{0647}([\\x{0629}\\x{064A}]|\\x{0647})?($|[^\\x{0621}-\\x{064A}])")
	var ar_files := ["res://translations/arabic-cards.json", "res://translations/arabic_dialogs.gd", "res://autoload/card_db.gd", "res://scenes/deck_editor/ready_decks.gd"]
	for f in ar_files:
		_check("Arabic file clean: " + f, ar.search(FileAccess.get_file_as_string(f)) == null)
	_check("Arabic type table", FileAccess.get_file_as_string("res://autoload/card_db.gd").contains('24: "زعيم"'))
	# false control: the checker must catch a bad string
	_check("CONTROL: English checker sees the old wording", re.search("Egyptian God Slime") != null)
	_check("CONTROL: Arabic checker sees the old word", ar.search("بطاقة إله شمس") != null)
	print("boss wording: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
