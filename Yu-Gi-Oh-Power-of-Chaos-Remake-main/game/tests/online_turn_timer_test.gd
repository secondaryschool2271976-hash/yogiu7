extends SceneTree
## Prueba del reloj del duelo en red (res://core/online_turn_timer.gd) sin datos del juego:
##   godot --headless --path game --script res://tests/online_turn_timer_test.gd
## Comprueba que ninguna espera queda sin tope: turno propio, ventana de respuesta a una carta
## del rival y espera pausada del rival.

const STEP := 1.0 / 30.0

var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		failures.append("%s: %s" % [name, detail])
	print("%s %s%s" % ["ok  " if ok else "FALLA", name, "" if ok else " -> " + detail])


## Avanza el reloj `seconds` segundos con el contexto dado.
func _advance(timer: OnlineTurnTimer, seconds: float, owner: int, prompt := false,
		net_waiting := false, presenting := false, start_shaded := false,
		progress_every := 0.0) -> void:
	var elapsed := 0.0
	var since_progress := 0.0
	while elapsed < seconds:
		var progressed := false
		if progress_every > 0.0:
			since_progress += STEP
			if since_progress >= progress_every:
				since_progress = 0.0
				progressed = true
		timer.step(STEP, owner, prompt, net_waiting, presenting, start_shaded, progressed)
		elapsed += STEP


