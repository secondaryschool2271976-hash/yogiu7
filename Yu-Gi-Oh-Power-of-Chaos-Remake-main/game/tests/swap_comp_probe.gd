extends Node
## Probe: what the kaiba swap composition actually emits, and whether the balance fields on
## `_swap_transition` are the ones `composition()` reads.

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _dump(t: Object, label: String) -> void:
	var cmds: Array = t.call("composition", "kaiba", 100)
	var idx := []
	var kinds := []
	var groups := []
	for c: Dictionary in cmds:
		idx.append(int(c.get("index", -1)))
		kinds.append(String(c.get("kind", "")))
		groups.append(String(c.get("group", "")))
	print("%s n=%d indices=%s kinds=%s groups=%s balance=%s prev=%s" % [
		label, cmds.size(), str(idx), str(kinds), str(groups),
		str(t.get("balance")), str(t.get("previous_balance"))])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	Paths.data_dir = _arg("data", "/tmp/pdata_k2320")
	Game.continue_match("kaiba")
	await _frames(10)
	var screen: Node = Game._screen
	var t: Object = screen.get("_swap_transition")
	print("SCREEN %s TRANSITION %s" % [str(screen != null), str(t != null)])
	if t == null:
		get_tree().quit(0)
		return
	_dump(t, "BEFORE")
	t.set("balance", 3)
	t.set("previous_balance", 2)
	_dump(t, "AFTER-SET")
	var layers: Array = t.call("layers", "kaiba", 100)
	var li := []
	for l: Dictionary in layers:
		li.append(int(l.get("index", -1)))
	print("LAYERS indices=%s" % str(li))
	print("PROBE DONE")
	get_tree().quit(0)
