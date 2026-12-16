extends Node
## Probe: opens the card-NAME picker and reports whether given ids are in its list.
## Usage: --lang=a|s|e --ids=1250,1251,1257,1258 --out=/path.png
##
## Exists because "the card is in the picker" is a claim a code read cannot make. The picker skips
## any card whose label comes out empty, so a card can be missing from it while the card list, the
## deck editor and the search all show it. 1250, 1251, 1257 and 1258 shipped with names.eng empty
## in the pack and were absent from here for that reason.
func _ready() -> void:
	var lang := "e"
	var ids := "1250,1251,1257,1258"
	var out := "/tmp/w/probe/pk_name.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="): lang = a.substr(7)
		if a.begins_with("--ids="): ids = a.substr(6)
		if a.begins_with("--out="): out = a.substr(6)
	Assets.lang = lang
	var pk: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	pk.call("setup", "name", "", func(v: int) -> void: print("DONE ", v))
	add_child(pk)
	for i in 6: await get_tree().process_frame
	var items: Variant = pk.get("_items")
	var have := {}
	if items is Array:
		for it: Variant in items:
			if it is Dictionary:
				have[int(it.get("id", 0))] = str(it.get("label", ""))
	print("ITEMS ", have.size())
	var missing: Array[int] = []
	for s in ids.split(",", false):
		var cid := int(s)
		if have.has(cid):
			print("IN LIST %d %s" % [cid, have[cid]])
		else:
			missing.append(cid)
	print("MISSING ", str(missing))
	get_viewport().get_texture().get_image().save_png(out)
	print("SAVED ", out)
	get_tree().quit()
