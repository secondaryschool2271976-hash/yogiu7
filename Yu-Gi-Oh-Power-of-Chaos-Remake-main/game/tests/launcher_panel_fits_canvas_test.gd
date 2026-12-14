extends SceneTree
## La panel de ajustes del launcher cabe en el lienzo, en un lienzo de 540 de ancho.
##
## Se apoya solo en lo que existe en las dos versiones: _screen(), _panel_rect(),
## _panel_max_height(), _panel_content_height(), _row_top() y _row_pitch(). No toca
## _base_pitch(), que el arreglo del panel anade, ni _code_rect(), que el mismo arreglo quita:
## una celda que llame a cualquiera de las dos no puede ponerse roja en la version anterior.
##
##   xvfb-run -a godot --path game -s res://tests/launcher_panel_fits_canvas_test.gd
##
## Rojo antes del arreglo: con el lienzo a 540 el panel se dibujaba a 560 de ancho, asi que se
## salia 20 px por el lado derecho y el marco quedaba fuera del lienzo. La comprobacion de ancho
## falla ahi y pasa cuando el ancho se limita al lienzo menos 12 px por lado.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _run() -> void:
	var controls: Node2D = load("res://scenes/launcher/launcher_controls.gd").new()
	root.add_child(controls)
	await process_frame
	controls._open_panel(true)
	for height in [960, 600]:
		root.size = Vector2i(1080, height)
		root.content_scale_size = Vector2i(540, height)
		await process_frame
		await process_frame
		var screen: Vector2 = controls._screen()
		var panel: Rect2 = controls._panel_rect()
		_check("%d: el lienzo mide 540 de ancho" % height, is_equal_approx(screen.x, 540.0), str(screen))
		_check("%d: el panel cabe a lo ancho" % height, panel.size.x <= screen.x - 24.0,
				"panel %.1f > lienzo %.1f - 24" % [panel.size.x, screen.x])
		_check("%d: el marco no se sale por la izquierda" % height, panel.position.x >= 0.0, str(panel.position.x))
		_check("%d: el marco no se sale por la derecha" % height, panel.position.x + panel.size.x <= screen.x,
				"borde derecho %.1f > lienzo %.1f" % [panel.position.x + panel.size.x, screen.x])
		_check("%d: el contenido cabe a lo alto" % height,
				controls._panel_content_height() <= controls._panel_max_height() + 0.5,
				"contenido %.1f > maximo %.1f" % [controls._panel_content_height(), controls._panel_max_height()])
		print("LAYOUT %d panel=%.1f x %.1f en %.1f,%.1f" % [height, panel.size.x, panel.size.y, panel.position.x, panel.position.y])
		# La columna de valores se estrecha al ensancharla: ninguna caja de control puede quedar por
		# debajo de 120 px, o la columna se comio el control en vez de moverlo.
		var narrowest := 9999.0
		for r in range(0, 16):
			narrowest = minf(narrowest, controls._control_rect(r).size.x)
		print("LAYOUT %d control rect mas estrecho = %.1f px" % [height, narrowest])
		_check("%d: ninguna caja de control baja de 120 px" % height, narrowest >= 120.0, "%.1f px" % narrowest)
		# La otra pildora cuyo texto va centrado dentro de una caja: "comprobar actualizaciones".
		var check_box: Rect2 = controls._check_rect()
		var check_label: String = controls._check_label()
		var check_width: float = controls._font.get_string_size(check_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		print("LAYOUT %d pildora de actualizaciones: etiqueta %.1f px en caja %.1f px" % [height, check_width, check_box.size.x])
		_check("%d: la etiqueta de actualizaciones cabe en su pildora" % height, check_width <= check_box.size.x - 8.0, "%.1f en %.1f" % [check_width, check_box.size.x])
		# Cada valor de selector se dibuja a 16 px centrado en su caja y los chevrones ocupan 16 px
		# por lado, asi que la cadena tiene que caber en la caja menos 32. Se mide en los tres idiomas
		# porque el ancho de la columna no depende de la lengua.
		var assets: Node = root.get_node_or_null("Assets")
		var lang_before: String = assets.lang
		for lang in ["a", "s", "e"]:
			assets.lang = lang
			var vals: Array = controls.option_values()
			var widest := 0.0
			var widest_txt := ""
			var room := 0.0
			for i in range(vals.size()):
				var opt_box: Rect2 = controls._option_rect(i)
				var w: float = controls._font.get_string_size(str(vals[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				room = opt_box.size.x - 32.0
				if w > widest:
					widest = w
					widest_txt = str(vals[i])
			print("LAYOUT %d lang=%s valor de selector mas ancho %.1f px (%s) en %.1f px" % [height, lang, widest, widest_txt, room])
			_check("%d %s: cada valor de selector cabe entre sus chevrones" % [height, lang], widest <= room, "%.1f en %.1f" % [widest, room])
		# Las dos pastillas de Respaldo (eran cuatro hasta que las de .ydc salieron el 2026-12-14): la
		# etiqueta se envuelve por palabras, asi que lo que tiene que caber en la pastilla es la
		# palabra mas larga, no la frase.
		for lang2 in ["a", "s", "e"]:
			assets.lang = lang2
			var blabels: Array = controls.backup_labels()
			var choices := ["export_save", "import_save"]
			var worst := 0.0
			var worst_txt := ""
			var pill_room := 0.0
			for i in range(blabels.size()):
				var pill: Rect2 = controls._backup_rect(choices[i])
				pill_room = pill.size.x - 4.0
				for word in str(blabels[i]).split(" ", false):
					var w2: float = controls._font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
					if w2 > worst:
						worst = w2
						worst_txt = word
			print("LAYOUT %d lang=%s respaldo palabra mas ancha %.1f px (%s) en %.1f px" % [height, lang2, worst, worst_txt, pill_room])
			_check("%d %s: cada pastilla de Respaldo cabe su palabra mas ancha" % [height, lang2], worst <= pill_room, "%.1f en %.1f" % [worst, pill_room])
		assets.lang = lang_before
	print("panel del launcher: %s" % ("todas las comprobaciones pasan" if _fail == 0 else "%d fallan" % _fail))
	quit(0 if _fail == 0 else 1)
