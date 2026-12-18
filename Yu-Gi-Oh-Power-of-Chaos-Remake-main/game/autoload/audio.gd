extends Node
## Musica y efectos del original (WAV PCM en data/<juego>/voice/{stream,internal}).

var _music := AudioStreamPlayer.new()
var _sfx: Array[AudioStreamPlayer] = []
## Las voces KaNN comparten un interlocutor. Las llamadas directas del motor no
## esperan al buffer, por lo que deben conservar el orden aunque avance el duelo.
var _speech := AudioStreamPlayer.new()
var _speech_queue: Array[Dictionary] = []
var _cache := {}
var _music_path := ""
var _music_rel_path := ""
## Segundo campo de la tabla de musica (0x5ada40): 1 en bucle (escenario, menu...), 0 una sola
## vez (j_win, j_lose, j_get, j_bm).
var _music_loop := true
var _bg_paused := false
var _bg_prev_master_mute := false

## INTERRUPTOR GENERAL DE AUDIO. true = todo el audio (musica, efectos y voces) esta apagado y
## aislado del juego: no se carga ningun archivo de sonido, y el motor sigue sin esperar a los
## sonidos (sfx_finished devuelve true, igual que con el volumen en 0). Los archivos de audio NO
## se borran. Para reactivar el audio: cambiar a false (una sola linea).
const AUDIO_DISABLED := false
## true = el audio suena tambien en menus, launcher, editor de mazos y lista de cartas (sonido completo).
const MENU_SOUND := true
const DUEL_SCREENS := ["replay_viewer.gd", "bust_up_scene.gd", "bust_up_rival.gd", "janken_scene.gd", "janken_kaiba.gd", "janken_joey.gd", "joey_native_duel.gd"]
const SFX_CHANNELS := 6
const LAUNCHER_MUSIC_BUS := &"Launcher Music"
## Duel mix chosen in the launcher gear panel (0..100, step 1). Each has its own bus under Master,
## so lowering one never lowers the other. Effects are everything that is neither music nor a
## character voice (duel sounds, card moves, UI clicks), the same three sliders the panel shows.
const MUSIC_BUS := &"Duel Music"
const VOICE_BUS := &"Duel Voice"
const SFX_BUS := &"Effects"
const VOLUME_FLOOR_DB := -80.0
var music_percent := 100
var voice_percent := 100
var sfx_percent := 100
## Niveles del volumen de opciones (0..15) a 0..127: DAT_005adb40.
const LEVELS := [0, 35, 65, 85, 95, 104, 107, 110, 113, 115, 117, 119, 121, 123, 125, 127]

## Nivel general (DAT_005adb80, 0..127). 0x5841d0: cada sonido suena a volumen*nivel/127, que
## 0x584c20 pasa a centesimas de dB de DirectSound: v * 10000 / 127 - 10000.
var level := 127
## Tablas originales de los tres ejecutables, exportadas por re/scripts/export_audio_tables.py.
## Clave por juego/canal/nombre: decide.wav de Joey tiene116, Yugi/Kaiba124.
var _native := {}
## Ajustes de nivel por archivo, en dB, sumados encima de la tabla nativa. Solo nombran
## archivos concretos: un nombre que no este aqui conserva su volumen original intacto.
## card_move.wav: medido en la copia de datos (RMS -24.7 dBFS, mediana de sus hermanos de
## voice/internal -17.3 dBFS), +6 dB lo lleva a -18.7 dBFS. +6 es el tope acordado (el valor
## calculado era +7.4). El WAV no se toca: comparten archivo el robo, el movimiento de carta y
## el mezclado del mazo, asi que los tres suben juntos.
const ASSET_GAIN_DB := {
	"yugi/voice/internal/card_move.wav": 6.0,
	"kaiba/voice/internal/card_move.wav": 6.0,
	"joey/voice/internal/card_move.wav": 6.0,
}
## Joey5c0460: solo buffers clase2 (tablas stream), incluidos los de canales SFX.
var _fades := {}
var _fade_clock := 0.0


## Reproducciones del original (--ui-replay): el fin de cada sonido se mide en fotogramas del
## juego (un tick nativo cada uno), no en tiempo real. La reproduccion puede ir mas rapida o mas
## lenta que el reloj (capturas, motor sin tope) y una voz no debe durar mas o menos ticks por ello.
var game_clock := false
## Cotejo por valores (joey_full_duel_capture.gd): nombres de archivo pedidos, como ui_values.js
## registra las llamadas a 583e10/5865b0/5c03d0 del original.
var played_log: Array[String] = []
var log_played := false
var _game_ends := {}
var _game_speech_end := 0


