extends SceneTree
## La revelacion del panel de detalle tiene que terminar en un tiempo de reloj, no en un numero de
## ticks. Este cell la conduce como la conducen las tres pantallas y mide CUANDO acaba, a varias
## frecuencias de fotograma simuladas.
##
##   godot --headless --path game -s res://tests/card_detail_reveal_time_test.gd
##
## Antes del arreglo las pantallas llaman a `step()` una vez por tick nativo, con el acumulador de
## NativeClock y su tope de 4 ticks por fotograma: por debajo de 7.5 fps ese tope recorta el reloj y
## la revelacion se estira. Despues del arreglo la clase toma el delta y reparte el texto en un
## presupuesto de SEGUNDOS, asi que la misma celda mide lo mismo en las dos formas: pregunta si la
## clase sabe avanzar por reloj y, si no, la conduce como la conducen las pantallas de este commit.
##
## Dos familias de comprobaciones, y la segunda es la que un arreglo por ticks no puede pasar:
##   A) a cada frecuencia, la revelacion acaba dentro de la ventana de reloj;
##   B) la diferencia entre la mas rapida y la mas lenta cabe en un fotograma de la mas lenta.
## Exit code 1 on any failed check.

const BUDGET := 0.75            # segundos que dura la revelacion entera
const RATES := [60, 30, 17, 5]  # fotogramas por segundo simulados
const WORDS := 45

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _run() -> void:
	var assets: Node = root.get_node("/root/Assets")
	assets.lang = "e"
	var text := ""
	for i in WORDS:
		text += ("palabra%d " % i)
	text = text.strip_edges()
	var reveal: RefCounted = load("res://core/card_detail_reveal.gd").new()
	var clock_driven: bool = not reveal.has_method("advance")
	print("REVEAL driver=%s words=%d chars=%d budget=%.2fs" % [
			"the screens' tick loop (pre-fix)" if clock_driven else "advance(delta)",
			WORDS, text.length(), BUDGET])

	var finished := {}
	for fps in RATES:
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
		finished[fps] = elapsed
		print("REVEAL %2d fps: finished at %.3f s after %d frames, visible=%d/%d" % [
				fps, elapsed, frames, reveal.visible, text.length()])
		_check("%d fps: the reveal ends inside the %.2f s window" % [fps, BUDGET],
			elapsed >= BUDGET - delta and elapsed <= BUDGET + delta, "%.3f s" % elapsed)
		_check("%d fps: the whole text is shown at the end" % fps,
			reveal.visible >= text.length(), "%d of %d" % [reveal.visible, text.length()])

	var fastest: float = finished[RATES[0]]
	var slowest: float = finished[RATES[RATES.size() - 1]]
	var one_frame := 1.0 / float(RATES[RATES.size() - 1])
	print("REVEAL spread fastest=%.3f s slowest=%.3f s delta=%.3f s, one slow frame=%.3f s" % [
			fastest, slowest, slowest - fastest, one_frame])
	_check("the finish time does not depend on the frame rate",
		slowest - fastest <= one_frame, "%.3f s apart, one slow frame is %.3f s" % [slowest - fastest, one_frame])

	print("card detail reveal time: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
