extends Node
## PIXEL ARM for the phone's Tribute hint: boots the REAL normal_duel, mounts the REAL mobile_pointer,
## puts the engine at the Tribute state named by $TSTATE, calls the real _update_tribute_hint() and
## captures the frame to $TOUT.
##
##     TSTATE=96 TOUT=/tmp/hint.png xvfb-run -a -s "-screen 0 1280x800x24" <godot 4.7> \
##         --path game --resolution 1280x800 res://tests/tribute_hint_shot.tscn -- --data=<root>
##
## THE STATE IS INJECTED, NOT REACHED BY TAPPING. This measures what the player is TOLD when the machine
## is at that state; it does not measure that a player can get there. Reaching it by hand is the engine
## half, measured separately in the harness (PICK 0 st 3 -> 4, PICK 1 st 4 -> 6, PICK 2 st 6 -> 96 -> 97).
##
## Measured 2026-12-18, both ways, at TSTATE=96:
##   pre-fix core/mobile_pointer.gd (4d9dfaf2): hint_visible=false text=[] - nothing on screen
##   with 4424905b:                            hint_visible=true text=[Select third Tribute]
##   TSTATE=5 on the same rig:                 "Select second Tribute", unchanged by that commit
## The frame also shows the Cancel button at the top right during the same wait, which is the pixel
## evidence that these states are not exitless on a phone.
var scene: Node
var ptr: Node
func _ready() -> void:
	scene = load("res://scenes/duel/normal_duel.gd").new("yugi")
	add_child(scene)
	for i in 240:
		await get_tree().process_frame
		if scene.get("_duel") != null: break
	var d = scene.get("_duel")
	Game._screen = scene
	ptr = load("res://core/mobile_pointer.gd").new()
	scene.add_child(ptr)
	await get_tree().process_frame
	print("SHOT duel=", d != null, " ptr=", ptr != null, " active=", PlatformInput._normal_duel_active())
	if d == null: get_tree().quit(); return
	var st := OS.get_environment("TSTATE")
	d.m.set_u8(0xa1340d, st.to_int() if st != "" else 0x60)
	d.m.set_u32(0xa13408, 2)
	d.dialog_open = {}
	ptr._update_tribute_hint()
	print("SHOT hint_visible=", ptr._tribute_hint.visible, " text=[", ptr._tribute_hint.text, "]")
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("TOUT"))
	print("SHOT saved ", OS.get_environment("TOUT"))
	get_tree().quit()
