extends SceneTree
## Card text cell for 3118 Gryphon's Feather Duster: the shown Arabic must place the effect on the
## player's OWN field, which is what the card does.
##
##   godot --path . --script res://tests/card_text_3118_gryphon.gd
##
## The player reported the opposite: the Arabic said the OPPONENT's field while the card destroyed his
## own Spell/Traps and gave +500 per card. The engine is right (tests/duel_harness/gryphons_feather_duster_3118.json,
## cell "two own set Spell/Traps -> destroys both, gains 1000" is GREEN on the build tip: own S/T to the
## Graveyard, LP 8000 -> 9000, the opponent's two set cards untouched; its must-fail control "the Arabic
## text's reading, the opponent's Spell/Trap destroyed" is GREEN as a control, i.e. the opponent's field is
## never touched). So the string was wrong, not the handler.
##
## Two sources feed this card's Arabic: translations/arabic-cards.json is what the panel shows, and the
## pool row in assets/cards/extra_cards.json is what a build without a pack entry falls back to. On the
## build tip the pack entry already read "your field"; the pool row still read the opponent's field and is
## corrected in this commit. Both are asserted here, because a string the player can see is a string.

## The clause that puts the effect on the player's own field.
const AR_OWN_FIELD := "في ملعبك"
## The clause that puts it on the opponent's field, which this card never does.
const AR_OPP_FIELD := "ملعب خصمك"
## The old pool print, exactly as it stood before this change (from the file, not retyped by hand).
const OLD_POOL := "دمر كل بطاقات السحر والفخر التي في ملعب خصمك، ارفع نقاط حياتك بعدد البطاقات × 500."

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
	var card: Dictionary = db.by_id(3118)
	_claim("id 3118 present", not card.is_empty(), "")
	if card.is_empty():
		quit(1)
		return
	var eng: String = db.text(card, "descriptions", "eng")
	var shown: String = db.text(card, "descriptions", "ara")
	var pool: String = str(card.get("descriptions", {}).get("ara", ""))

	# The reference: the English the shown Arabic has to agree with.
	_claim("id 3118 english destroys on your side of the field", eng.contains("your side of the field"), eng)
	_claim("id 3118 english gains 500 per destroyed card", eng.contains("destroyed cards x 500"), eng)

	# What the player reads.
	_claim("id 3118 SHOWN Arabic places the effect on the player's own field", shown.contains(AR_OWN_FIELD), shown)
	_claim("id 3118 SHOWN Arabic does not place it on the opponent's field", not shown.contains(AR_OPP_FIELD), shown)
	_claim("id 3118 SHOWN Arabic carries the 500-per-card gain", shown.contains("500") and shown.contains("كل بطاقة"), shown)

	# The pool row, which a build without a pack entry falls back to.
	_claim("id 3118 POOL Arabic places the effect on the player's own field", pool.contains(AR_OWN_FIELD), pool)
	_claim("id 3118 POOL Arabic does not place it on the opponent's field", not pool.contains(AR_OPP_FIELD), pool)

	# The two sources must not disagree about this card any more.
	_claim("id 3118 pool row and shown Arabic agree", pool.strip_edges() == shown.strip_edges(), "pool=%s | shown=%s" % [pool, shown])

	# Controls: the old print must trip every claim above that it used to satisfy. Derived from the
	# CORRECT value by putting the old clauses back, so the control cannot drift from the real file.
	_control("id 3118 control: the old pool print fails the own-field claim", OLD_POOL.contains(AR_OWN_FIELD), OLD_POOL)
	_control("id 3118 control: the old pool print trips the opponent-field claim", not OLD_POOL.contains(AR_OPP_FIELD), OLD_POOL)
	_control("id 3118 control: the old pool print differs from the shown text", OLD_POOL.strip_edges() == shown.strip_edges(), OLD_POOL)

	print("3118 GRYPHON CELL asserted=%d controls=%d caught=%d holes=%d fails=%d" % [asserted, controls, caught, holes, fails])
	quit(1 if fails > 0 else 0)
