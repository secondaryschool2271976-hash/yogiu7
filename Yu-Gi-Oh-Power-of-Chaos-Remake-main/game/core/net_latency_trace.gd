class_name NetLatencyTrace
## Traza opcional de latencia del duelo en red (herramienta de desarrollo; sin coste apagada).
##
## Se enciende con YOGIU7_NET_TRACE=1 en el entorno o con un archivo vacio net_trace.flag en
## user://, y escribe una linea por accion en user://net_latency.log:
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


static func configure() -> void:
	_configured = true
	enabled = OS.get_environment("YOGIU7_NET_TRACE") != "" \
			or FileAccess.file_exists("user://net_trace.flag")
	if enabled:
		var f := FileAccess.open("user://net_latency.log", FileAccess.WRITE)
		if f != null:
			f.store_line("# net_latency: marcas en ms desde la entrada local")
			f.close()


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
	var f := FileAccess.open("user://net_latency.log", FileAccess.READ_WRITE)
	if f != null:
		f.seek_end()
		f.store_line("%s %d ms | %s" % [_label, total, " ".join(_marks)])
		f.close()
	_label = ""
	_marks.clear()
