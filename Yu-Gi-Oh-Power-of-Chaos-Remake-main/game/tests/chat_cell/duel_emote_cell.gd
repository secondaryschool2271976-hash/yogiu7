extends Node
## Run with Godot 4.7.2, GL Compatibility, a fresh test storage directory, and --resolution 800x600.
## Optional -- --emote-capture=DIR saves game-rendered review evidence. Uses loopback LAN.

const Chat := preload("res://scenes/duel/duel_chat_panel.gd")
const Emote := preload("res://scenes/duel/duel_emotes.gd")
const Ending := preload("res://scenes/ending/ending_scene.gd")
const LanScript := preload("res://autoload/lan.gd")
var _chat: CanvasLayer
var _e: Control
var _peer: Node
var _received: Array[String] = []
var _checks := 0
var _fail := 0
var _capture := ""
var _bus_index: int
var _meter := AudioEffectCapture.new()
var _unmuted_samples := PackedVector2Array()
var _muted_samples := PackedVector2Array()
var _settings_existed := false
var _settings_bytes := PackedByteArray()

func _ready() -> void:
	_run.call_deferred()

func _check(what: String, state: bool) -> void:
	_checks += 1
	_fail += int(not state)
	print("%s %s" % ["PASS" if state else "FAIL", what])

func _step(n := 1) -> void:
	for i in n:
		Lan._poll()
		if _peer != null:
			_peer._poll()
		await get_tree().process_frame

func _wait(ms: int) -> void:
	var deadline := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < deadline:
		await _step()

func _mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.device = InputEvent.DEVICE_ID_EMULATION
	get_viewport().push_input(event, true)

func _tap(point: Vector2) -> void:
	_mouse(point, true)
	_mouse(point, false)

func _screen_touch(point: Vector2, pressed: bool, finger: int) -> bool:
	var e := InputEventScreenTouch.new()
	e.position = point
	e.pressed = pressed
	e.index = finger
	return _chat.emote_mobile_touch(e, point)

func _shot(name: String) -> void:
	if _capture.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_capture.path_join(name + ".png"))

func _peak(samples: PackedVector2Array) -> float:
	var peak := 0.0
	for sample in samples:
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	return peak

