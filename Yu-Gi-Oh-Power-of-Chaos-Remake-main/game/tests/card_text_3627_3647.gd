extends SceneTree
## Card text cell: 3627 Destiny HERO - Departed and 3647 Heroic Challenger - Swordshield, the two rows whose
## Arabic description was another card's text.
##
##   godot --headless --path . --script res://tests/card_text_3627_3647.gd
##
## THE STRING MEASURED IS THE ONE THE PLAYER READS, not the data row: every claim below reads
## CardDB.text(card, "descriptions", "ara"), which is the display chain (CardDB.text -> CardTranslations.text ->
## _find_arabic_entry -> the row's own descriptions.ara, the last arm of that chain). Neither card has an entry in
## translations/arabic-cards.json, so the row's own Arabic is what reaches the panel.
##
## BEFORE (measured on main e2c7fd07, harness data /downloads/yogiu7/common):
##   3627 rendered a Millennium-type continuous-Spell effect that is not this card: "خلال مرحلة استعدادك: ضع هذه
##        البطاقة مكشوفة في منطقة سحر/فخ لك كسحر مستمر ... ألحق 300 نقطة ضرر بخصمك" while the engine plays the
##        Standby-Phase Special Summon to the opponent's field and the two banish clauses
##        (custom_effects_monsters_2.gd:3889).
##   3647 rendered an older effect of the same card (Special Summon itself from the hand, then switch from defence
##        to attack for 500 ATK) while the engine plays the send-from-hand cost, no battle damage and Heroics not
##        destroyed by battle (custom_effects_monsters_2.gd:1220).
##
## THE TEXT NOW IN THE ROW IS THE PRINTED TEXT, NOT MY TRANSLATION: it is the description published for each
## passcode on arab-duelists.com, the same source the pack's own rows name ("source": "arab-duelists.com"), fetched
## 2026-12-13 and copied character for character:
##   3627 https://arab-duelists.com/cards/39829561   (ترجمة: Medro, آخر تعديل 18.07.2025)
##   3647 https://arab-duelists.com/cards/52370835   (ترجمة: MParadoXyt, آخر تعديل 16.02.2021)
## It is NOT an official Konami printing: Konami does not print Arabic cards, and no official Arabic text exists to
## copy. What it is, precisely, is the site's own printed translation of the same English line the engine plays.
##
## A claim and its control are the same sentence, one negated: the control passes only when the negation is
## rejected. Reverting the two rows (git checkout -- assets/cards/extra_cards.json) turns the claims RED and leaves
## the controls GREEN; that run is recorded in the lane's report as the mutant.

const CARDS := [
	[3627, "بطل المصير - الراحل", "(1) خلال مرحلة الاستعداد خاصتك", "استبعدها بدلا من إرسالها إلى المقبرة", "كسحر مستمر", "ألحق 300 نقطة ضرر"],
	[3647, "المتحدي البطولي - السيف والدرع", "لن تتلقى أي ضرر معركة", "إرسال هذه البطاقة من يدك إلى المقبرة", "500 نقطة هجوم", "يمكنك استدعاء هذه البطاقة بشكل خاص من يدك"],
]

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


func _control(name: String, inverted: bool, detail: String) -> void:
	controls += 1
	if inverted:
		holes += 1
		fails += 1
		print("FAIL CONTROL HOLE " + name + "   [" + detail + "]")
		return
	caught += 1
	print("CONTROL ok " + name + "   [" + detail + "]")


func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	print("TEXT CELLS 3627/3647 pack_rows=%d" % db.extra_cards.size())
	for row: Array in CARDS:
		var iid: int = row[0]
		var printed_name: String = row[1]
		var clause_a: String = row[2]
		var clause_b: String = row[3]
		var stale_a: String = row[4]
		var stale_b: String = row[5]
		var card: Dictionary = db.by_id(iid)
		if card.is_empty():
			_claim("id %d present" % iid, false, "not found")
			continue
		var ara_name: String = db.name_of(iid, "ara")
		var ara_text: String = db.text(card, "descriptions", "ara")
		var eng_text: String = db.text(card, "descriptions", "eng")
		var tag := "id %d" % iid
		print("RENDERED %d name=\"%s\"" % [iid, ara_name])
		print("RENDERED %d ara=%s" % [iid, ara_text])
		print("RENDERED %d eng=%s" % [iid, eng_text])
		_claim(tag + " arabic name is the printed one", ara_name == printed_name, ara_name)
		_control(tag + " arabic name empty", ara_name.strip_edges() == "", "an empty name would be accepted")
		_claim(tag + " arabic text not empty", ara_text.strip_edges() != "", "%d chars" % ara_text.length())
		_control(tag + " arabic text empty", ara_text.strip_edges() == "", "an empty text would be accepted")
		_claim(tag + " arabic text is not the english fallback", ara_text != eng_text and eng_text != "", "ara %d chars / eng %d chars" % [ara_text.length(), eng_text.length()])
		_control(tag + " arabic text equals english", ara_text == eng_text, "the English fallback would be accepted")
		_claim(tag + " clause (a) of the played effect is on the card", ara_text.contains(clause_a), clause_a)
		_control(tag + " clause (a) absent", not ara_text.contains(clause_a), "a text without the played clause would be accepted")
		_claim(tag + " clause (b) of the played effect is on the card", ara_text.contains(clause_b), clause_b)
		_control(tag + " clause (b) absent", not ara_text.contains(clause_b), "a text without the played clause would be accepted")
		_claim(tag + " the text this row used to carry is gone", not ara_text.contains(stale_a) and not ara_text.contains(stale_b), "%s / %s" % [stale_a, stale_b])
		_control(tag + " the old wrong text is back", ara_text.contains(stale_a) or ara_text.contains(stale_b), "the defect would be accepted as fixed")
		# The two clauses must come from the same card: a text that carries both the played clause and the old one
		# is a paste of two cards, not a fix.
		_claim(tag + " the text is one effect, not two pasted together", not (ara_text.contains(clause_a) and ara_text.contains(stale_a)), "")

	print("TEXT CELLS 3627/3647 asserted=%d controls=%d caught=%d holes=%d fails=%d" % [asserted, controls, caught, holes, fails])
	quit(1 if fails > 0 else 0)
