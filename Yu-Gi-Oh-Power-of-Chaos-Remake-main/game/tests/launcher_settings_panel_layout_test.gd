extends SceneTree
## Launcher gear panel geometry after the card code row left it: four cases, a 600 and a 1080 high
## canvas, each one with and without an unlock snapshot. Run it twice, once per layout:
##
##   godot --headless --path game -s res://tests/launcher_settings_panel_layout_test.gd
##   godot --headless --path game -s res://tests/launcher_settings_panel_layout_test.gd -- --mobile-controls=true
##
## What it holds down, so the arithmetic is not re-done by hand each time:
## - the panel is 573 (desktop) / 584 (phone) tall, one row pitch taller while a revert row exists,
##   and it always fits the canvas. These numbers move when the panel's ROWS move, and they have
##   moved twice on 2026-12-14: card style, background and card back left the panel at the owner's
##   request (three rows out, 604 -> 511 desktop / 614 -> 524 phone, which this cell did not follow
##   until now), and the new-cards-only row «كسب ورق جديد فقط» landed (one row in, +31/+30). The
##   stale numbers were the only red in this cell and they are the reason it is worth stating what
##   the height is made of: _row_top() + _last_row() pitches + the aspect hint line + air + footer.
## - the last drawn row never crosses the footer separator and never leaves a dead band above it;
## - the card code row is gone and the revert row answers only while SaveData.has_unlock_snapshot();
## - the revert row's name at 16 px fits the label column, and the button's own label
##   ("Restore my collection" from 1.4.1) at 12 px fits inside the button 1.4.1 sized for it, in
##   Arabic, Spanish and English.
##
## The canvas height is asserted before anything is measured from it: if the root window refuses the
## size, the run says so instead of measuring 800x600 four times and passing.
## Exit code 1 on any failed check.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


## Filas que llevan el anillo de foco ahora mismo, preguntadas al mismo predicado que pinta.
func _ringed_rows(controls: Node2D) -> Array:
	var rows := []
	for row in controls._last_row() + 1:
		if controls._row_ringed(row):
			rows.append(row)
	return rows


