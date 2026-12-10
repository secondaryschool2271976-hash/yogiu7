extends SceneTree
## La revelacion del panel de detalle tiene que terminar en un tiempo de reloj, no en un numero de
## ticks, y tiene que hacerlo al mismo ritmo en todas las frecuencias de fotograma.
##
##   godot --headless --path game -s res://tests/card_detail_reveal_time_test.gd
##
## La celda conduce la revelacion como la conducen las tres pantallas. Antes del arreglo eso es un
## `step()` por tick nativo con el acumulador de NativeClock y su tope de 4 ticks por fotograma, y
## por debajo de 7.5 fps ese tope recorta el reloj y la revelacion se estira. Despues del arreglo la
## clase toma el delta y reparte el texto en un presupuesto de SEGUNDOS, asi que la misma celda mide
## lo mismo en las dos formas: usa `advance(delta)` si existe y, si no, la conduce como la conducen
## las pantallas de este commit.
##
## El presupuesto que se exige aqui es el de la especificacion, escrito en esta celda y no leido de
## la clase: hasta 60 palabras en REVEAL_SECONDS, de ahi arriba a 80 palabras por segundo, y nunca
## mas de REVEAL_MAX_SECONDS.
##
## Tres familias de comprobaciones:
##   A) a cada longitud y frecuencia, la revelacion acaba dentro de su ventana de reloj;
##   B) en cada longitud, la diferencia entre la frecuencia mas rapida y la mas lenta cabe en un
##      fotograma de la mas lenta - lo que un arreglo por ticks no puede cumplir;
##   C) el suelo y el techo del presupuesto son los de la especificacion.
## Exit code 1 on any failed check.

const REVEAL_SECONDS := 0.75
const REVEAL_MAX_SECONDS := 2.0
const REVEAL_WORDS_PER_SECOND := 80.0
const LENGTHS := [20, 45, 90]
const RATES := [60, 30, 17, 5]

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


## El presupuesto de la especificacion: suelo, ritmo y techo.
func _budget(words: int) -> float:
	return clampf(float(words) / REVEAL_WORDS_PER_SECOND, REVEAL_SECONDS, REVEAL_MAX_SECONDS)


func _text(words: int) -> String:
	var out := ""
	for i in words:
		out += ("palabra%d " % i)
	return out.strip_edges()


## Segundos de reloj hasta que el texto entero esta visible, conduciendo la clase como la conducen
## las pantallas en este arbol.
func _measure(reveal: RefCounted, text: String, fps: int, clock_driven: bool) -> Dictionary:
	reveal.reset(text, false)
	var delta := 1.0 / float(fps)
	var clock := [0.0]
	var elapsed := 0.0
	var frames := 0
	while reveal.visible < text.length() and frames < fps * 20:
		elapsed += delta
		frames += 1
		if clock_driven:
			clock[0] = minf(clock[0] + NativeClock.ticks(delta), 4.0)
			while clock[0] >= 1.0:
				clock[0] -= 1.0
				reveal.step()
		else:
			reveal.advance(delta)
	return {"elapsed": elapsed, "frames": frames, "visible": reveal.visible}


func _run() -> void:
	var assets: Node = root.get_node("/root/Assets")
	assets.lang = "e"
	var reveal: RefCounted = load("res://core/card_detail_reveal.gd").new()
	var clock_driven: bool = not reveal.has_method("advance")
	print("REVEAL driver=%s rates=%s lengths=%s" % [
			"the screens' tick loop (pre-fix)" if clock_driven else "advance(delta)",
			str(RATES), str(LENGTHS)])

	for words in LENGTHS:
		var text := _text(words)
		var budget := _budget(words)
		var times := {}
		for fps in RATES:
			var r := _measure(reveal, text, fps, clock_driven)
			times[fps] = r["elapsed"]
			var delta := 1.0 / float(fps)
			print("REVEAL %3d words at %2d fps: %.3f s (budget %.3f s) after %d frames, visible=%d/%d" % [
					words, fps, r["elapsed"], budget, r["frames"], r["visible"], text.length()])
			_check("%d words at %d fps: ends inside its %.3f s window" % [words, fps, budget],
				r["elapsed"] >= budget - delta and r["elapsed"] <= budget + delta, "%.3f s" % r["elapsed"])
			_check("%d words at %d fps: the whole text is shown" % [words, fps],
				r["visible"] >= text.length(), "%d of %d" % [r["visible"], text.length()])
		var fastest: float = times[RATES[0]]
		var slowest: float = times[RATES[RATES.size() - 1]]
		var one_frame := 1.0 / float(RATES[RATES.size() - 1])
		print("REVEAL %3d words: spread %.3f s (fastest %.3f, slowest %.3f), one slow frame %.3f s" % [
				words, slowest - fastest, fastest, slowest, one_frame])
		_check("%d words: the finish time does not depend on the frame rate" % words,
			slowest - fastest <= one_frame, "%.3f s apart" % (slowest - fastest))

	# C: the floor and the ceiling are the ones in the specification.
	print("REVEAL budget floor for 60 words = %.3f s, ceiling for 200 words = %.3f s" % [
			_budget(60), _budget(200)])
	_check("60 words sit exactly on the floor", is_equal_approx(_budget(60), REVEAL_SECONDS), "%.3f" % _budget(60))
	_check("200 words sit exactly on the ceiling", is_equal_approx(_budget(200), REVEAL_MAX_SECONDS), "%.3f" % _budget(200))
	var ninety := _measure(reveal, _text(90), 60, clock_driven)
	_check("90 words are paced, not blurred (about 1.1 s at 60 fps)",
		absf(ninety["elapsed"] - _budget(90)) <= 1.0 / 60.0, "%.3f s against %.3f s" % [ninety["elapsed"], _budget(90)])

	print("card detail reveal time: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
