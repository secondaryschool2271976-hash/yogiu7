extends SceneTree
## Launcher gear panel: music and voice volume (0..100, step 1, perceptual curve, own buses) and the
## dub (voice language) selector. Run: godot --headless --path . -s res://tests/audio_volume_dub_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _bus_db(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func _run() -> void:
	var audio: Node = root.get_node("/root/Audio")
	var assets: Node = root.get_node("/root/Assets")
	var ls: Node = root.get_node("/root/LauncherSettings")
	var settings_path: String = root.get_node("/root/Paths").settings_path()
	var backup := FileAccess.get_file_as_bytes(settings_path) if FileAccess.file_exists(settings_path) else PackedByteArray()
	var had_file := FileAccess.file_exists(settings_path)

	# --- volume curve and buses
	var seen := {}
	for p in [10, 20, 50, 100]:
		audio.set_music_percent(p)
		seen[snappedf(_bus_db(&"Duel Music"), 0.01)] = p
	_check("10, 20, 50, 100 give four different bus levels", seen.size() == 4, str(seen.keys()))
	audio.set_music_percent(10)
	_check("music 10 = -40 dB on the Duel Music bus", is_equal_approx(_bus_db(&"Duel Music"), -40.0), str(_bus_db(&"Duel Music")))
	audio.set_music_percent(50)
	_check("music 50 = -12 dB", absf(_bus_db(&"Duel Music") + 12.04) < 0.05, str(_bus_db(&"Duel Music")))
	audio.set_music_percent(100)
	_check("music 100 = 0 dB, not muted", _bus_db(&"Duel Music") == 0.0 and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Duel Music")))
	audio.set_music_percent(1)
	_check("music 1 = floor -80 dB and not muted", _bus_db(&"Duel Music") == -80.0 and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Duel Music")))
	audio.set_music_percent(0)
	_check("only 0 mutes", AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Duel Music")))
	audio.set_music_percent(12)
	audio.set_voice_percent(17)
	_check("12 and 17 are reachable and independent (music 12, voice 17)", audio.music_percent == 12 and audio.voice_percent == 17)
	_check("voice bus level differs from music bus level", _bus_db(&"Duel Voice") != _bus_db(&"Duel Music"))
	audio.set_voice_percent(100)
	_check("lowering music leaves voice bus untouched", _bus_db(&"Duel Voice") == 0.0)
	_check("character voice players sit on the Voice bus", audio.is_character_voice("yugi/voice/internal/yugi_01.wav") and audio._speech.bus == &"Duel Voice")
	_check("sound effects are not character voice", not audio.is_character_voice("yugi/voice/internal/decide.wav"))
	_check("music player sits on the Music bus", audio._music.bus == &"Duel Music")
	_check("CONTROL: 20 is not -40 dB", not is_equal_approx(audio.percent_to_db(20), -40.0))

	# --- launcher panel: step 1 on mouse and keyboard
	var controls: Node2D = load("res://scenes/launcher/launcher_controls.gd").new()
	root.add_child(controls)
	await process_frame
	var r: Rect2 = controls._slider_rect(0)
	var hit := {}
	for i in range(0, int(r.size.x) * 4 + 1):
		controls._set_volume_from(r.position.x + float(i) / 4.0, false)
		hit[roundi(controls.volume * 100.0)] = true
	var all_steps := true
	for k in range(0, 101):
		if not hit.has(k):
			all_steps = false
	_check("mouse drag reaches every percent 0..100 (step 1)", all_steps, "missing=%s" % str(range(0, 101).filter(func(k): return not hit.has(k))))
	controls._set_volume(0.10)
	controls.nudge_volume(false, 1)
	controls.nudge_volume(false, 1)
	_check("keyboard: 10 +1 +1 = 12", roundi(controls.volume * 100.0) == 12 and audio.music_percent == 12, str(controls.volume))
	controls._set_voice_volume(0.16)
	controls.nudge_volume(true, 1)
	_check("keyboard: voice 16 +1 = 17, reaches the Voice bus", roundi(controls.voice_volume * 100.0) == 17 and audio.voice_percent == 17 and is_equal_approx(_bus_db(&"Duel Voice"), audio.percent_to_db(17)))
	controls.nudge_volume(true, -1)
	_check("keyboard: step down by 1", audio.voice_percent == 16)
	controls.muted = false
	controls._set_volume(0.5)
	_check("launcher music level uses the same curve (50% = 0.25 amplitude)", is_equal_approx(controls.level(), 0.25), str(controls.level()))
	_check("selectors start after three slider rows", controls.SLIDERS == 3 and controls._reset_row() == controls.OPTION_KEYS.size() + 3 + (1 if controls._mobile_controls() else 0))
	_check("panel rows fit the panel", controls._row_rect(controls._repo_row()).end.y <= controls._panel_rect().size.y + controls._panel_rect().position.y, str(controls._row_rect(controls._repo_row())))

	# --- persistence of volume
	controls._set_volume(0.12)
	controls._set_voice_volume(0.17)
	controls._save()
	audio.set_music_percent(99)
	audio.set_voice_percent(99)
	audio.load_saved_volumes()
	_check("12 / 17 persist and reload to the buses", audio.music_percent == 12 and audio.voice_percent == 17)

	# --- title Options writes the same setting
	audio.set_voice_percent(17)
	audio.set_option_volume(12)
	_check("title Options step 12 sets music only (80%), voice untouched", audio.music_percent == 80 and audio.voice_percent == 17)
	audio.set_music_percent(12)
	_check("title Options shows the launcher value, not 15", audio.option_position() == 2, str(audio.option_position()))
	var title_src := FileAccess.get_file_as_string("res://scenes/title/title_screen.gd")
	_check("title screen no longer resets the level on open", not title_src.contains("Audio.set_option_volume(_options.volume)"))

	# --- dub
	assets._index["yugi/voice/a/internal/x.wav"] = "/tmp/dub_a/x.wav"
	assets._index["yugi/voice/e/internal/x.wav"] = "/tmp/dub_e/x.wav"
	assets._voice_packs["yugi"] = {"languages": ["a", "e"], "default": "e"}
	assets.lang = "a"
	assets.dub_override = ""
	var rel := "yugi/voice/internal/x.wav"
	_check("dub follows the UI language by default (a)", assets.resolve(rel) == "/tmp/dub_a/x.wav", assets.resolve(rel))
	ls.set_dub_language("e")
	_check("dub e: same line resolves to the English file", assets.resolve(rel) == "/tmp/dub_e/x.wav", assets.resolve(rel))
	_check("dub e: UI language and card text language unchanged", assets.lang == "a" and assets.text_language() == "ara")
	ls.set_dub_language("a")
	_check("dub a: Arabic file again", assets.resolve(rel) == "/tmp/dub_a/x.wav")
	assets.lang = "e"
	_check("dub a with English UI still plays Arabic voices", assets.resolve(rel) == "/tmp/dub_a/x.wav" and assets.voice_language("yugi") == "a")
	ls.set_dub_language("e")
	assets.dub_override = ""
	ls.reload_preferences()
	_check("dub choice persists across a reload", ls.dub_language == "e" and assets.dub_override == "e" and assets.resolve(rel) == "/tmp/dub_e/x.wav")
	assets.lang = "a"
	_check("CONTROL: with dub e the Arabic file is not returned", assets.resolve(rel) != "/tmp/dub_a/x.wav")
	controls._cycle_option(controls.OPTION_KEYS.find("dub"), 1)
	_check("panel selector toggles the dub (e -> a)", assets.dub_lang() == "a" and ls.dub_language == "a")
	controls._cycle_option(controls.OPTION_KEYS.find("dub"), 1)
	_check("panel selector toggles back (a -> e), UI language untouched", assets.dub_lang() == "e" and assets.lang == "a")

	# restore the user's settings file
	if had_file:
		var f := FileAccess.open(settings_path, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(settings_path)
	print("audio volume + dub: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