func _ready() -> void:
	reload_native_tables()
	_setup_players()
	load_saved_volumes()
	game_clock = Paths.cmdline_value("ui-replay") != ""


func reload_native_tables() -> void:
	_native.clear()
	var table := Paths.data_dir.path_join("common/audio_native.json")
	if not FileAccess.file_exists(table):
		# A warning, not an error: the table only carries per-sound volume and loop, and every
		# caller falls back to volume 127 and loop true, so a tree with no data pack yet still
		# plays. As an ERROR it failed LAUNCHERGATE on every tree without the pack, because the
		# gate refuses any log line containing "ERROR:" - a permanently red step that teaches
		# readers to skip the line that would catch a real one. Measured 18 Dec: the probe's
		# launcher, footer and controls all valid, this line the only one charged.
		push_warning("audio: %s is missing; the native audio table stays empty" % table)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(table))
	if parsed is Dictionary:
		_native = parsed
	else:
		push_error("audio: %s did not parse to an object; the native audio table stays empty" % table)


func _setup_players() -> void:
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, LAUNCHER_MUSIC_BUS)
	for bus_name in [MUSIC_BUS, VOICE_BUS, SFX_BUS]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	# La musica del launcher entra por el bus de musica: el deslizador la regula.
	AudioServer.set_bus_send(AudioServer.get_bus_index(LAUNCHER_MUSIC_BUS), MUSIC_BUS)
	_music.bus = MUSIC_BUS
	_music.finished.connect(func() -> void:
		if _music_loop: _music.play())
	add_child(_music)
	for i in SFX_CHANNELS:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx.append(p)
	add_child(_speech)
	_speech.bus = VOICE_BUS
	_speech.finished.connect(_advance_speech)
	_sfx.append(_speech)


func set_launcher_music_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(LAUNCHER_MUSIC_BUS), muted)


## true si la pantalla actual es un duelo (o su presentacion). Fuera de ahi no suena nada.
func in_duel_screen() -> bool:
	if MENU_SOUND: return true
	var screen: Node = Game._screen if is_instance_valid(Game) else null
	if not is_instance_valid(screen): return false
	var script: Script = screen.get_script()
	while script != null:
		if str(script.resource_path).get_file() in DUEL_SCREENS: return true
		script = script.get_base_script()
	return false


func preload_music(rel_path: String) -> void:
	if AUDIO_DISABLED or not in_duel_screen(): return
	var path := Assets.resolve(rel_path)
	if not path.is_empty():
		_load(path)


func play_music(rel_path: String, loop := true) -> void:
	if log_played: played_log.append(rel_path.get_file().to_lower())
	if AUDIO_DISABLED or not in_duel_screen(): return
	var path := Assets.resolve(rel_path)
	if path == "" or path == _music_path:
		return
	_music_loop = loop and bool(_native.get(rel_path.to_lower(), {}).get("loop", true))
	_music_path = path
	_music_rel_path = rel_path
	_music.stream = _load(path)
	_fades.erase(_music)
	_music.set_meta("native_audio_class", 2 if "/voice/stream/" in rel_path else 1)
	_music.volume_db = _db(rel_path)
	_music.play()


func music_path() -> String:
	return _music_rel_path


func stop_music() -> void:
	_fades.erase(_music)
	_music_rel_path = ""
	_music_path = ""
	_music.stop()


func stop_all() -> void:
	stop_music()
	_speech_queue.clear()
	if _match_found_player != null and _match_found_player.playing:
		_match_found_player.stop()
	for p in _sfx:
		_fades.erase(p)
		p.stop()
		p.stream = null
	_music.stream = null


func pause_for_background() -> void:
	if _bg_paused:
		return
	_bg_paused = true
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		_bg_prev_master_mute = AudioServer.is_bus_mute(master_idx)
		AudioServer.set_bus_mute(master_idx, true)
	if _music.playing:
		_music.stream_paused = true
	for p: AudioStreamPlayer in _sfx:
		if p.playing:
			p.stop()
	if _match_found_player != null and _match_found_player.playing:
		_match_found_player.stop()
	_speech_queue.clear()
	# Trim cached WAV buffers except current music to keep Android RAM low in background.
	var keep_keys: Array[String] = []
	if _music_path != "" and _cache.has(_music_path):
		keep_keys.append(_music_path)
	for key: Variant in _cache.keys():
		if not (str(key) in keep_keys):
			_cache.erase(key)


