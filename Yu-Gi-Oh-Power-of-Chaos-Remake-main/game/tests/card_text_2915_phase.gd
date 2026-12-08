extends SceneTree
## Card text guard for 2915 Second Goblin: the phase the player READS is the Main Phase.
##
##   godot --headless --path . --script res://tests/card_text_2915_phase.gd
##
## Written 2026-12-09 as a defect cell and KEPT as a guard, because the cell disproved the defect.
##
## What happened: assets/cards/extra_cards.json says "خلال مرحلة استعدادك" (your STANDBY Phase) for this card,
## while its English says "during your Main Phase". That looked like a phase error. The cell reads what the
## game actually shows (CardDB.text), and the shown Arabic says "خلال مرحلتك الرئيسية" - the Main Phase.
## The shown text comes from translations/arabic-cards.json, which overrides extra_cards.json on 37 cards, and
## 2915 is one of them. So there is no player-visible defect here; extra_cards.json's copy is the stale one and
## nothing displays it.
##
## The guard is still worth keeping: it fails if the shown Arabic ever loses the Main Phase, which is exactly
## what would happen if someone "fixed" the card by copying extra_cards.json's version into the translation file.
##
## Every sibling Union monster in the pool uses the same clause (2939, 2947, 2959, 2974, 2975, 2989).

## GREEN on the current build, and that is the finding: the shown text is right.

## What the Arabic must say, and what every sibling Union card in the pool already says.
const AR_MAIN_PHASE := "خلال مرحلتك الرئيسية"
## What extra_cards.json says (not displayed) and what the guard forbids.
const AR_WRONG_PHASE := "مرحلة استعدادك"
## The English clause the Arabic has to match.
const EN_MAIN_PHASE := "during your Main Phase"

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
	var card: Dictionary = db.by_id(2915)
	_claim("id 2915 present", not card.is_empty(), "")
	if card.is_empty():
		quit(1)
		return
	var eng: String = db.text(card, "descriptions", "eng")
	var ara: String = db.text(card, "descriptions", "ara")

	# The source of truth for the phase, asserted so the cell carries its own reference.
	_claim("id 2915 english says Main Phase", eng.contains(EN_MAIN_PHASE), EN_MAIN_PHASE)
	_control("id 2915 english does not say Main Phase", not eng.contains(EN_MAIN_PHASE), eng.left(90))

	# The defect.
	_claim("id 2915 arabic says Main Phase", ara.contains(AR_MAIN_PHASE), AR_MAIN_PHASE)
	_control("id 2915 arabic does not say Main Phase", not ara.contains(AR_MAIN_PHASE), ara.left(90))
	_claim("id 2915 arabic does NOT say Standby Phase", not ara.contains(AR_WRONG_PHASE), AR_WRONG_PHASE)
	_control("id 2915 arabic says Standby Phase", ara.contains(AR_WRONG_PHASE), ara.left(90))

	print("2915 PHASE CELL asserted=%d controls=%d caught=%d holes=%d fails=%d" % [asserted, controls, caught, holes, fails])
	quit(1 if fails > 0 else 0)