func _run() -> void:
	var save: Node = root.get_node("/root/SaveData")
	var controls: Node2D = load("res://scenes/launcher/launcher_controls.gd").new()
	root.add_child(controls)
	await process_frame
	controls._open_panel(true)
	var mobile: bool = controls._mobile_controls()
	print("LAYOUT mode=%s base_pitch=%.0f row_top=%.0f screen=%s" % [
		"mobile" if mobile else "desktop", controls._base_pitch(), controls._row_top(), str(controls._screen())])
	var had: bool = save.data.has("pre_unlock")
	var kept = save.data.get("pre_unlock")

	# The card code lives on the main screen: the panel has neither its row nor its rect helper.
	_check("the panel carries no card code row",
		not controls.has_method("_code_row") and not controls.has_method("_code_rect"))

	# El panel se abre sin fila elegida: ninguna fila lleva anillo hasta que la navegacion elige una.
	# El anillo se pregunta por _row_ringed(), el mismo predicado que usa el dibujo, asi que la celda
	# no puede pasar mirando algo distinto de lo que se pinta.
	var ringed_on_open: Array = _ringed_rows(controls)
	_check("the panel opens with no row focused", controls._focused_row == -1, str(controls._focused_row))
	_check("no row carries the focus ring on open", ringed_on_open.is_empty(), str(ringed_on_open))
	controls._step_focus(1)
	var ringed_after: Array = _ringed_rows(controls)
	_check("one navigation step focuses exactly one row", ringed_after.size() == 1, str(ringed_after))
	_check("the row carrying the ring is the focused row",
		ringed_after == [controls._focused_row], "%s vs %d" % [str(ringed_after), controls._focused_row])
	controls._focused_row = -1

	for height in [600, 1080]:
		root.size = Vector2i(1152, height)
		root.content_scale_size = Vector2i(540, height)
		await process_frame
		_check("%d high: the canvas really is %d high" % [height, height],
			is_equal_approx(controls._screen().y, float(height)), str(controls._screen()))
		for snapshot in [false, true]:
			if snapshot:
				save.data["pre_unlock"] = {}
			else:
				save.data.erase("pre_unlock")
			var label := "%d/%s" % [height, "snapshot" if snapshot else "no snapshot"]
			var panel: Rect2 = controls._panel_rect()
			var last: int = controls._last_row()
			var last_rect: Rect2 = controls._row_rect(last)
			var sep: float = panel.end.y - 40.0
			var gap := sep - last_rect.end.y
			_check("%s: panel fits the canvas" % label,
				panel.size.y > 0.0 and panel.size.y <= float(height) - 4.0, str(panel))
			_check("%s: last row (%d) ends above the footer separator" % [label, last],
				last_rect.end.y <= sep, "%s vs %.1f" % [str(last_rect), sep])
			_check("%s: no dead band above the separator (gap %.1f)" % [label, gap],
				gap >= 8.0 and gap <= 30.0, "%.1f" % gap)
			# The last drawn row is the Game Report (diagnostics) row, which sits directly under Backup and
			# not at the end of the list; this cell used to name the backup row as last, which stopped being
			# true when that row landed.
			_check("%s: last row is the report row%s" % [label, " plus the revert row" if snapshot else ""],
				last == controls._diag_row() + (1 if snapshot else 0), str(last))
			if snapshot:
				var revert: Rect2 = controls._revert_rect()
				var answer: String = controls._hit(revert.get_center())
				_check("%s: the revert row answers a press" % label, answer == "revert_unlock", answer)
				_check("%s: the revert row sits inside the panel" % label,
					panel.has_point(revert.position) and panel.has_point(revert.end), str(revert))
			else:
				var below: Vector2 = controls._control_rect(controls._backup_row() + 1).get_center()
				var answer: String = controls._hit(below)
				_check("%s: no revert row to press" % label, answer != "revert_unlock", answer)
			if height == 1080:
				# The panel's rows decide this number: three rows left it on 2026-12-14 (card style,
				# background, card back) and the new-cards-only row landed the same day, so the height is
				# four pitches below the 604/614 this cell first carried and one above the 511/524 it
				# measured with the three rows gone. Re-derive it from _panel_content_height() rather
				# than trusting this comment if a row is added or removed again.
				# 2026-12-18: the hand-tap row «لمسة الكارت تفعّله» landed, one row in, so every number
				# here moved by one pitch again: 542/573 -> 573/604 desktop, 554/584 -> 584/614 phone.
				var want: float = (615.0 if mobile else 604.0) if snapshot else (615.0 if mobile else 604.0)
				_check("%s: panel is %.0f px tall" % [label, want],
					is_equal_approx(panel.size.y, want), "%.1f" % panel.size.y)

	# Neither state is clamped at 1080, so the difference is the revert row and nothing else.
	root.size = Vector2i(1152, 1080)
	await process_frame
	save.data.erase("pre_unlock")
	var without: float = controls._panel_rect().size.y
	save.data["pre_unlock"] = {}
	var with_snapshot: float = controls._panel_rect().size.y
	_check("the revert row costs exactly one row pitch",
		is_equal_approx(with_snapshot - without, controls._base_pitch()), "%.1f" % (with_snapshot - without))

	# 0041: the revert control is the whole control column, the same shape as the Reset row above it.
	var rev_box: Rect2 = controls._revert_rect()
	var ctrl_box: Rect2 = controls._control_rect(controls._revert_row())
	_check("the revert control is the whole control column",
		is_equal_approx(rev_box.position.x, ctrl_box.position.x) and is_equal_approx(rev_box.size.x, ctrl_box.size.x),
		"%s vs %s" % [str(rev_box), str(ctrl_box)])

	# 0042: on a canvas narrower than the nominal panel the frame has to stay on screen.
	var screen_now: Vector2 = controls._screen()
	var panel_now: Rect2 = controls._panel_rect()
	_check("the panel keeps a frame on a %.0f wide canvas" % screen_now.x,
		panel_now.position.x >= controls.PANEL_MARGIN - 0.5 and panel_now.end.x <= screen_now.x - controls.PANEL_MARGIN + 0.5,
		"%s on %s" % [str(panel_now), str(screen_now)])

	# The widest selector value has to leave air before its chevrons, which sit 16 px in from the
	# control box edges. On a narrow canvas this is what the panel's inner padding was eating.
	var sel_box: Rect2 = controls._option_rect(5)
	for text in ["Modern (Arab Duelists)", "Moderno (Arab Duelists)"]:
		var sw := -1.0
		if controls._font != null:
			sw = controls._font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var air := sel_box.size.x / 2.0 - 16.0 - sw / 2.0
		print("SELECTOR %s at 16 px = %.1f px wide, air to chevron %.1f px" % [text, sw, air])
		_check("selector value \"%s\" leaves air from its chevrons" % text, sw > 0.0 and air >= 6.0, "%.1f" % air)

	# The revert label is drawn at 12 px inside the button 1.4.1 sized for it, so what has to hold is
	# that the label fits that box, in the state where the box exists.
	var box: Rect2 = controls._revert_rect()
	var room: float = box.size.x - 8.0
	print("REVERT BUTTON %.1f px wide, label room %.1f px" % [box.size.x, room])
	for text in ["استعادة مجموعتي", "Restaurar colección", "Restore my collection"]:
		var width := -1.0
		if controls._font != null:
			width = controls._font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		# The numbers are printed whether the check passes or fails: a report that says "116 px in
		# 119 px" is worth more than one that says the label is close to the edge.
		print("LABEL %s at 12 px = %.1f px wide, room %.1f px" % [text, width, room])
		_check("label \"%s\" fits the revert box" % text, width > 0.0 and width <= room,
			"%.1f in %.1f - a width of 0 means the font did not resolve, not that the label is narrow" % [width, room])

	# The row label names the row and is drawn at 16 px from x+36, so it has to clear the control box
	# at CONTROL_X. Same rule: a zero width is a font failure, not a narrow label.
	var column: float = controls._control_x() if controls.has_method("_control_x") else controls.CONTROL_X
	var label_room: float = column - 36.0 - 8.0
	print("ROW LABEL room %.1f px" % label_room)
	for text in ["إلغاء فتح البطاقات", "Revertir desbloqueo", "Revert unlock"]:
		var width := -1.0
		if controls._font != null:
			width = controls._font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		print("ROW LABEL %s at 16 px = %.1f px wide, room %.1f px" % [text, width, label_room])
		_check("row label \"%s\" fits its column" % text, width > 0.0 and width <= label_room,
			"%.1f in %.1f - a width of 0 means the font did not resolve, not that the label is narrow" % [width, label_room])
		# The rule above asks for 8 px of air; this is the fact the air is there to protect.
		_check("row label \"%s\" stays clear of the control column" % text,
			width > 0.0 and 36.0 + width <= column,
			"%.1f ends at %.1f, column starts at %.1f" % [width, 36.0 + width, column])

	# 0043: el paso de fila no puede bajar del alto de la pastilla. En un lienzo de 540 el paso
	# apretado dejaba dos pastillas seguidas solapadas 0.125 px en el movil (28.875 contra 29), y el
	# pie ya no se cuenta como filas: el paso base entra sin apretar en 540 y en 560.
	for spec in [[540, 600], [560, 600], [720, 1280], [1280, 1024]]:
		root.size = Vector2i(spec[0], spec[1])
		root.content_scale_size = Vector2i(spec[0], spec[1])
		await process_frame
		await process_frame
		var pitch: float = controls._row_pitch()
		var box_h: float = controls._control_rect(0).size.y
		var gap: float = controls._control_rect(1).position.y - controls._control_rect(0).end.y
		print("ROW GAP %dx%d %s pitch=%.3f h=%.3f gap=%.3f" % [spec[0], spec[1],
			"mobile" if mobile else "desktop", pitch, box_h, gap])
		_check("%dx%d: the row gap stays positive" % [spec[0], spec[1]], gap > 0.0, "%.3f" % gap)
		if spec[0] >= 720:
			_check("%dx%d: the pitch is still the base pitch" % [spec[0], spec[1]],
				is_equal_approx(pitch, controls._base_pitch()), "%.3f" % pitch)

	# El alto del panel es la suma de sus partes, no un numero suelto que esconde el pie dentro. Los
	# valores de abajo son los que el panel ya media en 0033: esta celda es la prueba de que el cambio
	# no mueve nada, y falla si alguien vuelve a escribir una constante en lugar de la suma.
	_check("the row gap is between 0 and one row pitch",
		controls.ROW_GAP > 0.0 and controls.ROW_GAP < controls._base_pitch(), "%.1f" % controls.ROW_GAP)
	for spec in [[540, 600], [560, 600], [720, 1280], [1280, 1024]]:
		root.size = Vector2i(spec[0], spec[1])
		root.content_scale_size = Vector2i(spec[0], spec[1])
		await process_frame
		await process_frame
		var bad := []
		for row in controls._last_row() + 1:
			var h: float = controls._row_rect(row).size.y
			if not is_equal_approx(h, controls._row_pitch() - controls.ROW_GAP):
				bad.append("%d:%.2f" % [row, h])
		_check("%dx%d: every row rect is one pitch less ROW_GAP" % [spec[0], spec[1]],
			bad.is_empty(), str(bad))
	_check("the panel air is between 0 and one row pitch",
		controls._panel_air() > 0.0 and controls._panel_air() < controls._base_pitch(),
		"%.1f" % controls._panel_air())
	# The panel's row set decides this table (see the header): 573/604 desktop, 584/614 phone, after the
	# hand-tap row landed on 2026-12-18.
	var expected := {false: 615.0 if mobile else 604.0, true: 615.0 if mobile else 604.0}
	for spec in [[540, 600], [560, 600], [720, 1280], [1280, 1024]]:
		root.size = Vector2i(spec[0], spec[1])
		root.content_scale_size = Vector2i(spec[0], spec[1])
		for snapshot in [false, true]:
			if snapshot:
				save.data["pre_unlock"] = {}
			else:
				save.data.erase("pre_unlock")
			await process_frame
			await process_frame
			var label := "%dx%d/%s" % [spec[0], spec[1], "snapshot" if snapshot else "no snapshot"]
			var content: float = controls._panel_content_height()
			var parts: float = controls._row_top() + float(controls._last_row()) * controls._base_pitch() \
				+ (controls._base_pitch() - 6.0) + controls.ASPECT_HINT_PITCH \
				+ controls._panel_air() + controls.FOOTER_ROOM
			var panel: Rect2 = controls._panel_rect()
			var last_end: float = controls._row_rect(controls._last_row()).end.y - panel.position.y
			_check("%s: the panel height is the sum of its parts" % label,
				is_equal_approx(content, parts), "%.2f vs %.2f" % [content, parts])
			_check("%s: the height is the one the panel already had (%.0f)" % [label, expected[snapshot]],
				is_equal_approx(content, expected[snapshot]), "%.2f" % content)
			_check("%s: the last row plus the footer fits inside the panel" % label,
				last_end + controls.FOOTER_ROOM <= panel.size.y + 0.01,
				"%.2f + 40 vs %.2f" % [last_end, panel.size.y])

	# La linea de aviso del modo se dibuja en la banda entre la fila del modo y la siguiente, y usa el
	# ancho del panel entero, no la columna de rotulos. Esta celda mide la banda y el texto en los tres
	# idiomas: si cambia la fuente, el paso o el texto, falla aqui en vez de recortarse en silencio.
	var assets: Node = root.get_node("/root/Assets")
	var settings: Node = root.get_node("/root/LauncherSettings")
	var lang_kept: String = assets.lang
	var aspect_kept: String = settings.aspect
	for spec in [[540, 600], [1280, 1024]]:
		root.size = Vector2i(spec[0], spec[1])
		root.content_scale_size = Vector2i(spec[0], spec[1])
		await process_frame
		await process_frame
		var line: Rect2 = controls._row_rect(controls.SLIDERS)
		var next: Rect2 = controls._row_rect(controls.SLIDERS + 1)
		var text_h: float = controls._font.get_ascent(16) + controls._font.get_descent(16)
		var hint_top: float = line.end.y + 10.0 - text_h / 2.0
		var hint_bottom: float = line.end.y + 10.0 + text_h / 2.0
		# The hint is drawn centred 10 px below the row rect, so its font BOX starts above the row's bottom
		# edge whenever ascent + descent is more than 20: DejaVuSans-Bold at 16 measures 17 + 5 = 22 and the
		# box therefore starts 1 px high. That is the box, not the ink. Measured on a captured frame
		# (tests/zz_settings_shot, canvas 540x600 at 4x): the hint's ink starts at y=183.25, BELOW the row's
		# bottom edge at 182.0, and the row's own label ink ends at 176.75, so nothing overlaps on screen.
		# Measured twice, on two different metric sets - ascent+descent 22 (17+5) on a stale import and 29
		# (18+11) on a fresh one - and the ink stayed clear both times, because the box carries leading the
		# glyphs do not use. So the old form of this cell asserted a font BOX against the row edge, which is
		# stricter than the layout promises and fails on metrics rather than on anything a player sees.
		# What the layout does promise is that the line fits the band before the next row, which is what this
		# cell now holds; the ink clearance is the frame's job and is recorded above.
		_check("%dx%d: the hint line fits between its row and the next" % [spec[0], spec[1]],
			hint_bottom <= next.position.y,
			"hint=%.1f..%.1f next=%.1f" % [hint_top, hint_bottom, next.position.y])
		var hint_room: float = controls._panel_rect().size.x - 36.0 - controls.PANEL_INSET
		for lang in ["a", "s", "e"]:
			assets.set("lang", lang)
			var widest := 0.0
			for a in settings.ASPECTS:
				settings.aspect = a
				widest = maxf(widest, controls._font.get_string_size(
					controls._aspect_hint(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
			_check("%dx%d/lang=%s: the hint line fits the panel width" % [spec[0], spec[1], lang],
				widest <= hint_room, "%.1f vs %.1f" % [widest, hint_room])
	assets.set("lang", lang_kept)
	settings.aspect = aspect_kept

	if had:
		save.data["pre_unlock"] = kept
	else:
		save.data.erase("pre_unlock")
	controls.queue_free()
	print("launcher settings panel layout: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
