extends SceneTree
## Compuerta del duelo en red: el motor sigue resolviendo mientras se reproduce el evento.
##   godot --headless --path game --script res://tests/net_resolve_gate_test.gd
##
## Comprueba las guardas de NetResolveGate y compara, con un modelo de reloj (no es una partida
## real: no hay datos del juego en el repositorio), cuanto tarda un comando en resolverse con la
## espera anterior y con la compuerta. Los dos numeros salen de las constantes reales del
## proyecto (NativeClock.HZ y DuelPresentation.ONLINE_RATE).

const GATE = preload("res://core/net_resolve_gate.gd")
## Objetos que el adaptador de Joey deja de esperar en red (leidos del fuente).
var ADAPTER_VISUAL_ONLY: Array = []
const PRESENTATION_PATH := "res://scenes/duel/duel_presentation.gd"
const HZ := 30.0
## Confirmacion del rival de ida y vuelta en el modelo (relay + movil).
const MODEL_RTT_MS := 120.0

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fail += 1


## Valor de una constante del fuente (el script de presentacion depende de autoloads y no se
## puede precargar desde una prueba sin escena).
func _constant(path: String, name: String) -> float:
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var text := line.strip_edges()
		if text.begins_with("const %s" % name):
			var value := text.split("=", true, 1)
			if value.size() == 2:
				return float(value[1].strip_edges())
	return -1.0


## Lista de cadenas de una constante del fuente, p. ej. const VISUAL_ONLY_KINDS: Array[String] = [...]
func _string_list(path: String, name: String) -> Array:
	var out: Array = []
	var text := FileAccess.get_file_as_string(path)
	var at := text.find("const %s" % name)
	if at < 0:
		return out
	var equals := text.find("=", at)
	var open_bracket := text.find("[", equals if equals >= 0 else at)
	var close_bracket := text.find("]", open_bracket)
	if open_bracket < 0 or close_bracket < 0:
		return out
	for part in text.substr(open_bracket + 1, close_bracket - open_bracket - 1).split(","):
		var value := part.strip_edges().trim_prefix("\"").trim_suffix("\"")
		if value != "":
			out.append(value)
	return out


## Pasos de motor permitidos este fotograma (misma llamada que hace normal_duel._process).
func _budget(online: bool, presenting: bool, dialog := false, list := false, prompt := false,
		backlog := 0, steps := 1) -> int:
	return GATE.step_budget(online, presenting, dialog, list, prompt, backlog, steps)


func _run() -> void:
	ADAPTER_VISUAL_ONLY = _string_list("res://scenes/duel/joey_presentation_adapter.gd", "VISUAL_ONLY_KINDS")
	GATE.configure()
	_check("la compuerta viene activa", GATE.enabled)
	_check("sin red se mantiene la espera anterior", _budget(false, true) == 0)
	_check("sin presentacion no toca el bucle normal", _budget(true, false) == 0)
	_check("cuadro del motor abierto: no avanza", _budget(true, true, true) == 0)
	_check("lista del motor abierta: no avanza", _budget(true, true, false, true) == 0)
	_check("jugador local tiene que decidir: no avanza", _budget(true, true, false, false, true) == 0)
	_check("presentacion muy por detras: no avanza",
			_budget(true, true, false, false, false, GATE.lookahead_events + 1) == 0)
	_check("red, presentacion limpia: avanza", _budget(true, true) == 1)
	_check("tope de pasos por fotograma", _budget(true, true, false, false, false, 0, 9) == GATE.max_steps)

	_check("en red el motor no espera a los objetos que solo dibujan", GATE.visual_wait_skipped())
	_check("los objetos que deciden (dialog/zone/phase) no estan en la lista",
			not ("dialog" in ADAPTER_VISUAL_ONLY) and not ("zone" in ADAPTER_VISUAL_ONLY)
			and not ("phase" in ADAPTER_VISUAL_ONLY))
	_check("la lista de objetos que solo dibujan es la esperada",
			ADAPTER_VISUAL_ONLY == ["effects", "markers", "field_effect"])

	var rate: float = _constant(PRESENTATION_PATH, "ONLINE_RATE")
	## This tree pins ONLINE_RATE to 1.0 (natural animation speed, 65e6b9b); the patch was written
	## against main, where the rate is > 1.0. The gate advance is independent of the rate.
	_check("ONLINE_RATE sigue fijo en 1.0 en este arbol", is_equal_approx(rate, 1.0))
	var ticks_per_event := 33.0
	var event_ms := ticks_per_event / HZ * 1000.0 / rate
	var commands := 6
	print("modelo: evento de %d ticks = %.0f ms a %.1fx; accion de %d comandos" %
			[int(ticks_per_event), event_ms, rate, commands])
	# Espera anterior: cada comando espera su animacion y la confirmacion del rival, que a su
	# vez espera su propia animacion.
	var old_ms := commands * (event_ms + MODEL_RTT_MS)
	# Con la compuerta: el motor resuelve cada comando en cuanto llega la confirmacion (que ya
	# no espera a la animacion del rival) y solo se detiene si la presentacion se queda 4
	# eventos por detras.
	var new_ms := commands * MODEL_RTT_MS + maxf(0.0, (commands - GATE.lookahead_events) * event_ms)
	print("modelo: antes %.0f ms, con la compuerta %.0f ms (x%.1f)" % [old_ms, new_ms, old_ms / maxf(new_ms, 1.0)])
	_check("la compuerta baja el tiempo de resolucion del modelo", new_ms < old_ms * 0.6)

	print("compuerta de red: %s" % ("ok" if _fail == 0 else "%d fallos" % _fail))
	quit(1 if _fail > 0 else 0)
