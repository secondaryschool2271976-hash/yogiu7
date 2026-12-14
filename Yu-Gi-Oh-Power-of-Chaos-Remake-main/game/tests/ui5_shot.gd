extends Node
## Photographs the three phone surfaces the owner's five UI changes touch, on HIS canvas:
##   --which=menu      the Android main menu: top bar (account name + online toggle), bell, dock
##   --which=settings  the launcher settings panel (selectors and the backup pills)
##   --which=players   the online players list, filled with fake players that carry their own pictures
##
## Test-only and relay-free: the session is set directly and the server URL points at a closed port,
## so the online bootstrap fails fast. The player rows are built by the hub's own _make_player_row(),
## and the two pictures are fetched over HTTP from a local server, so the row's picture path is the
## one that actually runs.
##
##   xvfb-run godot --path . res://tests/ui5_shot.tscn -- --which=menu --png=/tmp/x.png \
##       --size=1148x537 --lang=a --name=عبدالرحمن عاط

var _shot := ""
var _size := Vector2i(1148, 537)
var _lang := "a"
var _name := "عبدالرحمن عاط"
var _which := "menu"
## "phone" loads launcher_android.gd, "desktop" loads launcher.gd: the two bars are different code.
var _screen_kind := "phone"
var _online := ""
var _avatar_base := ""
var _wait := 4.0
var _t := 0.0
var _done := false
var _menu: Node
var _hub: Node


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--png="):
			_shot = arg.trim_prefix("--png=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
		elif arg.begins_with("--name="):
			_name = arg.trim_prefix("--name=")
		elif arg.begins_with("--which="):
			_which = arg.trim_prefix("--which=")
		elif arg.begins_with("--screen="):
			_screen_kind = arg.trim_prefix("--screen=")
		elif arg.begins_with("--online="):
			_online = arg.trim_prefix("--online=")
		elif arg.begins_with("--avatar-base="):
			_avatar_base = arg.trim_prefix("--avatar-base=")
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
	Assets.lang = _lang
	Online.server_url = "http://127.0.0.1:9"
	Online.token = "shot-token"
	Online.player_id = "469534"
	Online.display_name = PlayerName.cap(_name)
	Online.auth_provider = "guest"
	Online.startup_prompt_dismissed = true
	Online.incoming_request_count = 0
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	_menu = load("res://scenes/launcher/launcher_android.gd" if _screen_kind == "phone" else "res://scenes/launcher/launcher.gd").new()
	add_child(_menu)
	if _online != "":
		Online.set_online_available(_online == "on")
		# The two bars refresh their online chrome through different functions.
		if _menu.has_method("_refresh_online_controls"):
			_menu.call("_refresh_online_controls")
		elif _menu.has_method("_refresh_online_button"):
			_menu.call("_refresh_online_button")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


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
		await _frames(2)
	if _which == "settings":
		var controls: Node = _menu.get("_controls")
		controls.call("_open_panel", true)
		await _frames(8)
		print("SHOT option_keys=%s" % str(controls.get("OPTION_KEYS")))
		print("SHOT backup_labels=%s" % str(controls.call("backup_labels")))
	elif _which == "cardback":
		# The main menu's "Cards & BG" entry: the three settings that left the panel must still work
		# from here, so the shot has to show this door opening.
		_menu.call("_open_card_back")
		await _frames(12)
	elif _which == "players":
		await _players()
	var bar: Control = _menu.get("_online_button")
	if bar != null:
		print("SHOT chip pos=%s size=%s text=%s" % [str(bar.position), str(bar.size), bar.text])
	var toggle: Control = _menu.get("_play_online_button")
	if toggle == null:
		toggle = _menu.get("_online_availability_button")
	if toggle != null:
		print("SHOT toggle pos=%s size=%s text=%s visible=%s" % [str(toggle.position), str(toggle.size), toggle.text, str(toggle.visible)])
	var bell: Control = _menu.get("_bell")
	if bell != null:
		print("SHOT bell pos=%s size=%s" % [str(bell.position), str(bell.size)])
	print("SHOT screen=%s" % str(get_viewport().get_visible_rect().size))
	await RenderingServer.frame_post_draw
	if _shot != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot)
		print("SHOT saved=%s size=%s" % [_shot, str(img.get_size())])
	get_tree().quit()


## Three rows: two players with their own picture, one with none, so the fallback is visible in the
## same frame as the pictures.
func _players() -> void:
	_hub = _menu.call("_ensure_online_hub")
	_hub.call("open_hub", "players", "yugi")
	await _frames(10)
	var list: Node = _hub.get("_players_list")
	if list == null:
		print("SHOT no players list")
		return
	for c in list.get_children():
		c.queue_free()
	await _frames(3)
	var base := _avatar_base if _avatar_base != "" else "http://127.0.0.1:8099/"
	var rows := [
		{"playerId": "469534", "displayName": "عبدالرحمن", "online": true, "inMatch": false,
			"acceptsChallenges": true, "stats": {"unique_cards": 812, "wins": 41},
			"avatarUrl": base + "a1.png"},
		{"playerId": "512001", "displayName": "أحمد كمال", "online": true, "inMatch": false,
			"acceptsChallenges": false, "stats": {"unique_cards": 655, "wins": 12},
			"avatarUrl": base + "a2.png"},
		{"playerId": "640712", "displayName": "سارة", "online": true, "inMatch": false,
			"acceptsChallenges": true, "stats": {"unique_cards": 120, "wins": 3},
			"avatarUrl": ""},
	]
	for row in rows:
		var made: Variant = _hub.call("_make_player_row", row)
		if made is Control:
			list.add_child(made)
	await _frames(40)
