class_name OnlineTurnTimer
## Reloj del duelo en red (0xa133f2 bit 0 = jugador activo; cada lado se ve como jugador 0 y el
## rival llega por la red). Vive fuera de la escena para poder probarlo sin los datos del juego.
##
## Reglas:
##   - Quien tiene el turno dispone de TURN_LIMIT_SEC; al llegar a 0 su lado cierra el turno solo.
##   - Con una ventana abierta (respuesta a una carta, cadena, aviso propio) se responde "No" sola
##     a los RESPONSE_LIMIT_SEC, en MI turno y en el del rival: nadie retiene al otro.
##   - El rechazo automatico de MI turno es solo para el AVISO DE RESPUESTA que pide el rival (la
##     cadena, la carta, el objetivo). Una decision propia (descartar cartas, materiales de ritual)
##     no se rechaza sola ni se le toca el reloj: conserva su tiempo entero. El aviso abierto en MI
##     turno tampoco gasta mi reloj de turno mientras espera ese rechazo; pasada la ventana el reloj
##     vuelve a correr, para que un aviso que el rechazo no consigue cerrar siga teniendo salida
##     (must_concede) en vez de congelar la partida.
##   - El reloj del rival se cuenta tambien en mi lado, pero agotar el tiempo de un turno solo
##     CIERRA ESE TURNO (lo hace su maquina); nunca pierde el duelo.
##   - `opponent_stalled` (derrota por abandono) solo si de verdad no llega nada del rival: STALL_SEC
##     seguidos sin paquetes ni avance del motor, en su turno o con mi reloj pausado esperandole.
##
## El estado se lee desde la escena despues de `step()` (paused, auto_decline, auto_ending,
## turn_left, opponent_turn_left, opponent_stalled).

const TURN_LIMIT_SEC := 120.0
const OPPONENT_GRACE_SEC := 10.0
const RESPONSE_LIMIT_SEC := 25.0
## Tope de espera sin progreso antes de dar el turno del rival por colgado.
const STALL_SEC := TURN_LIMIT_SEC + OPPONENT_GRACE_SEC
## Tope de espera CON UNA VENTANA ABIERTA EN EL TURNO DEL RIVAL. Es el unico cuadro que se queda
## sin reloj: en mi turno el reloj de turno acaba en 0 y must_concede() cierra la partida, pero en
## el turno del rival mi reloj no corre, el cuadro congela stall_elapsed y el unico desenlace lo
## decidia el rival a los 130 s reclamando un abandono que no puede saber que era un cuadro.
## Medido: 130 s en el cuadro de descarte con stall_elapsed clavado en 0 y ni un paquete fuera.
##
## 100 s, y cada limite tiene su razon:
##   - MAS que la ventana de respuesta automatica (25): un cuadro se contesta, no se abandona solo.
##   - MENOS que STALL_SEC (130) y con 30 s de margen: la concesion de este lado sale antes de que
##     el rival reclame; con el mismo numero decidiria el tiempo de llegada de los paquetes.
##   - MENOS que el reloj de turno (120): un cuadro nunca compra mas tiempo que un turno entero.
##   - NO POR DEBAJO DE ~90: descartar cinco cartas o elegir materiales de ritual es una decision
##     real y cortarla a mitad es perder un duelo que el jugador estaba jugando.
## Las tres relaciones se afirman en tests/online_turn_timer_test.gd.
const PROMPT_GRACE_SEC := 100.0
## Reintento del cierre automatico cuando el motor no acepta la respuesta.
const AUTO_RETRY_SEC := 6.0
const AUTO_RETRY_TURN_SEC := 15.0

var turn_owner := -1
## Tiempo que le queda a quien tiene el turno (el mio si turn_owner == 0).
var turn_left := TURN_LIMIT_SEC
## Tiempo que le queda al rival, contado desde mi lado.
var opponent_turn_left := TURN_LIMIT_SEC
var auto_ending := false
var auto_elapsed := 0.0
var response_wait := 0.0
var auto_decline := false
var paused := false
var wait_stuck := 0.0
var stall_elapsed := 0.0
var opponent_stalled := false

