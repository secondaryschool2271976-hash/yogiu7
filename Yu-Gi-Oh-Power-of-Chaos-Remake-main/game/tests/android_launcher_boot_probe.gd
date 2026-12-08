extends SceneTree
## Gate probe: instantiate the Android launcher the way game/tests/android_engine_bundle_test.gd
## does, and let the engine print whatever it prints.
##
## Why this exists: on 2026-12-08 the Android APK build failed at
## `tools/android/build_apk.py:113`, which refuses a log that contains "ERROR:".
## The launcher printed `ERROR: Condition "!is_inside_tree()" is true` from
## `release_footer.gd band_height()` because it asked the viewport for its width
## before the footer had entered the tree. Every desktop gate was green; nothing
## in the local set instantiated the Android launcher, so the first thing to see
## that print was CI, two minutes into a release build.
##
## The probe prints REPRO lines and exits 0 when the launcher and its footer
## instantiate; the refusal itself lives in tools/android_launcher_gate.py, which
## scans this output for "ERROR:" / "SCRIPT ERROR" exactly like the build does.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var launcher: Script = load("res://scenes/launcher/launcher_android.gd")
	if launcher == null or not launcher.can_instantiate():
		print("PROBE launcher_loadable=false")
		quit(3)
		return
	print("PROBE launcher_loadable=true")
	var node: Node = launcher.new()
	root.add_child(node)
	await process_frame
	await process_frame
	var footer_ok: bool = is_instance_valid(node.get("_release_footer"))
	var controls_ok: bool = is_instance_valid(node.get("_controls"))
	print("PROBE footer_valid=", footer_ok)
	print("PROBE controls_valid=", controls_ok)
	node.free()
	await process_frame
	quit(0 if (footer_ok and controls_ok) else 4)
