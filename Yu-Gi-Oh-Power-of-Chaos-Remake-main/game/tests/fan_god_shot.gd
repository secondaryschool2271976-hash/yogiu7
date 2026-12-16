extends Node
## One fan god's face, drawn by the real card list: opens the client's card list with the real pack,
## selects the id asked for and screenshots the viewport, so "the row loads" is not mistaken for
## "the face draws".
##   xvfb-run -a godot --path game res://tests/fan_god_shot.tscn -- --data=DIR --card=3990 --out=/tmp/fg --tag=ra
var _out := "/tmp/fg"
var _tag := "shot"
var _card := 0
var _size := Vector2i(800, 600)

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_out = _arg("out", _out)
	_tag = _arg("tag", _tag)
	_card = int(_arg("card", "0"))
	Assets.lang = "a"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	Game.open_card_list("yugi")
	var list: Node = null
	for i in 120:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_rebuild") and n.has_method("_set_page"):
				list = n
				break
		if list != null:
			break
	if list == null:
		printerr("!! FAN_GOD list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	Assets.lang = "a"
	var by_index: Dictionary = list.get("_by_index")
	var idx := -1
	for k in by_index:
		var row: Dictionary = by_index[k]
		if int(row.get("internal_id", -1)) == _card:
			idx = int(k)
			break
	if idx < 0:
		printerr("!! FAN_GOD card ", _card, " is not in the list")
		get_tree().quit(1)
		return
	list.set("_detail_card", idx)
	list.set("_shown_card", -1)
	list.call("_update_detail")
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s.png" % [_out, _tag]
	img.save_png(path)
	print("FAN_GOD card=%d index=%d image=%s saved=%s" % [_card, idx, str((by_index[idx] as Dictionary).get("image", "?")), path])
	get_tree().quit(0)
