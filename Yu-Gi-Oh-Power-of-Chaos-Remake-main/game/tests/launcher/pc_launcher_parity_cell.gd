extends Node
## The two things the PC launcher was missing, driven on the REAL PC launcher scene.
##
## His report, 2026-12-18 19:06 (Telegram 174237507): «البتاع بتاع الاشعارات مش موجودة في البيسي،
## صورة البروفايل مش موجودة في البيسي». Both existed on the phone. The avatar was in launcher.gd
## but gated on `not import_mode`, and content_setup.gd - which IS the PC launcher, in every state -
## sets import_mode = true for the whole life of the screen, so no PC build ever drew it. The bell
## did not exist on this side at all.
##
## Why this cell drives content_setup.gd and not launcher.gd: a cell that instantiates the base
## script would pass on a build where the shipped screen is still broken.
##
## Why it measures the DEPENDENCE on import_mode and not the final visible flag: this cell has to
## give the same answer on the Windows PC arm, which runs it with --headless, and there every
## Control is invisible by design (`DisplayServer.get_name() == "headless"`). A flag comparison would
## then read false == false and pass on the broken build too. So the cell flips import_mode and
## re-lays out: on the fixed build the avatar does not move, on the broken one it appears, and that
## difference is what the assertion reads. The one arm that cannot run headless - the panel behind
## the bell, which is a CanvasLayer and is deliberately not built there - says so instead of
## pretending.
##
## Run:
##   godot --headless --path game res://tests/launcher/pc_launcher_parity_cell.tscn
##   xvfb-run -a godot --path game res://tests/launcher/pc_launcher_parity_cell.tscn -- --shot=/tmp/x.png

const PCLauncher := preload("res://scenes/launcher/content_setup.gd")

var _failures := 0
var _shot := ""


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.trim_prefix("--shot=")
	_run.call_deferred()


func _run() -> void:
	var headless: bool = DisplayServer.get_name() == "headless"
	Assets.lang = "a"
	Online.startup_prompt_dismissed = true
	_check("this cell runs on the PC launcher scene, not a phone one",
			BuildInfo.platform_id() == "pc", BuildInfo.platform_id())
	var menu: Node = PCLauncher.new()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("the PC launcher screen is in import mode (the state that used to hide the avatar)",
			bool(menu.get("import_mode")))

	# 1. The avatar he asked for, on the screen that ships.
	var avatar: Control = menu.get("_avatar")
	_check("the profile avatar exists", avatar != null)
	if avatar != null:
		_check("the profile avatar sits in the top bar, left of the wordmark",
				avatar.position.y < 56.0 and avatar.position.x < 48.0, str(avatar.position))
		_check("the profile avatar is pressable",
				avatar.get_signal_connection_list("pressed").size() > 0)
		var shown_with_import_mode: bool = avatar.visible
		menu.set("import_mode", false)
		menu.call("_layout")
		_check("the profile avatar does not change when import mode is switched off (it never read it)",
				avatar.visible == shown_with_import_mode,
				"import_mode=true -> %s, import_mode=false -> %s" % [str(shown_with_import_mode), str(avatar.visible)])
		menu.set("import_mode", true)
		menu.call("_layout")
		if not headless:
			_check("the profile avatar is drawn on the PC launcher", avatar.visible)

	# 2. The notifications entry, in the row the check-updates pill ends.
	var bell: Control = menu.get("_bell")
	_check("the notification bell exists", bell != null)
	if bell != null:
		_check("the bell shares the check-updates row", absf(bell.position.y - 58.0) < 0.5, str(bell.position))
		_check("the bell is at the left end of that row", bell.position.x < 40.0, str(bell.position))
		_check("the bell takes a press", bell.get_signal_connection_list("pressed").size() > 0)
		if not headless:
			_check("the notification bell is drawn on the PC launcher", bell.visible)
	var bell_label: Label = menu.get("_bell_label")
	_check("the bell carries its name", bell_label != null and bell_label.text == "الإشعارات",
			"" if bell_label == null else str(bell_label.text))
	if bell_label != null:
		# Guarded on the bell: on the pre-fix launcher there is no bell at all, and a red arm has to
		# print its failures and a RESULT instead of dying on a null.
		_check("the name is under the bell, not beside it",
				bell != null and bell_label.position.y > bell.position.y + bell.size.y - 1.0,
				str(bell_label.position))

	# 3. The panel behind it opens from the bell, and it is the shipped messages panel.
	# Guarded by has_method throughout: on the pre-fix launcher none of these exist, and a red arm
	# has to print its failures and a RESULT instead of dying inside a missing method.
	if headless:
		print("SKIP the panel arm: it needs a renderer, and a headless build has none (this is the "
				+ "arm that proves the press opens the messages panel; run it under a display)")
	else:
		var modal: Variant = null
		if menu.has_method("_ensure_notifications"):
			modal = menu.call("_ensure_notifications")
		_check("a panel is built for the bell", modal != null and is_instance_valid(modal))
		var opened := false
		if modal != null and is_instance_valid(modal) and menu.has_method("_open_notifications"):
			menu.call("_open_notifications")
			await get_tree().process_frame
			opened = bool(modal.visible)
		_check("pressing the bell opens the panel", opened)
		_check("the panel lists the messages the autoload holds",
				modal != null and is_instance_valid(modal) and str(modal.get("state")) != "",
				"no state" if modal == null else str(modal.get("state")))

	# 4. The version line reports this build as a PC build.
	var stamp: String = BuildInfo.display()
	_check("the version line says pc, not android",
			stamp.ends_with("-pc") and not stamp.contains("android"), stamp)
	# The raw stamp is what the update feed and the patch manifest compare, so the display fix must
	# not touch it: if this arm goes green the two readers still see the string they always did.
	_check("the comparable stamp is unchanged by the display fix",
			BuildInfo.text().contains("android"), BuildInfo.text())

	if _shot != "" and not headless:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot)
		print("SHOT %s %dx%d" % [_shot, img.get_width(), img.get_height()])
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
