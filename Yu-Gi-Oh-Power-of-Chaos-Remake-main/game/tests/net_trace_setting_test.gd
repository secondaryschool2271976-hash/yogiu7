extends SceneTree
## Latency trace: off by default, switch in the online hub turns it on without a restart, the log is kept
## across sessions (appended, not truncated), and export_to() copies it where the system file picker says.

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok: fails += 1

func _lines(path: String) -> PackedStringArray:
	if not FileAccess.file_exists(path): return PackedStringArray()
	return FileAccess.get_file_as_string(path).strip_edges().split("\n")

func _initialize() -> void:
	await process_frame
	await process_frame
	var ls: Node = root.get_node("LauncherSettings")
	var T := load("res://core/net_latency_trace.gd")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.LOG_PATH))
	check("default: net_trace setting is off", ls.net_trace == false)
	check("default: trace not enabled", T.enabled == false)
	check("no log file is created while off", not FileAccess.file_exists(T.LOG_PATH))
	check("export with no log reports not-found", T.export_to("user://export_test.log") == ERR_FILE_NOT_FOUND)
	T.begin("action"); T.mark("x"); T.finish()
	check("off: begin/mark/finish write nothing", not FileAccess.file_exists(T.LOG_PATH))
	# UI row in the online hub: a checkbox bound to the setting, a note, a save button.
	var hub: Node = load("res://scenes/launcher/online_hub.gd").new()
	var vb := VBoxContainer.new()
	root.add_child(vb)
	hub._build_trace_row(vb)
	var cb: CheckBox = null; var btn: Button = null; var note: Label = null
	for n in vb.get_child(0).get_children():
		if n is CheckBox: cb = n
		elif n is Button: btn = n
		elif n is Label: note = n
	check("hub row has checkbox, note and save button", cb != null and btn != null and note != null)
	check("checkbox starts off", cb != null and not cb.button_pressed)
	var t: String = note.text if note != null else ""
	check("note says what it records and that it is off by default", ("Off by default" in t) or ("Apagado por defecto" in t) or ("مغلق افتراضياً" in t))
	cb.button_pressed = true
	check("ticking the box turns the setting and the trace on", ls.net_trace == true and T.enabled == true)
	var cfg := ConfigFile.new(); cfg.load(root.get_node("Paths").settings_path())
	check("setting is saved (launcher/net_trace)", bool(cfg.get_value("launcher", "net_trace", false)) == true)
	check("log file exists with a session header", _lines(T.LOG_PATH).size() >= 1 and _lines(T.LOG_PATH)[0].begins_with("# net_latency"))
	T.begin("action"); T.mark("tx:f041"); T.mark("rx:f042"); T.finish("input_open")
	var l := _lines(T.LOG_PATH)
	check("an action line is written", l.size() == 2 and l[1].begins_with("action ") and " ms | " in l[1] and "input_open=" in l[1])
	T._open_log()
	l = _lines(T.LOG_PATH)
	check("new session appends: earlier action line kept", l.size() == 3 and l[1].begins_with("action ") and l[2].begins_with("# net_latency"))
	var out_path := "user://export_test.log"
	check("export_to copies the log", T.export_to(out_path) == OK and FileAccess.get_file_as_string(out_path) == FileAccess.get_file_as_string(T.LOG_PATH))
	check("export to an unwritable path fails with an error", T.export_to("/nonexistent_dir_xyz/x.log") != OK)
	cb.button_pressed = false
	check("unticking turns it off", ls.net_trace == false and T.enabled == false)
	var before := _lines(T.LOG_PATH).size()
	T.begin("action"); T.mark("x"); T.finish()
	check("off again: nothing more written", _lines(T.LOG_PATH).size() == before)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.LOG_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(out_path))
	print("net_trace_setting_test fails=%d" % fails)
	quit(1 if fails > 0 else 0)
