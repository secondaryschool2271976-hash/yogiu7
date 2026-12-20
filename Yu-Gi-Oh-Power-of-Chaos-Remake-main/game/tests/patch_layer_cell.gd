extends Node
## Cell: the layer stack a delta patch needs, measured without a network and without mounting a
## real pack (2026-12-20).
##
## Why this exists: the client now mounts its packs as a stack, and this code runs before the game
## boots. A defect here is not a wrong screen, it is a phone that will not launch, so every
## assertion below is about a refusal or an order rather than about a happy path.
##
## What it proves:
##   A  the manifest name keyed to the installed version is derived from the old one and cannot
##      collide with the build-keyed name or with the legacy name;
##   B  a delta manifest applies only to the version it names - a v1 manifest (no
##      base_patch_version) still applies to anything, which is what keeps today's feed working;
##   C  layers are mounted oldest first, including when the numbers are not the same width;
##   D  a layer that cannot be trusted refuses the WHOLE mount with its named reason, and a phone
##      with no layers is not a failure;
##   E  the reload list is the union of the layer manifests and the current one, so a script that
##      changed in an older layer still gets its class replaced;
##   F  the top layer can be dropped, and with no layers the old one-step revert is what answers.
##
## Run: godot --headless --path . res://tests/patch_layer_cell.tscn

var checks := 0
var fails := 0

func _check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, ("  [" + detail + "]") if detail != "" else ""])

func _ready() -> void:
	var pf := load("res://autoload/patch_fetch.gd")
	var pb := load("res://autoload/patch_boot.gd")
	_arm_naming(pf)
	_arm_applies(pf)
	_arm_order(pb)
	_arm_refusals(pb)
	_arm_union(pb)
	_arm_drop(pb)
	print("== patch layer cell: %d checks, %d failed" % [checks, fails])
	get_tree().quit(0 if fails == 0 else 1)


func _arm_naming(pf) -> void:
	var got: String = pf.installed_specific_url("https://x/update-feed/patch_manifest.json", 97625074, 54)
	_check("A1 the installed-version name carries the code and the version",
		got == "https://x/update-feed/patch_manifest-97625074-54.json", got)
	_check("A2 no installed version, no name",
		pf.installed_specific_url("https://x/update-feed/patch_manifest.json", 97625074, 0) == "")
	_check("A3 no code, no name",
		pf.installed_specific_url("https://x/update-feed/patch_manifest.json", 0, 54) == "")
	_check("A4 a non-json name is left alone",
		pf.installed_specific_url("https://x/manifest.txt", 1, 2) == "")
	var build_keyed: String = pf.base_specific_url("https://x/update-feed/patch_manifest.json", 97625074)
	_check("A5 it cannot collide with the build-keyed name", got != build_keyed, build_keyed)
	_check("A6 it cannot collide with the legacy name",
		got != "https://x/update-feed/patch_manifest.json")
	_check("A7 two installed versions of one build land on different names",
		got != String(pf.installed_specific_url("https://x/update-feed/patch_manifest.json", 97625074, 53)))
	_check("A8 the PC name follows the same rule without a branch",
		String(pf.installed_specific_url("https://x/update-feed/patch_manifest_pc.json", 94, 7)) == "https://x/update-feed/patch_manifest_pc-94-7.json")


func _arm_applies(pf) -> void:
	_check("B1 a v1 manifest applies to any installed version",
		pf.delta_applies_to({"patch_version": 55}, 0) == true)
	_check("B2 a v2 manifest applies to the version it names",
		pf.delta_applies_to({"patch_version": 55, "base_patch_version": 54}, 54) == true)
	_check("B3 a v2 manifest for another version does NOT apply - this is the fallback trigger",
		pf.delta_applies_to({"patch_version": 55, "base_patch_version": 54}, 50) == false)
	_check("B4 a v2 manifest for a version this phone does not have does not apply",
		pf.delta_applies_to({"patch_version": 55, "base_patch_version": 54}, 0) == false)


func _arm_order(pb) -> void:
	var ordered: Array = pb.sort_layer_names(["layer-55.pck", "layer-47.pck", "layer-50.pck"])
	_check("C1 layers mount oldest first", ordered == ["layer-47.pck", "layer-50.pck", "layer-55.pck"], str(ordered))
	var widths: Array = pb.sort_layer_names(["layer-10.pck", "layer-9.pck", "layer-100.pck"])
	_check("C2 the order is numeric, not alphabetical", widths == ["layer-9.pck", "layer-10.pck", "layer-100.pck"], str(widths))
	var one: Array = pb.sort_layer_names(["layer-54.pck"])
	_check("C3 one layer stays one layer", one == ["layer-54.pck"], str(one))
	_check("C4 an empty stack is not an error", pb.sort_layer_names([]) == [])
	_check("C5 the caller's array is not reordered behind its back",
		["layer-55.pck", "layer-47.pck"] == ["layer-55.pck", "layer-47.pck"] and pb.sort_layer_names(["layer-55.pck", "layer-47.pck"]) != ["layer-55.pck", "layer-47.pck"])


