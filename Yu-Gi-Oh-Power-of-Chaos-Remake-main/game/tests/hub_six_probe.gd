extends Node
## Measures the six complaints from the 18:16 recording on the REAL composition: the launcher owns the
## hub layer and its controls see a press before the hub does.
##
## EVERY PRESS IS IDENTITY-CHECKED. The pointer is moved to a candidate point and the viewport is asked
## which Control is under it; the press only happens where the answer is the tab button this pass is
## about. get_global_rect() is about nine pixels off in y inside the hub, so an unchecked press proves
## nothing about the tab it was aimed at (that is how a press at "chat" once landed on RANKED).
##
## ITEM 1 IS MEASURED ON A FILLED PROFILE. The owner's profile grid lists the ONLINE DECK, not the
## collection (online_hub.gd:_profile_cards), so the probe seeds the collection AND a 40-card online
## deck; an empty page cannot answer a question about scrolling.
##
##   xvfb-run -a -s "-screen 0 600x1000x24" godot --path . res://tests/hub_six_probe.tscn -- --out=/tmp/hub6

var _physical := Vector2i(540, 960)
var _out := "/tmp/hub6"
var _menu: Node = null
var _hub: Node = null
var _footer: Node = null
var _scale := 1.0
var _msgs := 6


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--physical="):
			var p: PackedStringArray = arg.trim_prefix("--physical=").split("x")
			_physical = Vector2i(int(p[0]), int(p[1]))
		elif arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--msgs="):
			_msgs = int(arg.trim_prefix("--msgs="))
	DisplayServer.window_move_to_foreground()
	get_window().grab_focus()
	Assets.lang = "a"
	Online.startup_prompt_dismissed = true
	get_tree().root.content_scale_size = Vector2i(800, 600)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	DisplayServer.window_set_size(_physical)
	# ITEM 3 measures a DEFAULT, so the local privacy file must not exist when the switch is read.
	var cfg: String = Paths.storage_dir.path_join("online_privacy.cfg")
	if FileAccess.file_exists(cfg):
		DirAccess.remove_absolute(cfg)
		print("ITEM3 privacy_cfg_removed=%s" % cfg)
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = "%s_%s.png" % [_out, tag]
	img.save_png(path)
	print("SHOT %s %dx%d" % [path, img.get_width(), img.get_height()])


func _seed_profile() -> void:
	var ids: Array[int] = []
	for c: Dictionary in CardDB.cards:
		var cid: int = int(c.get("internal_id", -1))
		if cid >= 0:
			ids.append(cid)
	# Written straight into the save: add_card() needs a "collection" key the probe's fresh save does
	# not carry, and this pass is about layout, not about the save's shape.
	var owned := 0
	var col: Dictionary = {}
	for i in mini(300, ids.size()):
		col[str(ids[i])] = 3
		owned += 1
	if SaveData.data is Dictionary:
		SaveData.data["collection"] = col
	else:
		print("SEED !! SaveData.data is not a Dictionary")
	var main_deck: Array = []
	for i in mini(40, ids.size()):
		main_deck.append(int(ids[i]))
	while main_deck.size() < 40:
		main_deck.append(0)
	if SaveData.data is Dictionary:
		SaveData.data["online_deck"] = {"main": main_deck, "fusion": [], "side": []}
	print("SEED collection_added=%d carddb_rows=%d online_deck_main=%d" % [owned, CardDB.cards.size(), main_deck.size()])


func _page_scroll() -> ScrollContainer:
	var content: Node = _hub.get("_hub_content")
	if content == null:
		return null
	for c in content.get_children():
		if c is ScrollContainer:
			return c as ScrollContainer
	return null


