extends SceneTree
## Probe: can a mounted patch DISPLACE a script the engine already loaded?
##
## The engine caches what it loads, and a global class is loaded at startup - before any autoload can
## mount a patch. So a mount returns true and the duel still runs the base body. This probe measures
## that, and then measures the eviction pass: reload each replaced script with CACHE_MODE_REPLACE and
## bind it to its path with take_over_path.
##
##   <godot> --headless --main-pack base.pck --script res://probe_mount_evict.gd \
##       -- --patch=<pck> --list=<file with one script path per line>

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _report(tag: String, path: String, needle: String) -> void:
	var s = load(path)
	var names: Array = []
	if s != null and s is Script:
		for m in s.get_script_method_list():
			names.append(str(m.get("name", "")))
	print("PROBE %s %s methods=%d has%s=%s" % [tag, path, names.size(), needle, needle in names])


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var patch := _arg("patch", "")
	var list_path := _arg("list", "")
	print("PROBE patch=%s list=%s" % [patch, list_path])
	_report("before-mount", "res://duel/core/custom_effects_spells.gd", "_level_up_reliefs")
	_report("before-mount", "res://core/mobile_pointer.gd", "_own_hand_card")

	var t0 := Time.get_ticks_msec()
	var ok := ProjectSettings.load_resource_pack(patch, true)
	print("PROBE mount ok=%s in %d ms" % [ok, Time.get_ticks_msec() - t0])
	_report("after-mount", "res://duel/core/custom_effects_spells.gd", "_level_up_reliefs")
	_report("after-mount", "res://core/mobile_pointer.gd", "_own_hand_card")

	# THE EVICTION PASS: reload every script the patch replaced, replacing the cached copy, and bind
	# the fresh one to the same path.
	var lines: Array = []
	if list_path != "":
		var f := FileAccess.open(list_path, FileAccess.READ)
		if f != null:
			lines = f.get_as_text().split("\n", false)
	var t1 := Time.get_ticks_msec()
	var n := 0
	for raw in lines:
		var rel := str(raw).strip_edges()
		if rel == "":
			continue
		var res := "res://" + rel.trim_suffix(".remap").trim_suffix(".gdc").trim_suffix(".gd")
		var path := res + ".gd"
		var fresh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
		if fresh == null:
			continue
		if fresh is Script or fresh is Resource:
			fresh.take_over_path(path)
			n += 1
	print("PROBE evict reloaded=%d of %d in %d ms" % [n, lines.size(), Time.get_ticks_msec() - t1])

	_report("after-evict", "res://duel/core/custom_effects_spells.gd", "_level_up_reliefs")
	_report("after-evict", "res://core/mobile_pointer.gd", "_own_hand_card")
	quit(0)
