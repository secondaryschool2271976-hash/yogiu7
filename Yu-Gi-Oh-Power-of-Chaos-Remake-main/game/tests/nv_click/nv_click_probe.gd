extends Node
## TEST RIG ONLY - not product code, tests/ is excluded from builds.
##
## Mounts the product's own normal_duel scene with a prepared hand (Necrovalley 2846 among
## five cards, p0 to move) and reports, every frame, the two values the field-art widget
## itself reads: the terrain nibble at 0xa133ec and DuelFieldVisual.current_terrain, plus the
## custom art code. It clicks nothing: the press that activates the card is delivered from
## outside the process (X11 XTEST via xdotool), so it travels the same path a player's click
## does - window event -> InputEventMouseButton -> normal_duel._input -> 0x200 press bit ->
## engine cursor action.
##
##   xvfb-run -a <godot> --path game res://tests/nv_click/nv_click_probe.tscn \
##       -- --data=<data dir> --storage=<storage dir> --shots=<png dir>
##
## Every frame it prints one NV line; it also saves a PNG every --every=N frames and on every
## change of the terrain state, so the frame before and the frame after a change both exist.

const HAND_CARD := 2846
const TERRAIN_ADDR := 0xa133ec

var duel_scene: Node = null
var _frame := 0
var _shot_dir := "/tmp/nv/shots"
var _every := 10
var _last := {}
var _hand_ready := false
var _shot_seq := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shot_dir = _arg("shots", "/tmp/nv/shots")
	_every = maxi(1, _arg("every", "10").to_int())
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	Game.current_game = "yugi"
	Game.duel_mode = 0
	Game.rival_deck = ""
	# The product's own card-test hook: normal_duel reads Game.card_test_scenario through
	# DuelScenario.from_dict and applies hand / field / LP after the deal.
	Game.card_test_scenario = {
		"description": "Necrovalley 2846 in the player's opening hand, player to move",
		"first": 0,
		"seed": 1234,
		"hands": [[HAND_CARD, 1, 21, 47, 81], []],
		"field": [[], []],
		"grave": [[], []],
		"lp": [],
	}
	print("NV boot data=%s storage=%s" % [Paths.data_dir, Paths.storage_dir])
	duel_scene = load("res://scenes/duel/normal_duel.gd").new("yugi", -1, {})
	add_child(duel_scene)
	print("NV duel scene mounted")


## The hand as the screen draws it: replay_viewer keeps table.hand[p] in hand order and
## _sync_hand_layout positions slot i from it, so this is the list the click will land in.
func _hand_ids(vis) -> Array:
	var out: Array = []
	var table = vis.get("table")
	if table == null:
		return out
	for obj: Dictionary in table.hand[0]:
		out.append(int(obj.get("card", 0)))
	return out


func _capture(tag: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	_shot_seq += 1
	var path := "%s/%s_f%05d_%03d.png" % [_shot_dir, tag, _frame, _shot_seq]
	img.save_png(path)
	print("NV shot %s" % path)


func _process(_delta: float) -> void:
	_frame += 1
	if duel_scene == null:
		return
	var duel = duel_scene.get("_duel")
	if duel == null:
		if _frame % 60 == 0:
			print("NV f=%d no duel yet" % _frame)
		return
	var vis = duel_scene.get("_visual")
	if vis == null:
		if _frame % 60 == 0:
			print("NV f=%d duel up, no visual yet" % _frame)
		return
	var fv = duel_scene.get("_field_visual")
	if fv == null:
		if _frame % 60 == 0:
			print("NV f=%d no field visual yet" % _frame)
		return
	var nibble: int = int(duel.m.u16(TERRAIN_ADDR)) & 15
	var cur: int = int(fv.current_terrain)
	var tgt: int = int(fv.target_terrain)
	var prev: int = int(fv.previous_terrain)
	var art: int = CustomDuelOps.custom_art_code(duel)
	var field_card: int = int(CustomDuelOps.zone_id(duel, 0, 10))
	var tex := ""
	var field_sprite = fv.get("_field")
	if field_sprite != null and field_sprite.texture != null:
		tex = field_sprite.texture.resource_path.get_file()
	var hand: Array = _hand_ids(vis)
	var state := {"nibble": nibble, "cur": cur, "tgt": tgt, "art": art, "field10": field_card, "tex": tex}
	var changed: bool = state != _last
	var ptr: Vector2 = duel_scene.get("_pointer_pos")
	var hover: Dictionary = duel_scene.get("_hover_card")
	var win: Vector2 = get_window().size
	var hover_txt := "%d/%d/%d" % [int(hover.get("p", -1)), int(hover.get("loc", -1)), int(hover.get("i", -1))]
	if _frame % 5 == 0 or changed:
		print("NV f=%d nibble=%d current_terrain=%d target_terrain=%d previous_terrain=%d art=%d field10=%d tex=%s hand=%s busy=%s" % [
			_frame, nibble, cur, tgt, prev, art, field_card, tex, str(hand), str(vis.busy())])
		print("NVX f=%d win=%s pointer=%s hover=%s" % [_frame, str(win), str(ptr), hover_txt])
	if changed:
		_capture("change")
		_last = state
	if _frame % _every == 0:
		_capture("t")
	if not _hand_ready and hand.has(HAND_CARD):
		_hand_ready = true
		var count: int = hand.size()
		var i: int = hand.find(HAND_CARD)
		var pos := DuelGeometry.hand(0, i, count)
		print("NV HAND_READY f=%d ids=%s index=%d centre=%s click=(%d,%d)" % [
			_frame, str(hand), i, str(pos), int(pos.x), int(pos.y) - 29])
