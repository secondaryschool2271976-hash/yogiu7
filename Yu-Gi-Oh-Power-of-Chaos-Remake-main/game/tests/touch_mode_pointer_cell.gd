extends Node
## Cell: EN EL PC LA CAPA DEL TELEFONO LA ENCIENDE EL AJUSTE, NO LA PLATAFORMA.
##
## SITE UNDER TEST: autoload/game.gd (_sync_mobile_pointer / phone_mode) y
## autoload/launcher_settings.gd (set_control_scheme). Hasta el 19 Dec la capa core/mobile_pointer.gd
## -la que abre el menu de acciones al tocar una carta- solo se construia con OS.has_feature("mobile")
## o --mobile-controls=true, asi que en el PC «طريقة التحكم: اللمس» no encendia nada: no habia capa y
## el toque seguia siendo un clic. El dueno lo reporto asi el 19 Dec.
##
## WHAT IT MEASURES, en un PC de verdad (sin --mobile-controls, que es el atajo del arnes para simular
## un telefono):
##   pc_boot_no_layer   con el ajuste en «الحاسوب» al arrancar, no hay capa del telefono y
##                      Game.phone_mode() es falso: el PC esta exactamente como estaba.
##   touch_on_layer     al poner el ajuste en «اللمس» en caliente (sin reiniciar), la capa existe,
##                      esta en el arbol y phone_mode() es verdadero.
##   touch_on_labels    la capa es la del telefono: _action_name() devuelve las etiquetas arabes del
##                      telefono («استدعاء», «وضع مقلوب»), no una copia distinta para el PC.
##   menu_visible       _show_at() -el dibujo que hace un toque sobre una carta con acciones- deja el
##                      menu visible con un boton por accion y la fila de cancelar.
##   pc_back_no_layer   al volver el ajuste a «الحاسوب» la capa se retira y phone_mode() vuelve a falso.
##
## WHAT IT DOES NOT MEASURE: no juega un duelo (el pack de contenido no esta en esta caja, ver
## tests/duel_harness/README.md), asi que no prueba el toque sobre una carta real dentro de un duelo.
## Eso lo cierra el dueno en su PC; lo que esta celda fija es el eslabon que faltaba.
##
## RUN (necesita pantalla: el menu se dibuja y se fotografia)
##   xvfb-run -a <godot> --path game --rendering-driver opengl3 --resolution 800x600 \
##       res://tests/touch_mode_pointer_cell.tscn -- --png=/tmp/shots/touch_mode_menu.png

var _fails := 0
var _checks := 0
var _png := "/tmp/shots/touch_mode_menu.png"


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


func _ready() -> void:
	_png = _arg("png", _png)
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	Assets.lang = "a"
	Online.server_url = "http://127.0.0.1:9"
	Online.startup_prompt_dismissed = true

	print("CELL touch_mode platform=%s scheme=%s phone_mode=%s pointer=%s" % [
		OS.get_name(), LauncherSettings.control_scheme, str(Game.phone_mode()),
		str(is_instance_valid(Game._mobile_pointer))])

	# 1. El PC de fabrica: el ajuste en «الحاسوب» y ninguna capa del telefono.
	_check("pc_boot_no_layer",
		LauncherSettings.control_scheme == "pc" and not Game.phone_mode()
			and not is_instance_valid(Game._mobile_pointer),
		"scheme=%s phone_mode=%s" % [LauncherSettings.control_scheme, str(Game.phone_mode())])

	# 2. Encender «اللمس» en caliente: la capa del telefono aparece sin reiniciar.
	LauncherSettings.set_control_scheme("mobile")
	await _frames(5)
	var ptr: CanvasLayer = Game._mobile_pointer
	var present: bool = is_instance_valid(ptr) and ptr.is_inside_tree()
	_check("touch_on_layer_created", present and Game.phone_mode(),
		"pointer=%s in_tree=%s phone_mode=%s" % [str(is_instance_valid(ptr)),
			str(is_instance_valid(ptr) and ptr.is_inside_tree()), str(Game.phone_mode())])
	if not present:
		print("EXIT fails=%d checks=%d (no layer: the rest cannot be measured)" % [_fails, _checks])
		get_tree().quit(1)
		return

	# 3. La capa es la del telefono, con sus etiquetas.
	var summon: String = ptr._action_name(1)
	var set_down: String = ptr._action_name(5)
	var attack: String = ptr._action_name(3)
	_check("touch_on_labels",
		summon == "استدعاء" and set_down == "وضع مقلوب" and attack == "هجوم",
		"1=%s 5=%s 3=%s" % [summon, set_down, attack])

	# 4. El menu que dibuja un toque sobre una carta con acciones, en el PC.
	var acts: Array[int] = [1, 5, 3, 4]
	ptr._touch_card = ""
	ptr._actions = acts
	ptr._show_at(Vector2(400.0, 320.0))
	await _frames(4)
	var shown := 0
	var labels: Array[String] = []
	for i in ptr._choices.size():
		if ptr._choices[i].visible:
			shown += 1
			labels.append(ptr._choices[i].text)
	var cancel_ok: bool = ptr._menu_cancel.visible
	_check("menu_visible", ptr._menu.visible and shown == acts.size() and cancel_ok,
		"visible=%s buttons=%d/%d cancel=%s labels=%s" % [str(ptr._menu.visible), shown,
			acts.size(), str(cancel_ok), str(labels)])
	_check("menu_labels", labels.has("استدعاء") and labels.has("وضع مقلوب"), str(labels))

	DirAccess.make_dir_recursive_absolute(_png.get_base_dir())
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var saved: bool = img.save_png(_png) == OK
	_check("shot_saved", saved, _png)

	# 5. Apagar el modo tactil: la capa se retira y el PC queda como estaba.
	LauncherSettings.set_control_scheme("pc")
	await _frames(5)
	_check("pc_back_no_layer",
		not Game.phone_mode() and not is_instance_valid(Game._mobile_pointer),
		"phone_mode=%s pointer=%s" % [str(Game.phone_mode()), str(is_instance_valid(Game._mobile_pointer))])

	print("EXIT fails=%d checks=%d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