func resume_from_background() -> void:
	if not _bg_paused:
		return
	_bg_paused = false
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, _bg_prev_master_mute)
	if _music.stream != null and _music.stream_paused:
		_music.stream_paused = false


func voice_disabled(rel_path: String) -> bool:
	var path := rel_path.replace("\\", "/").to_lower()
	return LauncherSettings.fast_play and (path.begins_with("yugi/voice/internal/yugi_") or path.begins_with("joey/voice/internal/joey_") or _is_kaiba_speech(path))


func play_sfx(rel_path: String) -> void:
	if log_played: played_log.append(rel_path.get_file().to_lower())
	if AUDIO_DISABLED or not in_duel_screen(): return
	if voice_disabled(rel_path): return
	if level == 0: return # 583d40/583e10: sonido deshabilitado.
	var path := Assets.resolve(rel_path)
	if path == "":
		return
	if game_clock:
		_note_game_end(path, rel_path)
	if _is_kaiba_speech(rel_path):
		var stream := _load(path)
		if stream == null: return
		_speech_queue.append({"path": path, "rel_path": rel_path, "stream": stream})
		if not _speech.playing: _advance_speech()
		return
	for p in _sfx:
		if p == _speech: continue
		if not p.playing:
			_fades.erase(p)
			p.set_meta("native_audio_class", 2 if "/voice/stream/" in rel_path else 1)
			p.bus = VOICE_BUS if is_character_voice(rel_path) else SFX_BUS
			p.stream = _load(path)
			p.volume_db = _db(rel_path)
			p.play()
			return


## Voz que avisa de la ventana de respuesta opcional (Si/No) del duelo: una por personaje, la
## del duelo que se esta jugando. Van en res:// (no en los datos del original) porque son del
## port. Se reproducen tal como las mando el usuario (mp3), sin re-codificar.
const RESPONSE_PROMPT := {
	"yugi": "res://assets/audio/response/yugi.mp3",
	"kaiba": "res://assets/audio/response/kaiba.mp3",
	"joey": "res://assets/audio/response/joey.mp3",
}
## Registro de avisos pedidos (personaje:archivo), para pruebas y cotejo. Se apunta aunque el
## audio este silenciado: mide el disparo, no el volumen.
var response_prompt_log: Array[String] = []
## Avisos que llegaron a sonar en un reproductor (no solo a pedirse).
var response_prompt_played := 0
## Bus en que sono cada aviso, para cotejar en el APK que no coge el de voces.
var response_prompt_bus_log: Array[String] = []


## Voz de la ventana de respuesta opcional del duelo (ver RESPONSE_PROMPT). Suena al crearse la
## ventana Si/No, en el mismo fotograma, para que el aviso llegue antes de que el rival espere.
## Va por el bus de efectos y no por el de voces: es el aviso de que hay que contestar, y tiene
## que seguir sonando aunque el jugador baje las voces. El canal es de efectos y se reutiliza,
## asi que el bus se fija en cada disparo: si no, hereda el de la ultima voz que lo uso. Antes
## del play, para que no suene ni un fotograma por el bus heredado. Sin bus de efectos, Master.
## El mp3 lo carga _load, que ya lo entiende en el head; aqui no se toca.
func play_response_prompt(game_id: String) -> void:
	var path := str(RESPONSE_PROMPT.get(game_id, ""))
	response_prompt_log.append("%s:%s" % [game_id, path.get_file()])
	if path == "" or AUDIO_DISABLED or not in_duel_screen(): return
	if level == 0: return
	var stream := _load(path)
	if stream == null: return
	var bus: StringName = SFX_BUS if AudioServer.get_bus_index(SFX_BUS) >= 0 else &"Master"
	for p in _sfx:
		if p == _speech: continue
		if not p.playing:
			_fades.erase(p)
			p.set_meta("native_audio_class", 1)
			p.bus = bus
			p.stream = stream
			p.volume_db = _db(path)
			p.play()
			response_prompt_played += 1
			response_prompt_bus_log.append(str(p.bus))
			return

