extends Node
## Cell: the duel menu on a pack that HAS its menu base art. The guards for an incomplete pack
## must not turn into "never draw the panel": with the art present the back row and the level
## strip both have to be there, or the guard has hidden a working screen instead of a broken one.
##
##   xvfb-run -a godot --path game res://tests/layout_menu_base_present_cell.tscn -- --data=/tmp/pdata2

var _fails := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	Assets.set_language("e")
	Assets.lang = "e"
	get_window().size = Vector2i(800, 600)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata2")
	Paths.data_dir = data
	print("PACK data=%s" % data)
	var title: Node = load("res://scenes/title/title_screen.gd").new("yugi", "duel")
	add_child(title)
	await _frames(8)
	title.set("_phase", "menu")
	(title.get("_menu_root") as Node2D).visible = true
	title.call("_open_menu", "duel")
	await _frames(6)
	var base1: Texture2D = (title.get("_menus")["duel"] as Dictionary)["base"]
	var back: Node2D = title.get("_back_row")
	var strip: Node2D = title.get("_level_strip")
	print("PRESENT base_null=%s back_visible=%s strip_visible=%s back_rect=%s" % [
			str(base1 == null), str(back.visible), str(strip.visible), str(back.call("rect"))])
	_check(base1 != null, "the pack has its duel menu base art")
	_check(back.visible, "the back row is shown when the pack has the base art")
	_check(strip.visible, "the level strip is drawn when the pack has the base art")
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
