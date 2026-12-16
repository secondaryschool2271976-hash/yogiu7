extends Node
## Instrumento del nivel de parche en el pie: arranca el juego real (boot.tscn, la misma escena
## que el APK), espera a que la biblioteca este dibujada, y fotografia la linea de version del pie
## imprimiendo a la vez lo que la PANTALLA dice y lo que el montador tiene montado.
##
##   xvfb-run -a godot --path game --resolution 1280x720 \
##     res://tests/patch_probe/patch_level_shot.tscn -- \
##     --data=/tmp/data --patch-dir=/tmp/rig/real --shots=/tmp/shots --name=patched --no-patch-update
##
## Lo que imprime es el texto de la etiqueta del pie, no lo que el registro cree: que las dos cosas
## coincidan es el hecho que se busca.

var _dir := "/tmp/shots"
var _name := "shot"
var _wait := 4.0


func _ready() -> void:
	_dir = _arg("--shots=", _dir)
	_name = _arg("--name=", _name)
	_wait = float(_arg("--wait=", str(_wait)))
	DirAccess.make_dir_recursive_absolute(_dir)
	add_child(load("res://scenes/boot/boot.tscn").instantiate())
	await get_tree().create_timer(_wait).timeout
	var footer := _footer()
	var label: Label = footer.get("_version") if footer != null else null
	print("PATCHLEVEL name=%s mounted=%d footer_visible=%s footer_text=\"%s\"" % [_name,
		PatchBoot.mounted_patch_version(),
		str(label != null and label.is_visible_in_tree()),
		label.text if label != null else "<no footer>"])
	await _shot(_name)
	get_tree().quit(0)


func _arg(prefix: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.substr(prefix.length())
	return fallback


func _footer() -> Node:
	for node in get_tree().root.find_children("*", "Control", true, false):
		var script: Script = node.get_script()
		if script != null and str(script.resource_path).ends_with("release_footer.gd"):
			return node
	return null


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := _dir.path_join("%s.png" % tag)
	image.save_png(path)
	print("SHOT %s" % path)
