extends Node
## Cell: THE PATCH NOTICE IS A MODAL THE GAME CANNOT SEE.
##
## SITE UNDER TEST: Game.has_active_root_dialog() (autoload/game.gd:330-360), the one gate every
## hand-rolled hit test in the game asks before it takes a press: normal_duel.gd:1191-1193 returns
## from _input on it, mobile_pointer.gd asks it at :120, :127, :161, :363, :476, :611, :929, :1089
## and :1273, and it is what makes the touch layer hand an event to the root viewport instead of
## the duel's (:119-131).
##
## THE DEFECT THIS CELL PINS: the patch notice (scenes/launcher/update_dialog.gd) is a full-rect
## Control with mouse_filter = MOUSE_FILTER_STOP, parented onto a CanvasLayer at layer 200 on
## get_tree().root by autoload/patch_boot.gd:171-193. It is not one of the dialogs the gate lists,
## and it is not an embedded subwindow, so the gate says "nothing is up" while the notice covers
## the screen. PatchBoot.patch_notice_visible() (autoload/patch_boot.gd:218) is the accessor written
## for exactly this question and it has one definition and zero call sites in this tree.
##
## WHAT IT ASSERTS, on a real duel (Game.open_normal_duel, the scene a player gets) with the real
## notice node built the way patch_boot builds it:
##   A. the accessor answers true while the notice is visible, and the gate must agree with it;
##   B. a press delivered to the duel scene's own input entry while the notice is up leaves the
##      scene's press bits at 0 - the duel does not take the player's tap;
##   C. CONTROL, same press with the notice hidden: the bits become 0x200. A cell whose control
##      cannot move is not measuring the gate, it is measuring the press.
##
## RUN (a display is required: the notice is a Control and the duel draws)
##   xvfb-run -a <godot> --path game res://tests/patch_notice_over_duel_cell.tscn -- \
##       --data=<data dir> [--shots=<dir>]
## Exit 1 on any failure, 2 when the data pack is missing.

const DIALOG_SCRIPT := "res://scenes/launcher/update_dialog.gd"
const LAYER := 200

var _fails := 0
var _checks := 0
var _shots := "/tmp"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("   PASS %s" % what)
	else:
		_fails += 1
		print("   FAIL %s" % what)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		print("   (no image, the display gave nothing)")
		return
	var path := _shots.path_join(name)
	img.save_png(path)
	print("SHOT %s" % path)


## The same construction patch_boot._begin_update uses: a CanvasLayer at DIALOG_LAYER on the root,
## the dialog inside it, hidden until there is something to say.
func _notice() -> Dictionary:
	var dlg: Control = load(DIALOG_SCRIPT).new()
	dlg.visible = false
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	get_tree().root.add_child(layer)
	layer.add_child(dlg)
	return {"layer": layer, "dlg": dlg}


func _press(scene: Node, at: Vector2) -> void:
	scene.set("_press_bits", 0)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = at
	scene._input(ev)


func _run() -> void:
	await get_tree().process_frame
	_shots = _arg("shots", _shots)
	DirAccess.make_dir_recursive_absolute(_shots)
	var dlg_path := Paths.data_dir.path_join("common/db/dlg_eng.json")
	if not FileAccess.file_exists(dlg_path):
		print("CHECK REFUSED no data pack: %s is not there. Pass --data=DIR." % dlg_path)
		get_tree().quit(2)
		return

	Game.open_normal_duel("yugi")
	var scene: Node = null
	for i in 300:
		await get_tree().process_frame
		var scr := Game._screen
		if scr != null and "_duel" in scr and scr.get("_duel") != null and not scr.get("_finished"):
			scene = scr
			break
	if scene == null:
		print("CHECK FAIL the duel never came up, nothing below is measured")
		get_tree().quit(1)
		return
	print("DUEL up script=%s" % scene.get_script().resource_path)
	print("GATE before any notice = %s (accessor %s)" % [str(Game.has_active_root_dialog()), str(PatchBoot.patch_notice_visible())])
	_check(not Game.has_active_root_dialog(), "control: with no notice up the gate says the screen is free")

	var made := _notice()
	var dlg: Control = made["dlg"]
	var layer: CanvasLayer = made["layer"]
	# The accessor answers about PatchBoot's OWN notice reference (autoload/patch_boot.gd:218 reads
	# `_dialog`), so the cell hands it the node it just built the way _begin_update would. Without
	# this the cell would ask the accessor about a dialog it does not know, which is a different
	# question from the one the gate has to answer in play.
	PatchBoot.set("_dialog", dlg)
	PatchBoot.set("_dialog_layer", layer)
	await _frames(2)
	# The notice the player photographed: headline, one line of notes, a real total, zero bytes.
	dlg.present("تحديث جاهز للتنزيل — 7.0 ميجا", "كرت رفع المستوى بقى يرفع التنين المسلح للمستوى الصح.", 7363596, 0)
	dlg.visible = true
	await _frames(6)
	print("NOTICE visible=%s accessor=%s gate=%s layer=%d" % [str(dlg.visible), str(PatchBoot.patch_notice_visible()), str(Game.has_active_root_dialog()), layer.layer])
	await _shot("notice_over_duel.png")

	# A. The accessor and the gate must agree. This is the claim.
	_check(PatchBoot.patch_notice_visible(), "the accessor answers true while the notice is up")
	_check(Game.has_active_root_dialog(), "CLAIM: the gate says a modal is up while the patch notice is visible")

	# B. The consequence, measured on the duel's own input entry.
	_press(scene, Vector2(400.0, 300.0))
	var bits_up: int = int(scene.get("_press_bits"))
	print("PRESS with the notice up -> _press_bits=%d (0x%x)" % [bits_up, bits_up])
	_check(bits_up == 0, "CLAIM: the duel takes no press while the patch notice is up")

	# C. Control: the same press, the notice hidden.
	dlg.visible = false
	await _frames(2)
	print("GATE with the notice hidden = %s" % str(Game.has_active_root_dialog()))
	_press(scene, Vector2(400.0, 300.0))
	var bits_down: int = int(scene.get("_press_bits"))
	print("PRESS with the notice hidden -> _press_bits=%d (0x%x)" % [bits_down, bits_down])
	_check(bits_down == 0x200, "CONTROL: with the notice hidden the same press reaches the duel (0x200)")

	# D. The fix must not trap the player: the gate is the game's own hit-test switch, and the
	# notice is a Control that the GUI draws and hit-tests on its own. With the gate on, the notice
	# and its only button are still there and still enabled, and the touch layer now routes to the
	# ROOT viewport (mobile_pointer.gd:119-131), which is the viewport the notice lives in - before
	# the fix a touch was transformed into the duel's coordinates instead.
	dlg.visible = true
	await _frames(2)
	var btn: Button = dlg.get("_skip")
	print("WAY OUT notice visible=%s skip_visible=%s skip_disabled=%s" % [str(dlg.visible), str(btn.visible), str(btn.disabled)])
	_check(dlg.visible and btn.visible and not btn.disabled, "the notice and its button are still there with the gate on")
	layer.queue_free()
	await _frames(2)
	print("TRAILER patch_notice_over_duel_cell checks=%d fails=%d" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
