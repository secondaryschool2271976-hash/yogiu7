class_name NetLatencyTrace
## Traza opcional de latencia del duelo en red (herramienta de desarrollo; sin coste apagada).
##
## Se enciende con YOGIU7_NET_TRACE=1 en el entorno, con un archivo vacio net_trace.flag en
## user://, o con el interruptor del hub online (LauncherSettings.net_trace, apagado por defecto),
## y escribe una linea por accion en user://net_latency.log. export_to() copia ese log a una ruta
## elegida por el jugador (selector de archivos del sistema) para poder adjuntarlo:
##
##   accion 2140 ms | input=0 cmd=180 anim_begin=185 anim_end=760 tx:f041=190 rx:f042=940
##            apply=905 confirm_tx=910 input_open=2140
##
## Cada marca es el tiempo desde la entrada local que abrio la accion. Sirve para ver cual de
## las etapas (animacion, envio, espera de confirmacion, aplicacion en el rival) domina.

static var enabled := false
static var _configured := false
static var _t0 := 0
static var _label := ""
static var _marks: Array[String] = []


const LOG_PATH := "user://net_latency.log"
const MAX_LOG_BYTES := 1048576


static func _setting_on() -> bool:
	var ls: Object = Engine.get_main_loop().root.get_node_or_null("LauncherSettings") if Engine.get_main_loop() is SceneTree else null
	return ls != null and bool(ls.get("net_trace"))


static func configure() -> void:
	_configured = true
	enabled = OS.get_environment("YOGIU7_NET_TRACE") != "" \
			or FileAccess.file_exists("user://net_trace.flag") \
			or _setting_on()
	if enabled:
		_open_log()


## Cada sesion anade una cabecera; el log no se borra al arrancar (el jugador puede exportarlo
## despues de cerrar el juego). Pasado MAX_LOG_BYTES se empieza de nuevo.
static func _open_log() -> void:
	var fresh := not FileAccess.file_exists(LOG_PATH)
	if not fresh:
		var probe := FileAccess.open(LOG_PATH, FileAccess.READ)
		if probe != null:
			fresh = probe.get_length() > MAX_LOG_BYTES
			probe.close()
	var f := FileAccess.open(LOG_PATH, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if f != null:
		f.seek_end()
		f.store_line("# net_latency: marcas en ms desde la entrada local (sesion nueva)")
		f.close()


## Interruptor en caliente (hub online): sin reiniciar el juego.
static func set_enabled(on: bool) -> void:
	var was := enabled
	_configured = true
	enabled = on or OS.get_environment("YOGIU7_NET_TRACE") != "" or FileAccess.file_exists("user://net_trace.flag")
	if enabled and not was:
		_open_log()
	if not enabled:
		_label = ""
		_marks.clear()


## Copia el log a `path`. Devuelve OK, ERR_FILE_NOT_FOUND si aun no hay traza, u otro error.
static func export_to(path: String) -> int:
	if not FileAccess.file_exists(LOG_PATH):
		return ERR_FILE_NOT_FOUND
	var data := FileAccess.get_file_as_bytes(LOG_PATH)
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_buffer(data)
	out.flush()
	var err := out.get_error()
	out.close()
	return err


static func _ensure() -> void:
	if not _configured:
		configure()


## Abre una accion: la entrada local que la inicia.
static func begin(label: String) -> void:
	_ensure()
	if not enabled:
		return
	_t0 = Time.get_ticks_msec()
	_label = label
	_marks.clear()


static func active() -> bool:
	return _label != ""


## Una etapa dentro de la accion abierta. Sin accion abierta no hace nada.
static func mark(stage: String) -> void:
	_ensure()
	if not enabled or _label == "":
		return
	_marks.append("%s=%d" % [stage, Time.get_ticks_msec() - _t0])


## Cierra la accion y escribe la linea.
static func finish(stage := "resolved") -> void:
	_ensure()
	if not enabled or _label == "":
		return
	var total := Time.get_ticks_msec() - _t0
	_marks.append("%s=%d" % [stage, total])
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f != null:
		f.seek_end()
		f.store_line("%s %d ms | %s" % [_label, total, " ".join(_marks)])
		f.close()
	_label = ""
	_marks.clear()
