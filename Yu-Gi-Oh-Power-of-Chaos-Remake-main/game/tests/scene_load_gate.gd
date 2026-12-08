extends Node
## Pre-cut scene gate: every shipped .tscn must LOAD and INSTANTIATE.
##
## The boot scene proves the game starts; it cannot prove that a scene nobody has opened
## since it was edited still builds its node tree. This walks every .tscn that ships (the
## same set the export includes: res:// minus tests/, unused/, temp/, artifacts/, addons/)
## and asks load() and instantiate() about each one.
##
## Not covered here on purpose: _ready() bodies. Instantiating boot.tscn into the tree
## starts the real game (card data, menu, audio), so the gate stops at the node tree.
##
## Run through tools/scene_load_gate.py, which applies the two known log filters.

const SKIP_DIRS := ["tests", "unused", "temp", "artifacts", "addons"]


func _ready() -> void:
	var paths := _collect("res://")
	paths.sort()
	var ok := 0
	var failed := 0
	for path in paths:
		var detail := _probe(path)
		if detail == "":
			ok += 1
			print("SCENE_GATE OK %s" % path)
		else:
			failed += 1
			print("SCENE_GATE FAIL %s :: %s" % [path, detail])
	print("SCENE_GATE TOTAL %d OK %d FAIL %d" % [paths.size(), ok, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _probe(path: String) -> String:
	# The .tscn text is the only place that still names what the scene needs when the
	# loader silently substitutes null: a scene whose script is gone still instantiates.
	var text := FileAccess.get_file_as_string(path)
	var script_paths: Array[String] = []
	var declared_root := ""
	var root_has_script := false
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with("[ext_resource") and line.find("type=\"Script\"") >= 0:
			var at := line.find("path=\"")
			if at >= 0:
				var rest := line.substr(at + 6)
				script_paths.append(rest.substr(0, rest.find("\"")))
		elif line.begins_with("[node ") and declared_root == "":
			var name_at := line.find("name=\"")
			if name_at >= 0:
				var name_rest := line.substr(name_at + 6)
				declared_root = name_rest.substr(0, name_rest.find("\""))
		elif line.begins_with("script = ExtResource") and declared_root != "" and not root_has_script:
			root_has_script = true

	for script_path in script_paths:
		if not ResourceLoader.exists(script_path):
			return "declared script is missing: %s" % script_path

	var packed: Resource = load(path)
	if packed == null:
		return "load() returned null"
	if not (packed is PackedScene):
		return "load() did not return a PackedScene"
	var inst: Node = (packed as PackedScene).instantiate()
	if inst == null:
		return "instantiate() returned null"
	if declared_root != "" and String(inst.name) != declared_root:
		var got := String(inst.name)
		inst.free()
		return "root node is %s, the scene declares %s" % [got, declared_root]
	if root_has_script and inst.get_script() == null:
		inst.free()
		return "root node lost its script"
	inst.free()
	return ""


func _collect(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = dir.get_next()
			continue
		var full := dir_path.path_join(entry)
		if dir.current_is_dir():
			if not SKIP_DIRS.has(entry):
				found.append_array(_collect(full))
		elif entry.ends_with(".tscn"):
			found.append(full)
		entry = dir.get_next()
	dir.list_dir_end()
	return found