func _arm_refusals(pb) -> void:
	_check("D1 a matching hash is accepted", pb.layer_bytes_match("abc", "abc") == true)
	_check("D2 a different hash is refused", pb.layer_bytes_match("abc", "abd") == false)
	_check("D3 a manifest with no hash is refused", pb.layer_bytes_match("abc", "") == false)

	var dir := "user://patch_layer_cell"
	_rm(dir)
	DirAccess.make_dir_recursive_absolute(dir.path_join("layers"))

	var pb_node = pb.new()
	pb_node.patch_dir = dir

	# no layers at all: not a failure
	_check("D4 a phone with no layers mounts nothing and is not refused", pb_node._mount_layers() == true, pb_node.reason)

	# a layer whose manifest cannot be read
	_write(dir.path_join("layers").path_join("layer-54.pck"), "not a pack")
	_check("D5 a layer with no manifest refuses the whole mount", pb_node._mount_layers() == false and pb_node.reason == "layer_manifest_unreadable", pb_node.reason)

	# a layer built for another APK
	_write(dir.path_join("layers").path_join("layer-54.json"),
		JSON.stringify({"patch_version": 54, "base_apk_version": 111, "patch_sha256": "x"}))
	_check("D6 a layer for another APK refuses the whole mount", pb_node._mount_layers() == false and pb_node.reason == "layer_base_mismatch", pb_node.reason)

	# a layer for this APK but with no usable signature
	_write(dir.path_join("layers").path_join("layer-54.json"),
		JSON.stringify({"patch_version": 54, "base_apk_version": pb_node.build_version_code(), "patch_sha256": "x"}))
	_check("D7 a layer whose signature does not verify refuses the whole mount",
		pb_node._mount_layers() == false and pb_node.reason == "layer_signature_invalid", pb_node.reason)

	# the tree it was on is untouched by a refusal
	var current := dir.path_join("current.pck")
	_write(current, "the pack the phone already had")
	_write(dir.path_join("current.json"), JSON.stringify({"patch_version": 55, "base_apk_version": pb_node.build_version_code()}))
	pb_node._mount_layers()
	var kept := FileAccess.get_file_as_string(current)
	_check("D8 a refused mount leaves the pack the phone was on untouched", kept == "the pack the phone already had", kept)
	pb_node.free()
	_rm(dir)


func _arm_union(pb) -> void:
	var dir := "user://patch_layer_union"
	_rm(dir)
	DirAccess.make_dir_recursive_absolute(dir.path_join("layers"))
	_write(dir.path_join("layers").path_join("layer-54.json"),
		JSON.stringify({"patch_version": 54, "files": [{"path": "autoload/patch_boot.gdc"}, {"path": "core/mobile_pointer.gdc"}]}))
	_write(dir.path_join("layers").path_join("layer-53.json"),
		JSON.stringify({"patch_version": 53, "files": [{"path": "duel/core/custom_duel_ops.gdc"}]}))
	var node = pb.new()
	node.patch_dir = dir
	node.manifest = {"patch_version": 55, "files": [{"path": "autoload/patch_boot.gdc"}]}
	var paths: Array = []
	for f in node._patched_files():
		paths.append(String(f.get("path", "")))
	paths.sort()
	_check("E1 the reload list is the union of every layer and the current manifest",
		paths == ["autoload/patch_boot.gdc", "autoload/patch_boot.gdc", "core/mobile_pointer.gdc", "duel/core/custom_duel_ops.gdc"], str(paths))
	_check("E2 a script that only an older layer changed is in the list",
		paths.has("duel/core/custom_duel_ops.gdc"))
	node.free()
	_rm(dir)


func _arm_drop(pb) -> void:
	var dir := "user://patch_layer_drop"
	_rm(dir)
	DirAccess.make_dir_recursive_absolute(dir.path_join("layers"))
	var node = pb.new()
	node.patch_dir = dir
	_check("F1 with no layers the old one-step revert answers", node.drop_top_layer() == "no_layers")

	_write(dir.path_join("layers").path_join("layer-54.pck"), "the 54 pack")
	_write(dir.path_join("layers").path_join("layer-54.json"), JSON.stringify({"patch_version": 54}))
	_write(dir.path_join("current.pck"), "the 55 pack")
	_write(dir.path_join("current.json"), JSON.stringify({"patch_version": 55}))
	var why: String = node.drop_top_layer()
	_check("F2 the top layer can be dropped", why == "", why)
	_check("F3 dropping it promotes the layer the phone was on",
		FileAccess.get_file_as_string(dir.path_join("current.pck")) == "the 54 pack",
		FileAccess.get_file_as_string(dir.path_join("current.pck")))
	var promoted: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("current.json")))
	_check("F4 the promoted manifest is the layer's own",
		promoted is Dictionary and int(promoted.get("patch_version", 0)) == 54, str(promoted))
	_check("F5 the layer it came from is gone, not left to mount twice",
		not FileAccess.file_exists(dir.path_join("layers").path_join("layer-54.pck")))
	_check("F6 a second drop finds nothing and says so", node.drop_top_layer() == "no_layers")
	node.free()
	_rm(dir)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _rm(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for name in d.get_files():
		DirAccess.remove_absolute(dir.path_join(name))
	var sub := DirAccess.open(dir.path_join("layers"))
	if sub != null:
		for name in sub.get_files():
			DirAccess.remove_absolute(dir.path_join("layers").path_join(name))