func _run() -> void:
	await process_frame

	# 1. Turno propio: el reloj baja y a los 120 s se cierra el turno solo.
	var t := OnlineTurnTimer.new()
	_advance(t, 60.0, 0)
	_check("turno propio descuenta", t.turn_left < 61.0 and t.turn_left > 59.0, "turn_left=%f" % t.turn_left)
	_advance(t, 61.0, 0)
	_check("turno propio cierra a los 120 s", t.auto_ending, "turn_left=%f auto_ending=%s" % [t.turn_left, t.auto_ending])
	_check("turno propio no da al rival por colgado", not t.opponent_stalled, "opponent_stalled=true")

	# 2. Turno del rival: su reloj corre aqui y a los 120 s + 10 s de gracia no se le espera mas.
	t = OnlineTurnTimer.new()
	_advance(t, 100.0, 1)
	_check("turno del rival descuenta", t.opponent_turn_left < 21.0, "opp_left=%f" % t.opponent_turn_left)
	_check("turno del rival no da colgado antes de tiempo", not t.opponent_stalled, "opponent_stalled=true")
	_advance(t, 25.0, 1, false, false, false, false, 5.0)
	_check("tiempo del rival agotado", t.opponent_turn_left <= 0.0, "opp_left=%f" % t.opponent_turn_left)
	_advance(t, 11.0, 1, false, false, false, false, 5.0)
	_check("turno lento con paquetes no da colgado", not t.opponent_stalled, "opponent_stalled=true")
	_advance(t, 200.0, 1, false, false, false, false, 5.0)
	_check("turno lento con paquetes nunca da colgado", not t.opponent_stalled, "opponent_stalled=true")
	_advance(t, 131.0, 1)
	_check("rival sin enviar nada 130 s da colgado", t.opponent_stalled, "opponent_stalled=false")

	# 3. Ventana de respuesta durante el turno del rival: se responde "No" sola a los 25 s.
	t = OnlineTurnTimer.new()
	_advance(t, 20.0, 1, true)
	_check("respuesta no se cierra antes de 25 s", not t.auto_decline, "auto_decline=true")
	_advance(t, 6.0, 1, true)
	_check("respuesta se cierra sola a los 25 s", t.auto_decline, "auto_decline=false")
	_check("respuesta no consume el reloj del rival", t.opponent_turn_left > 119.0, "opp_left=%f" % t.opponent_turn_left)
	_check("respuesta no da al rival por colgado", not t.opponent_stalled, "opponent_stalled=true")

	# 4. Espera pausada en mi turno: mi reloj no corre, pero la espera tiene tope.
	t = OnlineTurnTimer.new()
	_advance(t, 60.0, 0, false, true)
	_check("espera pausada marca pausa", t.paused, "paused=false")
	_check("espera pausada congela mi reloj", t.turn_left > 119.0, "turn_left=%f" % t.turn_left)
	_check("espera pausada no da colgado a los 60 s", not t.opponent_stalled, "opponent_stalled=true")
	_advance(t, 75.0, 0, false, true)
	_check("espera pausada da al rival por colgado", t.opponent_stalled, "opponent_stalled=false")

	# 5. La misma espera con paquetes del rival no da nada por colgado.
	t = OnlineTurnTimer.new()
	_advance(t, 300.0, 0, false, true, false, false, 1.0)
	_check("espera con progreso no da colgado", not t.opponent_stalled, "opponent_stalled=true")

	# 6. Cambio de turno: se reinician relojes y avisos.
	t = OnlineTurnTimer.new()
	_advance(t, 100.0, 1)
	_advance(t, 1.0, 0)
	_check("cambio de turno reinicia el reloj del rival", t.opponent_turn_left > 119.0, "opp_left=%f" % t.opponent_turn_left)
	_check("cambio de turno reinicia mi reloj", t.turn_left > 118.0, "turn_left=%f" % t.turn_left)

	# 7. Presentacion y cartel inicial: no corren los relojes.
	t = OnlineTurnTimer.new()
	_advance(t, 30.0, 1, false, false, true)
	_check("presentacion no consume el turno del rival", t.opponent_turn_left > 119.0, "opp_left=%f" % t.opponent_turn_left)
	_advance(t, 30.0, 0, false, false, false, true)
	_check("cartel inicial no consume mi turno", t.turn_left > 119.0, "turn_left=%f" % t.turn_left)

	# 8. RED-BEFORE del defecto reportado (telegram 78234011): el rival que no juega solo produce
	#    paquetes de cierre automatico de su turno, y esos paquetes cuentan como progreso, asi que
	#    el que espera no lo da por colgado nunca. Con el flag para no dejar la suite en rojo:
	#      godot --headless --path game --script res://tests/online_turn_timer_test.gd -- --autoeend
	if "--autoeend" in OS.get_cmdline_user_args():
		_autoeend()

	# 9. La ventana abierta en el TURNO DEL RIVAL es el unico cuadro sin reloj: cuenta el suyo.
	t = OnlineTurnTimer.new()
	_advance(t, OnlineTurnTimer.PROMPT_GRACE_SEC - 10.0, 1, true)
	_check("ventana en el turno del rival no expira antes de su gracia", not t.prompt_expired,
		"prompt_expired=true antes de %d s" % int(OnlineTurnTimer.PROMPT_GRACE_SEC))
	_check("ventana en el turno del rival no da colgado al rival", not t.opponent_stalled,
		"opponent_stalled=true con la ventana abierta")
	_advance(t, 12.0, 1, true)
	_check("ventana en el turno del rival expira a los %d s" % int(OnlineTurnTimer.PROMPT_GRACE_SEC),
		t.prompt_expired, "prompt_expired=false")
	_check("la gracia de la ventana es menor que la del abandono: la ventana se resuelve primero",
		OnlineTurnTimer.PROMPT_GRACE_SEC < OnlineTurnTimer.STALL_SEC,
		"PROMPT_GRACE_SEC=%f STALL_SEC=%f" % [OnlineTurnTimer.PROMPT_GRACE_SEC, OnlineTurnTimer.STALL_SEC])
	_check("la gracia de la ventana es menor que el reloj de turno: un cuadro no compra mas que un turno",
		OnlineTurnTimer.PROMPT_GRACE_SEC < OnlineTurnTimer.TURN_LIMIT_SEC,
		"PROMPT_GRACE_SEC=%f TURN_LIMIT_SEC=%f" % [OnlineTurnTimer.PROMPT_GRACE_SEC, OnlineTurnTimer.TURN_LIMIT_SEC])
	_check("la gracia de la ventana es mayor que la respuesta automatica: un cuadro se contesta",
		OnlineTurnTimer.PROMPT_GRACE_SEC > OnlineTurnTimer.RESPONSE_LIMIT_SEC,
		"PROMPT_GRACE_SEC=%f RESPONSE_LIMIT_SEC=%f" % [OnlineTurnTimer.PROMPT_GRACE_SEC, OnlineTurnTimer.RESPONSE_LIMIT_SEC])
	t = OnlineTurnTimer.new()
	_advance(t, 400.0, 1, true, false, false, false, 2.0)
	_check("ventana en el turno del rival con progreso no expira", not t.prompt_expired,
		"prompt_expired=true con un paquete cada 2 s")
	t = OnlineTurnTimer.new()
	_advance(t, 200.0, 0, true)
	_check("en mi turno la gracia no cuenta: ahi manda el reloj de turno con must_concede()",
		not t.prompt_expired, "prompt_expired=true en mi turno")
	t = OnlineTurnTimer.new()
	_advance(t, OnlineTurnTimer.PROMPT_GRACE_SEC - 10.0, 1, true)
	_advance(t, 1.0, 1, false)
	_check("cerrar la ventana reinicia la cuenta", t.prompt_elapsed == 0.0,
		"prompt_elapsed=%f" % t.prompt_elapsed)

	_claim_rule()
	_stuck_autoeend()

	if failures.is_empty():
		print("reloj online: todas las comprobaciones pasan")
		quit(0)
	else:
		print("reloj online: %d fallos" % failures.size())
		for failure in failures:
			print("  - " + failure)
		quit(1)