## Aviso de rival encontrado en el emparejamiento online: una voz por personaje, la del duelo que
## se va a jugar. Van en res:// (no en los datos del original) porque son del port. Suena por el
## bus de efectos para que se oiga aunque el jugador baje las voces, y en un reproductor propio
## (fuera del grupo de 6) para que ninguna voz del duelo se lo quite y para poder reiniciarlo si
## llega un segundo emparejamiento mientras sigue sonando: el aviso es el momento en que el
## jugador puede dejar el movil, asi que tiene que oirse entero y desde el principio.
const MATCH_FOUND := {
	"yugi": "res://assets/audio/match_found/yugi.mp3",
	"kaiba": "res://assets/audio/match_found/kaiba.mp3",
}
## El aviso tiene que oirse por encima de la musica del launcher, no fundido con ella, y los dos
## mp3 llegan a -0.4 dBFS: a volumen pleno la suma recortaba (medido, pico 1.21 en el bus Master).
## Asi que mientras suena el aviso la musica baja este tanto y vuelve sola al acabar. -6 dB deja el
## aviso unos 4 dB por encima de la musica en RMS, sin recorte.
const MATCH_FOUND_DUCK_DB := -12.0
## Y el propio aviso entra 3 dB por debajo de su pico (-0.4 dBFS): asi la suma con la musica
## duckeada se queda por debajo de fondo de escala. Medido: sin esto el bus Master recortaba.
const MATCH_FOUND_GAIN_DB := -6.0
## Los dos mp3 no vienen al mismo nivel (RMS -15.4 y -13.9 dBFS): Kaiba entra 1.5 dB mas bajo para
## que ninguno de los dos recorte al sumarse con la musica. Medido en el bus Master.
const MATCH_FOUND_TRIM_DB := {"kaiba": -1.5}
var _match_found_duck: Timer
var _match_found_player: AudioStreamPlayer
## Registro de avisos pedidos (personaje:archivo), para pruebas y cotejo. Se apunta aunque el
## audio este silenciado: mide el disparo, no el volumen.
var match_found_log: Array[String] = []
## Avisos que llegaron a sonar en el reproductor (no solo a pedirse).
var match_found_played := 0
## Veces que un segundo aviso reinicio uno que seguia sonando.
var match_found_restarts := 0


func play_match_found(game_id: String) -> void:
	var path := str(MATCH_FOUND.get(game_id, ""))
	match_found_log.append("%s:%s" % [game_id, path.get_file()])
	if path == "" or AUDIO_DISABLED or not in_duel_screen(): return
	if level == 0: return
	var stream := _load(path)
	if stream == null: return
	if _match_found_player == null:
		_match_found_player = AudioStreamPlayer.new()
		add_child(_match_found_player)
	var bus: StringName = SFX_BUS if AudioServer.get_bus_index(SFX_BUS) >= 0 else &"Master"
	if _match_found_player.playing:
		match_found_restarts += 1
		_match_found_player.stop()
	_match_found_player.set_meta("native_audio_class", 1)
	_match_found_player.bus = bus
	_match_found_player.stream = stream
	_match_found_player.volume_db = _db(path) + MATCH_FOUND_GAIN_DB + float(MATCH_FOUND_TRIM_DB.get(game_id, 0.0))
	_match_found_player.play()
	match_found_played += 1
	_duck_music_for(stream.get_length())


## Baja el bus de musica mientras suena el aviso y lo devuelve al nivel del deslizador al acabar.
## Un segundo aviso reinicia el contador: la musica sigue baja hasta que el ultimo termina.
func _duck_music_for(seconds: float) -> void:
	var idx := AudioServer.get_bus_index(MUSIC_BUS)
	if idx < 0:
		return
	if _match_found_duck == null:
		_match_found_duck = Timer.new()
		_match_found_duck.one_shot = true
		_match_found_duck.timeout.connect(_unduck_music)
		add_child(_match_found_duck)
	AudioServer.set_bus_volume_db(idx, percent_to_db(music_percent) + MATCH_FOUND_DUCK_DB)
	_match_found_duck.start(maxf(seconds, 0.1))


func _unduck_music() -> void:
	var idx := AudioServer.get_bus_index(MUSIC_BUS)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, percent_to_db(music_percent))


## Fotograma del juego en que acaba el sonido; las frases de Kaiba van en cola, una tras otra.
func _note_game_end(path: String, rel_path: String) -> void:
	var stream := _load(path)
	if stream == null: return
	var start: int = Debug._frame
	if _is_kaiba_speech(rel_path):
		start = maxi(start, _game_speech_end)
	_game_ends[path] = start + int(ceil(stream.get_length() * NativeClock.HZ))
	if _is_kaiba_speech(rel_path):
		_game_speech_end = _game_ends[path]


