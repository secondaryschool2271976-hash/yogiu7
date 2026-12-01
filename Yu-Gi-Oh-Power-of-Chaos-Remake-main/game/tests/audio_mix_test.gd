extends SceneTree
## Ajustes del launcher: volumen de musica de fondo y de voces, separados, guardados y aplicados a sus buses.

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok: fails += 1

func _initialize() -> void:
	await process_frame
	await process_frame
	var ls: Node = root.get_node("LauncherSettings")
	var audio: Node = root.get_node("Audio")
	# 1. Bus propios, separados de Master.
	var mi := AudioServer.get_bus_index("BG Music")
	var vi := AudioServer.get_bus_index("Character Voice")
	check("buses BG Music y Character Voice existen", mi >= 0 and vi >= 0 and mi != vi)
	check("musica de fondo del juego usa BG Music", audio._music.bus == &"BG Music")
	check("voz de Kaiba usa Character Voice", audio._speech.bus == &"Character Voice")
	check("musica del launcher cuelga de BG Music", AudioServer.get_bus_send(AudioServer.get_bus_index("Launcher Music")) == &"BG Music")
	# 2. Independencia.
	ls.music_percent = 30; ls.voice_percent = 100; ls.save_preferences()
	check("musica 30 %: bus musica ~0.30", absf(db_to_linear(AudioServer.get_bus_volume_db(mi)) - 0.30) < 0.01)
	check("musica 30 %: bus voz sigue en 1.0", absf(db_to_linear(AudioServer.get_bus_volume_db(vi)) - 1.0) < 0.01)
	ls.music_percent = 100; ls.voice_percent = 60; ls.save_preferences()
	check("voz 60 %: bus voz ~0.60", absf(db_to_linear(AudioServer.get_bus_volume_db(vi)) - 0.60) < 0.01)
	check("voz 60 %: bus musica sigue en 1.0", absf(db_to_linear(AudioServer.get_bus_volume_db(mi)) - 1.0) < 0.01)
	ls.music_percent = 0; ls.voice_percent = 100; ls.save_preferences()
	check("musica 0: bus musica mudo, voz no", AudioServer.is_bus_mute(mi) and not AudioServer.is_bus_mute(vi))
	# 3. Guardado y recarga.
	ls.music_percent = 20; ls.voice_percent = 80; ls.save_preferences()
	ls.music_percent = 100; ls.voice_percent = 100
	ls.reload_preferences()
	check("recarga: musica 20, voz 80", ls.music_percent == 20 and ls.voice_percent == 80)
	check("recarga aplica los buses", audio.bus_percent(&"BG Music") == 20 and audio.bus_percent(&"Character Voice") == 80)
	var cfg := ConfigFile.new(); cfg.load(root.get_node("Paths").settings_path())
	check("en el archivo de ajustes", int(cfg.get_value("launcher", "bg_music_percent", -1)) == 20 and int(cfg.get_value("launcher", "voice_percent", -1)) == 80)
	# 4. Clasificacion de voces en los tres juegos.
	for rel in ["yugi/voice/internal/yugi_22.wav", "joey/voice/internal/joey_01.ogg", "kaiba/voice/internal/ka09.wav"]:
		check("voz: " + rel, audio.is_voice_line(rel))
	for rel in ["yugi/voice/internal/return.wav", "yugi/voice/stream/bgm.wav", "kaiba/voice/internal/ka.wav", "common/sfx/hit.wav"]:
		check("no es voz: " + rel, not audio.is_voice_line(rel))
	# 5. Valores de salida y limites.
	ls.music_percent = 999; ls.voice_percent = -5; ls.save_preferences(); ls.reload_preferences()
	check("limites 0..100", ls.music_percent == 100 and ls.voice_percent == 0)
	# restaurar
	ls.music_percent = 100; ls.voice_percent = 100; ls.save_preferences()
	print("audio_mix_test fails=%d" % fails)
	quit(0 if fails == 0 else 1)
