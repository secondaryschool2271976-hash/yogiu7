extends Node
## Photographs the main menu with the profile avatar in the top bar, and the profile panel open.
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
		elif arg == "--click-avatar":
			_click_avatar = true
		elif arg.begins_with("--avatar-png="):
			_avatar_png = arg.trim_prefix("--avatar-png=")
	Assets.lang = _lang
	# No relay from here: a closed port makes the bootstrap fail without touching the session.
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
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)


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
	if chip != null:
		print("SHOT chip pos=%s size=%s text=%s" % [str(chip.position), str(chip.size), chip.text])
	print("SHOT shift=%.1f screen=%s" % [float(_menu.get("_bar_shift")), str(get_viewport().get_visible_rect().size)])
	if _click_avatar and avatar != null:
		# A real press on the avatar's own rect, through the viewport, so the click path is what
		# is being tested rather than a direct call.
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
		print("SHOT panel_open=%s" % str(_menu.get("_profile_panel").visible))
	await RenderingServer.frame_post_draw
	if _shot != "":
		var image := get_viewport().get_texture().get_image()
		image.save_png(_shot)
		print("SHOT saved=%s size=%s" % [_shot, str(image.get_size())])
	get_tree().quit()
