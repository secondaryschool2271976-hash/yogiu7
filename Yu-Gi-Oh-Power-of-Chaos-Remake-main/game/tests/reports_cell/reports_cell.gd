extends Node
## The report control, on the two screens that carry chat, plus the panel that reads the reports.
##
## Three things are asserted here, each of which fails if the feature is missing rather than merely
## looking right in a diff:
##   1. every message the other player sent carries a report control, and a message of mine does not;
##      the control is the owner's red triangle (assets/icons/report.png), a texture on the hub bubble
##      and an [img] link on the duel line, so these arms look for the art and not for a glyph;
##   2. the panel renders one report with BOTH players (name and id), the message as copied, the
##      VERIFIED/UNVERIFIED answer the relay gave, the repeat count, and the whole ban ladder on each
##      side;
##   3. the panel opens on a passcode field and never on the list, so nothing is readable before the
##      relay has answered the passcode.
##
##   godot --headless --path game res://tests/reports_cell/reports_cell.tscn
## Exit code 1 on any failed check.

const ReportsPanel := preload("res://scenes/launcher/reports_panel.gd")
const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")

var _fails := 0
var _checks := 0


func _ready() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


## Every visible string in a subtree, so a cell can assert what the player would read.
func _texts(node: Node, out: Array[String] = []) -> Array[String]:
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	elif node is LineEdit:
		out.append((node as LineEdit).text)
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).text)
	for child in node.get_children():
		_texts(child, out)
	return out


func _has(node: Node, needle: String) -> bool:
	for t in _texts(node):
		if t.contains(needle):
			return true
	return false


func _buttons(node: Node, out: Array[Button] = []) -> Array[Button]:
	if node is Button:
		out.append(node as Button)
	for child in node.get_children():
		_buttons(child, out)
	return out


## The report control is the owner's own art now, so it is found by the texture it draws rather than by
## a glyph: a Button with text "\u2691" would no longer be the control, it would be a leftover.
const REPORT_ART := "res://assets/icons/report.png"


func _report_controls(node: Node, out: Array[TextureButton] = []) -> Array[TextureButton]:
	if node is TextureButton:
		var tb := node as TextureButton
		if tb.texture_normal != null and tb.texture_normal.resource_path == REPORT_ART:
			out.append(tb)
	for child in node.get_children():
		_report_controls(child, out)
	return out