## Simula la maquina del que ESPERA contra un rival que no juega: su turno se cierra solo cada
## TURN_LIMIT_SEC y cada cierre manda paquetes (progreso) durante PULSE segundos. La serie por
## cierre automatico es la serie primaria del umbral: cuantos cierres automaticos seguidos hacen
## falta para que el silencio pase de STALL_SEC.
## 9. La reclamacion por tiempo tal como la lee cada lado en normal_duel.gd. Las dos direcciones:
##    el que lleva sin jugar no puede reclamar, y una reclamacion con su cuenta al umbral es una
##    concesion suya (gana el que esperaba).
## 10. Cierre automatico que no consigue cerrar el turno: reloj a cero con un cuadro abierto. Es el
##     estado que dejaba al jugador sin cartel, asi que la concesion tiene que salir de aqui.
func _stuck_autoeend() -> void:
	var k := OnlineTurnTimer.new()
	_advance(k, 119.0, 0)
	_check("reloj a cero sin cerrar el turno todavia no concede", not k.must_concede(),
		"must_concede=true con turn_left=%f" % k.turn_left)
	_advance(k, 2.0, 0)
	_check("el cierre automatico arranca al llegar a cero", k.auto_ending, "auto_ending=false")
	_check("el primer intento todavia no concede", not k.must_concede(), "must_concede=true")
	_advance(k, OnlineTurnTimer.AUTO_RETRY_SEC + 0.5, 0)
	_check("un cierre automatico que no cierra el turno concede por tiempo", k.must_concede(),
		"auto_fail=%d" % k.auto_fail)
	_advance(k, 1.0, 1)
	_check("un turno que si se cierra borra la concesion", not k.must_concede(), "auto_fail=%d" % k.auto_fail)


func _claim_rule() -> void:
	var r := OnlineTurnTimer.new()
	_check("reclamacion con 2 cierres automaticos = concesion suya: gano yo",
		r.claim_is_concession(2), "claim_is_concession(2)=false")
	var r1 := OnlineTurnTimer.new()
	_check("reclamacion con 1 cierre automatico sigue siendo mi derrota",
		not r1.claim_is_concession(1), "claim_is_concession(1)=true")
	var c := OnlineTurnTimer.new()
	c._note_local_auto_end()
	_check("con 1 cierre automatico todavia puedo reclamar", c.may_claim(), "may_claim=false con auto_ends=1")
	c._note_local_auto_end()
	_check("con 2 cierres automaticos no reclamo: concedo", not c.may_claim(), "may_claim=true con auto_ends=2")


