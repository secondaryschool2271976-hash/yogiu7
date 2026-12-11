extends SceneTree
## Card text cell for 3138 The Black Stone of Legend: the shown Arabic must describe the CURRENT card.
##
##   godot --headless --path . --script res://tests/card_text_3138_stone.gd
##
## Found 2026-12-09 in the drift set. The pack carried the old print, which the current official text replaced in
## three places:
##   1. the Graveyard branch shuffles the targeted monster into the Deck ("shuffle it into the Deck, and if you do,
##      add this card to your hand"), it does not just add it to hand;
##   2. the limit is "You can only use 1 'The Black Stone of Legend' effect per turn, and only once that turn";
##   3. there is no exclusion for "Red-Eyes B. Chick" any more.
## The engine was measured first (tests/duel_harness/drift_3138_3142_engine.json): it shuffles, it is once per
## turn, and it refused the Chick until the exclusion was removed from _stone_pred on 2026-12-09.

## The three clauses, as the shown Arabic must carry them.
const AR_SHUFFLE := "اخلطه في المجموعة"
const AR_ONCE_THAT_TURN := "مرة واحدة فقط في ذلك الدور"
## The stale exclusion, which must be gone.
const AR_CHICK_EXCLUSION := "فرخ التنين الأسود"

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
	var card: Dictionary = db.by_id(3138)
	_claim("id 3138 present", not card.is_empty(), "")
	if card.is_empty():
		quit(1)
		return
	var eng: String = db.text(card, "descriptions", "eng")
	var ara: String = db.text(card, "descriptions", "ara")

	# The reference: the English the shown Arabic has to agree with.
	_claim("id 3138 english shuffles the target into the Deck", eng.contains("shuffle it into the Deck"), "")
	_claim("id 3138 english has no Red-Eyes B. Chick exclusion", not eng.contains("Chick"), "")

	# The claims.
	_claim("id 3138 shown Arabic says the target is shuffled into the Deck", ara.contains(AR_SHUFFLE), AR_SHUFFLE)
	_claim("id 3138 shown Arabic carries the once-that-turn limit", ara.contains(AR_ONCE_THAT_TURN), AR_ONCE_THAT_TURN)
	_claim("id 3138 shown Arabic has no Red-Eyes B. Chick exclusion", not ara.contains(AR_CHICK_EXCLUSION), AR_CHICK_EXCLUSION)

	# Control: the old print, which the pack used to carry, must fail all three. Built from the correct text by
	# putting the old clauses back, so the control is derived from the CORRECT value (see CONTROL_RULES.md).
	var old_print: String = ara.replace(AR_SHUFFLE, "أضف ذلك الهدف").replace(AR_ONCE_THAT_TURN, "مرة كل دور").replace("من مجموعتك. إذا كانت هذه البطاقة", "من مجموعتك، باستثناء «فرخ التنين الأسود». إذا كانت هذه البطاقة")
	_control("id 3138 control: the old print fails the shuffle claim", old_print.contains(AR_SHUFFLE), old_print.left(80))
	_control("id 3138 control: the old print fails the once-that-turn claim", old_print.contains(AR_ONCE_THAT_TURN), old_print.left(80))
	_control("id 3138 control: the old print trips the exclusion claim", not old_print.contains(AR_CHICK_EXCLUSION), old_print.left(80))
	_claim("id 3138 control differs from the shown text", old_print != ara, "")

	print("3138 STONE CELL asserted=%d controls=%d caught=%d holes=%d fails=%d" % [asserted, controls, caught, holes, fails])
	quit(1 if fails > 0 else 0)
