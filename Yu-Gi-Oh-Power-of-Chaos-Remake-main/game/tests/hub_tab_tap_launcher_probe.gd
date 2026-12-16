extends Node
## The same tab taps as hub_tab_tap_probe, but on the REAL composition: the launcher owns the hub
## layer, and the launcher's controls run their own _input before the hub sees the press. Prints,
## per tab, what the launcher's control bar thinks is at that point (_hit) and whether it has been
## told the hub is open (hub_open), then taps through the phone's touch path.
##
##   godot --path . --resolution 540x960 res://tests/hub_tab_tap_launcher_probe.tscn -- --physical=540x960

var _physical := Vector2i(540, 960)
var _menu: Node = null
var _hub: Node = null
var _mp: Node = null


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--physical="):
			var p: PackedStringArray = arg.trim_prefix("--physical=").split("x")
			_physical = Vector2i(int(p[0]), int(p[1]))
	# Sin gestor de ventanas (xvfb) la ventana puede no tener el foco, y Godot descarta la entrada de
	# una ventana sin foco. Se pide el foco antes de inyectar nada; si esto hace que OWN_BUTTON dispare,
	# el instrumento no estaba roto, le faltaba el foco.
	DisplayServer.window_move_to_foreground()
	get_window().grab_focus()
	print("FOCUS window_focused=%s" % str(DisplayServer.window_is_focused()))
	Assets.lang = "a"
	Online.startup_prompt_dismissed = true
	get_tree().root.content_scale_size = Vector2i(800, 600)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	DisplayServer.window_set_size(_physical)
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	await _frames(40)
	_mp = load("res://core/mobile_pointer.gd").new()
	get_tree().root.add_child(_mp)
	Game._mobile_pointer = _mp
	await _frames(4)

	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		await _frames(2)

	Online.token = "probe-fake-session"
	Online.player_id = "000000000"
	Online.display_name = "PROBE"
	_hub = _menu.get("_online_hub")
	print("LAUNCHER hub_instance=%s is_logged_in=%s" % [str(_hub != null), str(Online.is_logged_in())])
	if _hub == null:
		get_tree().quit(1)
		return
	_hub.call("open_hub", "duel")
	await _frames(20)

	var vp: Vector2 = get_viewport().get_visible_rect().size
	var scale: float = float(_physical.x) / maxf(vp.x, 1.0)
	print("PROBE physical=%dx%d logical=%s draw_scale=%.3f mode=%s panel_visible=%s" % [
		_physical.x, _physical.y, str(vp), scale, str(_hub.get("_mode")),
		str((_hub.get("_hub_panel") as Control).visible)])
	var controls: Variant = _menu.get("_controls")
	print("CONTROLS present=%s hub_open=%s check_rect=%s" % [
		str(controls != null), str(controls.get("hub_open")), str(controls._check_rect())])

	for tab in ["profile", "chat", "friends", "ranked", "players", "duel", "live", "settings"]:
		var btns: Dictionary = _hub.get("_tab_btns")
		if not btns.has(tab):
			print("TAB %-9s !! missing" % tab)
			continue
		var b: Button = btns[tab]
		var rect: Rect2 = b.get_global_rect()
		var center: Vector2 = rect.get_center()
		var launcher_hit: String = str(controls._hit(center))
		var fired := [0]
		var cb := func() -> void: fired[0] += 1
		b.pressed.connect(cb)
		var before: String = str(_hub.get("_hub_tab"))
		var down := InputEventScreenTouch.new()
		down.index = 0
		down.pressed = true
		down.position = center * scale
		Input.parse_input_event(down)
		await _frames(3)
		var up := InputEventScreenTouch.new()
		up.index = 0
		up.pressed = false
		up.position = center * scale
		Input.parse_input_event(up)
		await _frames(8)
		print("TAB %-9s center=%s launcher_hit=[%s] fired=%d before=%s after=%s status=[%s]" % [
			tab, str(center), launcher_hit, fired[0], before, str(_hub.get("_hub_tab")),
			(_hub.get("_hub_status_label") as Label).text])
		b.pressed.disconnect(cb)

	# RUTA DEL MOVIL, NO LA DEL TECLADO: el proyecto tiene emulate_mouse_from_touch=false, asi que un
	# InputEventScreenTouch crudo no se convierte en pulsacion de Button y el fired=0 de arriba no
	# significa nada. mobile_pointer es quien convierte el toque en un click de verdad (_press ->
	# push_input al viewport), o sea la misma ruta que el telefono. Primero un control que TIENE que
	# disparar, despues cada pestana: si el control no dispara, la inyeccion esta rota y no se lee nada.
	var mt: Variant = _mp
	if mt != null and mt.has_method("_press"):
		var probe_btn: Button = (_hub.get("_tab_btns") as Dictionary).get("duel", null)
		var pf := [0]
		var pcb := func() -> void: pf[0] += 1
		probe_btn.pressed.connect(pcb)
		var pc: Vector2 = probe_btn.get_global_rect().get_center()
		mt.call("_press", MOUSE_BUTTON_LEFT, pc)
		await _frames(8)
		var fired_logical: int = pf[0]
		mt.call("_release", pc)
		await _frames(4)
		# _scene_point espera coordenadas de PANTALLA, no las logicas del viewport: el mismo punto
		# escalado es el que un dedo produce en un telefono de 540 px de ancho.
		pf[0] = 0
		mt.call("_press", MOUSE_BUTTON_LEFT, pc * scale)
		await _frames(8)
		mt.call("_release", pc * scale)
		await _frames(4)
		probe_btn.pressed.disconnect(pcb)
		print("MOUSE_CONTROL duel_tab_fired_logical=%d fired_physical=%d (one of them must be 1, or the injection is broken)" % [fired_logical, pf[0]])
		# TERCER INTENTO, el mas simple y el que menos depende de la app: el evento de raton tal cual
		# lo entrega el sistema, empujado al viewport en coordenadas locales. Si esto no dispara, el
		# problema no es la ruta del movil sino este arnes.
		var direct := func(pt: Vector2, press: bool) -> void:
			var ev := InputEventMouseButton.new()
			ev.position = pt
			ev.global_position = pt
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT if press else 0
			ev.pressed = press
			get_viewport().push_input(ev, true)
		pf[0] = 0
		direct.call(pc, true)
		await _frames(3)
		direct.call(pc, false)
		await _frames(6)
		print("MOUSE_CONTROL direct_push_fired=%d" % pf[0])
		# CUARTO: Input.parse_input_event, que es la ruta por la que entra el evento del sistema.
		# Con emulate_mouse_from_touch=false el toque no se convierte solo, asi que se prueba el
		# raton por esa misma puerta y, aparte, el toque crudo.
		var via_input := func(ev: InputEvent) -> void: Input.parse_input_event(ev)
		pf[0] = 0
		var mev := InputEventMouseButton.new()
		mev.position = pc
		mev.global_position = pc
		mev.button_index = MOUSE_BUTTON_LEFT
		mev.button_mask = MOUSE_BUTTON_MASK_LEFT
		mev.pressed = true
		via_input.call(mev)
		await _frames(3)
		var mev2 := InputEventMouseButton.new()
		mev2.position = pc
		mev2.global_position = pc
		mev2.button_index = MOUSE_BUTTON_LEFT
		mev2.button_mask = 0
		mev2.pressed = false
		via_input.call(mev2)
		await _frames(6)
		print("MOUSE_CONTROL parse_input_mouse_fired=%d" % pf[0])
		pf[0] = 0
		var tev := InputEventScreenTouch.new()
		tev.index = 0
		tev.position = pc
		tev.pressed = true
		via_input.call(tev)
		await _frames(3)
		var tev2 := InputEventScreenTouch.new()
		tev2.index = 0
		tev2.position = pc
		tev2.pressed = false
		via_input.call(tev2)
		await _frames(6)
		print("MOUSE_CONTROL parse_input_touch_fired=%d" % pf[0])
		# EL CONTROL QUE DECIDE: un Button que crea ESTE arnes, en su propio arbol, en un punto
		# conocido. Si ese dispara y las pestanas no, la inyeccion funciona y lo que no responde son
		# las pestanas del hub. Si tampoco dispara, el instrumento esta roto y ningun cero de arriba
		# dice nada sobre el juego.
		# ARRIBA DE TODO: el hub vive en un CanvasLayer de capa 92 con un ColorRect a pantalla
		# completa, asi que un boton anadido al nodo de este arnes queda DEBAJO y no puede recibir
		# nada. Si el control dispara aqui arriba, el instrumento funciona y los ceros del hub pasan a
		# significar algo; si tampoco dispara, el arnes no inyecta y se para.
		var top_layer := CanvasLayer.new()
		top_layer.layer = 200
		add_child(top_layer)
		var own := Button.new()
		own.text = "CONTROL"
		own.position = Vector2(100, 300)
		own.size = Vector2(160, 60)
		top_layer.add_child(own)
		await _frames(4)
		var of := [0]
		own.pressed.connect(func() -> void: of[0] += 1)
		# El punto que se inyecta va en coordenadas de VENTANA, no de escena: con content_scale
		# 800x600 sobre una ventana de 540, el mismo punto escalado es el que produce un dedo.
		var oc: Vector2 = own.get_global_rect().get_center() * scale
		var om := InputEventMouseButton.new()
		om.position = oc
		om.global_position = oc
		om.button_index = MOUSE_BUTTON_LEFT
		om.button_mask = MOUSE_BUTTON_MASK_LEFT
		om.pressed = true
		Input.parse_input_event(om)
		await _frames(3)
		var om2 := InputEventMouseButton.new()
		om2.position = oc
		om2.global_position = oc
		om2.button_index = MOUSE_BUTTON_LEFT
		om2.pressed = false
		Input.parse_input_event(om2)
		await _frames(6)
		print("OWN_BUTTON parse_input_fired=%d (0 = the harness cannot inject at all; 1 = it can, and the hub zeros are real)" % of[0])
		# QUIEN recibe el punto: la pregunta de la fila 2, contestada sin depender de que un boton
		# dispare. Se mueve el raton al centro de la pestana de perfil y se pregunta al viewport.
		var mm := InputEventMouseMotion.new()
		var ptab: Button = (_hub.get("_tab_btns") as Dictionary).get("profile", null)
		var pcent: Vector2 = ptab.get_global_rect().get_center() * scale
		mm.position = pcent
		mm.global_position = pcent
		Input.parse_input_event(mm)
		await _frames(4)
		var hov: Control = get_viewport().gui_get_hovered_control()
		print("HOVERED at profile tab centre: %s" % (str(hov.get_path()) if hov != null else "none"))
		# La fila 2 preguntada de la unica forma que no depende de que un boton dispare: QUE nodo
		# esta en el punto donde cae el pulgar, en cada pestana. Si no es el boton, ahi esta la causa.
		# BARRIDO: donde esta de verdad la barra. Se mueve el raton por una columna y se pregunta al
		# viewport que nodo hay en cada punto. gui_get_hovered_control SI funciona, asi que esto mide
		# sin depender de que un boton dispare.
		var pb: Button = (_hub.get("_tab_btns") as Dictionary).get("profile", null)
		var px: float = pb.get_global_rect().get_center().x * scale
		for yy in range(40, 580, 40):
			var sv := InputEventMouseMotion.new()
			sv.position = Vector2(px, float(yy))
			sv.global_position = sv.position
			Input.parse_input_event(sv)
			await _frames(2)
			var sh: Control = get_viewport().gui_get_hovered_control()
			var sn: String = str(sh.get_class()) if sh != null else "none"
			var sname: String = str(sh.name) if sh != null else "-"
			print("SWEEP y=%d x=%.0f under=%s:%s" % [yy, px, sn, sname])
		# PULSACION EN EL PUNTO QUE EL BARRIDO CONFIRMA QUE ES UN BOTON: si esto dispara, el
		# instrumento funciona y los ceros anteriores eran coordenadas mias, no un arnes roto.
		var hit_y := -1
		for yy2 in range(40, 580, 10):
			var hv := InputEventMouseMotion.new()
			hv.position = Vector2(px, float(yy2))
			hv.global_position = hv.position
			Input.parse_input_event(hv)
			await _frames(2)
			if get_viewport().gui_get_hovered_control() is Button:
				hit_y = yy2
				break
		if hit_y > 0:
			var target_btn: Button = get_viewport().gui_get_hovered_control() as Button
			var tf := [0]
			var tcb := func() -> void: tf[0] += 1
			target_btn.pressed.connect(tcb)
			var pt2 := Vector2(px, float(hit_y))
			var down2 := InputEventMouseButton.new()
			down2.position = pt2
			down2.global_position = pt2
			down2.button_index = MOUSE_BUTTON_LEFT
			down2.button_mask = MOUSE_BUTTON_MASK_LEFT
			down2.pressed = true
			Input.parse_input_event(down2)
			await _frames(3)
			var up2 := InputEventMouseButton.new()
			up2.position = pt2
			up2.global_position = pt2
			up2.button_index = MOUSE_BUTTON_LEFT
			up2.pressed = false
			Input.parse_input_event(up2)
			await _frames(8)
			print("PRESS_AT_BUTTON y=%d fired=%d hub_tab_now=%s" % [hit_y, tf[0], str(_hub.get("_hub_tab"))])
			target_btn.pressed.disconnect(tcb)
		else:
			print("PRESS_AT_BUTTON no button found in the column")
		var hall: Dictionary = _hub.get("_tab_btns")
		for tk: String in hall.keys():
			var tb: Button = hall[tk]
			var tc: Vector2 = tb.get_global_rect().get_center() * scale
			var mv := InputEventMouseMotion.new()
			mv.position = tc
			mv.global_position = tc
			Input.parse_input_event(mv)
			await _frames(3)
			var h: Control = get_viewport().gui_get_hovered_control()
			var is_btn: bool = h == tb
			print("HOVER %-9s tab_rect=%s under=%s is_the_button=%s" % [
				tk, str(tb.get_global_rect()),
				(str(h.get_path()) if h != null else "none"), str(is_btn)])
		var mtabs: Dictionary = _hub.get("_tab_btns")
		for tab3: String in mtabs.keys():
			var mb: Button = mtabs[tab3]
			var mf := [0]
			var mcb := func() -> void: mf[0] += 1
			mb.pressed.connect(mcb)
			var mb_before: String = str(_hub.get("_hub_tab"))
			mt.call("_press", MOUSE_BUTTON_LEFT, mb.get_global_rect().get_center())
			await _frames(10)
			var panel_vis: bool = (_hub.get("_hub_panel") as Control).visible
			print("MOUSETAP %-9s fired=%d before=%s after=%s panel_visible=%s status=[%s]" % [
				tab3, mf[0], mb_before, str(_hub.get("_hub_tab")), str(panel_vis),
				(_hub.get("_hub_status_label") as Label).text])
			mb.pressed.disconnect(mcb)
	else:
		print("MOUSETAP unavailable: mobile pointer has no _press")

	# LA FILA 2, MEDIDA: pulsar cada pestana en el punto que el viewport confirma, y decir si el
	# dialogo del pie ("estas al dia") se abre con la pulsacion.
	for tn in ["profile", "chat", "friends", "ranked", "players", "duel", "live", "settings"]:
		var tbtn: Button = (_hub.get("_tab_btns") as Dictionary).get(tn, null)
		if tbtn == null: continue
		# La identidad manda: se barre hasta que el nodo bajo el puntero SEA el boton de ESTA
		# pestana, no uno vecino. Sin eso, una pulsacion no dice nada sobre la pestana que se creia.
		var tx: float = tbtn.get_global_rect().get_center().x * scale
		var ty := -1.0
		var found := false
		for dx in [0.0, -25.0, 25.0]:
			if found: break
			for yc in range(40, 170, 8):
				var hm := InputEventMouseMotion.new()
				hm.position = Vector2(tx + dx, float(yc))
				hm.global_position = hm.position
				Input.parse_input_event(hm)
				await _frames(2)
				if get_viewport().gui_get_hovered_control() == tbtn:
					ty = float(yc)
					tx = tx + dx
					found = true
					break
		if not found:
			print("TABPRESS %-9s could not put the pointer on this tab's own button" % tn)
			continue
		var hb: Button = get_viewport().gui_get_hovered_control() as Button
		var tf2 := [0]
		var cbf := func() -> void: tf2[0] += 1
		hb.pressed.connect(cbf)
		var d0: bool = footer._dialog.visible
		var p2 := Vector2(tx, ty)
		var dn := InputEventMouseButton.new()
		dn.position = p2; dn.global_position = p2; dn.button_index = MOUSE_BUTTON_LEFT
		dn.button_mask = MOUSE_BUTTON_MASK_LEFT; dn.pressed = true
		Input.parse_input_event(dn)
		await _frames(3)
		var upn := InputEventMouseButton.new()
		upn.position = p2; upn.global_position = p2; upn.button_index = MOUSE_BUTTON_LEFT; upn.pressed = false
		Input.parse_input_event(upn)
		await _frames(10)
		var landed: bool = str(_hub.get("_hub_tab")) == tn
		print("TABPRESS %-9s fired=%d landed_on=%s aim_ok=%s update_dialog_before=%s after=%s" % [
			tn, tf2[0], str(_hub.get("_hub_tab")), str(landed), str(d0), str(footer._dialog.visible)])
		hb.pressed.disconnect(cbf)
		if tn == "profile":
			var sc: ScrollContainer = null
			for ch in (_hub.get("_hub_content") as Node).get_children():
				if ch is ScrollContainer:
					sc = ch
					break
			if sc != null:
				var bar: VScrollBar = sc.get_v_scroll_bar()
				var kid: Control = null
				for k in sc.get_children():
					if k is Control:
						kid = k
						break
				print("PROFILE_SCROLL page_h=%d child_h=%d bar_max=%d bar_page=%d can_scroll=%s inner_scrolls=%d" % [
					int(sc.size.y), int(kid.size.y) if kid != null else -1, int(bar.max_value), int(bar.page),
					str(bar.max_value > bar.page), _count_scrolls(sc)])
		if tn == "chat":
			await _frames(10)
			var img: Image = get_viewport().get_texture().get_image()
			img.save_png("/tmp/hub_chat.png")
			print("CHAT_SHOT saved /tmp/hub_chat.png status=[%s]" % (_hub.get("_hub_status_label") as Label).text)

	# GEOMETRIA: el pie del launcher dibuja la version en una banda abajo. Si esa banda se cruza con
	# la barra de pestanas del hub, un pulgar que pulsa una pestana puede caer en el pie y abrir el
	# dialogo de "estas al dia". Esto se mide sin inyectar toques: son rectangulos.
	var ver: Variant = footer.get("_version")
	if ver != null and ver is Control:
		var vr: Rect2 = (ver as Control).get_global_rect()
		print("FOOTER version_rect=%s visible=%s" % [str(vr), str((ver as Control).is_visible_in_tree())])
		var btns2: Dictionary = _hub.get("_tab_btns")
		for tab2: String in btns2.keys():
			var br: Rect2 = (btns2[tab2] as Button).get_global_rect()
			print("OVERLAP %-9s tab=%s version_hits_tab=%s" % [tab2, str(br), str(vr.intersects(br))])
	else:
		print("FOOTER version_rect=unavailable")

	# The whole-screen question the parent asked first: is anything full-rect drawn above the hub
	# layer that would take the press? Report every Control that covers the canvas and is visible.
	print("CANVAS %.0fx%.0f full-rect visible controls:" % [vp.x, vp.y])
	_walk(get_tree().root, vp)

	get_tree().quit(0)


func _walk(node: Node, vp: Vector2) -> void:
	for c in node.get_children():
		if c is Control:
			var ctl: Control = c
			if ctl.is_visible_in_tree():
				var r: Rect2 = ctl.get_global_rect()
				if r.size.x >= vp.x - 2.0 and r.size.y >= vp.y - 2.0:
					print("   %s (%s) filter=%d layer_parent=%s" % [
						str(ctl.get_path()), ctl.get_class(), int(ctl.mouse_filter), str(_layer_of(ctl))])
		_walk(c, vp)


func _layer_of(n: Node) -> String:
	var cur: Node = n
	while cur != null:
		if cur is CanvasLayer:
			return "%s layer=%d" % [str(cur.name), int((cur as CanvasLayer).layer)]
		cur = cur.get_parent()
	return "viewport"


func _count_scrolls(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		if ch is ScrollContainer:
			c += 1
		c += _count_scrolls(ch)
	return c
