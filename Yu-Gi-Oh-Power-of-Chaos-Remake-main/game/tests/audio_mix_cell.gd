extends Node
## Cell: the launcher's three sliders each move their own bus, and what the defaults are.
##
## The user said the music drowns the character voices and asked for two sliders. The sliders
## exist, so this measures the wiring instead of reading it: move each slider through the same
## call the pointer drag uses (_set_volume_from -> _set_voice_volume / _set_volume /
## _set_sfx_volume), and record all three bus levels every time.
##
##   A (medida) the default bus levels on a fresh launch, before anything is touched.
##   B (defecto) the voice slider at 0 and at 100 moves Duel Voice and leaves the other two alone.
##   C (defecto) the music slider at 0 and at 100 moves Duel Music and leaves the other two alone.
##   D (defecto) the effects slider at 0 and at 100 moves Effects and leaves the other two alone.
##   E (control) the players are routed where the mix assumes: the music player on Duel Music, the
##               speech player on Duel Voice, and the launcher music bus feeding Duel Music.
##
##   xvfb-run -a godot --path game res://tests/audio_mix_cell.tscn -- --storage=/tmp/poc9
## Sale con 1 si alguna comprobacion falla.

const BUSES := ["Duel Music", "Duel Voice", "Effects"]

var _fails := 0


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


func _db(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return 999.0
	return AudioServer.get_bus_volume_db(i)


func _muted(bus: String) -> bool:
	var i := AudioServer.get_bus_index(bus)
	return i >= 0 and AudioServer.is_bus_mute(i)


func _snap() -> Dictionary:
	var d := {}
	for b in BUSES:
		d[b] = [_db(b), _muted(b)]
	return d


func _show(tag: String, s: Dictionary) -> void:
	var parts := []
	for b in BUSES:
		parts.append("%s=%.1fdB%s" % [b, s[b][0], " MUTE" if s[b][1] else ""])
	print("BUS %s %s" % [tag, "  ".join(parts)])


func _same(a: Dictionary, b: Dictionary, keys: Array) -> bool:
	for k in keys:
		if a[k][0] != b[k][0] or a[k][1] != b[k][1]:
			return false
	return true


func _ready() -> void:
	Assets.set_language("a")
	Assets.lang = "a"
	_run.call_deferred()


func _run() -> void:
	await _frames(4)

	# A: defaults, before any slider is touched.
	var fresh := _snap()
	_show("DEFAULT", fresh)
	print("PERCENT default music=%d voice=%d sfx=%d" % [Audio.music_percent, Audio.voice_percent, Audio.sfx_percent])
	_check(_db("Duel Voice") != 999.0, "the Duel Voice bus exists")
	_check(_db("Duel Music") != 999.0, "the Duel Music bus exists")
	_check(_db("Effects") != 999.0, "the Effects bus exists")
	# The music default is 70% out of the box (Audio.MUSIC_DEFAULT_PERCENT), the answer to the user's
	# report that the music drowns the voices. Voices and effects stay at full.
	_check(Audio.music_percent == 70, "A the music default is 70%% (%d)" % Audio.music_percent)
	_check(absf(_db("Duel Music") - Audio.percent_to_db(70)) < 0.2,
			"A the music bus starts at the 70%% level (%.2f dB, curve says %.2f)" % [_db("Duel Music"), Audio.percent_to_db(70)])
	_check(_db("Duel Voice") == 0.0 and _db("Effects") == 0.0,
			"A voices and effects still start at full (%.1f / %.1f dB)" % [_db("Duel Voice"), _db("Effects")])

	var ctl: Node2D = load("res://scenes/launcher/launcher_controls.gd").new()
	add_child(ctl)
	await _frames(4)
	_check(absf(float(ctl.get("volume")) - 0.7) < 0.001, "A the launcher slider shows the 70%% default (%s)" % str(ctl.get("volume")))

	# B/C/D: each slider, through the pointer path, at 0 and at 100.
	var arms := [["voice", 1, "Duel Voice"], ["music", 0, "Duel Music"], ["effects", 2, "Effects"]]
	for arm: Array in arms:
		var name: String = arm[0]
		var row: int = arm[1]
		var bus: String = arm[2]
		var r: Rect2 = ctl.call("_slider_rect", row)
		var others := BUSES.filter(func(b): return b != bus)
		var before := _snap()
		ctl.call("_set_volume_from", r.position.x, row)
		await _frames(2)
		var at0 := _snap()
		_show("%s@0" % name, at0)
		_check(at0[bus][0] <= -79.0 and at0[bus][1], "%s slider at 0 silences %s (%.1f dB, mute=%s)" % [name, bus, at0[bus][0], str(at0[bus][1])])
		_check(_same(before, at0, others), "%s slider at 0 leaves %s alone" % [name, str(others)])
		ctl.call("_set_volume_from", r.position.x + r.size.x, row)
		await _frames(2)
		var at100 := _snap()
		_show("%s@100" % name, at100)
		_check(absf(at100[bus][0]) < 0.01 and not at100[bus][1], "%s slider at 100 puts %s at 0 dB, unmuted (%.1f dB)" % [name, bus, at100[bus][0]])
		_check(_same(before, at100, others), "%s slider at 100 leaves %s alone" % [name, str(others)])
		print("PCT %s -> voice=%d music=%d sfx=%d" % [name, Audio.voice_percent, Audio.music_percent, Audio.sfx_percent])

	# A second pass at a mid value, so a slider wired to a fixed 0/100 is not mistaken for a curve.
	var rv: Rect2 = ctl.call("_slider_rect", 1)
	ctl.call("_set_volume_from", rv.position.x + rv.size.x * 0.5, 1)
	await _frames(2)
	_show("voice@50", _snap())
	print("PCT voice@50 -> voice=%d" % Audio.voice_percent)

	# E: routing.
	var music_player: AudioStreamPlayer = Audio.get("_music")
	var speech: AudioStreamPlayer = Audio.get("_speech")
	_check(music_player != null and String(music_player.bus) == "Duel Music", "the music player is on Duel Music (%s)" % (String(music_player.bus) if music_player else "none"))
	_check(speech != null and String(speech.bus) == "Duel Voice", "the speech player is on Duel Voice (%s)" % (String(speech.bus) if speech else "none"))
	var lm := AudioServer.get_bus_index("Launcher Music")
	var lm_send := String(AudioServer.get_bus_send(lm)) if lm >= 0 else "none"
	_check(lm_send == "Duel Music", "the launcher music bus feeds Duel Music (%s)" % lm_send)

	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
