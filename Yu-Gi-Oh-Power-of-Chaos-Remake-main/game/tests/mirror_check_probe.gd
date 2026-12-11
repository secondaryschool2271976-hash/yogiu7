extends Node
## Dev tool: prove the card-pack mirror check, which only runs on Android (desktop mounts the
## bundled zip directly). It stages the two cases against the real
## Assets._find_existing_mirrored_pack and prints what it decides:
##   truncated  - a mirror with the CURRENT build stamp in its cfg but fewer bytes than the zip
##                must be refused, so the caller re-mirrors instead of serving faces that are not
##                in the file (this is the bdo.115 symptom: text from the data pack, no faces)
##   intact     - a mirror of the full size with the same stamp must be accepted
##   godot --path game res://tests/mirror_check_probe.tscn -- --data=... [--dir=/tmp/mirrorcheck]

var _dir := "/tmp/mirrorcheck"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_dir = _arg("dir", "/tmp/mirrorcheck")
	_run.call_deferred()


func _copy_prefix(src: String, dst: String, bytes: int) -> int:
	var input := FileAccess.open(src, FileAccess.READ)
	if input == null:
		return -1
	var total := input.get_length()
	var take := bytes if bytes > 0 else total
	var data := input.get_buffer(mini(take, total))
	input.close()
	var output := FileAccess.open(dst, FileAccess.WRITE)
	if output == null:
		return -1
	output.store_buffer(data)
	output.close()
	return data.size()


func _write_meta(zip_path: String, size: int) -> void:
	var meta := ConfigFile.new()
	meta.set_value("pack", "build", Assets.call("_card_pack_build_stamp"))
	meta.set_value("pack", "size", size)
	meta.save(zip_path + ".cfg")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_dir)
	var source: String = Assets.BUNDLED_CARD_PACK
	var src := FileAccess.open(source, FileAccess.READ)
	if src == null:
		print("!! cannot open bundled pack ", source)
		get_tree().quit(1)
		return
	var full := src.get_length()
	src.close()
	print("MIRROR source=%s size=%d stamp=%s" % [source, full, str(Assets.call("_card_pack_build_stamp"))])

	var truncated := _dir.path_join("truncated/arabic_cards.zip")
	DirAccess.make_dir_recursive_absolute(truncated.get_base_dir())
	var cut := _copy_prefix(source, truncated, 500000)
	_write_meta(truncated, cut)
	var t_targets: Array[String] = [truncated]
	var t_verdict: String = Assets.call("_find_existing_mirrored_pack", source, t_targets)
	print("MIRROR truncated: file=%d bytes cfg=%d -> verdict=[%s] expected=[]" % [cut, cut, t_verdict])

	var intact := _dir.path_join("intact/arabic_cards.zip")
	DirAccess.make_dir_recursive_absolute(intact.get_base_dir())
	var whole := _copy_prefix(source, intact, 0)
	_write_meta(intact, whole)
	var i_targets: Array[String] = [intact]
	var i_verdict: String = Assets.call("_find_existing_mirrored_pack", source, i_targets)
	print("MIRROR intact: file=%d bytes -> verdict=[%s] expected=[%s]" % [whole, i_verdict, intact])

	var ok := t_verdict == "" and i_verdict == intact
	print("MIRROR RESULT %s" % ("ok" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