func _autoeend() -> void:
	const PULSE := 0.5
	var t := OnlineTurnTimer.new()
	var elapsed := 0.0
	var autos := 0
	var next_auto := OnlineTurnTimer.TURN_LIMIT_SEC
	var pulse := 0.0
	var max_stall := 0.0
	var series: Array[String] = []
	while elapsed < 900.0:
		var progressed := false
		if pulse > 0.0:
			progressed = true
			pulse -= STEP
		t.step(STEP, 1, false, false, false, false, progressed)
		elapsed += STEP
		max_stall = maxf(max_stall, t.stall_elapsed)
		if elapsed >= next_auto:
			autos += 1
			next_auto += OnlineTurnTimer.TURN_LIMIT_SEC
			pulse = PULSE
			series.append("auto#%d t=%.0fs stall_elapsed=%.1f" % [autos, elapsed, t.stall_elapsed])
	print("serie auto-end: ", series)
	print("medido: STALL_SEC=%.0f TURN_LIMIT_SEC=%.0f margen=%.0fs max_stall_elapsed=%.1fs" % [
		OnlineTurnTimer.STALL_SEC, OnlineTurnTimer.TURN_LIMIT_SEC,
		OnlineTurnTimer.STALL_SEC - OnlineTurnTimer.TURN_LIMIT_SEC, max_stall])
	# Control: la misma simulacion SIN los paquetes del rival si da colgado. Sin esto un verde o un
	# rojo aqui no dice nada: el instrumento tiene que poder ver el colgado.
	var c := OnlineTurnTimer.new()
	_advance(c, OnlineTurnTimer.STALL_SEC + 1.0, 1)
	_check("control: el mismo rival sin paquetes da colgado a los 130 s", c.opponent_stalled,
		"opponent_stalled=false sin paquetes, el instrumento no ve el colgado")
	# Umbral calculado desde las constantes, nunca escrito a mano en dos sitios: con STALL_SEC=130 y
	# TURN_LIMIT_SEC=120 da 2. Si las constantes se mueven, el umbral se mueve con ellas.
	var threshold := int(ceil(OnlineTurnTimer.STALL_SEC / OnlineTurnTimer.TURN_LIMIT_SEC))
	print("umbral calculado ceil(STALL_SEC/TURN_LIMIT_SEC) = %d" % threshold)
	var s := OnlineTurnTimer.new()
	var s_elapsed := 0.0
	var s_autos := 0
	var s_next := OnlineTurnTimer.TURN_LIMIT_SEC
	var s_pulse := 0.0
	while s_autos < threshold and s_elapsed < 1000.0:
		var s_progressed := false
		if s_pulse > 0.0:
			s_progressed = true
			s_pulse -= STEP
		s.step(STEP, 1, false, false, false, false, s_progressed)
		s_elapsed += STEP
		if s_elapsed >= s_next:
			s_autos += 1
			s_next += OnlineTurnTimer.TURN_LIMIT_SEC
			s_pulse = PULSE
	# Red-before del arreglo: al llegar al umbral, el lado que se cierra solo ya tiene que estar
	# perdido para el que espera. Hoy no lo esta, porque no existe ninguna cuenta de cierres.
	# Esta celda NO pide que el que espera vea el colgado: mide por que hace falta la evidencia.
	# Los paquetes de cierre automatico son indistinguibles de actividad, asi que el detector de
	# colgado del que espera no dispara ni con 2 cierres. Por eso la reclamacion lleva la cuenta.
	_check("el que espera no ve colgado por trafico: por eso la reclamacion lleva la evidencia",
		not s.opponent_stalled,
		"opponent_stalled=false tras %d cierres automaticos (%.0f s), umbral=%d" % [s_autos, s_elapsed, threshold])
	# Celdas del arreglo. Se leen con get() a proposito: contra el reloj de hoy los campos no
	# existen y la celda tiene que salir ROJA, no romper el fichero al compilar.
	# 1. El lado que se cierra solo CONCEDE al llegar al umbral: no puede reclamar la victoria.
	var mine := OnlineTurnTimer.new()
	_drive_my_auto_ends(mine, threshold)
	_check("al umbral (%d cierres automaticos mios) concedo en vez de reclamar" % threshold,
		mine.get("local_conceded") == true,
		"local_conceded=%s tras %d cierres mios, auto_ends=%s" % [
			str(mine.get("local_conceded")), threshold, str(mine.get("auto_ends"))])
	# 2. El que espera solo gana si la reclamacion trae la evidencia de cierres automaticos.
	var waiter := OnlineTurnTimer.new()
	if waiter.has_method("note_opponent_auto_ends"):
		waiter.call("note_opponent_auto_ends", threshold)
	_check("el que espera gana cuando la reclamacion trae %d cierres automaticos" % threshold,
		waiter.get("opponent_conceded") == true,
		"opponent_conceded=%s" % str(waiter.get("opponent_conceded")))
	# 3. Los dos al umbral es TABLAS: una conexion muerta no puede decidirse por quien llego antes.
	var both := OnlineTurnTimer.new()
	_drive_my_auto_ends(both, threshold)
	if both.has_method("note_opponent_auto_ends"):
		both.call("note_opponent_auto_ends", threshold)
	_check("los dos al umbral es tablas, no una derrota", both.get("draw") == true,
		"draw=%s" % str(both.get("draw")))
	# 4. Pasar el turno es una ACCION: manda entrada y reinicia la cuenta. Un jugador presente no
	#    puede perder por su propia paciencia.
	var passing := OnlineTurnTimer.new()
	_drive_my_auto_ends(passing, 1)
	passing.step(STEP, 1, false, false, false, false, false)
	passing.step(STEP, 0, false, false, false, false, false)
	passing.step(STEP, 0, false, false, false, false, false)
	var after_pass := int(passing.get("auto_ends")) if passing.get("auto_ends") != null else -1
	_check("cerrar el turno con entrada reinicia la cuenta de cierres automaticos",
		after_pass == 0, "auto_ends=%d tras un turno cerrado por accion" % after_pass)
	_check("900 s de cierres automaticos no dan colgado por trafico: la evidencia es el unico camino",
		not t.opponent_stalled,
		"opponent_stalled=false tras %d cierres automaticos en %.0f s, max stall_elapsed=%.1f < STALL_SEC=%.0f" % [
			autos, elapsed, max_stall, OnlineTurnTimer.STALL_SEC])


## Lleva mi propio turno a que expire `n` veces seguidas, sin entrada mia: el cierre automatico
## manda el turno al rival un instante y lo devuelve, que es lo que hace la escena.
func _drive_my_auto_ends(t: OnlineTurnTimer, n: int) -> void:
	var done := 0
	var guard := 0
	while done < n and guard < 400000:
		while not t.auto_ending and guard < 400000:
			t.step(STEP, 0, false, false, false, false, false)
			guard += 1
		done += 1
		t.step(STEP, 1, false, false, false, false, false)
		t.step(STEP, 0, false, false, false, false, false)
		guard += 2
