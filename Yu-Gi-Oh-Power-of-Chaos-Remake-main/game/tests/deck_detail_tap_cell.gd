extends Node
## Cell: a tap on a card in the deck editor SHOWS that card - with a thumb that drifts, on a card
## zone as well as a list row, and while another card is still gliding.
##
## Reported 13 Dec 06:29 (telegram 112547530, 5.7 s recording): «لما ادوس على كرت مش بيتح ... ومش
## بيظهر كويس غير بعد دوستين». Measured on the real path before any change (13 Dec, this cell):
##   - a finger that drifts 16..31 px on a list row: the pointer declared a scroll at TAP_SLOP
##     while the list only moves in 32 px steps, so the list did not move and the release threw
##     the tap away - nothing happened at all, no selection, no panel, no scroll;
##   - the same drift on a card already in the deck: the pointer started a card drag, which picked
##     the card up and dropped it back where it started - again nothing;
##   - a tap that landed while a card was still gliding was refused whole by
##     handle_mobile_card_tap (`_animating`).
## All three look the same to the player: the tap does nothing, and the next one works.
##
## ARMS, each starting from a panel that shows a DIFFERENT card than the one tapped:
##   tap_0px / tap_8px / tap_20px     a list row must appear in the panel
##   tap_deck_card_20px               a card in the deck must appear in the panel
##   tap_while_animating              a tap that lands mid-glide must appear in the panel
##   tap_after_drop                   the same, through a real drop (NOT RUN if the drop's
##                                    animation had already finished when the tap landed)
##   tap_empty                        the panel must not change (control)
##   scroll_vertical                  the list scrolls and no card is added (control)
##   drag_card_to_bag                 the card leaves the deck (control)
##   tap_deck_card                    a clean tap on a deck card shows it (control)
##
##   godot --headless --path game res://tests/deck_detail_tap_cell.tscn -- \
##       --data=/tmp/pdata --game=yugi|kaiba|joey [--online=true] [--mobile-controls=true]
## Exit 0 only when every arm holds.
##
## This cell is what changed the shared contract in tests/tap_intent/tap_intent_test.gd arm 5 (a drift inside the
## list's own 32 px step is still a tap, not a scroll): the 20 px arm here is the same gesture measured on the
## deck editor, and it was dead on main before the fix. Read that arm's note there before touching TAP_SLOP.

const DRIFT_ARMS := [0, 8, 20]

var ed: Node = null
var ptr: Node = null
var game_id := "yugi"
var online := false
var _fails := 0
var _checks := 0

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])

func _ready() -> void:
	game_id = _arg("game", "yugi")
	online = _arg("online", "false") == "true"
	Assets.set_language("a")
	Assets.lang = "a"
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	_run.call_deferred()

func _find_editor(node: Node) -> Node:
	if node.has_method("_hit_at") and node.has_method("_card_center"):
		return node
	for c in node.get_children():
		var found := _find_editor(c)
		if found != null:
			return found
	return null

func _panel() -> int:
	return int((ed.get("_detail_card") as Dictionary).get("internal_id", -1))

func _row_id(row: int) -> int:
	return int(ed.call("_key_id", ed.call("_bag_key", row)))