## Cierres automaticos SEGUIDOS de mi turno sin entrada mia. Al llegar al umbral este lado CONCEDE:
## un lado que se cierra solo nunca puede reclamar la victoria (defecto reportado por el jugador).
var auto_ends := 0
## Cierres automaticos que el rival declara por la red. El que espera solo acepta una derrota si la
## reclamacion trae esta evidencia; sin ella no hay derrota.
var opponent_auto_ends := 0
var local_conceded := false
## Cierres automaticos que NO consiguieron cerrar el turno (el motor no acepta la respuesta: un
## cuadro que no se puede contestar solo). Es la unica senal de que el reloj a cero ya es derrota.
var auto_fail := 0
## Tiempo con una ventana local abierta en el turno del rival y sin progreso.
var prompt_elapsed := 0.0
## Esa ventana lleva mas de PROMPT_GRACE_SEC abierta: este lado pierde por tiempo.
var prompt_expired := false
var opponent_conceded := false
var draw := false


## Umbral calculado desde las constantes, nunca escrito a mano en dos sitios: 130/120 da 2.
static func auto_end_threshold() -> int:
	return int(ceil(STALL_SEC / TURN_LIMIT_SEC))


## La reclamacion del rival llega con su cuenta de cierres automaticos. Al umbral gana el que
## espera; si los dos estan al umbral son tablas, porque una conexion muerta no se decide por
## quien llego antes.
func note_opponent_auto_ends(count: int) -> void:
	opponent_auto_ends = maxi(opponent_auto_ends, count)
	opponent_conceded = opponent_auto_ends >= auto_end_threshold()
	_update_draw()


## Reloj a cero y el cierre automatico no consigue cerrar el turno: la partida esta perdida por
## tiempo. Se concede en vez de dejar que la sesion se caiga, que es lo que dejaba al jugador sin
## cartel (defecto reportado: "por que pierdo yo"). No se contesta el cuadro por el jugador: se
## abandona el cuadro y se acaba el duelo.
func must_concede() -> bool:
	return auto_fail >= 1


## Un lado que lleva cierres automaticos seguidos hasta el umbral no puede reclamar la victoria:
## es el que lleva sin jugar. Al umbral CONCEDE.
func may_claim() -> bool:
	return not local_conceded


## La reclamacion del rival, leida con su cuenta de cierres automaticos. Cierto = lo que parece una
## reclamacion es en realidad su concesion, y la victoria es mia. Por debajo del umbral la reclamacion
## es legitima (yo llevo STALL_SEC sin mandar nada) y se acepta la derrota como antes.
## Con los dos al umbral serian tablas; ese cuadro todavia no existe en el resultado (necesita
## RankedDuel, que es otro carril), asi que hoy manda la derrota de siempre.
func claim_is_concession(count: int) -> bool:
	note_opponent_auto_ends(count)
	return opponent_conceded and not draw


func _note_local_auto_end() -> void:
	auto_ends += 1
	local_conceded = auto_ends >= auto_end_threshold()
	_update_draw()


func _update_draw() -> void:
	draw = local_conceded and opponent_conceded


func reset_turn(owner: int) -> void:
	turn_owner = owner
	turn_left = TURN_LIMIT_SEC
	opponent_turn_left = TURN_LIMIT_SEC
	auto_ending = false
	auto_elapsed = 0.0
	response_wait = 0.0
	auto_decline = false
	paused = false
	wait_stuck = 0.0
	stall_elapsed = 0.0
	opponent_stalled = false
	auto_fail = 0
	prompt_expired = false