func _is_kaiba_speech(rel_path: String) -> bool:
	var rel := rel_path.replace("\\", "/").to_lower()
	if not rel.begins_with("kaiba/voice/internal/"): return false
	var file := rel.get_file().get_basename()
	return file.length() == 4 and file.begins_with("ka") and file.substr(2).is_valid_int()


func _advance_speech() -> void:
	if _speech_queue.is_empty(): return
	var next: Dictionary = _speech_queue.pop_front()
	_fades.erase(_speech)
	_speech.set_meta("native_audio_class", 1)
	_speech.stream = next.stream
	_speech.volume_db = _db(next.rel_path)
	_speech.play()


## 583ed0/584290: terminado cuando el buffer ya no reproduce; sin sonido devuelve1.
func sfx_finished(rel_path: String) -> bool:
	if AUDIO_DISABLED or not in_duel_screen(): return true
	if voice_disabled(rel_path): return true
	if level == 0: return true
	var path := Assets.resolve(rel_path)
	if game_clock:
		return Debug._frame >= int(_game_ends.get(path, 0))
	for queued in _speech_queue:
		if queued.path == path: return false
	var stream: AudioStream = _cache.get(path)
	if stream == null: return true
	for player in _sfx:
		if player.stream == stream and player.playing: return false
	return true


## Perceptual curve: amplitude = (percent/100)^2, i.e. dB = 40*log10(percent/100).
## 1 = -80 dB (floor), 10 = -40, 20 = -28, 50 = -12, 100 = 0. Only 0 is silent.
static func percent_to_db(percent: int) -> float:
	var p := clampi(percent, 0, 100)
	if p <= 0:
		return VOLUME_FLOOR_DB
	return maxf(40.0 * log(p / 100.0) / log(10.0), VOLUME_FLOOR_DB)


static func percent_to_amplitude(percent: int) -> float:
	var p := clampi(percent, 0, 100) / 100.0
	return p * p


func _apply_bus(bus_name: StringName, percent: int) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, percent_to_db(percent))
	AudioServer.set_bus_mute(idx, percent <= 0)


func set_music_percent(percent: int) -> void:
	music_percent = clampi(percent, 0, 100)
	_apply_bus(MUSIC_BUS, music_percent)


func set_voice_percent(percent: int) -> void:
	voice_percent = clampi(percent, 0, 100)
	_apply_bus(VOICE_BUS, voice_percent)
	if voice_percent <= 0:
		_speech_queue.clear()
		_speech.stop()


func set_sfx_percent(percent: int) -> void:
	sfx_percent = clampi(percent, 0, 100)
	_apply_bus(SFX_BUS, sfx_percent)


## Same keys the launcher panel writes (launcher/music_volume and launcher/voice_volume, 0..1).
## The music starts at 70% on a fresh install: at 100% it masks the character voices, which are
## short bursts at a similar peak over a continuous track. The slider still reaches 100%.
const MUSIC_DEFAULT_PERCENT := 70


func load_saved_volumes() -> void:
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	set_music_percent(roundi(clampf(float(config.get_value("launcher", "music_volume", MUSIC_DEFAULT_PERCENT / 100.0)), 0.0, 1.0) * 100.0))
	set_voice_percent(roundi(clampf(float(config.get_value("launcher", "voice_volume", 1.0)), 0.0, 1.0) * 100.0))
	set_sfx_percent(roundi(clampf(float(config.get_value("launcher", "sfx_volume", 1.0)), 0.0, 1.0) * 100.0))


func save_volumes() -> void:
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	config.set_value("launcher", "music_volume", music_percent / 100.0)
	config.set_value("launcher", "voice_volume", voice_percent / 100.0)
	config.set_value("launcher", "sfx_volume", sfx_percent / 100.0)
	config.save(Paths.settings_path())


## Title Options slider (0..15, the original's 16 positions) controls the MUSIC bus only. The voice
## level has its own slider (launcher gear panel) and this one must never write it. It writes the same
## music key the gear panel uses, so both show the same value.
## It never runs on its own at start, so it cannot reset a level set in the launcher.
func set_option_volume(v: int) -> void:
	var percent := roundi(clampi(v, 0, 15) * 100.0 / 15.0)
	set_music_percent(percent)
	if is_instance_valid(LauncherSettings):
		LauncherSettings.music_percent = music_percent
	save_volumes()


func option_position() -> int:
	return clampi(roundi(music_percent * 15.0 / 100.0), 0, 15)


