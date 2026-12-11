extends SceneTree
## Card text cell for 2874 Giant Axe Mummy: the shown Arabic compares the attacker's DEF where the card compares
## its ATK.
##
##   godot --headless --path . --script res://tests/card_text_2874_attacker_atk.gd
##
## Found 2026-12-09 while reading the unmeasured cards.
##
## Pool English: "If the ATK of a monster on your opponent's side of the field that attacks this card in
## face-down Defense Position is lower than the DEF of this monster, the attacking monster is destroyed."
## Official text (Yugipedia, passcode 78266168) is the same sentence, and the French and German printings agree
## that it is the ATK that is compared ("Lorsque l'ATK ... est inferieure a la DEF de ce monstre").
##
## Shown Arabic: «إذا هُوجِمت هذه البطاقة المحجوبة في وضعية الدفاع وكانت نقاط دفاع الوحش المُهاجِم أقل من نقاط
## دفاع هذه البطاقة، يُدمّر الوحش المُهاجِم.»
## The attacking monster's DEF is compared to this card's DEF. The English and both European printings compare
## the attacker's ATK. As printed, a monster with a high DEF and a low ATK kills itself on this card when it
## should not, and a monster with a high ATK and a low DEF survives when it should not.
##
## RED ON PURPOSE on the current build.

## The clause the card must carry: the attacker's ATK.
const AR_ATTACKER_ATK := "نقاط هجوم الوحش المُهاجِم"
## The defect: the attacker's DEF.
const AR_ATTACKER_DEF := "نقاط دفاع الوحش المُهاجِم"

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
	var card: Dictionary = db.by_id(2874)
	_claim("id 2874 present", not card.is_empty(), "")
	if card.is_empty():
		quit(1)
		return
	var eng: String = db.text(card, "descriptions", "eng")
	var ara: String = db.text(card, "descriptions", "ara")

	# The reference: the English compares the attacker's ATK to this card's DEF.
	_claim("id 2874 english compares the attacker's ATK", eng.contains("If the ATK of a monster on your opponent's side"), eng.left(90))
	_claim("id 2874 english keeps this card's DEF as the other side", eng.contains("lower than the DEF of this monster"), "")

	# The defect.
	_claim("id 2874 shown Arabic compares the attacker's ATK", ara.contains(AR_ATTACKER_ATK), AR_ATTACKER_ATK)
	_claim("id 2874 shown Arabic does NOT compare the attacker's DEF", not ara.contains(AR_ATTACKER_DEF), AR_ATTACKER_DEF)
	_claim("id 2874 the ATK clause appears once", ara.count(AR_ATTACKER_ATK) == 1, "count=%d" % ara.count(AR_ATTACKER_ATK))

	# Control: the corrected clause must flip both claims. Derived from the correct value, in the breaking
	# direction, and the substitution must be exactly one reversible edit (see CONTROL_RULES.md).
	var inverted: String = ara.replace(AR_ATTACKER_ATK, AR_ATTACKER_DEF)
	_control("id 2874 control: the DEF version fails the ATK claim", inverted.contains(AR_ATTACKER_ATK), inverted.left(90))
	_control("id 2874 control: the DEF version trips the DEF claim", not inverted.contains(AR_ATTACKER_DEF), inverted.left(90))
	_claim("id 2874 control is exactly one reversible substitution", inverted.replace(AR_ATTACKER_DEF, AR_ATTACKER_ATK) == ara, "")
	_claim("id 2874 control differs from the shown text", inverted != ara, "")

	print("2874 ATTACKER-ATK CELL asserted=%d controls=%d caught=%d holes=%d fails=%d" % [asserted, controls, caught, holes, fails])
	quit(1 if fails > 0 else 0)
