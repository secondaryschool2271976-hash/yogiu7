extends Node
## Stands in for the duel scene: the real dialog window calls scene._answer_dialog(value) when the player answers.
## Here that answer is the summon the question was asking about, in the same order the product uses.
var duel_ref: Duel = null
func _answer_dialog(_value: int) -> void:
	if duel_ref == null: return
	CustomDuelOps._guardian_slime_after_damage(duel_ref, 0)
