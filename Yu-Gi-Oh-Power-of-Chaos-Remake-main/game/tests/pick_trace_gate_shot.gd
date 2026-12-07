extends Node
## Dev tool: prove the pick-trace overlay is off unless YGO_PICK_TRACE=1 asks for it.
## It opens a real duel, builds the real scenes/duel/duel_list_window.gd and calls its own
## _trace_show() - the function that drew the yellow line - then photographs the duel. It then
## opens the real launcher (the deck screen) and photographs that too: the label is parented to a
## CanvasLayer on the tree root, so when the gate is open the line follows onto the deck screen
## exactly as it did in the build he photographed.
## It reads back whether the label exists, so a shot with no line cannot be a shot from a run that
## never drew one.
##   godot --path game res://tests/pick_trace_gate_shot.tscn -- --data=... --shots=/tmp/gate --game=yugi --size=800x600

const LINE := "pick mode=1 slot=0 row_now=0 press_row=0 press_slot=0 press_card=68 press_len=1 index=0 card_at_index=68 list=n=1 ids=[68] press[none] closing=false drag=false idle=true"

var _shots := "/tmp/gate"
var _game := "yugi"
var _size := ""
var _wait := 60


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# open_normal_duel replaces the current scene, which would free a probe parented to it.
	var p := get_parent()
	if p != null:
		p.remove_child(self)
	get_tree().root.add_child(self)
	_shots = _arg("shots", "/tmp/gate")
	_game = _arg("game", "yugi")
	_size = _arg("size", "")
	_wait = int(_arg("wait", "60"))
	DirAccess.make_dir_recursive_absolute(_shots)
	if _size != "":
		var parts := _size.split("x")
		var sz := Vector2i(int(parts[0]), int(parts[1]))
		DisplayServer.window_set_size(sz)
		get_tree().root.size = sz
	print("GATE env=%s flag=%s" % [OS.get_environment("YGO_PICK_TRACE"), str("--pick-trace" in OS.get_cmdline_args() or "--pick-trace" in OS.get_cmdline_user_args())])
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shots, name]
	img.save_png(path)
	print("SHOT ", path, " ", str(img.get_size()))


func _find_by_method(n: Node, method: String) -> Node:
	if n.has_method(method):
		return n
	for c in n.get_children():
		var f := _find_by_method(c, method)
		if f != null:
			return f
	return null


## The overlay is a static handle on CustomDuelOps; null means nothing was ever built.
func _label_state() -> String:
	var lbl: Variant = CustomDuelOps.pick_trace_label
	if lbl == null:
		return "none"
	if not is_instance_valid(lbl):
		return "freed"
	return "visible=%s text=%s" % [str(lbl.visible), str(lbl.text).substr(0, 48)]


func _run() -> void:
	Game.open_normal_duel(_game)
	await _frames(_wait)
	var duel := _find_by_method(get_tree().root, "_set_preview")
	print("DUEL found=", str(duel != null))
	if duel == null:
		get_tree().quit(1)
		return
	var lw: Node = load("res://scenes/duel/duel_list_window.gd").new()
	add_child(lw)
	lw.call("_trace_show", LINE)
	await _frames(4)
	print("LABEL after duel call: ", _label_state())
	await _shot("duel")
	Game.open_launcher()
	await _frames(_wait)
	print("LABEL on deck screen: ", _label_state())
	await _shot("deck")
	get_tree().quit(0)