func _save_sound(name: String, samples: PackedVector2Array) -> void:
	if _capture.is_empty() or samples.is_empty():
		return
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, roundi(clampf((samples[i].x + samples[i].y) / 2.0, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.mix_rate = int(AudioServer.get_mix_rate())
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = data
	wav.save_to_wav(_capture.path_join(name + ".wav"))

func _run() -> void:
	_capture = Paths.cmdline_value("emote-capture")
	# Keep the test's config edits out of the caller's real preferences.
	_settings_existed = FileAccess.file_exists(Paths.settings_path())
	if _settings_existed:
		_settings_bytes = FileAccess.get_file_as_bytes(Paths.settings_path())
	Assets.lang = "a"
	var bg := TextureRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(800, 600)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.texture = load("res://assets/backgrounds/joey_duel.png")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_chat = Chat.new()
	add_child(_chat)
	_e = _chat.get("_emotes")
	_e._set_mute(false)
	_bus_index = AudioServer.get_bus_index(Audio.SFX_BUS)
	Audio.set_sfx_percent(100)
	AudioServer.add_bus_effect(_bus_index, _meter)
	await _step(5)
	var emoji: Button = _chat.get("_emoji")
	var chat_button: Button = _chat.get("_button")
	_check("emoji at the canvas bottom-left corner, chat stays on its right rail", emoji.global_position.x <= 8.0 and absf(emoji.get_global_rect().end.y - 596.0) <= 0.5 and chat_button.global_position.x > 700.0)
	_tap(emoji.get_global_rect().get_center())
	await _step(4)
	var picker_rect: Rect2 = _e._panel.get_global_rect()
	_check("picker opens along the left edge above the button (%s)" % picker_rect, _e.open() and picker_rect.position.x <= 8.0 and picker_rect.end.y <= emoji.global_position.y)
	var viewport: Rect2 = _e._scroll.get_global_rect()
	var full := 0
	var partial := 0
	for tile: Button in _e._tiles:
		if viewport.encloses(tile.get_global_rect()):
			full += 1
		elif viewport.intersects(tile.get_global_rect()):
			partial += 1
	_check("Arabic picker tap: six whole / zero clipped / 31 tiles (%d / %d)" % [full, partial], _e.open() and full == 6 and partial == 0 and _e._tiles.size() == 31)
	_check("picker loads only thumbnail atlas", _e._sprite.sprite_frames == null and not ResourceLoader.has_cached("res://assets/duel_emotes/sticker-01.png"))
	_check("picker intercepts taps; right rail clear", _chat.covers(viewport.get_center()) and not _chat.covers(Vector2(15, 15)))
	await _shot("Duel-emotes-Arabic-picker")
	var finger := 5
	var touch: Vector2 = _e._tiles[0].get_global_rect().get_center()
	_check("mobile press is captured", _screen_touch(touch, true, finger))
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = touch - Vector2(0, 82)
	_check("mobile swipe scrolls", _chat.emote_mobile_drag(drag, drag.position) and _e._scroll.scroll_vertical > 0)
	_check("swipe release does not send a sticker", _screen_touch(drag.position, false, finger) and not _e._sprite.is_playing() and _chat._pending.is_empty())
	_e._scroll.scroll_vertical = 0
	_tap(emoji.get_global_rect().get_center())
	_check("exact valid CHAT tokens only", Emote.token_id("[sticker:01]") == 1 and Emote.token_id("[sticker:31]") == 31 and Emote.token_id("[sticker:32]") == 0 and Emote.token_id("[sticker:1x]") == 0 and Emote.token_id("see [sticker:01]") == 0)
	_check("LAN host starts", Lan.host("host", "yugi") == OK)
	_peer = LanScript.new()
	add_child(_peer)
	_peer.local_name = "guest"
	_peer.game = "yugi"
	_check("loopback joins", _peer.join("127.0.0.1", Lan.game_port) == OK)
	_peer.chat_received.connect(func(_who: String, text: String) -> void: _received.append(text))
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline and (Lan.state != Lan.State.CONNECTED or _peer.state != _peer.State.CONNECTED):
		await _step()
	_check("real LAN connected", Lan.state == Lan.State.CONNECTED and _peer.state == _peer.State.CONNECTED)
	_check("ordinary chat occupies shared window", Lan.send_chat("plain"))
	_tap(emoji.get_global_rect().get_center())
	await _step(2)
	touch = _e._tiles[0].get_global_rect().get_center()
	var press := _screen_touch(touch, true, 0)
	var release := _screen_touch(touch, false, 0)
	_chat._send_emote(2)
	_check("one queued emote uses existing throttle; no optimistic playback", press and release and _chat._pending == ["[sticker:01]"] and not _e._sprite.is_playing())
	deadline = Time.get_ticks_msec() + 4400
	while Time.get_ticks_msec() < deadline and not _e._sprite.is_playing():
		await _step()
	_meter.clear_buffer()
	await _wait(260)
	_unmuted_samples = _meter.get_buffer(_meter.get_frames_available())
	var unmuted_peak := _peak(_unmuted_samples)
	_save_sound("Duel-emote-sound-unmuted", _unmuted_samples)
	_check("ordered wire text then sticker via existing CHAT", _received == ["plain", "[sticker:01]"])
	_check("sent sticker animated and audible on Effects bus (peak=%.5f)" % unmuted_peak, _e._sprite.is_playing() and _e._sprite.frame > 0 and unmuted_peak > 0.001)
	await _shot("Duel-emote-with-sound")
	var played_frames: SpriteFrames = _e._sprite.sprite_frames
	var seconds := 0.0
	for i in played_frames.get_frame_count(&"default"):
		seconds += played_frames.get_frame_duration(&"default", i) / played_frames.get_animation_speed(&"default")
	_check("odd-length animation retains exact original duration (%.4f s)" % seconds, is_equal_approx(seconds, 57.0 / 24.0))
	played_frames = null
	await _wait(2600)
	_check("finished playback releases frame atlas", _e._sprite.sprite_frames == null and not ResourceLoader.has_cached("res://assets/duel_emotes/sticker-01.png"))
	_tap(emoji.get_global_rect().get_center())
	await _step(2)
	_tap(_e._mute_button.get_global_rect().get_center())
	_check("mute toggle is on", _e._mute and _e._mute_button.button_pressed)
	var next_duel := Chat.new()
	add_child(next_duel)
	_check("mute survives a new duel panel", next_duel._emotes._mute)
	remove_child(next_duel)
	next_duel.queue_free()
	_tap(emoji.get_global_rect().get_center())
	_meter.clear_buffer()
	_check("peer can send the same sticker back", _peer.send_chat("[sticker:01]"))
	await _wait(260)
	_muted_samples = _meter.get_buffer(_meter.get_frames_available())
	var muted_peak := _peak(_muted_samples)
	_save_sound("Duel-emote-sound-muted", _muted_samples)
	_check("received sticker still animates but bus stays silent when muted (peak=%.5f)" % muted_peak, _e._sprite.is_playing() and _e._sprite.frame > 0 and _e._audio.stream == null and is_zero_approx(muted_peak))
	_tap(emoji.get_global_rect().get_center())
	await _step(2)
	await _shot("Duel-emote-muted")
	_chat.queue_free()
	Lan.close()
	_peer.close()
	await _step(3)
	var credits := Ending.new("joey", "credits")
	add_child(credits)
	await _step(3)
	await _shot("Duel-emote-credits-Arabic")
	if _settings_existed:
		var cfg := FileAccess.open(Paths.settings_path(), FileAccess.WRITE)
		if cfg != null:
			cfg.store_buffer(_settings_bytes)
	else:
		DirAccess.remove_absolute(Paths.settings_path())
	print("DUEL EMOTES: %d checks, %d failed" % [_checks, _fail])
	get_tree().quit(int(_fail > 0))
