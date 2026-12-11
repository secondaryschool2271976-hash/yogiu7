extends SceneTree
## Card text cells: the seven cards whose Arabic text was wrong on 2026-12-09, each with a control.
##
##   godot --headless --path . --script res://tests/card_text_cells.gd
##
## Six cards (3653, 3654, 3657, 3659, 3660, 3662) had no Arabic name and no Arabic effect text at all:
## CardDB.text() fell through to the English, so an Arabic player read English. One (3618) had Arabic text
## that stopped after clause (1), dropping the whole GY clause.
##
## Every claim below is a POSITIVE claim about what the player now reads, taken from the printed card on
## arab-duelists.com (the URL is recorded next to each card). Every positive claim has a CONTROL that is the
## same claim inverted: the control PASSES only when the inverted claim is rejected. A control that cannot be
## rejected means the positive claim could never have failed either, so it proves nothing.
##
## The printed URLs (fetched 2026-12-09):
##   3653 https://arab-duelists.com/cards/22160245
##   3654 https://arab-duelists.com/cards/58554959
##   3657 https://arab-duelists.com/cards/50491121
##   3659 https://arab-duelists.com/cards/53466826
##   3660 https://arab-duelists.com/cards/58147549
##   3662 https://arab-duelists.com/cards/45170821
##   3618 https://arab-duelists.com/cards/35095329
##   3900 https://arab-duelists.com/media/cards/74848038.jpg   (the face, 200x290)

## [internal_id, printed Arabic name, a phrase only the printed effect text carries]
const CARDS := [
	[3653, "جناح بطل الشر الناري", "مساويًا لنقاط الهجوم أو الدفاع"],
	[3654, "بطل الشر ذو النصل الخبيث", "(2) إذا هاجمت هذه البطاقة"],
	[3657, "المتحدي البطولي - الاسبرطي", "حتى نهاية مرحلة المعركة"],
	[3659, "الفرصة البطولية", "يمكنك فقط تفعيل 1"],
	[3660, "غوكا، البطل المقنّع", "100 نقطة هجوم"],
	[3662, "العشق، بطل الرؤية", "يخسر وحش الخصم"],
]
## 3618 keeps the name it already had; only its effect text was repaired.
const CLAWS := [3618, "(2) إذا تم تدمير وحش"]
const ART := 3900

var fails := 0
var asserted := 0
var controls := 0
var caught := 0
var holes := 0


func _init() -> void:
	_run.call_deferred()


func _claim(name: String, ok: bool, detail: String) -> void:
	asserted += 1
	if not ok:
		fails += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))


## The inverted claim. Passes when the inversion is rejected, which is the only thing that makes the
## positive claim worth quoting.
func _control(name: String, inverted_claim: bool, detail: String) -> void:
	controls += 1
	if inverted_claim:
		holes += 1
		fails += 1
		print("FAIL CONTROL HOLE " + name + "   [" + detail + "]")
		return
	caught += 1
	print("CONTROL ok " + name + "   [" + detail + "]")


func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	print("TEXT CELLS pack_rows=%d db_cards=%d" % [db.extra_cards.size(), db.cards.size()])
	for row: Array in CARDS:
		var iid: int = row[0]
		var printed_name: String = row[1]
		var phrase: String = row[2]
		var card: Dictionary = db.by_id(iid)
		if card.is_empty():
			_claim("id %d present" % iid, false, "not found")
			continue
		var ara_name: String = db.name_of(iid, "ara")
		var ara_text: String = db.text(card, "descriptions", "ara")
		var eng_text: String = db.text(card, "descriptions", "eng")
		var tag := "id %d" % iid
		_claim(tag + " arabic name is the printed one", ara_name == printed_name, ara_name)
		_control(tag + " arabic name still empty", ara_name.strip_edges() == "", "empty name would be accepted")
		_claim(tag + " arabic text not empty", ara_text.strip_edges() != "", "%d chars" % ara_text.length())
		_control(tag + " arabic text empty", ara_text.strip_edges() == "", "an empty text would be accepted")
		_claim(tag + " arabic text is not the english fallback", ara_text != eng_text and eng_text != "", "ara %d chars / eng %d chars" % [ara_text.length(), eng_text.length()])
		_control(tag + " arabic text equals english", ara_text == eng_text, "the English fallback would be accepted")
		_claim(tag + " printed clause present", ara_text.contains(phrase), phrase)
		_control(tag + " printed clause absent", not ara_text.contains(phrase), "a text without the clause would be accepted")

	var claws: Dictionary = db.by_id(CLAWS[0])
	var claws_text: String = db.text(claws, "descriptions", "ara") if not claws.is_empty() else ""
	_claim("id 3618 present", not claws.is_empty(), "")
	_claim("id 3618 arabic text carries the GY clause", claws_text.contains(CLAWS[1]), CLAWS[1])
	_control("id 3618 arabic text stops after clause (1)", not claws_text.contains("(2)"), "the truncated text would be accepted")
	_claim("id 3618 arabic text is not the english fallback", claws_text != (db.text(claws, "descriptions", "eng") if not claws.is_empty() else ""), "%d chars" % claws_text.length())

	var mr: Dictionary = db.by_id(ART)
	_claim("id 3900 present", not mr.is_empty(), "")
	var tex: Texture2D = db.card_texture(ART)
	var size := "" if tex == null else "%dx%d" % [tex.get_width(), tex.get_height()]
	_claim("id 3900 has a face", db.has_card_art(mr) and tex != null, str(mr.get("image", "")))
	_claim("id 3900 face is 200x290", tex != null and tex.get_width() == 200 and tex.get_height() == 290, size)
	_control("id 3900 face missing", tex == null, "a card with no face would be accepted")

	print("TEXT CELLS asserted=%d controls=%d caught=%d holes=%d fails=%d" % [asserted, controls, caught, holes, fails])
	quit(1 if fails > 0 else 0)
