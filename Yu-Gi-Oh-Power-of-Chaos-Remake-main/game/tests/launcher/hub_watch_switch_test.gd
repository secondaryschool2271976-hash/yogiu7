extends Node
## El interruptor "pueden verme" de la pestana de ajustes tiene que mover el valor que el anfitrion lee
## de verdad. Antes escribia privacy/allow_watch en online_privacy.cfg, un archivo que nadie consulta
## para eso: apagarlo cambiaba la palabra del boton y la sala seguia anunciando allowWatch encendido,
## asi que el relevo seguia admitiendo espectadores.
##
##   godot --headless --path <game dir> res://tests/launcher/hub_watch_switch_test.tscn
## Exit 1 si alguna comprobacion falla. Deja el valor original guardado al terminar.

var _fails := 0


func _check(name: String, got: Variant, want: Variant) -> void:
	var ok: bool = got == want and typeof(got) == typeof(want)
	print(("PASS " if ok else "FAIL ") + name + "  got=" + str(got) + " want=" + str(want))
	if not ok:
		_fails += 1


func _first_button(node: Node) -> Button:
	if node is Button:
		return node as Button
	for child: Node in node.get_children():
		var found: Button = _first_button(child)
		if found != null:
			return found
	return null


func _ready() -> void:
	var original: bool = LauncherSettings.allow_watch
	var scr: Script = load("res://scenes/launcher/online_hub.gd")
	var hub: CanvasLayer = scr.new()
	if hub.get("_hub_status_label") == null:
		hub.set("_hub_status_label", Label.new())

	# 1. La casilla de ver arranca leyendo el mismo valor que el anfitrion.
	LauncherSettings.set_allow_watch(true)
	var row: Control = hub.call("_switch_row", "allow_watch", "w", "d")
	var btn: Button = _first_button(row)
	_check("la fila trae un boton", btn != null, true)
	_check("el boton empieza encendido", btn.text, str(hub.call("_t", "set_on")))

	# 2. Pulsarlo apaga el valor que lan.gd lee al emitir.
	btn.emit_signal("pressed")
	_check("apagar mueve LauncherSettings.allow_watch", LauncherSettings.allow_watch, false)
	_check("el boton dice apagado", btn.text, str(hub.call("_t", "set_off")))

	# 3. Y el archivo que el anfitrion lee al arrancar lleva el apagado.
	LauncherSettings.reload_preferences()
	_check("apagado sobrevive a recargar", LauncherSettings.allow_watch, false)
	var cf := ConfigFile.new()
	var loaded: int = cf.load(Paths.settings_path())
	_check("los ajustes se pueden leer", loaded, OK)
	_check("la clave es online/allow_watch", cf.get_value("online", "allow_watch", "falta"), false)

	# 4. El archivo de privacidad de esta pantalla ya no decide "pueden verme".
	var pf := ConfigFile.new()
	pf.load(str(hub.call("_privacy_path")))
	_check("online_privacy.cfg no guarda allow_watch", pf.has_section_key("privacy", "allow_watch"), false)

	# 5. El candado del anfitrion obedece al interruptor y no al contador del relevo.
	Lan.observer_count = 3
	_check("apagado gana al contador del relevo", Lan.public_view_block_reason(), "watch_off")

	# 6. Y volver a pulsarlo lo enciende otra vez.
	btn.emit_signal("pressed")
	_check("encender mueve LauncherSettings.allow_watch", LauncherSettings.allow_watch, true)
	_check("encendido con espectadores y sin relevo no emite", Lan.public_view_block_reason(), "no_relay")

	LauncherSettings.set_allow_watch(original)
	Lan.observer_count = 0
	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
