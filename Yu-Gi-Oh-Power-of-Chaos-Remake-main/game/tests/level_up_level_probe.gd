extends SceneTree
## Probe: the numbers the Level Up! filter reads on THIS box's data pack.
##
## The filter drops a named relief whose level is not HIGHER than the sent monster's:
##   if monster_level(relief) <= sent_lv: continue
## If sent_lv reads 0, every relief passes and the card goes down a level exactly as before the fix -
## the code is in the file, running, and doing nothing. So this prints the level for the sent card and
## for each relief, plus WHERE the number came from: the raw card_prop.bin rows, or the extra_cards
## merge that appends past the end of that file.
##
##   <godot> --headless --path game --script res://tests/level_up_level_probe.gd -- --data=<pack>

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _init() -> void:
	var data := _arg("data", "")
	print("PROBE data=%s" % data)
	var t = load("res://duel/core/card_tables.gd").new()
	if not t.load_from(data):
		print("PROBE FAILED: card tables did not load from %s" % data)
		quit(1)
		return
	var raw := int(FileAccess.get_file_as_bytes(data.path_join("common/bin/card_prop.bin")).size() / 4)
	print("PROBE raw_rows=%d props_size=%d extra_ids=%d refused=%d"
			% [raw, t.props.size(), t.extra_id_to_index.size(), t.refused_extra_ids.size()])
	for id in [2512, 2508, 2511]:
		var idx: int = int(t.index_of(id))
		var p: int = t.prop(idx) if idx >= 0 else 0
		var ctype: int = (p >> 20) & 0x1f
		var lvl: int = (p >> 25) & 0xf
		var from: String = "raw" if idx < raw else "extras"
		if t.refused_extra_ids.has(id):
			from = "REFUSED-extra"
		print("PROBE id=%d index=%d source=%s prop=0x%08x ctype=%d level_bits=%d" % [id, idx, from, p, ctype, lvl])
	# What monster_level() would answer for each: type 0x18 is a flat 10, type >= 0x15 is 0.
	for id in [2512, 2508, 2511]:
		var idx2: int = int(t.index_of(id))
		var p2: int = t.prop(idx2) if idx2 >= 0 else 0
		var c: int = (p2 >> 20) & 0x1f
		var answer: int = 10 if c == 0x18 else (0 if c >= 0x15 else (p2 >> 25) & 0xf)
		print("PROBE monster_level(id=%d) would answer %d (ctype=%d)" % [id, answer, c])
	quit(0)
