extends Node
## Cell: how a quick-message bubble lays out its text, with the real pack and ONE message.
##
## SITE UNDER TEST: scenes/duel/joey_native_quick_messages.gd - `_ready` (label width fixed once)
## and `_layout_message` (bubble entry from the content height, `_top` from the bubble texture).
##
## WHY TWO PROCESSES: the layer is only built when the duel is online (joey_native_normal.gd:37-40).
## The bubble is triggered by this cell calling the real layer's show_message(), which is the same
## function joey_native_normal.gd:169 calls for a peer's quick-message event.
##
## NEVER VERDICTED ON THE PACKING BOX: this cell drives two clients and needs a paired local relay.
## There it refuses at pairing - "CHECK FAIL the two clients paired on the relay" - because the worktree
## has no relay-server/ beside it, and it therefore reports no C_FITS, C_CAP or G_SWEEP numbers at all.
## A refusal is loud and is worth having; a silent pass would not be. Run it from a tree that has the
## relay: --role=host and --role=guest, --relay=ws://127.0.0.1:<port>, --codefile=<file>.
##
## THE SIBLING PATCH quick_msg_reveal_only IS DEAD, NOT PENDING: it edits from base blob 13655d4f, which
## is neither the file at 7ca593a9 nor at 145dc8fd, and its end state is a strict subset of 649f0713
## (the reveal window without the paging). Do not apply it on top of this file.
##
## WHAT IT READS, per message: autowrap mode, label size, content height, line count, visible
## characters, _bubble, _top, the chosen bubble texture's height, and the longest prefix of the
## message that fits the label width in pixels. Then it forces the typewriter to its end
## (visible_characters = -1) and reads the same numbers again, so "what a player sees at full
## reveal" is a measurement and not a frame caught mid-animation.
##
## ARGS --role=host|guest --data=DIR --relay=ws://127.0.0.1:8111 --codefile=FILE --shots=DIR
##      --frames=N --msg=ID (default 10) --long=ID (a second, longer message to compare)

const MSG_ID_DEFAULT := 10

var role := "host"
var shots := ""
var frames := 900
var msg_id := MSG_ID_DEFAULT
var long_id := -1
var _fails := 0
var _draws := 0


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


func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots)
	get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))
	print("shot: ", name)


func _plain(id: int) -> String:
	var dialogs: Variant = Assets.dialog_texts()
	if dialogs is not Array or id < 0 or id >= dialogs.size():
		return ""
	var body := str(dialogs[id]).replace("<BR>", "\n")
	return RegEx.create_from_string("@[0-9]|<[^>]+>").sub(body, "", true)


