extends Node
## Aviso de voz de la ventana de respuesta opcional (herramienta de desarrollo; tests/ queda
## fuera del APK por export_presets.cfg).
##
##   godot --headless --path game res://tests/response_prompt_test.tscn -- \
##       --data=/ruta/data [--game=yugi|kaiba|joey] [--frames=900]
##
## Monta el tablero de flows.json "mf_atk" (Mirror Force boca abajo en la zona 5 y un monstruo en
## ataque contra el Dragon Blanco de la CPU), deja jugar a la CPU y, cada vez que el motor abre
## una ventana, la crea con el mismo nodo que usa la escena del duelo (duel_dialog_window.gd) y
## contesta "No". Cuenta las ventanas, cuantas son la pregunta de respuesta opcional (marca
## "response_prompt" del motor) y cuantas voces se pidieron (Audio.response_prompt_log).
##
## Sale con 1 si no aparece ninguna pregunta de respuesta, si alguna se abre sin la marca, si se
## pide una voz por una ventana que no es la pregunta, o si la voz no es la del personaje.

const DIALOG_WINDOW := "res://scenes/duel/duel_dialog_window.gd"
const CLIP := {"yugi": "yugi.mp3", "kaiba": "kaiba.mp3", "joey": "joey.mp3"}

var failures := 0
var dialogs := 0
var response_dialogs := 0
var other_dialogs := 0
var cues := 0
var seen: Array[String] = []
var _stub: Node


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


## Joey: el motor nativo abre su propia ventana de respuesta (FUNC_005986a0), distinta de las
## dos del motor de Yugi/Kaiba. Se pone el estado que abre la pregunta (rama de cadena, bit 0x80
## de 0xa55cea, con la carta que responde) y se llama a la rutina del motor; el adaptador
## convierte los eventos de frontera (5bf800/5bf9a0) en la ventana en su fotograma.
## No es una partida entera de Joey: es la rutina real de la ventana, medida sola.
func _joey_run(duel: Duel, game_id: String, frames: int) -> void:
	var eng = duel.engine
	var me: int = int(duel.local_native_player)
	print("joey: local_native_player=%d mode=0x%x turn=%d" % [me, int(eng.m.u8(0xa54e5c)), int(eng.m.u8(0xa577fa))])
	eng.m.set_u8(0xa55cea, 0x80)
	eng.m.set_u16(0xa55d28, 1056)
	var before := Audio.response_prompt_log.size()
	var ret: int = eng.f5986a0()
	duel._collect_native_events()
	print("joey probe: ret=%d pending=%s dialog=%s" % [ret, str(eng.response_prompt_pending), str(duel.dialog_open).substr(0, 160)])
	var tagged := bool(duel.dialog_open.get("response_prompt", false))
	print("joey: dialog=%s tagged=%s" % [str(duel.dialog_open).substr(0, 140), str(tagged)])
	if not duel.dialog_open.is_empty():
		dialogs += 1
		if tagged:
			response_dialogs += 1
		else:
			other_dialogs += 1
		var win: Node2D = load(DIALOG_WINDOW).new()
		add_child(win)
		win.setup(_stub, duel, game_id, "pregunta de prueba")
		win.free()
		duel.answer_dialog(0)
	_check(tagged, "la ventana de respuesta de Joey (5986a0) abre marcada")
	_check(Audio.response_prompt_log.size() == before + 1, "la ventana de Joey pide una voz")
	_finish(duel, game_id)


func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var game_id := _arg("game", "yugi")
	var frames := int(_arg("frames", "900"))
	var duel: Duel = Duel.create(data, game_id)
	if duel == null:
		printerr("Duel.create failed (check --data)")
		get_tree().quit(2)
		return
	var decks: Array[Dictionary] = []
	for p in 2:
		# 40 trampas de relleno (2521/2522) como en el arnes: nunca un monstruo, asi que las
		# condiciones de busqueda del mazo no se cumplen por accidente. Las cartas del tablero se
		# anaden detras para que apply_scenario pueda sacarlas del mazo.
		var main := PackedInt32Array()
		for i in 40:
			main.append(2521 + (i % 2))
		for id in [1056, 47, 81]:
			main.append(id)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	duel.start_normal(decks, int(_arg("first", "1")), 1234)
	var warns := duel.apply_scenario({
		"hands": [PackedInt32Array(), PackedInt32Array()],
		"field": [[{"card": 1056, "zone": 5, "c": 1}, {"card": 47, "zone": 0, "c": 0}],
			[{"card": 81, "zone": 0, "c": 0}]],
		"grave": [PackedInt32Array(), PackedInt32Array()],
		"lp": [],
	})
	for w in warns:
		print("  warn: ", w)
	duel.run_until_idle(4000)
	_stub = Node.new()
	_stub.set_script(_stub_script())
	_stub.set("duel", duel)
	add_child(_stub)
	if game_id == "joey":
		_joey_run(duel, game_id, frames)
		return
	var v := duel.m.u16(0xa133f2)
	duel.m.set_u16(0xa133f2, (v & ~0xe) | (2 << 1))
	print("duel: game=%s lp=%d/%d | P0 zone5=%d zone0=%d | P1 zone0=%d" % [
		game_id, CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1),
		CustomDuelOps.zone_id(duel, 0, 5), CustomDuelOps.zone_id(duel, 0, 0), CustomDuelOps.zone_id(duel, 1, 0)])
	var clicks := 0
	for i in frames:
		duel.set_frame_input(0, 0, {}, -1)
		# El boton de fase (5) como en flows.json: empuja el turno de la CPU a la batalla.
		if i % 50 == 25 and clicks < 6:
			duel.ui_phase_hover = 5
			duel.ui_mouse_click = true
			clicks += 1
		var alive: bool = duel.frame()
		if not duel.dialog_open.is_empty():
			dialogs += 1
			var tagged := bool(duel.dialog_open.get("response_prompt", false))
			if tagged:
				response_dialogs += 1
			else:
				other_dialogs += 1
			seen.append("%d:type%d%s" % [i, int(duel.dialog_open.get("type", 0)), "+resp" if tagged else ""])
			# La misma ventana que crea normal_duel._show_dialog: aqui se pide la voz.
			var win: Node2D = load(DIALOG_WINDOW).new()
			add_child(win)
			win.setup(_stub, duel, game_id, "pregunta de prueba")
			win.free()
			duel.answer_dialog(0)
		if not alive:
			break
	_finish(duel, game_id)


