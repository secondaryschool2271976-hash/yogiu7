extends Node
## The challenge toast is answerable on top of a running duel: the pointer above the duel asks the
## toast before it takes the touch, the duel ignores a click that landed on the toast, and a challenge
## that arrives during an OFFLINE duel is shown instead of being declined for the player.
## Run: godot --headless --path game res://tests/launcher/challenge_toast_reach_cell.tscn
##
## WHAT THIS DOES NOT PROVE: a real duel on screen. The duel scenes do not compile in this sandbox -
## preload of scenes/duel/cursor_wave.gdshader fails under the dummy driver and under xvfb+opengl3,
## which cascades through duel_presentation, duel_cursor_visual, replay_viewer and normal_duel - so the
## arm that needs a live duel is handed to ship as steps, not asserted here. What is asserted is the
## real MobilePointer taking a touch and the real toast answering it.
##
## THE SAME FAILURE, MEASURED (2026-12-14, PC lane). Read it as a COMPILE-CONTEXT failure, not a missing
## file and not a renderer problem. In one process, in a fully imported project, load() of
## res://assets/duel_emotes/thumbnails.png returned a CompressedTexture2D and load() of
## res://scenes/duel/cursor_wave.gdshader returned a Shader, while the compiler printed "Could not
## preload resource file" for both and cascaded through the same chain. It also fails under xvfb with a
## real display, so the dummy driver is not the variable. WHERE IT BITES: any --script run against a
## shipped pack. tools/build_windows.py verifies the Windows exe with
## `--headless --main-pack <exe> --script <probe>`, and that command reproduces the whole family from a
## valid pack - which is how the Windows build has failed since 2026-12-13, when duel_emotes.gd
## (830f3d43, bdd121a7) put `const THUMBNAILS := preload("res://assets/duel_emotes/thumbnails.png")` at
## the top of a script this chain reaches.
## WHAT IS NOT THE CAUSE, measured so nobody spends a night on it: the snapshot used to drop 75 of the
## 106 .import descriptors (prepare() shipped thumbnails.png without its .import; closed at 60997485),
## yet a `--headless --editor --import --quit` pass regenerates every one of them, and the export produces
## a clean 201 MB exe with no import at all, with a full import, and with an import killed at 8 s. The
## pack carries assets/duel_emotes/thumbnails.png.import and its .ctex, and boots headless with zero
## script errors. The png is real: 160,625 bytes, valid IHDR/IDAT/IEND.

var _failures := 0
var _invite_emissions := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _on_invite_received(_a: String, _b: String, _c: String, _d: String, _e: String) -> void:
	_invite_emissions += 1


func _ready() -> void:
	_run.call_deferred()


func _show() -> void:
	Online._show_global_invite_toast("peer-1", "Peer One", "123456", "yugi", "competitive")


func _run() -> void:
	Online.play_online_this_session = true
	Online._build_global_invite_toast()
	_check("the toast layer exists", is_instance_valid(Online._global_invite_panel))
	_show()
	_check("the toast is on screen", Online._global_invite_panel.visible)
	var acc: Rect2 = Online._global_invite_accept_btn.get_global_rect()
	var dec: Rect2 = Online._global_invite_decline_btn.get_global_rect()
	_check("the toast covers its own accept button", Online.invite_toast_covers(acc.get_center()), str(acc))
	_check("the toast covers its own decline button", Online.invite_toast_covers(dec.get_center()), str(dec))
	_check("the toast does not cover a point outside it",
			not Online.invite_toast_covers(Vector2(acc.position.x - 200.0, acc.position.y)), str(acc))

	# The duel's pointer, the real one, takes every touch. A touch on Accept must reach the toast.
	var pointer: CanvasLayer = load("res://core/mobile_pointer.gd").new()
	add_child(pointer)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = acc.get_center()
	var covered_before: bool = Online.invite_toast_covers(touch.position)
	pointer._input(touch)
	_check("the touch was on the toast to begin with", covered_before, str(touch.position))
	_check("a touch on Accept reaches the toast through the duel pointer",
			Online._global_invite_data.is_empty(), str(Online._global_invite_data))
	_check("the toast closes after the touch", not Online._global_invite_panel.visible)

	# A touch on Decline is the toast's too, and it does not leave the toast standing.
	_show()
	touch.position = dec.get_center()
	pointer._input(touch)
	_check("a touch on Decline reaches the toast through the duel pointer",
			Online._global_invite_data.is_empty(), str(Online._global_invite_data))

	# A touch that misses the toast is not the toast's: the duel keeps it.
	_show()
	touch.position = Vector2(4.0, 4.0)
	pointer._input(touch)
	_check("a touch that misses the toast leaves the challenge up",
			not Online._global_invite_data.is_empty(), str(Online._global_invite_data))
	_check("a touch that misses the toast is not claimed by it",
			not Online.invite_toast_touch(Vector2(4.0, 4.0), true))

	# The branch itself: offline duel -> shown; online match -> refused.
	Online.duel_invite_received.connect(_on_invite_received)
	Online.hide_global_invite_toast()
	Online.force_online_match_for_tests = true
	Online._on_ws_message(JSON.stringify({
		"type": "duel_invite", "fromId": "peer-1", "fromName": "Peer One",
		"roomCode": "123456", "game": "yugi", "pool": "competitive"
	}))
	_check("a challenge during an ONLINE match is still refused", _invite_emissions == 0, str(_invite_emissions))
	_check("and no toast is put up for it", Online._global_invite_data.is_empty(), str(Online._global_invite_data))
	Online.force_online_match_for_tests = false
	Online._on_ws_message(JSON.stringify({
		"type": "duel_invite", "fromId": "peer-1", "fromName": "Peer One",
		"roomCode": "123456", "game": "yugi", "pool": "competitive"
	}))
	_check("a challenge with no online match is shown, not declined", _invite_emissions == 1, str(_invite_emissions))
	_check("the toast carries it", not Online._global_invite_data.is_empty(), str(Online._global_invite_data))
	Online.duel_invite_received.disconnect(_on_invite_received)

	# With no offline duel running there is nothing to pause, so the pause helper stays out of the way.
	_check("no duel means nothing is paused", not Online.pause_offline_duel_for_online())

	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
