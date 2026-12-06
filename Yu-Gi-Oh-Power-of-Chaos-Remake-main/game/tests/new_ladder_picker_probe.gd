extends Node
## Prints the difficulty picker's items exactly as the setup overlay builds them, for the
## original ladder and for the new one (dev tool, tests/ is not shipped).


func _ready() -> void:
	Assets.set_language("a")
	var modal: Node = load("res://scenes/title/offline_setup_modal.gd").new()
	add_child(modal)
	await get_tree().process_frame
	modal.call("open_for_game", "yugi")
	await get_tree().process_frame
	await get_tree().process_frame
	var items: Array = modal.get("_diff_items")
	print("PICKER items=%d" % items.size())
	var originals := 0
	var fresh := 0
	for i in items.size():
		var item: Dictionary = items[i]
		var id := str(item.get("id", ""))
		if id.begins_with("nl"):
			fresh += 1
		else:
			originals += 1
		print("  %2d  id=%-8s  %s" % [i, id, str(item.get("label", ""))])
	print("PICKER originals=%d new=%d" % [originals, fresh])
	var fails := 0
	if fresh != 8:
		fails += 1
		print("FAIL new-ladder entries=%d want 8" % fresh)
	if originals != 5:
		fails += 1
		print("FAIL original entries=%d want 5" % originals)
	print("PICKER done fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
