extends Node
## Dev tool: pulsa la entrada nueva del menu principal como la pulsa un jugador (elige la fila y
## llama a _run_selected) y comprueba que la pantalla que abre es card_list_all.gd, no la lista
## normal.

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
	var at := items.find("allcards")
	print("ENTRY items=%s index=%d label=%s" % [str(items), at, str(title.AR_MENU_LABELS.get("allcards", ""))])
	if at < 0:
		printerr("!! ENTRY allcards not in the main menu")
		get_tree().quit(1)
		return
	title.set("_menu", "main")
	title.set("_selected", at)
	title.call("_run_selected")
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