## `progressed`: llego un paquete del rival o el motor avanzo desde el paso anterior. Reinicia
## las esperas para no dar por colgado a un rival que si esta jugando.
## `prompt_is_own_decision`: la ventana abierta es una decision propia (descartar una carta,
## materiales de ritual), no el aviso de respuesta de la red. Por defecto se asume aviso, que es lo
## que mide tests/online_prompt_own_turn_test.gd; la escena pasa el valor real.
func step(delta: float, owner: int, local_prompt_open: bool, net_waiting: bool,
		presenting: bool, start_shaded: bool, progressed: bool,
		prompt_is_own_decision: bool = false) -> void:
	if owner != turn_owner:
		var was_mine := turn_owner == 0
		var acted := not auto_ending
		reset_turn(owner)
		if was_mine and acted:
			# Cerre mi turno por accion, no por tiempo: pasar el turno reinicia la cuenta.
			auto_ends = 0
			local_conceded = false
			_update_draw()
	auto_decline = false
	paused = false
	if progressed:
		wait_stuck = 0.0
		stall_elapsed = 0.0
		prompt_elapsed = 0.0
	# Presentacion y cartel inicial congelan los relojes, como antes del cambio.
	if start_shaded or presenting:
		return
	# La ventana abierta en el turno del rival no tiene otro reloj: cuenta la suya (la gracia larga
	# que concede el duelo). En mi turno el reloj de turno no la cubre: la contesta sola
	# RESPONSE_LIMIT_SEC mas abajo, sin gastar el reloj de turno.
	if turn_owner == 1 and local_prompt_open:
		prompt_elapsed += delta
		if prompt_elapsed >= PROMPT_GRACE_SEC:
			prompt_expired = true
	else:
		prompt_elapsed = 0.0
	if turn_owner == 1:
		if local_prompt_open:
			response_wait += delta
			if response_wait >= RESPONSE_LIMIT_SEC:
				auto_decline = true
		else:
			response_wait = 0.0
			opponent_turn_left = maxf(0.0, opponent_turn_left - delta)
			stall_elapsed += delta
	else:
		# MI turno. Solo el AVISO DE RESPUESTA se contesta solo aqui: si sigue abierto a los
		# RESPONSE_LIMIT_SEC se rechaza, igual que en el turno del rival. Antes response_wait se ponia
		# a cero en esta rama, asi que un aviso en mi turno no tenia reloj propio y el unico desenlace
		# era mi reloj de turno a cero (TURN_LIMIT_SEC): el aviso se comia el turno y el rival
		# reclamaba antes de que la partida lo resolviera.
		# Una decision propia (descartar cartas, materiales de ritual) no entra aqui: no se rechaza
		# sola ni se le congela el reloj, conserva su tiempo entero como antes.
		var notice_open: bool = local_prompt_open and not prompt_is_own_decision
		if notice_open:
			response_wait += delta
			if response_wait >= RESPONSE_LIMIT_SEC:
				auto_decline = true
		else:
			response_wait = 0.0
		# El aviso espera su rechazo automatico: mientras lo espera no gasta mi reloj de turno.
		var prompt_holds_clock: bool = notice_open and response_wait < RESPONSE_LIMIT_SEC
		if net_waiting and not local_prompt_open and not auto_ending:
			# Espero su respuesta (cadena o carta): mi reloj no corre, pero la espera se cuenta.
			paused = true
			wait_stuck += delta
		elif prompt_holds_clock:
			# Sin `paused`: no espero al rival, espero el rechazo automatico de mi propio aviso. La
			# espera tampoco cuenta como rival colgado (wait_stuck): el que no juega soy yo.
			wait_stuck = 0.0
		else:
			wait_stuck = 0.0
			turn_left = maxf(0.0, turn_left - delta)
		if turn_left <= 0.0:
			if not auto_ending:
				auto_ending = true
				auto_elapsed = 0.0
				_note_local_auto_end()
			elif not net_waiting:
				auto_elapsed += delta
				if auto_elapsed >= AUTO_RETRY_SEC:
					# El cierre automatico no cerro el turno: se reintenta, y se anota.
					auto_fail += 1
					# Nunca dejar al jugador sin salida si un subestado raro impide cerrar el turno.
					auto_ending = false
					auto_elapsed = 0.0
					turn_left = AUTO_RETRY_TURN_SEC
	if stall_elapsed >= STALL_SEC or wait_stuck >= STALL_SEC:
		opponent_stalled = true


## Reclamacion de abandono que llega del rival: hoy se acepta siempre y el que la recibe pierde.
## `claim` = lo que declaro el rival (1 = "creo que tienes el turno", 0 = "creo que me debes una
## respuesta"), -1 = aviso de una compilacion antigua sin datos. Extraido aqui, sin cambiar la
## conducta, para poder medir la regla en un test.
## Ranura de la mano que se elige sola cuando el motor pide descartar y el jugador no responde.
## Determinista y sin valorar cartas: siempre la primera ranura elegible, nunca la mejor.
## Devuelve -1 si no hay ninguna, y entonces no se pulsa nada.
static func auto_hand_slot(hand_n: int) -> int:
	return 0 if hand_n > 0 else -1


static func accept_forfeit_claim(claim: int, turn_owner: int, net_waiting: bool) -> bool:
	if claim < 0:
		# Aviso de una compilacion antigua, sin datos: se acepta como antes.
		return true
	if turn_owner != 0:
		# El turno es suyo: yo estoy esperando, no retengo nada. Su aviso no me acusa a mi.
		return false
	if net_waiting:
		# Tengo el turno pero mi motor espera su respuesta: el que debe mover es el.
		return false
	return true
