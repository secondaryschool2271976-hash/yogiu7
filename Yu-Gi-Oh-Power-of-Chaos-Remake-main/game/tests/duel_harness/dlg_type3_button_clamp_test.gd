extends Node
## Direct test of the type-3 button-count clamp in duel_dialog_window.setup(): a question plus TWO
## option lines with buttons=3 must render two options, not degrade to a single OK (answer 0).
const W = preload("res://scenes/duel/duel_dialog_window.gd")

class StubDuel extends "res://duel/core/duel.gd":
	func _init() -> void:
		dialog_open = {"type": 3, "buttons": 3, "msg": -1, "subs": [], "default": 0}

func _ready() -> void:
	var d: Duel = StubDuel.new()
	var w: Node2D = W.new()
	add_child(w)
	w.setup(self, d, "yugi", "من أين تريد الاستدعاء؟\nاليد\nالمجموعة")
	var lines: Array = w.get("_lines")
	print("DLGCLAMP lines=%d type=%d" % [lines.size(), int(w.get("type"))])
	get_tree().quit()
