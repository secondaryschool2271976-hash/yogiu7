extends Node
## Dev tool: pulsa la entrada de "todas las cartas" como la pulsa un jugador (un clic en el boton,
## no una llamada directa) y comprueba que la pantalla que abre es card_list_all.gd, no la lista
## normal.
##
## La entrada ya no es una fila del menu central: es el tercer boton de la columna de la derecha,
## el que dibuja offline_setup_modal.gd junto a "dificultad y mazos" y "abrir mazos nuevos". Asi
## que lo primero que se comprueba es que la fila ya no esta en el menu, y despues que el boton
## abre la misma pantalla que abria la fila.

func _ready() -> void:
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	Game.open_title("yugi")
	var title: Node = null
	for i in 240:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_run_selected") and n.has_method("_row_rect"):
				title = n
				break
		if title != null:
			break
	if title == null:
		printerr("!! ENTRY title screen never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.8).timeout
	var items: Array = title.get("_menus")["main"]["items"]
	print("ENTRY items=%s" % str(items))
	if items.has("allcards"):
		printerr("!! ENTRY allcards sigue en el menu central")
		get_tree().quit(1)
		return
	var overlay: Node = null
	for n in get_tree().root.get_children():
		if n != self and n.has_method("allcards_rect"):
			overlay = n
			break
	if overlay == null:
		printerr("!! ENTRY no hay boton de todas las cartas en la columna")
		get_tree().quit(1)
		return
	var shown := false
	for i in 300:
		await get_tree().process_frame
		if bool(overlay.call("allcards_visible")):
			shown = true
			break
	if not shown:
		printerr("!! ENTRY el boton existe pero no se ve")
		get_tree().quit(1)
		return
	var rect: Rect2 = overlay.call("allcards_rect")
	var at: Vector2 = get_viewport().get_final_transform() * rect.get_center()
	print("ENTRY button rect=%s window_point=%s" % [str(rect), str(at)])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	click.global_position = at
	get_viewport().push_input(click)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at
	release.global_position = at
	get_viewport().push_input(release)
	var opened := ""
	for i in 240:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			var scr: Script = n.get_script()
			if scr != null and scr.resource_path != "":
				if scr.resource_path.ends_with("card_list_all.gd"):
					opened = scr.resource_path
				elif scr.resource_path.ends_with("card_list.gd") and opened == "":
					opened = scr.resource_path
		if opened != "":
			break
	print("ENTRY opened=%s" % opened)
	print("ENTRY verdict=%s" % ("PASS" if opened.ends_with("card_list_all.gd") else "FAIL"))
	get_tree().quit(0 if opened.ends_with("card_list_all.gd") else 1)
