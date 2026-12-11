extends Node
## Photographs the ANDROID main menu (scenes/launcher/launcher_android.gd) with the profile avatar
## in the top bar and, optionally, the profile panel open. The desktop twin is profile_menu_shot.gd.
##
## Runs without the relay: the session is set directly and the server URL points at a closed port,
## so the online bootstrap fails fast instead of signing the fake session out. Test-only.

const AccountSwitcher := preload("res://core/account_switcher.gd")
const ProfileStore := preload("res://core/profile_store.gd")

var _shot := ""
var _size := Vector2i.ZERO
var _wait := 3.0
var _t := 0.0
var _done := false
var _menu: Node
var _open_panel := false
var _lang := "a"
var _fake_login := false
var _preset := -1
var _seed_accounts := false
var _avatar_png := ""
var _click_avatar := false
var _click_signin := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--png="):
			_shot = arg.trim_prefix("--png=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
		elif arg.begins_with("--preset="):
			_preset = int(arg.trim_prefix("--preset="))
		elif arg == "--open-panel":
			_open_panel = true
		elif arg == "--fake-login":
			_fake_login = true
		elif arg == "--seed-accounts":
			_seed_accounts = true
		elif arg == "--dismiss-prompt":
			Online.startup_prompt_dismissed = true
		elif arg == "--click-signin":
			_click_signin = true
		elif arg == "--click-avatar":
			_click_avatar = true
		elif arg.begins_with("--avatar-png="):
			_avatar_png = arg.trim_prefix("--avatar-png=")
	Assets.lang = _lang
	Online.server_url = "http://127.0.0.1:9"
	if _fake_login:
		Online.token = "shot-token"
		Online.player_id = "469534"
		Online.display_name = "عبدالرحمن عاطف شعبان كما"
		Online.auth_provider = "guest"
		Online.startup_prompt_dismissed = true
		Online.incoming_request_count = 9
	if _seed_accounts:
		AccountSwitcher.remember("469534", "عبدالرحمن عاطف شعبان كما", "", "guest", "shot-token")
		AccountSwitcher.remember("512001", "أحمد كمال", "ahmed", "username", "tok-b")
		AccountSwitcher.remember("640712", "سارة", "", "google", "tok-c")
	if _avatar_png != "":
		print("SHOT avatar_png result=%s" % ProfileStore.save_custom(Online.player_id if _fake_login else "", _avatar_png))
	if _preset >= 0:
		ProfileStore.set_preset(Online.player_id if _fake_login else "", _preset)
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	_menu = load("res://scenes/launcher/launcher_android.gd").new()
	add_child(_menu)


func _labels_in(node: Node, out: Array) -> void:
	for child in node.get_children():
		if child is Label and str(child.text) != "":
			out.append(str(child.text))
		elif child is Button and str(child.text) != "":
			out.append("[" + str(child.text) + "]")
		_labels_in(child, out)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		await get_tree().process_frame
		await get_tree().process_frame
	var avatar: Control = _menu.get("_avatar")
	var chip: Control = _menu.get("_online_button")
	if avatar != null:
		print("SHOT avatar visible=%s pos=%s size=%s" % [str(avatar.visible), str(avatar.position), str(avatar.size)])
	else:
		print("SHOT avatar MISSING")
	if chip != null:
		print("SHOT chip pos=%s size=%s text=%s" % [str(chip.position), str(chip.size), chip.text])
	if avatar != null and chip != null:
		var ar: Rect2 = avatar.get_global_rect()
		var cr: Rect2 = chip.get_global_rect()
		print("SHOT avatar_rect=%s chip_rect=%s overlap=%s gap=%.1f" % [str(ar), str(cr), str(ar.intersects(cr)), cr.position.x - ar.end.x])
	print("SHOT screen=%s" % str(get_viewport().get_visible_rect().size))
	if _click_avatar and avatar != null:
		var at: Vector2 = avatar.get_global_rect().get_center()
		for pressed in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = pressed
			ev.position = at
			ev.global_position = at
			get_viewport().push_input(ev)
		await get_tree().create_timer(0.5).timeout
		print("SHOT click_at=%s panel_open=%s" % [str(at), str(_menu.get("_profile_panel").visible)])
	if _open_panel:
		_menu.call("_open_profile")
		await get_tree().create_timer(0.5).timeout
		var panel: Node = _menu.get("_profile_panel")
		print("SHOT panel_open=%s" % str(panel.visible))
		var box: Node = panel.get("_account_box")
		print("SHOT account_rows=%d" % (box.get_child_count() if box != null else -1))
		if box != null:
			for row in box.get_children():
				var texts: Array = []
				_labels_in(row, texts)
				print("SHOT account_row %s" % " | ".join(texts))
		var pan: Control = panel.get("_panel")
		if pan != null:
			print("SHOT panel_rect=%s viewport=%s" % [str(pan.get_global_rect()), str(get_viewport().get_visible_rect().size)])
		var big: Control = panel.get("_big_avatar")
		var picker: Node = panel.get("_icon_row")
		if big != null:
			print("SHOT big_avatar rect=%s" % str(big.get_global_rect()))
		if picker != null:
			print("SHOT icon_cells=%d" % picker.get_child_count())
			for c in picker.get_children():
				print("SHOT touch %s rect=%s" % [c.get_class(), str(c.get_global_rect().size)])
		for name in ["_close_btn", "_login_btn", "_logout_btn", "_device_btn", "_adopt_btn"]:
			var b: Control = panel.get(name)
			if b != null and b.visible:
				print("SHOT touch %s size=%s" % [name, str(b.get_global_rect().size)])
		var box2: Node = panel.get("_account_box")
		if box2 != null:
			for row in box2.get_children():
				for c in row.get_children():
					if c is Button and c.visible:
						print("SHOT touch switch_btn size=%s" % str(c.get_global_rect().size))
	if _click_signin:
		var panel2: Node = _menu.get("_profile_panel")
		var btn: Button = panel2.get("_login_btn") if panel2 != null else null
		if btn != null:
			btn.pressed.emit()
			await get_tree().create_timer(0.6).timeout
			var hub: Node = _menu.get("_online_hub")
			print("SHOT signin_pressed=true hub=%s hub_visible=%s" % [str(hub != null), str(hub.visible if hub != null else false)])
	await RenderingServer.frame_post_draw
	if _shot != "":
		var image := get_viewport().get_texture().get_image()
		image.save_png(_shot)
		print("SHOT saved=%s size=%s" % [_shot, str(image.get_size())])
	get_tree().quit()
