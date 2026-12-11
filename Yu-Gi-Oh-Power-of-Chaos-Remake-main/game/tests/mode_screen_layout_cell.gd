extends Node
## Cell: the match-mode screen's block fits its panel at every duelist and at the phone's canvas.
##
## His screenshot (anchor 74724628, build 128, Joey, 2340x1080) showed the level line and the
## difficulty band sitting on the panel's top edge, the four rows far taller than the panel,
## رجوع clipped at the bottom and the panel's frame cut at the sides. Two causes, both Joey only:
## the panel cut took band 1 of five (MATCH DUEL) and left the baked "DUELIST LV." bar in place, and
## the glow strip was never cut at all, so the rows were 62.5 px on a 200 px panel and spilled 50 px
## past its bottom edge. It read the same at 800x600: the aspect was never the trigger.
##
## Each arm builds the real screen, reads the rects it draws with, and asserts the block holds.
## Two canvases: the design box (800x600, stretch aspect keep) and his phone (2340x1080, stretch
## aspect expand, so the canvas is 1300x600).
##
## The header band carries both of his lines - the duelist's level and the difficulty - inside the
## panel, so nothing floats over the art above it. The assertions here are that both lines and both
## baselines are inside the panel rect and inside the band, that the band is tall enough for the two
## of them, and that the rows start under it.
##
##   xvfb-run -a godot --path game res://tests/mode_screen_layout_cell.tscn -- --storage=/tmp/poc15
## Sale con 1 si alguna comprobacion falla.

var _fails := 0
var _done := false
var _shots := "/tmp/modelayout"

const DUELISTS := ["yugi", "kaiba", "joey"]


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
	_shots = _arg("shots", _shots)
	DirAccess.make_dir_recursive_absolute(_shots)
	Assets.set_language("a")
	Assets.lang = "a"
	_watchdog.call_deferred()
	_run.call_deferred()


func _watchdog() -> void:
	await get_tree().create_timer(90.0).timeout
	if not _done:
		print("CELL RESULT: FAIL (watchdog: the run never finished)")
		get_tree().quit(2)


func _set_canvas(mode: String) -> void:
	var root := get_tree().root
	if mode == "phone":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		get_window().size = Vector2i(2340, 1080)
	else:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		get_window().size = Vector2i(800, 600)