func _count_scrolls(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		if ch is ScrollContainer:
			c += 1
		c += _count_scrolls(ch)
	return c


## Moves the pointer until the viewport says this exact Control is under it, then presses there.
func _press(target: Control, label: String) -> Dictionary:
	if target == null:
		return {"ok": false}
	var cx: float = target.get_global_rect().get_center().x * _scale
	var px := 0.0
	var py := -1.0
	for dx: float in [0.0, -25.0, 25.0, -50.0, 50.0]:
		if py >= 0.0:
			break
		for yc in range(20, 260, 6):
			var hm := InputEventMouseMotion.new()
			hm.position = Vector2(cx + dx, float(yc))
			hm.global_position = hm.position
			Input.parse_input_event(hm)
			await get_tree().process_frame
			if get_viewport().gui_get_hovered_control() == target:
				px = cx + dx
				py = float(yc)
				break
	if py < 0.0:
		print("PRESS %-9s could not put the pointer on its own control" % label)
		return {"ok": false}
	var pt := Vector2(px, py)
	var hit: String = "n/a"
	var controls: Variant = _menu.get("_controls")
	if controls != null and controls.has_method("_hit"):
		hit = str(controls._hit(pt))
	var d0: bool = bool((_footer.get("_dialog") as Window).visible)
	var fired := [0]
	var cb := func() -> void: fired[0] += 1
	target.pressed.connect(cb)
	var dn := InputEventMouseButton.new()
	dn.position = pt
	dn.global_position = pt
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.button_mask = MOUSE_BUTTON_MASK_LEFT
	dn.pressed = true
	Input.parse_input_event(dn)
	await _frames(3)
	var up := InputEventMouseButton.new()
	up.position = pt
	up.global_position = pt
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(14)
	target.pressed.disconnect(cb)
	var d1: bool = bool((_footer.get("_dialog") as Window).visible)
	print("PRESS %-9s pt=%s fired=%d launcher_hit=[%s] update_dialog %s->%s" % [
		label, str(pt), fired[0], hit, str(d0), str(d1)])
	return {"ok": true, "fired": fired[0], "dialog_after": d1, "pt": pt}


func _run() -> void:
	await _frames(40)
	_footer = _menu.get("_release_footer")
	if _footer != null and (_footer.get("_dialog") as Window).visible:
		(_footer.get("_dialog") as Window).hide()
		await _frames(2)
	_seed_profile()
	Online.token = "probe-fake-session"
	Online.player_id = "000000000"
	Online.display_name = "PROBE"
	_hub = _menu.get("_online_hub")
	if _hub == null:
		print("!! no hub on the launcher")
		get_tree().quit(1)
		return
	_hub.call("open_hub", "duel")
	await _frames(24)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_scale = float(_physical.x) / maxf(vp.x, 1.0)
	var controls: Variant = _menu.get("_controls")
	print("PROBE physical=%dx%d logical=%s draw_scale=%.3f hub_open_flag=%s session=FAKED(no network)" % [
		_physical.x, _physical.y, str(vp), _scale,
		str(controls.get("hub_open") if controls != null else "n/a")])
	if controls != null and controls.has_method("_check_rect"):
		var cr: Rect2 = controls._check_rect()
		print("ITEM2 launcher_check_rect=%s hub_open=%s" % [str(cr), str(controls.get("hub_open"))])

	var tabs: Dictionary = _hub.get("_tab_btns")
	for tab in ["profile", "chat", "live", "settings"]:
		var b: Button = tabs.get(tab, null)
		var r: Dictionary = await _press(b, tab)
		if not bool(r.get("ok", false)):
			continue
		var landed: bool = str(_hub.get("_hub_tab")) == tab
		print("PRESS %-9s landed=%s tab_now=%s" % [tab, str(landed), str(_hub.get("_hub_tab"))])
		if not landed:
			print("PRESS %-9s !! the press did not land on this tab; nothing below is a reading about it" % tab)
			continue
		if tab == "profile":
			await _measure_profile()
		elif tab == "chat":
			await _measure_chat()
		elif tab == "live":
			await _measure_live()
		elif tab == "settings":
			await _measure_settings()

	get_tree().quit(0)


func _measure_profile() -> void:
	var sc: ScrollContainer = _page_scroll()
	var container: Control = _hub.get("_profile_container")
	if sc == null or container == null:
		print("ITEM1 !! no page scroll or no profile container")
		return
	var bar: VScrollBar = sc.get_v_scroll_bar()
	var grid: GridContainer = null
	var stack: Array[Node] = [sc]
	while not stack.is_empty() and grid == null:
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			if ch is GridContainer:
				grid = ch as GridContainer
				break
			stack.append(ch)
	var tiles: int = grid.get_child_count() if grid != null else 0
	print("ITEM1 page_scroll_h=%.1f child_h=%.1f bar_max=%.1f bar_page=%.1f can_scroll=%s inner_scrolls=%d grid_cols=%d tiles=%d" % [
		sc.size.y, container.size.y, bar.max_value, bar.page, str(bar.max_value > bar.page),
		_count_scrolls(sc), int(grid.columns) if grid != null else -1, tiles])
	if grid == null or tiles == 0:
		print("ITEM1 !! the profile grid is empty, so the scroll cannot be read on this run")
		return
	var first: Control = grid.get_child(0)
	var y0: float = first.get_global_rect().position.y
	await _shot("profile_top")
	sc.scroll_vertical = int(bar.max_value)
	await _frames(6)
	var y1: float = first.get_global_rect().position.y
	print("ITEM1 page_moves_by=%.1f px (first tile y %.1f -> %.1f) scroll_vertical=%d" % [
		y0 - y1, y0, y1, int(sc.scroll_vertical)])
	await _shot("profile_bottom")
	sc.scroll_vertical = 0
	await _frames(2)


func _measure_chat() -> void:
	var list: VBoxContainer = _hub.get("_global_chat_list")
	var sc: ScrollContainer = _page_scroll()
	if list == null or not is_instance_valid(list):
		print("ITEM5 !! no chat list on the chat tab")
		return
	# The product's own bubble renderer, so what is measured is what a real message produces.
	for i in _msgs:
		var msg: Dictionary = {
			"fromId": "000000001",
			"senderName": "TESTER",
			"body": "رسالة تجريبية رقم %d لقياس الستارة فوق الرسائل" % (i + 1),
			"createdAt": 1766000000000 + i * 60000,
		}
		list.add_child(_hub.call("_make_chat_bubble", msg, true))
	await _frames(8)
	var lr: Rect2 = list.get_global_rect()
	var sr: Rect2 = sc.get_global_rect() if sc != null else Rect2()
	print("ITEM5 chat_list rect=%s rows=%d page_scroll rect=%s h=%.1f can_scroll=%s" % [
		str(lr), list.get_child_count(), str(sr), sr.size.y,
		str(sc.get_v_scroll_bar().max_value > sc.get_v_scroll_bar().page) if sc != null else "n/a"])
	# Every visible Control that crosses the messages and is neither their ancestor nor their child.
	print("ITEM5 controls crossing the messages:")
	_covers(get_tree().root, lr, list)
	await _shot("chat")
	if sc != null:
		var bar: VScrollBar = sc.get_v_scroll_bar()
		var last: Control = list.get_child(list.get_child_count() - 1)
		var y_before: float = last.get_global_rect().position.y
		sc.scroll_vertical = int(bar.max_value)
		await _frames(6)
		var y_after: float = last.get_global_rect().position.y
		var vp_h: float = get_viewport().get_visible_rect().size.y
		print("ITEM5 page_scroll bar_max=%.1f bar_page=%.1f scrolled_by=%.1f last_row_bottom=%.1f canvas_h=%.1f last_row_on_screen=%s" % [
			bar.max_value, bar.page, y_before - y_after,
			last.get_global_rect().position.y + last.get_global_rect().size.y, vp_h,
			str(last.get_global_rect().position.y + last.get_global_rect().size.y <= vp_h)])
		await _shot("chat_bottom")


func _covers(node: Node, area: Rect2, list: Node) -> void:
	for c in node.get_children():
		if c is Control:
			var ctl: Control = c
			if ctl.is_visible_in_tree() and ctl.get_global_rect().intersects(area):
				var is_kin: bool = list.is_ancestor_of(ctl) or ctl.is_ancestor_of(list) or ctl == list
				if not is_kin and ctl.get_global_rect().size.x * ctl.get_global_rect().size.y > 400.0:
					var col := ""
					if ctl is ColorRect:
						col = " color=#%s" % (ctl as ColorRect).color.to_html(false)
					elif ctl is PanelContainer or ctl is Panel:
						col = " (panel)"
					print("   %s %s rect=%s filter=%d%s" % [
						ctl.get_class(), str(ctl.get_path()), str(ctl.get_global_rect()),
						int(ctl.mouse_filter), col])
		_covers(c, area, list)


func _measure_live() -> void:
	var note: Label = _hub.get("_live_note")
	var lst: VBoxContainer = _hub.get("_live_list")
	var rows: int = lst.get_child_count() if lst != null and is_instance_valid(lst) else -1
	print("ITEM4 live_note=[%s] rows=%d requested=%s got_reply=%s" % [
		note.text if note != null and is_instance_valid(note) else "n/a", rows,
		str(_hub.get("_live_asked_at")), str(_hub.get("_live_got_reply"))])
	var watches := 0
	var disabled := 0
	var stack: Array[Node] = [_hub.get("_hub_content")]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == null:
			continue
		for ch in n.get_children():
			if ch is Button and str((ch as Button).text) == str(_hub.call("_t", "live_watch")):
				watches += 1
				if (ch as Button).disabled:
					disabled += 1
			stack.append(ch)
	print("ITEM4 watch_buttons=%d disabled=%d" % [watches, disabled])
	await _shot("live")


func _measure_settings() -> void:
	var allow: bool = bool(_hub.call("_privacy_get", "allow_copy"))
	var watch: bool = bool(_hub.call("_privacy_get", "allow_watch"))
	var cfg: String = Paths.storage_dir.path_join("online_privacy.cfg")
	print("ITEM3 privacy_get allow_copy=%s allow_watch=%s cfg_exists=%s" % [
		str(allow), str(watch), str(FileAccess.file_exists(cfg))])
	var on_txt: String = str(_hub.call("_t", "set_on"))
	var off_txt: String = str(_hub.call("_t", "set_off"))
	var stack: Array[Node] = [_hub.get("_hub_content")]
	var idx := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == null:
			continue
		for ch in n.get_children():
			if ch is Button:
				var bt: Button = ch as Button
				if bt.text == on_txt or bt.text == off_txt:
					idx += 1
					print("ITEM3 switch_%d text=[%s] rect=%s" % [idx, bt.text, str(bt.get_global_rect())])
			stack.append(ch)
	await _shot("settings")