func _finish(duel: Duel, game_id: String) -> void:
	cues = Audio.response_prompt_log.size()
	print("dialogs=%d (response=%d other=%d) cues=%d" % [dialogs, response_dialogs, other_dialogs, cues])
	print("  windows: ", ", ".join(seen))
	print("  cue log: ", str(Audio.response_prompt_log))
	print("  played=%d" % Audio.response_prompt_played)
	var want := "%s:%s" % [game_id, CLIP.get(game_id, "?")]
	var wrong := 0
	for entry in Audio.response_prompt_log:
		if str(entry) != want:
			wrong += 1
	_check(response_dialogs > 0, "la pregunta de respuesta opcional aparece en un duelo real")
	_check(response_dialogs > 0 and cues == response_dialogs, "una voz por pregunta de respuesta (y ninguna por otra ventana)")
	_check(cues > 0 and Audio.response_prompt_played == cues, "cada aviso llega a sonar en un reproductor")
	_check(cues > 0 and wrong == 0, "la voz es la del personaje del duelo (%s)" % want)
	# 56a460 es la ventana del motor de Yugi/Kaiba. El motor de Joey tiene una sola ventana de
	# respuesta (5986a0) para local y red, medida arriba.
	if _arg("net", "0") == "1" and game_id != "joey":
		_net_probe(duel, game_id)
	print("== %d dialogs, %d response, %d cues, %d failures" % [dialogs, response_dialogs, cues, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Ventana de respuesta a la cadena del rival remoto (FUNC_0056a460, duelo en red). No hace
## falta una partida en red entera: se pone el estado que abre la pregunta (respondiendo, bit 0
## de 0xa16094, sin accion pendiente) y se llaman las dos rutinas del motor que la abren y la
## convierten en ventana, igual que en el duelo real.
func _net_probe(duel: Duel, game_id: String) -> void:
	duel.dialog_open = {}
	duel.list_open = {}
	duel.response_prompt_pending = false
	duel.m.set_u8(0xa16094, duel.m.u8(0xa16094) | 1)
	duel.m.set_u16(0xa16092, duel.m.u16(0xa16092) & ~0xe00)
	var before := Audio.response_prompt_log.size()
	var posed: int = duel.f56a460()
	var opened: int = duel.f540db0()
	var tagged := bool(duel.dialog_open.get("response_prompt", false))
	print("net: posed=%d opened=%d dialog=%s tagged=%s" % [posed, opened, str(duel.dialog_open).substr(0, 120), str(tagged)])
	_check(opened == 1 and tagged, "la ventana del rival remoto (56a460) abre marcada como pregunta de respuesta")
	if tagged:
		var win: Node2D = load(DIALOG_WINDOW).new()
		add_child(win)
		win.setup(_stub, duel, game_id, "pregunta de prueba")
		win.free()
	duel.answer_dialog(0)
	_check(Audio.response_prompt_log.size() == before + 1, "la ventana en red pide una voz")
	if Audio.response_prompt_log.size() > before:
		_check(str(Audio.response_prompt_log[before]) == "%s:%s" % [game_id, CLIP.get(game_id, "?")], "la ventana en red pide la voz del personaje")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  PASS ", what)
	else:
		print("  FAIL ", what)
		failures += 1


## Escena minima que la ventana espera: contestar y refrescar el cursor.
func _stub_script() -> GDScript:
	var gs := GDScript.new()
	gs.source_code = "extends Node\nvar duel\nvar answers := []\nvar _pointer_pos := Vector2.ZERO\nfunc _answer_dialog(v: int) -> void:\n\tanswers.append(v)\n\tduel.dialog_close(v)\nfunc _refresh_cursor(_a = false) -> void:\n\tpass\nfunc _dialog_gone(_w) -> void:\n\tpass\n"
	gs.reload()
	return gs