func _run() -> void:
	await _frames(4)
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	if online:
		Game.open_online_deck_editor(game_id)
	else:
		Game.open_deck_editor(game_id)
	for i in 240:
		await get_tree().process_frame
		ed = _find_editor(get_tree().root)
		if ed != null:
			break
	if ed == null:
		print("DETAIL_TAP verdict=NOT RUN (deck editor never appeared)")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.8).timeout
	for c in get_tree().root.get_children():
		if c.has_method("_scroll_drag"):
			ptr = c
			break
	print("DETAIL_TAP ready game=%s online=%s ptr=%s bag_rows=%d main=%d" % [
		game_id, str(online), str(ptr != null), int(ed.call("_bag_rows")),
		(ed.get("_deck")["main"] as Array).size()])
	if ptr == null:
		print("DETAIL_TAP verdict=NOT RUN (no mobile pointer; pass -- --mobile-controls=true)")
		get_tree().quit(1)
		return

	for drift in DRIFT_ARMS:
		await _arm_tap(int(drift))
	await _arm_deck_card_drift()
	await _arm_animating()
	await _arm_tap_after_drop()
	await _arm_empty()
	await _arm_scroll()
	await _arm_drag_out()
	await _arm_deck_card()

	print("DETAIL_TAP %s%s: %d checks, %d failed" % [game_id, " online" if online else "", _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)

## Clean state, and a panel showing a card that is not the one about to be tapped.
func _reset(shown: int) -> void:
	(ed.get("_marks") as Dictionary).clear()
	ed.set("_rect_state", 0)
	ed.set("_rect_active", false)
	ed.set("_dragging", false)
	ed.set("_held", 0)
	ed.set("_grab", 0)
	ed.set("_selected_trunk_id", -1)
	ed.set("_sel_zone", 0)
	ed.set("_toggle", false)
	ed.set("_focus", "none")
	ed.set("_animating", false)
	await _frames(2)
	for i in 120:
		if not bool(ed.get("_animating")):
			break
		await get_tree().process_frame
	ed.call("_show_detail", CardDB.by_id(shown))
	await _frames(2)

func _arm_tap(drift_px: int) -> void:
	var avoid := _row_id(0)
	var row := 2
	await _reset(avoid)
	var start: Vector2 = ed.call("_bag_center", row)
	var want := _row_id(row)
	var before := _panel()
	await _gesture(start, Vector2(0, -drift_px))
	var after := _panel()
	print("DETAIL_TAP arm=tap_%dpx row=%d want=%d panel %d->%d selected=%d scroll=%d" % [
		drift_px, row, want, before, after, int(ed.get("_selected_trunk_id")), int(ed.get("_trunk_scroll"))])
	_check("a tap with %d px of drift shows the tapped card" % drift_px, after == want,
		"panel %d, tapped %d" % [after, want])

## The same drift on a card that is already in the deck (a zone, not the list).
func _arm_deck_card_drift() -> void:
	var avoid := _row_id(0)
	await _reset(avoid)
	var main_arr: Array = ed.get("_deck")["main"]
	if main_arr.is_empty():
		print("DETAIL_TAP arm=tap_deck_card_20px verdict=NOT RUN (empty main zone)")
		return
	var want: int = int(main_arr[0])
	var before := _panel()
	await _gesture(ed.call("_card_center", 0, 0), Vector2(0, -20))
	var after := _panel()
	print("DETAIL_TAP arm=tap_deck_card_20px want=%d panel %d->%d main=%d" % [
		want, before, after, (ed.get("_deck")["main"] as Array).size()])
	_check("a 20 px drift on a deck card shows it", after == want, "panel %d, tapped %d" % [after, want])
	_check("a 20 px drift on a deck card does not move it",
		(ed.get("_deck")["main"] as Array).size() == main_arr.size(), "main %d" % (ed.get("_deck")["main"] as Array).size())

## A tap that lands while a card is gliding. The flag is set and the press/release go in with no
## frame between them, so the tap reads exactly the state a real glide leaves behind.
func _arm_animating() -> void:
	var avoid := _row_id(0)
	var row := 5
	await _reset(avoid)
	var start: Vector2 = ed.call("_bag_center", row)
	var want := _row_id(row)
	var before := _panel()
	ed.set("_animating", true)
	var seen := bool(ed.get("_animating"))
	_touch(start, true)
	_touch(start, false)
	await _frames(4)
	var after := _panel()
	print("DETAIL_TAP arm=tap_while_animating row=%d want=%d panel %d->%d animating_at_tap=%s" % [
		row, want, before, after, str(seen)])
	_check("a tap during a card animation shows the tapped card", after == want,
		"panel %d, tapped %d" % [after, want])
	ed.set("_animating", false)
	await _frames(2)

## The gesture a player makes right after moving a card: the card he dropped is still gliding.
func _arm_tap_after_drop() -> void:
	var avoid := _row_id(0)
	await _reset(avoid)
	var main_arr: Array = ed.get("_deck")["main"]
	if main_arr.is_empty():
		print("DETAIL_TAP arm=tap_after_drop verdict=NOT RUN (empty main zone)")
		return
	var from: Vector2 = ed.call("_card_center", 0, 0)
	_touch(from, true)
	await _frames(1)
	for i in 8:
		_drag(from.lerp(Vector2(700, 300), float(i + 1) / 8.0))
		await _frames(1)
	_touch(Vector2(700, 300), false)
	var animating := false
	for i in 12:
		await get_tree().process_frame
		if bool(ed.get("_animating")):
			animating = true
			break
	var row := 3
	var want := _row_id(row)
	var start: Vector2 = ed.call("_bag_center", row)
	var before := _panel()
	_touch(start, true)
	_touch(start, false)
	await _frames(4)
	var after := _panel()
	print("DETAIL_TAP arm=tap_after_drop animating_at_tap=%s want=%d panel %d->%d" % [
		str(animating), want, before, after])
	if not animating:
		print("DETAIL_TAP arm=tap_after_drop verdict=NOT RUN (the drop had finished before the tap)")
		return
	_check("a tap right after a drop shows the tapped card", after == want,
		"panel %d, tapped %d" % [after, want])

func _arm_empty() -> void:
	var avoid := _row_id(0)
	await _reset(avoid)
	var before := _panel()
	await _gesture(Vector2(660, 307), Vector2.ZERO)
	var after := _panel()
	print("DETAIL_TAP arm=tap_empty before=%d after=%d" % [before, after])
	_check("a tap on empty space leaves the panel alone", after == before, "panel %d -> %d" % [before, after])

## A vertical drag down the list scrolls it; it must not become a tap.
func _arm_scroll() -> void:
	var avoid := _row_id(0)
	await _reset(avoid)
	var row := 1
	var start: Vector2 = ed.call("_bag_center", row)
	var scroll_before := int(ed.get("_trunk_scroll"))
	var main_before: int = (ed.get("_deck")["main"] as Array).size()
	await _gesture(start, Vector2(0, -110), 12)
	var scroll_after := int(ed.get("_trunk_scroll"))
	var main_after: int = (ed.get("_deck")["main"] as Array).size()
	print("DETAIL_TAP arm=scroll_vertical scroll %d->%d main %d->%d" % [
		scroll_before, scroll_after, main_before, main_after])
	_check("a vertical drag still scrolls the list", scroll_after != scroll_before,
		"scroll %d -> %d" % [scroll_before, scroll_after])
	_check("scrolling adds no card to the deck", main_after == main_before,
		"main %d -> %d" % [main_before, main_after])

## A card dragged out of the deck into the bag still leaves the deck.
func _arm_drag_out() -> void:
	var avoid := _row_id(0)
	await _reset(avoid)
	var main_arr: Array = ed.get("_deck")["main"]
	if main_arr.is_empty():
		print("DETAIL_TAP arm=drag_card_to_bag verdict=NOT RUN (empty main zone)")
		return
	var before := main_arr.size()
	var from: Vector2 = ed.call("_card_center", 0, 0)
	await _gesture(from, Vector2(700, 300) - from, 10)
	var after: int = (ed.get("_deck")["main"] as Array).size()
	print("DETAIL_TAP arm=drag_card_to_bag main %d->%d" % [before, after])
	_check("a card dragged to the bag leaves the deck", after == before - 1, "main %d -> %d" % [before, after])

func _arm_deck_card() -> void:
	var avoid := _row_id(0)
	await _reset(avoid)
	var main_arr: Array = ed.get("_deck")["main"]
	if main_arr.is_empty():
		print("DETAIL_TAP arm=tap_deck_card verdict=NOT RUN (empty main zone)")
		return
	var index := 0
	while index < main_arr.size() and int(main_arr[index]) == avoid:
		index += 1
	if index >= main_arr.size():
		print("DETAIL_TAP arm=tap_deck_card verdict=NOT RUN (every deck card is the panel's card)")
		return
	var want: int = int(main_arr[index])
	var before := _panel()
	await _gesture(ed.call("_card_center", 0, index), Vector2.ZERO)
	var after := _panel()
	print("DETAIL_TAP arm=tap_deck_card want=%d panel %d->%d" % [want, before, after])
	_check("a clean tap on a card in the deck shows it", after == want, "panel %d, tapped %d" % [after, want])

## press, drift over `steps` frames, release at the drifted point
func _gesture(start: Vector2, drift: Vector2, steps := 4) -> void:
	_touch(start, true)
	await _frames(1)
	if drift != Vector2.ZERO:
		for i in steps:
			_drag(start + drift * (float(i + 1) / float(steps)))
			await _frames(1)
	_touch(start + drift, false)
	await _frames(4)

func _touch(p: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = down
	t.position = p
	get_viewport().push_input(t, true)

func _drag(p: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = p
	d.relative = Vector2.ZERO
	get_viewport().push_input(d, true)
