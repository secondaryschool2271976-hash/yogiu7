extends Node
## Cell: the match-mode screen keeps the level counter when only a difficulty tier is set.
##
## The tier already has its own band on that screen (الصعوبة · <tier>), and the strip used to
## replace the counter with the chosen-deck marker whenever a tier was set, so the level vanished
## from the match menu. The board badge keeps the marker: a tier still credits no progress.
##
## Everything here is read through the screen's own level_line(), which exists on both trees, so
## this cell runs red on the tree before the fix and green after it.
##
##   A (control) auto, no deck picked: the screen line is the counter, no marker in it.
##   B (defecto) tier set: the screen line is still the counter, not the marker.
##   C (control) tier set: the board badge still carries the marker (unchanged behaviour).
##   D (defecto) the band still reads the tier at the same time, so both show at once.
##   E (control) a deck actually picked in the setup still replaces the ladder on this screen.
##   F (control) back to auto: the counter, unchanged from A.
##   G (API) the strip exposes mode_screen_line() and it agrees with the screen.
##
##   xvfb-run -a godot --path game res://tests/level_line_with_tier_cell.tscn -- --storage=/tmp/poc7
## Sale con 1 si alguna comprobacion falla.

var _fails := 0
var _shots := "/tmp/lvlcell"
var _done := false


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


func _marker_text() -> String:
	if Assets.lang == "a":
		return "مجموعة مختارة"
	if Assets.lang == "s":
		return "Mazo elegido"
	return "Chosen deck"


func _ladder_deck() -> String:
	if NewLadder.is_active("yugi"):
		var g := NewLadder.next_group("yugi")
		if not g.is_empty():
			return str(g["path"])
	else:
		var g2 := DuelLevel.next_group("yugi")
		if not g2.is_empty():
			return str(g2["deck"])
	return ""


func _ready() -> void:
	var size_arg := _arg("size", "800x600")
	var wh := size_arg.split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	Assets.set_language("a")
	Assets.lang = "a"
	_shots = _arg("shots", "/tmp/lvlcell")
	DirAccess.make_dir_recursive_absolute(_shots)
	# Watchdog: a script error stops the coroutine and the tree would sit there forever.
	_watchdog.call_deferred()
	_run.call_deferred()


func _watchdog() -> void:
	await get_tree().create_timer(45.0).timeout
	if not _done:
		print("CELL RESULT: FAIL (watchdog: the run never finished)")
		get_tree().quit(2)


func _run() -> void:
	await _frames(4)

	# Clean slate: no tier, no picked deck.
	LauncherSettings.set_offline_tier("yugi", "auto")
	LauncherSettings.set_offline_setup("yugi", "auto", "", "")
	await _frames(2)

	var strip: Node = load("res://scenes/title/duel_level_strip.gd").new()
	strip.set("game", "yugi")
	var ladder := str(strip.call("ladder_text"))
	var marker := _marker_text()
	print("LADDER ", ladder, " | MARKER ", marker)
	_check(ladder.begins_with("المستوى"), "the counter names the level (%s)" % ladder)

	var screen: Node2D = load("res://scenes/title/duel_mode_screen.gd").new()
	add_child(screen)
	screen.call("setup", "yugi")
	await _frames(4)

	# A: auto, nothing picked.
	var a_line := str(screen.call("level_line"))
	_check(a_line == ladder, "A auto: the screen line is the counter (%s)" % a_line)
	_check(a_line.find(marker) == -1, "A auto: no marker in the screen line")

	# B: a tier is set, the screen must keep the counter.
	LauncherSettings.set_offline_tier("yugi", "hard")
	screen.call("setup", "yugi")
	await _frames(4)
	var b_line := str(screen.call("level_line"))
	_check(b_line == ladder, "B tier set: the screen line is still the counter (%s)" % b_line)
	_check(b_line.find(marker) == -1, "B tier set: no marker in the screen line")

	# C: the board badge is not this cell's business and must not change.
	_check(str(strip.call("board_line")) == marker, "C tier set: the board badge still says the marker (%s)" % str(strip.call("board_line")))

	# D: both show at once.
	var band := str(screen.call("_tier_label"))
	var who := str(screen.call("_character_name"))
	_check(band == "صعب (محترف)", "D the band still reads the tier (%s)" % band)
	print("COMPOSED %s · %s   BAND الصعوبة · %s" % [who, b_line, band])
	var img := get_viewport().get_texture().get_image()
	var shot := "%s/mode_tier_level_%s.png" % [_shots, _arg("size", "800x600")]
	img.save_png(shot)
	print("SHOT ", shot)

	# G: the strip's own reader for this screen, when the tree has it.
	if strip.has_method("mode_screen_line"):
		var g_line := str(strip.call("mode_screen_line"))
		_check(g_line == ladder, "G strip mode_screen_line agrees with the screen (%s)" % g_line)
	else:
		_check(false, "G strip has no mode_screen_line (the screen falls back to the board badge's line)")

	# E: a deck actually picked replaces the ladder here too.
	var deck := _ladder_deck()
	_check(deck != "", "E found a real deck path to pick (%s)" % deck)
	LauncherSettings.set_offline_setup("yugi", "auto", deck, "")
	screen.call("setup", "yugi")
	await _frames(4)
	var e_line := str(screen.call("level_line"))
	_check(e_line == marker, "E picked deck: the screen line is the marker (%s)" % e_line)
	_check(str(strip.call("board_line")) == marker, "E picked deck: the board badge is the marker")

	# F: back to auto and no deck.
	LauncherSettings.set_offline_setup("yugi", "auto", "", "")
	LauncherSettings.set_offline_tier("yugi", "auto")
	screen.call("setup", "yugi")
	await _frames(4)
	var f_line := str(screen.call("level_line"))
	_check(f_line == ladder, "F auto again: the screen line is the counter (%s)" % f_line)

	_done = true
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
