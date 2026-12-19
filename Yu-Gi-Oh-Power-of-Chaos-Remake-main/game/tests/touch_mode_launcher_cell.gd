extends Node
## Cell: CON «طريقة التحكم: اللمس» UN CLIC ES UN TOQUE EN TODO EL JUEGO, Y EL AJUSTE SIGUE SIENDO ALCANZABLE.
##
## SITE UNDER TEST: core/mobile_pointer.gd, _mouse_as_touch(). Hasta el 19 Dec la conversion
## clic->toque estaba acotada al tablero del duelo por decision del codigo anterior ("a setting that
## could swallow the press that turns it off is not a setting"). El dueno pidio lo contrario ese dia:
## «خليه في كل حاجة، في كل مكان» - el lanzador, el editor de mazos, todo. Lo que no cambia es el
## cursor: el sigue visible y el hover sigue vivo («خليه ظاهر عشان اشوف انا هدوس فين»).
##
## WHAT IT MEASURES, en un PC de verdad (sin --mobile-controls), con el panel de opciones del lanzador
## dibujado y los clics inyectados por la tuberia de entrada real (Input.parse_input_event):
##   launcher_click_works   con el modo tactil ENCENDIDO, un clic sobre la fila «طريقة التحكم» llega
##                          al panel y cambia el ajuste a «الحاسوب»: la conversion no se come el
##                          boton que apaga el modo. Si esto falla, el jugador queda encerrado.
##   layer_freed_on_off     al apagar el modo la capa del telefono se retira.
##   second_control_works   encendido otra vez, un clic sobre la X del panel lo cierra: no es solo la
##                          fila del ajuste la que responde.
##   hover_still_alive      un movimiento SIN boton sigue llegando al panel como movimiento (el cursor
##                          y el hover no se convierten en toque).
##
## WHAT IT DOES NOT MEASURE: el editor de mazos y el tablero del duelo. Los dos necesitan el pack de
## contenido, que no esta en esta caja, asi que un verde aqui NO dice nada sobre ellos. Esos los cierra
## el dueno en su PC.
##
## RUN (necesita pantalla: el panel se dibuja y se fotografia)
##   xvfb-run -a <godot> --path game --rendering-driver opengl3 --resolution 800x600 \
##       res://tests/touch_mode_launcher_cell.tscn -- --png=/tmp/shots/touch_mode_launcher.png

var _fails := 0
var _checks := 0
var _png := "/tmp/shots/touch_mode_launcher.png"
var _controls: Node2D
const OPTION_ROW := 8  # control_scheme es la ultima fila de opciones
var _hover_seen := ""


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _click(pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	Input.parse_input_event(down)
	await _frames(3)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	Input.parse_input_event(up)
	await _frames(3)


func _move(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	motion.button_mask = 0
	Input.parse_input_event(motion)
	await _frames(3)


func _ready() -> void:
	_png = _arg("png", _png)
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	Assets.lang = "a"
	Online.server_url = "http://127.0.0.1:9"
	Online.startup_prompt_dismissed = true
	SaveData.data["pre_unlock"] = {}

	_controls = load("res://scenes/launcher/launcher_controls.gd").new()
	add_child(_controls)
	await _frames(2)
	_controls._open_panel(true)
	await _frames(3)

	print("CELL touch_mode_launcher scheme=%s pointer=%s panel=%s" % [
		LauncherSettings.control_scheme, str(is_instance_valid(Game._mobile_pointer)),
		str(_controls.panel_open)])
	_check("boot_pc_no_layer",
		LauncherSettings.control_scheme == "pc" and not is_instance_valid(Game._mobile_pointer))

	# 1. Encender el modo tactil: la capa aparece.
	LauncherSettings.set_control_scheme("mobile")
	await _frames(5)
	_check("touch_on_layer_created", is_instance_valid(Game._mobile_pointer) and Game.phone_mode())

	# 2. El hover sigue siendo hover: un movimiento sin boton llega al panel y no se convierte.
	var row_rect: Rect2 = _controls._option_rect(OPTION_ROW)
	await _move(row_rect.get_center())
	_hover_seen = str(_controls._hover)
	_check("hover_still_alive", _hover_seen == "control_scheme",
		"hover=%s at %s" % [_hover_seen, str(row_rect.get_center())])

	# 3. LA PRUEBA QUE IMPORTA: el clic en la fila del ajuste, con el modo encendido, llega al panel.
	DirAccess.make_dir_recursive_absolute(_png.get_base_dir())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_png)
	await _click(row_rect.get_center())
	_check("launcher_click_works", LauncherSettings.control_scheme == "pc",
		"scheme=%s (expected pc: the click must reach the row and turn touch mode off)" % LauncherSettings.control_scheme)
	await _frames(3)
	_check("layer_freed_on_off",
		not Game.phone_mode() and not is_instance_valid(Game._mobile_pointer),
		"phone_mode=%s pointer=%s" % [str(Game.phone_mode()), str(is_instance_valid(Game._mobile_pointer))])

	# 4. Otra vez encendido, otro control: la X del panel.
	LauncherSettings.set_control_scheme("mobile")
	await _frames(5)
	var close_pos: Vector2 = _controls._close_center()
	await _click(close_pos)
	_check("second_control_works", not bool(_controls.panel_open),
		"panel_open=%s after clicking close at %s" % [str(_controls.panel_open), str(close_pos)])

	print("EXIT fails=%d checks=%d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)

