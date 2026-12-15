extends Node
## Renders the reports panel with two fabricated reports and writes a PNG, so the layout can be looked
## at rather than assumed. Not a check: tests/reports_cell/reports_cell.tscn is the check.
##
##   xvfb-run -a godot --path game res://tests/reports_cell/reports_shot.tscn

const ReportsPanel := preload("res://scenes/launcher/reports_panel.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	# The build he plays is Arabic, so the shot is taken in Arabic: a panel that only looks right in
	# English is not the panel he will open.
	if is_instance_valid(Assets):
		Assets.lang = "a"
	var panel: CanvasLayer = ReportsPanel.new()
	add_child(panel)
	await get_tree().process_frame
	panel.call("_build")
	panel.visible = true

	# Locked first: the passcode gate is all the panel shows before the relay answers.
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/downloads/reports/panel_locked.png")

	# Unlocked, as it looks after the passcode is accepted.
	var gate: Node = panel.get("_gate")
	gate.hide()
	var list: Node = panel.get("_list_box")
	var scroll: Node = panel.get("_body_scroll")
	scroll.show()
	list.show()
	var filters: Node = panel.get("_filters")
	if filters != null:
		filters.show()

	var rows := [
		{
			"id": 41, "reporterId": "778812", "reporterName": "Ahmed",
			"reportedId": "993301", "reportedName": "Troll",
			"surface": "global", "messageId": 90210, "body": "كلام وحش جداً في الشات العام، ومش أول مرة",
			"verified": true, "verifyReason": "", "createdAt": 1765000000000, "status": "open",
			"repeatCount": 4, "reportedBan": {"banned": false}, "reporterBan": {"banned": false}
		},
		{
			"id": 42, "reporterId": "551020", "reporterName": "Mona",
			"reportedId": "220117", "reportedName": "Duelist",
			"surface": "duel", "messageId": 0, "body": "insult in the duel chat",
			"verified": false, "verifyReason": "duel_chat_not_stored", "createdAt": 1765000900000, "status": "open",
			"repeatCount": 1, "reportedBan": {"banned": true, "permanent": true, "until": 0}, "reporterBan": {"banned": false}
		}
	]
	for row in rows:
		list.add_child(panel.call("_make_report_card", row))

	for i in 4:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("/downloads/reports/panel.png")
	print("SHOT /downloads/reports/panel.png %dx%d" % [img.get_width(), img.get_height()])
	get_tree().quit(0)