func _run() -> void:
	await _cell_duel_chat_control()
	await _cell_hub_bubble()
	await _cell_panel()
	print("== %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## 1. The duel chat: a received line carries the control, my own line does not.
func _cell_duel_chat_control() -> void:
	var panel: CanvasLayer = ChatPanel.new()
	add_child(panel)
	await get_tree().process_frame
	panel.call("_on_chat", "Rival", "you are trash")
	panel.call("_delivered", true, "me", "hello back")
	var list: RichTextLabel = panel.get("_list")
	var parsed: String = list.get_parsed_text()
	# The control is an image inside the line's url tag, and an [img] leaves no trace in the label's text
	# APIs (get_parsed_text() drops it and the character count does not include it), so the arms ask the
	# panel for the line it appends - that string is what the list receives.
	var recv_line: String = str(panel.call("line_bbcode", false, "Rival", "you are trash", 0))
	var mine_line: String = str(panel.call("line_bbcode", true, "Me", "hello back", 0))
	_check("a received duel line carries the words", parsed.contains("Rival: you are trash"),
			parsed.replace("\n", " | "))
	_check("a received duel line carries the report control",
			recv_line.contains("[url=rep:0]") and recv_line.contains(REPORT_ART), recv_line.strip_edges())
	_check("my own line carries no report control",
			not mine_line.contains("[url=rep:") and not mine_line.contains(REPORT_ART), mine_line.strip_edges())
	# The control is a LINK on that line, not a glyph: emitting the link's meta runs the report path,
	# and with no opponent id (a LAN duel) that path says so instead of filing against nobody.
	list.meta_clicked.emit("rep:0")
	await get_tree().process_frame
	var toast: Label = panel.get("_toast_label")
	var expected: String = ChatPanel.lang_text(
		"الإبلاغ متاح أونلاين بس", "Reportar solo en partidas online", "Reporting works in online matches only")
	_check("the link resolves to the message it sits on", toast != null and toast.text.contains(expected), toast.text if toast != null else "no toast")
	var kept: Array = panel.get("_received")
	_check("the words behind the link are kept", kept.size() == 1 and str((kept[0] as Dictionary).get("text", "")) == "you are trash", str(kept))
	panel.queue_free()
	await get_tree().process_frame


## The online hub's chat bubble carries the same control, on the global chat and on a DM.
func _cell_hub_bubble() -> void:
	var hub_script: Script = load("res://scenes/launcher/online_hub.gd")
	var hub: Node = hub_script.new()
	add_child(hub)
	await get_tree().process_frame
	var msg := {
		"senderId": "993301",
		"senderName": "Troll",
		"body": "hello there",
		"id": 5,
		"createdAt": 1765000000000
	}
	for surface in ["global", "dm"]:
		var bubble: Control = hub.call("_make_chat_bubble", msg, true, surface)
		add_child(bubble)
		await get_tree().process_frame
		var flags := _report_controls(bubble)
		_check("a %s chat bubble carries the report control" % surface, flags.size() == 1, "report controls: %d" % flags.size())
		bubble.queue_free()
	hub.queue_free()
	await get_tree().process_frame


## 2 and 3. The panel: the gate first, then one report rendered whole.
func _cell_panel() -> void:
	var panel: CanvasLayer = ReportsPanel.new()
	add_child(panel)
	await get_tree().process_frame
	panel.call("_build")
	await get_tree().process_frame

	# The gate is what opens: a secret passcode field, and no list.
	var gate: Node = panel.get("_gate")
	var list_box: Node = panel.get("_list_box")
	_check("the panel opens on a passcode field", gate != null and gate.visible)
	var inputs := _find_secret(gate)
	_check("the passcode field is a secret field", inputs, str(inputs))
	_check("the list is not readable before the passcode", list_box != null and not list_box.visible)

	# One report, exactly the shape /api/reports/list returns, with a repeat and a verified message.
	var row := {
		"id": 41,
		"reporterId": "778812",
		"reporterName": "Ahmed",
		"reportedId": "993301",
		"reportedName": "Troll",
		"surface": "global",
		"messageId": 90210,
		"body": "the reported words",
		"verified": true,
		"verifyReason": "",
		"createdAt": 1765000000000,
		"status": "open",
		"repeatCount": 3,
		"reportedBan": {"banned": false},
		"reporterBan": {"banned": false}
	}
	var card: Control = panel.call("_make_report_card", row)
	add_child(card)
	await get_tree().process_frame

	_check("the reported player's name is shown", _has(card, "Troll"), "")
	_check("the reported player's id is shown", _has(card, "993301"), "")
	_check("the reporter's name is shown", _has(card, "Ahmed"), "")
	_check("the reporter's id is shown", _has(card, "778812"), "")
	_check("the copied message is shown", _has(card, "the reported words"), "")
	_check("a verified report says VERIFIED", _has(card, str(panel.call("_t", "verified"))), "")
	_check("a repeat is marked", _has(card, str(panel.call("_t", "repeat") % 3)), "")

	# The ladder, both sides: six buttons each.
	var ladder_buttons := 0
	for btn in _buttons(card):
		if str(btn.text) == str(panel.call("_t", "dismiss")) or str(btn.text) == str(panel.call("_t", "lift")):
			continue
		ladder_buttons += 1
	_check("the full ladder is offered on both sides", ladder_buttons == 12, "ladder buttons: %d" % ladder_buttons)

	# An unverified duel report says so, and says why.
	var duel_row := row.duplicate(true)
	duel_row["surface"] = "duel"
	duel_row["verified"] = false
	duel_row["verifyReason"] = "duel_chat_not_stored"
	var duel_card: Control = panel.call("_make_report_card", duel_row)
	add_child(duel_card)
	await get_tree().process_frame
	_check("an unverified report says UNVERIFIED", _has(duel_card, str(panel.call("_t", "unverified"))), "")
	_check("and says why", _has(duel_card, "duel_chat_not_stored"), "")

	# A banned reported player shows the ban, so the panel never asks him to ban twice by accident.
	var banned_row := row.duplicate(true)
	banned_row["reportedBan"] = {"banned": true, "permanent": true}
	var banned_card: Control = panel.call("_make_report_card", banned_row)
	add_child(banned_card)
	await get_tree().process_frame
	_check("an active ban is shown on the reported player", _has(banned_card, str(panel.call("_t", "banned_perm"))), "")
	# Lift only where a ban is in force: on a clean player it is a control that does nothing.
	var lift_text: String = str(panel.call("_t", "lift"))
	var lifts_clean := 0
	for btn in _buttons(card):
		if str(btn.text) == lift_text:
			lifts_clean += 1
	_check("no Lift button on a player with no ban", lifts_clean == 0, "lifts on the clean card: %d" % lifts_clean)
	var lifts_banned := 0
	for btn in _buttons(banned_card):
		if str(btn.text) == lift_text:
			lifts_banned += 1
	_check("one Lift button on the player who is banned", lifts_banned == 1, "lifts on the banned card: %d" % lifts_banned)

	panel.queue_free()
	await get_tree().process_frame


func _find_secret(node: Node) -> bool:
	if node is LineEdit and (node as LineEdit).secret:
		return true
	for child in node.get_children():
		if _find_secret(child):
			return true
	return false
