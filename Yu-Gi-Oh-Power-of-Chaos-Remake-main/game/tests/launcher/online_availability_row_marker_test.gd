extends Node
## The lamp beside a player's name in the online players list answers one question: can I challenge
## him? Online and accepting is green, online and not accepting is RED (he is connected, and he said
## no to online play), in a match is orange, and not connected is grey. The red case is the one the
## user asked for on 2026-12-13: a player who answers no must not read green, because green promises a
## duel the relay will refuse.
## Run: godot --headless --path game res://tests/launcher/online_availability_row_marker_test.tscn

const GREEN := Color(0.32, 0.95, 0.45)
const RED := Color(0.95, 0.24, 0.24)
const GREY := Color(0.55, 0.52, 0.58)
const ORANGE := Color(1.0, 0.62, 0.20)

var _failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Assets.lang = "e"
	var hub: CanvasLayer = load("res://scenes/launcher/online_hub.gd").new()

	# Green: online and accepting challenges.
	var green_row: Control = hub.call("_make_player_row", _player(true, true, false))
	_check("online and accepting reads green", _lamp(green_row) == GREEN, str(_lamp(green_row)))
	_check("online and accepting offers the challenge button", _challenge(green_row) != null and not (_challenge(green_row) as Button).disabled)

	# Red: online and not accepting. This is the state the user reported.
	var red_row: Control = hub.call("_make_player_row", _player(true, false, false))
	_check("online but not accepting reads red", _lamp(red_row) == RED, str(_lamp(red_row)))
	var red_btn: Button = _challenge(red_row)
	_check("not accepting still shows the challenge button", red_btn != null)
	_check("not accepting disables the challenge button", red_btn != null and red_btn.disabled)
	_check("the row says he is not accepting, not that he is offline", _row_text(red_row).contains("not accepting"), _row_text(red_row))

	# Grey: not connected at all.
	var grey_row: Control = hub.call("_make_player_row", _player(false, false, false))
	_check("offline reads grey", _lamp(grey_row) == GREY, str(_lamp(grey_row)))

	# Orange: in a match, unchanged.
	var orange_row: Control = hub.call("_make_player_row", _player(true, true, true))
	_check("in a match reads orange", _lamp(orange_row) == ORANGE, str(_lamp(orange_row)))

	# Control: a relay that never sends the field (an older server) leaves the row green, which is
	# the same default the relay itself applies, so this change cannot silently cut off an old build.
	var old_relay := {"playerId": "9100", "displayName": "Old", "online": true}
	var old_row: Control = hub.call("_make_player_row", old_relay)
	_check("a row with no answer field stays green", _lamp(old_row) == GREEN, str(_lamp(old_row)))

	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _player(is_on: bool, accepts: bool, in_match: bool) -> Dictionary:
	return {
		"playerId": "9100",
		"displayName": "Omar",
		"online": is_on,
		"inMatch": in_match,
		"acceptsChallenges": accepts,
		"friendStatus": "none",
		"stats": {"unique_cards": 3, "wins": 1}
	}


func _walk(node: Node, out: Array) -> Array:
	out.append(node)
	for child: Node in node.get_children():
		_walk(child, out)
	return out


func _lamp(row: Control) -> Color:
	for n: Node in _walk(row, []):
		if n is Label and (n as Label).text == "●":
			return (n as Label).get_theme_color("font_color")
	return Color(0, 0, 0, 0)


func _challenge(row: Control) -> Button:
	for n: Node in _walk(row, []):
		if n is Button and (n as Button).text.begins_with("Challenge"):
			return n as Button
	return null


func _row_text(row: Control) -> String:
	var parts: Array[String] = []
	for n: Node in _walk(row, []):
		if n is Label:
			parts.append((n as Label).text)
	return " | ".join(parts)
