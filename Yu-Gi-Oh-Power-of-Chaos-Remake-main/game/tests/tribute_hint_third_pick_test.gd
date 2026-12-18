extends Node
func _ready() -> void:
	var S = load("res://core/mobile_pointer.gd")
	var bad := 0
	for c in [[2,"first"],[3,"first"],[4,"second"],[5,"second"],[6,"third"],[96,"third"],[10,"one"],[11,"one"],[0,""],[7,""],[12,""]]:
		var got: String = S.tribute_hint_key(int(c[0]))
		if got != String(c[1]): bad += 1
		print("TRIBHINT state=", c[0], " key=[", got, "] want=[", c[1], "] ", "ok" if got == String(c[1]) else "MISMATCH")
	for lang in ["a","s","e"]:
		for k in ["one","first","second","third"]:
			var t: String = S.tribute_hint_text(k, lang)
			if t == "": bad += 1
			print("TRIBTEXT ", lang, " ", k, " = ", t)
	print("TRIBHINT RESULT bad=", bad)
	get_tree().quit()