func _measure(tag: String, qm: Node, side: int, id: int) -> void:
	var label: RichTextLabel = qm.get("_labels")[side]
	var body := _plain(id)
	var f: Font = label.get_theme_font("normal_font")
	var fs: int = label.get_theme_font_size("normal_font_size")
	var full_w := f.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var fits := 0
	for n in range(1, body.length() + 1):
		if f.get_string_size(body.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= label.size.x:
			fits = n
	var bubble := int(qm.get("_bubble")[side])
	var bubble_h := Assets.texture_size("joey/tutorial/" + qm.get("_layout").resource(bubble)).y
	print("%s autowrap=%d size=%s content_h=%.1f lines=%d vlines=%d vis=%d" % [
		tag, label.autowrap_mode, str(label.size), label.get_content_height(),
		label.get_line_count(), label.get_visible_line_count(), label.visible_characters])
	print("%s bubble=%d bubble_h=%d top=%.1f pos=%s" % [
		tag, bubble, bubble_h, float(qm.get("_top")[side]), str(label.position)])
	print("%s id=%d body_len=%d full_w=%.1f label_w=%.1f fits_chars=%d clipped=%s" % [
		tag, id, body.length(), full_w, label.size.x, fits, str(fits < body.length())])


func _ready() -> void:
	role = _arg("role", "host")
	shots = _arg("shots")
	frames = int(_arg("frames", "900"))
	msg_id = int(_arg("msg", str(MSG_ID_DEFAULT)))
	long_id = int(_arg("long", "-1"))
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	var relay := _arg("relay", "ws://127.0.0.1:8111")
	var codefile := _arg("codefile", "/tmp/qmw-room.txt")
	var data := _arg("data")
	if data != "":
		Paths.data_dir = data
	if role == "host":
		var err: int = Lan.host_online(relay, "Host", "joey", "competitive")
		print("HOST err=%d" % err)
		var t0 := Time.get_ticks_msec()
		while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		var f := FileAccess.open(codefile, FileAccess.WRITE)
		if f != null:
			f.store_string(Lan.room_code)
			f.close()
		print("ROOM %s" % Lan.room_code)
	else:
		var t0 := Time.get_ticks_msec()
		while not FileAccess.file_exists(codefile) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().create_timer(0.2).timeout
		var code := FileAccess.get_file_as_string(codefile).strip_edges()
		var err: int = Lan.join_online(relay, code, "Guest", "joey", "competitive")
		print("JOIN %s err=%d" % [code, err])
	var t1 := Time.get_ticks_msec()
	while Lan.state != Lan.State.CONNECTED and not Lan.terminated and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	print("LAN state=%d players=%d remote=%s" % [Lan.state, Lan.players(), Lan.remote_name])
	if Lan.state != Lan.State.CONNECTED:
		_check(false, "the two clients paired on the relay")
		_finish()
		return
	_check(true, "the two clients paired on the relay")
	var deck := {"main": PackedInt32Array(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	for i in 40:
		deck["main"].append(2521 + (i % 2))
	Game.lan_local_deck = deck
	Game.lan_rival_deck = deck
	Game.lan_seed = 1234
	Game.duel_mode = 3
	Game.current_game = "joey"
	var scene: Node = load("res://scenes/duel/joey_native_normal.gd").new(-1)
	get_tree().root.add_child(scene)
	var qm: Node = null
	var n := 0
	while n < frames and qm == null:
		await get_tree().process_frame
		n += 1
		var adapter: Object = scene.get("_duel")
		if adapter != null and adapter.get("quick_messages") != null:
			qm = adapter.get("quick_messages")
	print("QUICK_LAYER up=%s at frame=%d" % [str(qm != null), n])
	_check(qm != null, "the quick-message layer exists (it is built only when _lan)")
	if qm == null:
		_finish()
		return
	qm.connect("draw", func() -> void: _draws += 1)
	if role != "host":
		print("GUEST: observation only, the host drives the bubble")
		await _frames(1800)
		_finish()
		return
	# ONE message, the player's path: show_message, then let the deferred layout run.
	qm.call("show_message", 0, msg_id, "Host")
	await _frames(2)
	_measure("A_SHOWN", qm, 0, msg_id)
	await _shot("qmw_after_show")
	# The typewriter's end state. Freeze the layer first: advance_tick keeps writing
	# visible_characters += 4 and would clobber the -1 within a frame.
	qm.set_process(false)
	(qm.get("_labels")[0] as RichTextLabel).visible_characters = -1
	await _frames(3)
	_measure("B_REVEALED", qm, 0, msg_id)
	await _shot("qmw_revealed")
	if long_id >= 0:
		# B froze the layer for its end-state reading; the page walk below needs the clock back.
		qm.set_process(true)
		qm.call("show_message", 0, long_id, "Host")
		await _frames(2)
		var pages: Array = qm.get("_pages")[0]
		print("PAGES id=%d count=%d" % [long_id, pages.size()])
		var probe: RichTextLabel = qm.get("_labels")[0]
		var tallest := 0
		var tall_h := 0.0
		for i in pages.size():
			probe.text = str(pages[i])
			var h := probe.get_content_height()
			print("PAGE %d h=%.0f lines=%d chars=%d" % [i, h, probe.get_line_count(), probe.get_total_character_count()])
			if h > tall_h:
				tall_h = h
				tallest = i
		# Put page 0 back after the probe, then let the timer walk to the tallest page.
		qm.call("_show_page", 0)
		await _frames(2)
		var guard := 0
		while int(qm.get("_page")[0]) < tallest and guard < 900:
			await get_tree().process_frame
			guard += 1
		print("PAGED to=%d frames=%d timers=%s" % [int(qm.get("_page")[0]), guard, str(qm.get("timers"))])
		qm.set_process(false)
		probe.visible_characters = -1
		await _frames(3)
		_measure("C_LONG_PAGE", qm, 0, long_id)
		var bh := Assets.texture_size("joey/tutorial/" + qm.get("_layout").resource(int(qm.get("_bubble")[0]))).y
		print("C_FITS page=%d label_h=%.1f bubble_h=%d chars=%d inside=%s clipped=%s" % [
			int(qm.get("_page")[0]), probe.size.y, bh, probe.get_total_character_count(),
			str(probe.size.y <= float(bh)), str(probe.clip_contents)])
		_check(probe.size.y <= float(bh), "the label is not taller than the bubble it was given")
		await _shot("qmw_long_capped")
		# E: the page that does not fit the 32-tick reveal budget, driven naturally to its last tick.
		# Guarded on the page count: a dialog that pages into fewer than four pages has no page 3 to
		# walk, and indexing one anyway used to abort _run before the report and the quit, so the
		# failure left no verdict. The walk is skipped and the report still runs.
		if pages.size() > 3:
			qm.set_process(true)
			probe.fit_content = true
			(qm.get("_page") as Array)[0] = 3
			qm.call("_show_page", 0)
			await _frames(2)
			var maxvis3 := 0
			var page3_chars := 0
			var ticks3 := 0
			var f3 := 0
			# Stop the moment the page advances: advance_tick moves to page 4 on the same tick that ends
			# page 3, so a loop on the timer alone would measure page 4 instead.
			while f3 < 600 and int(qm.get("_page")[0]) == 3:
				await get_tree().process_frame
				f3 += 1
				ticks3 = int(qm.get("_ticks")[0])
				page3_chars = probe.get_total_character_count()
				if probe.visible_characters > maxvis3:
					maxvis3 = probe.visible_characters
				if int(qm.get("_page")[0]) == 3 and int(qm.get("timers")[0]) == 1:
					await _shot("qmw_page3_natural")
			print("E_PAGE3 frames=%d max_visible_chars=%d total_chars=%d page_chars=%d window_ticks=%d full=%s next_page=%d" % [
				f3, maxvis3, page3_chars, str((qm.get("_pages")[0] as Array)[3]).length(),
				ticks3, str(maxvis3 >= page3_chars), int(qm.get("_page")[0])])
		else:
			print("E_PAGE3 skipped: id=%d pages into %d page(s), there is no page 3 to walk" % [long_id, pages.size()])
	# G: is a page taller than the tallest frame reachable from the shipped pack at all? The paging
	# half cuts every page to the tallest frame, so this sweep says what the cap below is (and is
	# not) protecting against. A dialog whose whole text fits the tallest frame pages to one page;
	# only a dialog taller than the frame is paged at all, and each of its pages is measured.
	var dialogs_g: Variant = Assets.dialog_texts()
	var sweep_tall := 0
	var sweep_over := 0
	var sweep_max := 0.0
	var sweep_max_id := -1
	var max_h_g := 0.0
	if dialogs_g is Array:
		var probe_g: RichTextLabel = qm.get("_labels")[0]
		for i in 3:
			max_h_g = maxf(max_h_g, Assets.texture_size("joey/tutorial/" + qm.get("_layout").resource(i)).y)
		var re_g := RegEx.create_from_string("@[0-9]|<[^>]+>")
		for i in (dialogs_g as Array).size():
			var raw_g := str((dialogs_g as Array)[i])
			probe_g.text = re_g.sub(raw_g.replace("<BR>", "\n"), "", true)
			if probe_g.get_content_height() <= max_h_g:
				continue
			sweep_tall += 1
			for pg in (qm.call("_build_pages", 0, raw_g) as Array):
				probe_g.text = str(pg)
				var h_g := probe_g.get_content_height()
				if h_g > sweep_max:
					sweep_max = h_g
					sweep_max_id = i
				if h_g > max_h_g + 0.5:
					sweep_over += 1
	print("G_SWEEP dialogs=%d taller_than_frame=%d pages_over_frame=%d max_page_h=%.1f at_id=%d frame_h=%.1f" % [
		(dialogs_g as Array).size() if dialogs_g is Array else 0, sweep_tall, sweep_over,
		sweep_max, sweep_max_id, max_h_g])
	_check(sweep_over == 0, "no page the shipped pack produces is taller than the tallest frame")
	# F: the cap itself. _layout_message clamps the label to the bubble when the content is taller
	# than the tallest frame, so an oversized page is clipped to the frame instead of painted over
	# the board. G shows the shipped pack never produces such a page, so the precondition is forced
	# here with a page of the product's own shape - a single unbroken token, which _fit_pages cannot
	# split - pushed through _show_page, the same call show_message makes. FORCED PAGE, not a pack
	# dialog: the measurement is of the cap, not of a player path.
	qm.set_process(true)
	(qm.get("_pages") as Array)[0] = ["X".repeat(900)]
	(qm.get("_page") as Array)[0] = 0
	qm.call("_show_page", 0)
	await _frames(2)
	qm.set_process(false)
	(qm.get("_labels")[0] as RichTextLabel).visible_characters = -1
	await _frames(3)
	var cap_label: RichTextLabel = qm.get("_labels")[0]
	var cap_bh := Assets.texture_size("joey/tutorial/" + qm.get("_layout").resource(int(qm.get("_bubble")[0]))).y
	var cap_content := cap_label.get_content_height()
	var cap_top := float(qm.get("_top")[0])
	print("C_CAP content_h=%.1f bubble_h=%d label_size=%s fit=%s clip=%s top=%.1f label_top=%.1f label_bottom=%.1f" % [
		cap_content, cap_bh, str(cap_label.size), str(cap_label.fit_content), str(cap_label.clip_contents),
		cap_top, cap_label.position.y, cap_label.position.y + cap_label.size.y])
	_check(cap_content > float(cap_bh), "the oversized page really is taller than the frame (the cap's precondition)")
	_check(cap_label.size.y <= float(cap_bh) + 0.5, "the label is clamped to the frame instead of keeping its content height")
	_check(cap_label.clip_contents and not cap_label.fit_content, "the label is clipped rather than grown past the frame")
	_check(cap_label.position.y >= cap_top - 0.5 and cap_label.position.y + cap_label.size.y <= cap_top + float(cap_bh) + 0.5, "the label box stays inside the frame")
	await _shot("qmw_cap_oversize")
	# D: the typewriter's own budget, unfrozen - what a player actually gets to read.
	qm.set_process(true)
	for id in [msg_id, long_id]:
		if id < 0:
			continue
		qm.call("show_message", 0, id, "Host")
		var maxvis := 0
		var f2 := 0
		while f2 < 600 and int(qm.get("timers")[0]) > 0:
			await get_tree().process_frame
			f2 += 1
			var v: int = (qm.get("_labels")[0] as RichTextLabel).visible_characters
			if v > maxvis:
				maxvis = v
			if int(qm.get("timers")[0]) == 1:
				await _shot("qmw_natural_end_%d" % id)
		var lbl: RichTextLabel = qm.get("_labels")[0]
		print("D_NATURAL id=%d frames=%d max_visible_chars=%d label_len=%d pages=%d page=%d timers=%s hidden=%s" % [
			id, f2, maxvis, _plain(id).length() + 5, (qm.get("_pages")[0] as Array).size(),
			int(qm.get("_page")[0]), str(qm.get("timers")), str(not lbl.visible)])
		await _frames(3)
	print("DRAWS %d" % _draws)
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
