extends SceneTree
## Ausencia en red (460): quien se queda sin jugar, y a quien se le cobra.
##   godot --headless --path game --script res://tests/online_absence_test.gd
## La pregunta del jugador: "el rival no juega, se acaba el tiempo y pierdo yo". El que espera
## gana; el que no esta pierde; dos ausentes es tablas.

var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		failures.append("%s: %s" % [name, detail])
	print("%s %s%s" % ["ok  " if ok else "FALLA", name, "" if ok else " -> " + detail])


func _run() -> void:
	await process_frame
	var th := OnlineAbsence.THRESHOLD
	var span := OnlineAbsence.IDLE_SPAN_SEC

	# El rival se queda sin jugar y yo estoy delante: gano.
	_check("el que espera gana cuando el rival se ausenta",
		OnlineAbsence.decide(th, 0, span, true, true) == OnlineAbsence.I_WIN,
		"no reclame la victoria con el rival ausente y yo presente")

	# La victoria no se reclama mientras el turno es mio: el aviso se rechazaria y seria tablas.
	_check("la victoria espera a que el turno sea suyo",
		OnlineAbsence.decide(th, 0, span, true, false) == OnlineAbsence.NOTHING,
		"reclame la victoria con mi turno")

	# Nadie decide antes de que corra el reloj local.
	_check("el reloj local tiene que agotarse antes de decidir",
		OnlineAbsence.decide(th, 0, span - 1.0, true, true) == OnlineAbsence.NOTHING,
		"decidi antes de que corriera el reloj local")

	# Un aviso repetido no adelanta nada: el umbral es el umbral.
	_check("bajo el umbral no se decide nada",
		OnlineAbsence.decide(th - 1, 0, span, true, true) == OnlineAbsence.NOTHING,
		"decidi con el rival por debajo del umbral")

	# Yo soy el que no juega: pierdo, y el rival cobra.
	_check("el ausente pierde",
		OnlineAbsence.decide(0, th, span, false, false) == OnlineAbsence.I_CONCEDE,
		"no me di por perdido siendo yo el ausente")

	# Los dos ausentes: tablas, no victoria para nadie.
	_check("dos ausentes es tablas",
		OnlineAbsence.decide(th, th, span, false, true) == OnlineAbsence.DRAW,
		"di una victoria con los dos lados ausentes")

	# Sin que el jugador toque nada, la ventaja de turnos basta: el rival lleva mas cerrados por reloj.
	_check("la ventaja de turnos basta sin tocar la pantalla",
		OnlineAbsence.decide(th, th - 1, span, false, true) == OnlineAbsence.I_WIN,
		"no reclame la victoria con un turno de ventaja")

	# Y al reves: si el que lleva mas cerrados soy yo, pierdo.
	_check("el que lleva mas turnos cerrados pierde",
		OnlineAbsence.decide(th - 1, th, span, true, false) == OnlineAbsence.I_CONCEDE,
		"no me di por perdido llevando mas turnos cerrados")

	# Un jugador presente con su propio reloj agotado no regala la victoria: gana.
	_check("presente con los dos relojes agotados gana",
		OnlineAbsence.decide(th, th, span, true, true) == OnlineAbsence.I_WIN,
		"no reclame la victoria estando presente")

	# Idempotencia por indice de turno: el mismo aviso dos veces cuenta una.
	var a := OnlineAbsence.new()
	a.note_turn(1)
	a.note_peer_auto_end(1)
	a.note_peer_auto_end(1)
	_check("un aviso repetido del mismo turno cuenta una vez",
		a.peer_run() == 1, "conte %d turnos" % a.peer_run())
	# Dos turnos suyos seguidos, los dos cerrados por reloj: la racha es dos aunque yo jugara el mio.
	a.note_turn(0)
	a.note_turn(1)
	a.note_peer_auto_end(3)
	_check("dos turnos suyos cerrados por reloj son racha dos",
		a.peer_run() == 2, "conte %d turnos" % a.peer_run())
	# Un turno suyo jugado de verdad corta la racha entera.
	a.note_turn(0)
	a.note_turn(1)
	_check("un turno suyo jugado corta la racha",
		a.peer_run() == 0, "conte %d turnos" % a.peer_run())

	# El reloj de inactividad solo corre mientras hay una racha abierta.
	var b := OnlineAbsence.new()
	b.note_turn(0)
	b.note_turn(1)
	b.note_peer_auto_end(2)
	b.step(10.0)
	var open_span := b.idle_span
	b.note_turn(0)
	b.note_turn(1)
	b.step(10.0)
	_check("el reloj se reinicia cuando vuelve el juego real",
		is_equal_approx(open_span, 10.0) and is_equal_approx(b.idle_span, 0.0),
		"open=%f now=%f" % [open_span, b.idle_span])

	if failures.is_empty():
		print("ausencia en red: todas las comprobaciones pasan")
		quit(0)
	else:
		print("ausencia en red: %d fallos" % failures.size())
		for f in failures:
			print("  - " + f)
		quit(1)
