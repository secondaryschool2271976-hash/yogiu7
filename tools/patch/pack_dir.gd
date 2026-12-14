extends SceneTree
## Empaqueta un directorio en un .pck con el escritor del propio motor (PCKPacker), para que el
## parche lo escriba Godot y no una copia del formato hecha a mano.
##
##   godot --headless --script tools/patch/pack_dir.gd -- \
##       --source=<dir> --list=<file with one relative path per line> --out=<pack>
##
## El orden de --list es el orden de escritura: quien llama lo pasa ordenado para que el mismo
## contenido de el mismo sha256.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var source := ""
	var list_path := ""
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="): source = arg.substr("--source=".length())
		elif arg.begins_with("--list="): list_path = arg.substr("--list=".length())
		elif arg.begins_with("--out="): out = arg.substr("--out=".length())
	if source == "" or list_path == "" or out == "":
		printerr("pack_dir: --source, --list and --out are required")
		quit(2)
		return
	var text := FileAccess.get_file_as_string(list_path)
	if text == "":
		printerr("pack_dir: empty file list")
		quit(2)
		return
	var pack := PCKPacker.new()
	var err := pack.pck_start(out, 32)
	var count := 0
	if err == OK:
		for line in text.split("\n", false):
			var rel := line.strip_edges()
			if rel == "": continue
			err = pack.add_file("res://" + rel, source.path_join(rel))
			if err != OK:
				printerr("pack_dir: add_file failed for ", rel, " err=", err)
				break
			count += 1
	if err == OK:
		err = pack.flush(true)
	print("PACKED files=", count, " error=", err, " out=", out)
	quit(0 if err == OK else 1)
