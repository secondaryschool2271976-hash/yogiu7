extends SceneTree
## Cell: a patch the watchdog removes is SAID, and it gets one second chance.
## Covers _quarantine / _retry_quarantined_once / quarantine_active / patch_level_text.
##
## The autoload is looked up at run time rather than by name, because a --script run compiles this
## file before the autoload singletons exist.
##
## Run: <godot> --headless --path game --script res://tests/patch_quarantine_cell.gd
## Exit 0 when every line reads ok.

var _fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print(("ok   " if ok else "FAIL ") + what)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var pb: Node = root.get_node_or_null("PatchBoot")
	if pb == null:
		print("FAIL PatchBoot autoload not found")
		print("QUARANTINE CELL fails=1")
		quit(1)
		return
	var dir := "user://qtest"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in ["current.pck", "current.json", "boots.json"]:
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.make_dir_recursive_absolute(dir.path_join("quarantine"))
	for f in ["last.json", "retry.json", "retried.json"]:
		DirAccess.remove_absolute(dir.path_join("quarantine").path_join(f))
	pb.set("patch_dir", dir)
	FileAccess.open(dir.path_join("current.pck"), FileAccess.WRITE).store_string("pck")
	FileAccess.open(dir.path_join("current.json"), FileAccess.WRITE).store_string("{}")

	_check(not bool(pb.call("quarantine_active")), "nothing removed yet")

	pb.call("_quarantine", "cell")
	_check(not FileAccess.file_exists(dir.path_join("current.pck")), "the pck left the patch dir")
	_check(bool(pb.call("quarantine_active")), "the removal is visible")
	_check(str(pb.call("patch_level_text")) == "no patch (removed)",
		"the footer line says removed: " + str(pb.call("patch_level_text")))
	_check(FileAccess.file_exists(dir.path_join("quarantine").path_join("retry.json")), "a retry is armed")

	pb.call("_retry_quarantined_once")
	_check(FileAccess.file_exists(dir.path_join("current.pck")), "the pck came back once")
	_check(not FileAccess.file_exists(dir.path_join("quarantine").path_join("retry.json")),
		"the retry marker is spent")
	_check(FileAccess.file_exists(dir.path_join("quarantine").path_join("retried.json")),
		"the retry is on the record")

	pb.call("_quarantine", "cell2")
	pb.call("_retry_quarantined_once")
	_check(FileAccess.file_exists(dir.path_join("current.pck")), "a second removal is retried too, once")
	pb.call("_retry_quarantined_once")
	_check(FileAccess.file_exists(dir.path_join("current.pck")), "and it is not retried twice in one launch")

	print("QUARANTINE CELL fails=%d" % _fails)
	quit(0 if _fails == 0 else 1)
