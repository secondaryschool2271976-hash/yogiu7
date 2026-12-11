extends Node
## Probe: opens the list picker and saves a screenshot. Usage: --lang=a|s|e --out=/path.png
func _ready() -> void:
	var lang := "e"
	var out := "/tmp/w/probe/pk.png"
	var cancelable := false
	var press := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="): lang = a.substr(7)
		if a.begins_with("--out="): out = a.substr(6)
		if a == "--cancelable=1": cancelable = true
		if a.begins_with("--press="): press = a.substr(8)
	Assets.lang = lang
	var pk: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	pk.call("setup", "list", "", func(v: int) -> void: print("DONE ", v), ["Armed Dragon LV5 (opponent's)  ATK 2400", "Face-down Spell/Trap 1 (opponent's)"], cancelable)
	add_child(pk)
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("SAVED ", out)
	var btns: Array = []
	_collect(pk, btns)
	print("BUTTONS ", str(btns.map(func(b): return b.text)))
	for b in btns:
		if press != "" and b.text == press:
			b.pressed.emit()
	await get_tree().process_frame
	get_tree().quit()


func _collect(n: Node, out: Array) -> void:
	if n is Button:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