func _run() -> void:
	await _frames(4)
	for mode in ["design", "phone"]:
		_set_canvas(mode)
		await _frames(4)
		var canvas: Vector2 = get_viewport().get_visible_rect().size
		print("CANVAS %s = %s" % [mode, str(canvas)])
		for g in DUELISTS:
			var screen: Node2D = load("res://scenes/title/duel_mode_screen.gd").new()
			add_child(screen)
			screen.call("setup", g)
			await _frames(3)
			var tag := "%s/%s" % [g, mode]
			var panel: Rect2 = screen.call("_base_rect")
			var band: Rect2 = screen.call("_band_rect")
			var back: Rect2 = screen.call("_back_rect")
			var rows: Array = screen.get("_rows")
			var row_h: float = screen.call("_row_height")
			var row0: Rect2 = screen.call("_row_rect", 0)
			var rowl: Rect2 = screen.call("_row_rect", rows.size() - 1)
			print("BLOCK %s panel=%s row_h=%.2f row0=%s rowl=%s band=%s back=%s" % [
					tag, str(panel), row_h, str(row0), str(rowl), str(band), str(back)])

			# Control: the block is the four rows of this duelist, so the rest can mean something.
			_check(rows.size() == 4, "%s control: four rows on the panel (%d)" % [tag, rows.size()])
			# The panel's own frame stays visible above the first row.
			_check(row0.position.y >= panel.position.y + 0.5,
					"%s the first row starts inside the panel, not on its top edge (row0.y=%.2f panel.y=%.2f)" % [tag, row0.position.y, panel.position.y])
			# No row may run past the panel's bottom edge. Yugi's and Kaiba's art carry a footer
			# band under the last row (33 px and 22 px), so they end above it; Joey's cut panel has
			# no footer and its rows have to fill it to the edge.
			var spill := rowl.position.y + rowl.size.y - (panel.position.y + panel.size.y)
			_check(spill <= 1.5,
					"%s no row runs past the panel's bottom edge (spill=%.2f)" % [tag, spill])
			if g == "joey":
				_check(spill >= -1.5,
						"%s joey's rows fill the cut panel to its bottom edge (spill=%.2f)" % [tag, spill])
			# The header band lives inside the panel, not over the art above it.
			_check(band.position.y >= panel.position.y - 0.5
					and band.position.y + band.size.y <= panel.position.y + panel.size.y + 0.5,
					"%s the header band is inside the panel (band=%.2f..%.2f panel=%.2f..%.2f)" % [tag, band.position.y, band.position.y + band.size.y, panel.position.y, panel.position.y + panel.size.y])
			# The rows start under it.
			_check(row0.position.y >= band.position.y + band.size.y - 0.5,
					"%s the rows start under the header band (row0.y=%.2f band.bottom=%.2f)" % [tag, row0.position.y, band.position.y + band.size.y])
			# Both of his lines are drawn in it, and both fit: the band is tall enough for the two of
			# them and wide enough for the longer one.
			var fnt: Font = Assets.ui_font(700)
			var lines: Array = screen.call("header_lines")
			var bases: Array = screen.call("header_baselines")
			_check(lines.size() == 2 and str(lines[0]) != "" and str(lines[1]) != "",
					"%s control: the header has two lines (%s | %s)" % [tag, str(lines[0]), str(lines[1])])
			_check(str(lines[0]).find("المستوى") != -1 and str(lines[1]).find("الصعوبة") != -1,
					"%s the header carries the level line and the difficulty line" % tag)
			_check(band.size.y >= fnt.get_height(14) + fnt.get_height(12),
					"%s the band is tall enough for both lines (band.h=%.2f needs %.2f)" % [tag, band.size.y, fnt.get_height(14) + fnt.get_height(12)])
			var fits := true
			for k in 2:
				var sz := 14 if k == 0 else 12
				var w := fnt.get_string_size(str(lines[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
				if w > band.size.x:
					fits = false
			_check(fits, "%s both lines fit the band's width (band.w=%.2f)" % [tag, band.size.x])
			var inside := bases.size() == 2
			for k in bases.size():
				var by := float(bases[k])
				if by < band.position.y or by > band.position.y + band.size.y:
					inside = false
			_check(inside, "%s both baselines are inside the band (%s)" % [tag, str(bases)])
			# رجوع is below the panel, clear of it, and not clipped by the bottom of the canvas.
			_check(back.position.y >= panel.position.y + panel.size.y + 2.0,
					"%s رجوع starts below the panel (back.y=%.2f panel.bottom=%.2f)" % [tag, back.position.y, panel.position.y + panel.size.y])
			_check(back.position.y + back.size.y <= canvas.y - 4.0,
					"%s رجوع is not clipped by the bottom edge (back.bottom=%.2f canvas.h=%.2f)" % [tag, back.position.y + back.size.y, canvas.y])
			# Nothing the rows or the band draw crosses رجوع.
			var hits_back := false
			for i in rows.size():
				if (screen.call("_row_rect", i) as Rect2).intersects(back):
					hits_back = true
			_check(not hits_back and not band.intersects(back),
					"%s no row and no band reaches رجوع" % tag)
			# The whole block is inside the canvas width.
			_check(panel.position.x >= 0.0 and panel.position.x + panel.size.x <= canvas.x + 0.5,
					"%s the panel fits the canvas width (panel=%.2f..%.2f canvas.w=%.2f)" % [tag, panel.position.x, panel.position.x + panel.size.x, canvas.x])
			# The rows stay on the panel's sides. Kaiba's glow strip is 3 px wider than his panel art
			# in the original layout, so the tolerance is that overhang, not a moved gate.
			var left := panel.position.x - row0.position.x
			var right := (row0.position.x + row0.size.x) - (panel.position.x + panel.size.x)
			_check(left <= 4.0 and right <= 4.0,
					"%s the rows stay on the panel's sides (overhang l=%.2f r=%.2f)" % [tag, left, right])
			# And the level line itself is not empty (control against a vacuous geometry pass).
			var line := str(screen.call("level_line"))
			_check(line.find("المستوى") != -1, "%s control: the level line still reads (%s)" % [tag, line])

			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/%s_%s.png" % [_shots, g, mode])
			screen.queue_free()
			await _frames(3)

	_done = true
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
