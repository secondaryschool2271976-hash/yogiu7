class_name NetResolveGate
## Compuerta del duelo en red: decide si el motor puede seguir avanzando mientras la
## presentacion reproduce un evento.
##
## Antes, `normal_duel._process` devolvia en cuanto habia un objeto de presentacion activo.
## Cada comando de una accion esperaba entonces su propia animacion (y la confirmacion del
## rival, que tambien espera la suya), asi que una accion con varios comandos (invocar,
## tributar, activar, batalla) sumaba segundos. El flujo de comandos y su orden NO cambian:
## solo se deja de parar el motor por la animacion, con un tope de cuanto puede adelantarse
## la presentacion.
##
## Cualquiera de estas condiciones mantiene la espera anterior (0 pasos):
##   - duelo sin red (la presentacion sigue parando el motor),
##   - el motor abre un cuadro o una lista (los dibuja la escena, no el bucle del motor),
##   - el jugador local tiene que decidir (no se le pasa el turno por detras),
##   - la presentacion va mas de `lookahead_events` eventos por detras.
##
## Interruptor de emergencia: YOGIU7_NET_LEGACY_WAIT=1 en el entorno, o un archivo vacio
## user://net_legacy_wait.flag. Con el, el duelo en red vuelve a parar el motor como antes.

## Eventos de presentacion que el motor puede adelantar antes de volver a esperar.
const DEFAULT_LOOKAHEAD_EVENTS := 4
## Pasos de motor por fotograma mientras la presentacion reproduce algo.
const DEFAULT_MAX_STEPS := 2

## En red, el motor tampoco espera a los objetos de presentacion que solo dibujan
## ("effects", "markers", "field_effect"): la presentacion es un consumidor puro (consume
## eventos, no escribe memoria del duelo ni usa su RNG), asi que adelantarse solo cambia el
## momento de cada dibujo, nunca las reglas ni el estado que ve el rival.
static var skip_visual_wait := true

static var enabled := true
static var lookahead_events := DEFAULT_LOOKAHEAD_EVENTS
static var max_steps := DEFAULT_MAX_STEPS
static var _configured := false


static func configure() -> void:
	_configured = true
	enabled = OS.get_environment("YOGIU7_NET_LEGACY_WAIT") == "" \
			and not FileAccess.file_exists("user://net_legacy_wait.flag")


static func _ensure() -> void:
	if not _configured:
		configure()


## El motor en red no espera a los objetos que solo dibujan.
static func visual_wait_skipped() -> bool:
	_ensure()
	return enabled and skip_visual_wait


## Pasos de motor permitidos en este fotograma mientras la presentacion esta ocupada.
## `backlog`: eventos que la presentacion aun tiene por delante.
static func step_budget(online: bool, presenting: bool, dialog_open: bool, list_open: bool,
		player_prompt: bool, backlog: int, steps: int) -> int:
	_ensure()
	if not enabled or not online or not presenting:
		return 0
	if dialog_open or list_open or player_prompt:
		return 0
	if backlog > lookahead_events:
		return 0
	return clampi(steps, 0, max_steps)
