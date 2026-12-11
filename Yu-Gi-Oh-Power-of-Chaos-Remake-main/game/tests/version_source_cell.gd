extends Node
## Version-source cell: the string the title screen shows and the string the update dialog
## compares against must be the same one, and it must be the stamp the CI writes into
## res://build_version.txt.
##
## Run through tools/version_source_check.py: it writes the stamp, passes --expect=<stamp>,
## runs this cell and removes the stamp afterwards.


func _ready() -> void:
	var expect := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expect="):
			expect = arg.trim_prefix("--expect=").strip_edges()
	var label := BuildInfo.text()
	var dialog := str(UpdateFeed.current_version)
	var code := int(UpdateFeed.current_code)
	print("VERSION_SOURCE label=%s dialog=%s code=%d expect=%s" % [label, dialog, code, expect])
	var ok := expect != "" and label == expect and dialog == expect
	print("VERSION_SOURCE %s" % ("OK" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
