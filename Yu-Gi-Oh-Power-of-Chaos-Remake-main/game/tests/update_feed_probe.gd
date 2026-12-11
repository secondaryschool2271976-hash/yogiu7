extends Node
## Proves the in-game update line for one feed state per run.
## godot --headless --path . res://tests/update_feed_probe.tscn -- --feed-url=... --current-code=...

var footer: Control
var _shot := ""
var _waited := 0.0
var _done := false


func _ready() -> void:
	var feed := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--current-code="):
			UpdateFeed.current_code = int(arg.trim_prefix("--current-code="))
		elif arg.begins_with("--feed-url="):
			feed = arg.trim_prefix("--feed-url=")
		elif arg.begins_with("--lang="):
			Assets.lang = arg.trim_prefix("--lang=")
	if feed != "":
		UpdateFeed.feed_url = feed
	UpdateFeed.check_once()
	footer = preload("res://scenes/launcher/release_footer.gd").new()
	get_tree().root.add_child.call_deferred(footer)
	await get_tree().process_frame


func _process(delta: float) -> void:
	if _done:
		return
	_waited += delta
	var settled: bool = UpdateFeed.state in ["available", "current", "error", "idle"]
	if not settled and _waited < 25.0:
		return
	_done = true
	await get_tree().process_frame
	await get_tree().process_frame
	var dialog: ConfirmationDialog = footer._dialog
	var status: Button = footer._status
	print("PROBE state=%s detail=%s" % [UpdateFeed.state, UpdateFeed.detail])
	print("PROBE line=%s visible=%s pos=%s size=%s disabled=%s" % [status.text, str(status.visible), str(status.position), str(status.size), str(status.disabled)])
	print("PROBE dialog_visible=%s size=%s title=%s ok=%s text=%s" % [str(dialog.visible), str(dialog.size), dialog.title, dialog.get_ok_button().text, footer._update_message.text])
	print("PROBE download_url=%s available_version=%s current_code=%d" % [UpdateFeed.download_url(), UpdateFeed.available_version(), UpdateFeed.current_code])
	if _shot != "" and DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(_shot)
		print("PROBE shot=%s" % _shot)
	get_tree().quit()
