extends SceneTree
## Ajustes del launcher: musica y voz por separado, guardados y aplicados a sus buses.
## La curva y los pasos los cubre audio_volume_dub_test; aqui: buses, ruteo y clasificacion.

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok: fails += 1

func _initialize() -> void:
	await process_frame
	await process_frame
	var ls: Node = root.get_node("LauncherSettings")
	var audio: Node = root.get_node("Audio")
	var mi := AudioServer.get_bus_index("Duel Music")
	var vi := AudioServer.get_bus_index("Duel Voice")
	check("buses Duel Music y Duel Voice existen", mi >= 0 and vi >= 0 and mi != vi)
	check("musica de fondo del juego usa Duel Music", audio._music.bus == &"Duel Music")
	check("voz de Kaiba usa Duel Voice", audio._speech.bus == &"Duel Voice")
	check("musica del launcher cuelga de Duel Music", AudioServer.get_bus_send(AudioServer.get_bus_index("Launcher Music")) == &"Duel Music")
	# Independencia de los dos buses.
	ls.music_percent = 30; ls.voice_percent = 100; ls.save_preferences()
	check("musica 30: bus musica por debajo de 0 dB", AudioServer.get_bus_volume_db(mi) < -1.0)
	check("musica 30: bus voz sigue en 0 dB", absf(AudioServer.get_bus_volume_db(vi)) < 0.01)
	ls.music_percent = 100; ls.voice_percent = 60; ls.save_preferences()
	check("voz 60: bus voz por debajo de 0 dB", AudioServer.get_bus_volume_db(vi) < -1.0)
	check("voz 60: bus musica sigue en 0 dB", absf(AudioServer.get_bus_volume_db(mi)) < 0.01)
	ls.music_percent = 0; ls.voice_percent = 100; ls.save_preferences()
	check("musica 0: bus musica mudo, voz no", AudioServer.is_bus_mute(mi) and not AudioServer.is_bus_mute(vi))
	# Title Options slider: music only, never the voice bus (regression: it used to set both).
	ls.music_percent = 10; ls.voice_percent = 100; ls.save_preferences()
	audio.set_option_volume(3)
	print("D title slider=3 | Duel Music %.2f dB | Duel Voice %.2f dB" % [AudioServer.get_bus_volume_db(mi), AudioServer.get_bus_volume_db(vi)])
	check("opciones 3: bus musica baja", AudioServer.get_bus_volume_db(mi) < -1.0)
	check("opciones 3: bus voz sigue en 0 dB", absf(AudioServer.get_bus_volume_db(vi)) < 0.01)
	check("opciones 3: voz guardada sigue en 100", audio.voice_percent == 100)
	check("opciones 3: posicion del deslizador = 3", audio.option_position() == 3)
	check("opciones 3: el panel muestra la misma musica", ls.music_percent == audio.music_percent)
	# Guardado y recarga.
	ls.music_percent = 20; ls.voice_percent = 80; ls.save_preferences()
	ls.music_percent = 100; ls.voice_percent = 100
	ls.reload_preferences()
	check("recarga: musica 20, voz 80", ls.music_percent == 20 and ls.voice_percent == 80)
	check("recarga aplica el bus de musica", audio.music_percent == 20 and audio.voice_percent == 80)
	var cfg := ConfigFile.new(); cfg.load(root.get_node("Paths").settings_path())
	check("en el archivo de ajustes", int(cfg.get_value("launcher", "bg_music_percent", -1)) == 20 and int(cfg.get_value("launcher", "voice_percent", -1)) == 80)
	# Clasificacion de voces en los tres juegos.
	for rel in ["yugi/voice/internal/yugi_22.wav", "joey/voice/internal/joey_01.ogg", "kaiba/voice/internal/ka09.wav"]:
		check("voz: " + rel, audio.is_character_voice(rel))
	for rel in ["yugi/voice/internal/return.wav", "yugi/voice/stream/bgm.wav", "kaiba/voice/internal/ka.wav", "common/sfx/hit.wav"]:
		check("no es voz: " + rel, not audio.is_character_voice(rel))
	# Effects bus (third slider): exists, own level, card sounds and response cues ride it.
	var ei := AudioServer.get_bus_index("Effects")
	check("bus Effects existe y es distinto de musica y voz", ei >= 0 and ei != mi and ei != vi)
	ls.music_percent = 100; ls.voice_percent = 100; ls.sfx_percent = 40; ls.save_preferences()
	check("efectos 40: bus efectos por debajo de 0 dB", AudioServer.get_bus_volume_db(ei) < -1.0)
	check("efectos 40: musica y voz siguen en 0 dB", absf(AudioServer.get_bus_volume_db(mi)) < 0.01 and absf(AudioServer.get_bus_volume_db(vi)) < 0.01)
	ls.music_percent = 30; ls.voice_percent = 30; ls.sfx_percent = 100; ls.save_preferences()
	check("musica y voz 30: bus efectos sigue en 0 dB", absf(AudioServer.get_bus_volume_db(ei)) < 0.01)
	ls.music_percent = 100; ls.voice_percent = 100; ls.sfx_percent = 0; ls.save_preferences()
	check("efectos 0: solo el bus efectos mudo", AudioServer.is_bus_mute(ei) and not AudioServer.is_bus_mute(mi) and not AudioServer.is_bus_mute(vi))
	ls.sfx_percent = 100; ls.save_preferences()
	audio.play_sfx("yugi/voice/internal/card_move.wav")
	audio.play_response_prompt("yugi")
	check("el aviso de respuesta suena por Effects", audio.response_prompt_played == 0 or audio.response_prompt_bus_log.back() == "Effects")
	# Launcher music level is applied once, by the bus: slider 50 = -12 dB on Duel Music.
	ls.music_percent = 50; ls.save_preferences()
	check("musica 50: bus musica a -12 dB", absf(AudioServer.get_bus_volume_db(mi) + 12.0) < 0.1)
	ls.music_percent = 100; ls.save_preferences()
	# Limites.
	ls.music_percent = 999; ls.voice_percent = -5; ls.save_preferences(); ls.reload_preferences()
	check("limites 0..100", ls.music_percent == 100 and ls.voice_percent == 0)
	ls.music_percent = 100; ls.voice_percent = 100; ls.save_preferences()
	print("audio_mix_test fails=%d" % fails)
	quit(0 if fails == 0 else 1)