## 5c1960/5c0a90: centesimas dB enteras, minimo5, contador duracion+1.
## No alarga un fundido existente. A -5000 o menos se detiene inmediatamente.
func fade_native(duration: int) -> void:
	for player in [_music] + _sfx:
		if not player.playing or int(player.get_meta("native_audio_class", 1)) != 2: continue
		var pending: Dictionary = _fades.get(player, {})
		if not pending.is_empty() and duration + 1 > int(pending.remaining): continue
		var volume := roundi(maxf(player.volume_db, -100.0) * 100.0)
		if volume <= -5000:
			_stop_faded(player)
			continue
		var span := maxi(5, duration)
		_fades[player] = {"volume":volume,"step":int(float(-5000-volume)/span),"remaining":span+1}


func _process(delta: float) -> void:
	# Al salir de un duelo al menu se corta cualquier sonido que siga.
	if (_music.playing or not _music_path.is_empty()) and not in_duel_screen():
		stop_all()
	if _fades.is_empty():
		_fade_clock = 0.0
		return
	_fade_clock += NativeClock.ticks(delta)
	while _fade_clock >= 1.0:
		_fade_clock -= 1.0
		_native_fade_tick()


## 5c0610/5c12b0: aplicar paso, descontar contador y parar al llegar a0.
func _native_fade_tick() -> void:
	for player in _fades.keys():
		var fade: Dictionary = _fades[player]
		fade.volume = clampi(roundi(player.volume_db*100.0)+int(fade.step),-10000,0)
		player.volume_db = int(fade.volume)/100.0
		fade.remaining = int(fade.remaining)-1
		if fade.remaining == 0: _stop_faded(player)


func _stop_faded(player: AudioStreamPlayer) -> void:
	_fades.erase(player)
	player.stop()
	if player == _music:
		_music_path = ""
		_music_rel_path = ""


## Character speech (not sound effects, not music): the lines the original gates with fast play.
func is_character_voice(rel_path: String) -> bool:
	var path := rel_path.replace("\\", "/").to_lower()
	return path.begins_with("yugi/voice/internal/yugi_") or path.begins_with("joey/voice/internal/joey_") or _is_kaiba_speech(path)


func _db(rel_path: String) -> float:
	if level <= 0:
		return -INF
	var key := rel_path.to_lower()
	var own: int = _native.get(key, {}).get("volume", 127)
	var v := own * level / 127
	return (v * 10000 / 127 - 10000) / 100.0 + float(ASSET_GAIN_DB.get(key, 0.0))


func _load(path: String) -> AudioStream:
	if not _cache.has(path):
		if path.get_extension().to_lower() == "mp3":
			# An exported build ships the imported stream (.godot/imported/*.mp3str), not the raw
			# .mp3, so load() goes first: it resolves the imported resource on device and the raw
			# file in the editor. load_from_file is the fallback for a file not imported yet.
			# Without this branch an mp3 fell through to AudioStreamWAV.load_from_file and came
			# back null, so every mp3 played through Audio was silent.
			var mp3 := load(path) as AudioStreamMP3
			if mp3 == null:
				mp3 = AudioStreamMP3.load_from_file(path)
			if mp3 != null:
				mp3.loop = false
			_cache[path] = mp3
			return mp3
		if path.get_extension().to_lower() in ["ogg", "dubogg"]:
			var ogg := AudioStreamOggVorbis.load_from_file(path)
			if ogg != null:
				ogg.loop = false
			_cache[path] = ogg
			return ogg
		# install.wav tiene smpl sin bucles (numSampleLoops=0). El lector de Godot4.7
		# lo trata como bucle0..0: playing=true pero no avanza ni se oye. Los originales
		# controlan los bucles desde sus tablas/DirectSound, no desde smpl.
		var data := FileAccess.get_file_as_bytes(path)
		if data.size() >= 12 and data.slice(0, 4).get_string_from_ascii() == "RIFF":
			var pcm := data.slice(0, 12)
			var offset := 12
			while offset + 8 <= data.size():
				var length := int(data.decode_u32(offset + 4))
				var end := offset + 8 + length + (length & 1)
				if end > data.size(): break
				if data.slice(offset, offset + 4).get_string_from_ascii() != "smpl":
					pcm.append_array(data.slice(offset, end))
				offset = end
			pcm.encode_u32(4, pcm.size() - 8)
			_cache[path] = AudioStreamWAV.load_from_buffer(pcm)
		else:
			_cache[path] = AudioStreamWAV.load_from_file(path)
		if _cache[path] != null:
			_cache[path].loop_mode = AudioStreamWAV.LOOP_DISABLED
	return _cache[path]
