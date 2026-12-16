extends "res://tests/duel_harness/duel_harness.gd"
## THE OPPONENT'S HAND ROW AGAINST THE OPPONENT'S SPELL/TRAP ROW, AS TWO RECTANGLES, WITH A FRAME.
##
## He reported (Telegram 147553031) that the opponent's hand cards come down over his set Traps. Two
## different defects look identical to a player and they are two different fixes:
##   A  the hand row is LAID OUT at a height that puts its rect into the S/T row's rect;
##   B  it is laid out clear and merely DRAWN on top of the row.
## This probe answers A or B by measurement, at every window size it is given, and saves each frame, so
## a run that passes while the picture still overlaps cannot be read as a fix.
##
## Run:
##   xvfb-run -a <godot> --path game res://tests/duel_harness/hand_row_clear_probe.tscn -- --data=/tmp/data
##
## TWO WAYS TO SET A SIZE, and both exist on purpose - finding one is not evidence the other is absent:
##   CONFIGS below      the default set, measured by a run with no flag at all: his window, a second
##                      desktop size, the touch arm, and two phone aspects;
##   --sizes=WxH[,WxH]  a size nobody anticipated, without editing this file. It is read from the RAW
##                      argv (OS.get_cmdline_user_args) because the harness's own _arg() reader drops any
##                      name it does not know: a plain --w=750 would have measured the default while
##                      reading as though the flag had been honoured, which is an instrument that lies.
##
## MEASURED, per size. The gap is the S/T row's top minus the hand row's bottom, in canvas px; the canvas
## is 800x600 and the project stretches it canvas_items/keep, so a window size only changes how many
## screen px one canvas px is worth:
##   750x562   (his window, stretch 0.9367)  before -17.0  after +3.0   (+2.8 px on screen)
##   1280x720  (stretch 1.2)                 before -17.0  after +3.0   (+3.6 px)
##   2340x1080 (19.5:9, stretch 1.8)         before -17.0  after +3.0   (+5.4 px)
##   2400x1080 (20:9, stretch 1.8)           before -17.0  after +3.0   (+5.4 px)
##   750x562 with a rival hand card lifted   before -45.0  after +1.0
## The defect was present at EVERY aspect and the fix clears it at EVERY aspect. These are per-size
## numbers, not a claim about "phones" in general: the gap is the same 3 canvas px at each because the
## rows are laid out in canvas units, and only what one canvas px is worth on screen changes.

var failed := 0
var _vp: SubViewport
var _viewer: Node2D

## w, h, hover. 750x562 is the window in his screenshot (the game area inside the 1280x562 capture:
## 750x562 at 0.9375 of the 800x600 board). 1280x720 is the second size, because a row that is right at
## one size and wrong at another is the same defect reported again tomorrow. 2340x1080 and 2400x1080 are
## phone landscape (19.5:9 and 20:9), added after the row was raised: the sizes nobody had measured.
const CONFIGS := [[750, 562, false], [1280, 720, false], [750, 562, true], [2340, 1080, false], [2400, 1080, false]]

## --sizes=WxH[,WxH...] replaces CONFIGS with those sizes, hover off. It is read from the RAW argv
## because the harness's own _arg() reader drops any name it does not know, which is the trap this
## file warns about at the top: a flag that is silently ignored measures the default and reads as if
## it had been honoured. Without the flag the CONFIGS above are measured.
func _sizes_from_argv() -> Array:
	var out: Array = []
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--sizes="):
			continue
		for spec in a.substr(8).split(","):
			var wh := spec.split("x")
			if wh.size() == 2 and wh[0].is_valid_int() and wh[1].is_valid_int():
				out.append([int(wh[0]), int(wh[1]), false])
			else:
				push_error("HANDROW SIZES: cannot read '%s' - expected WxH" % spec)
	return out

func _fmt(r: Rect2) -> String:
	return "(%.1f,%.1f)-(%.1f,%.1f)" % [r.position.x, r.position.y, r.end.x, r.end.y]

func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	duel.start_normal([{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	duel.run_until_idle(4000)
	var cfgs: Array = _sizes_from_argv()
	if cfgs.is_empty():
		cfgs = CONFIGS
	for cfg: Array in cfgs:
		await _measure(duel, int(cfg[0]), int(cfg[1]), bool(cfg[2]))
	get_tree().quit(0)

func _measure(duel: Duel, w: int, h: int, hover: bool) -> void:
	if _vp != null and is_instance_valid(_vp):
		_vp.queue_free()
		_vp = null
	var stretch := minf(float(w) / 800.0, float(h) / 600.0)
	_vp = SubViewport.new()
	_vp.size = Vector2i(w, h)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.transparent_bg = false
	add_child(_vp)
	_viewer = preload("res://scenes/duel/replay_viewer.gd").new("yugi", "replay")
	_viewer._duel = duel
	_viewer.scale = Vector2(stretch, stretch)
	# "keep" centres the 800x600 canvas in the window and letterboxes the rest, so the frame is centred the
	# same way. Without this a phone-aspect shot is a picture of a board pushed to the left edge, and nobody
	# looking at it can tell whether what they are seeing is the phone or the probe.
	_viewer.position = Vector2((w - 800.0 * stretch) / 2.0, (h - 600.0 * stretch) / 2.0)
	_vp.add_child(_viewer)
	if _viewer._visual == null:
		_viewer._setup_presentation()
	# HIS BOARD SHOWS THE OPPONENT'S HAND AS CARD BACKS. The replay viewer conceals nothing, so it draws
	# the rival's hand face-up; the duel scene passes conceal_hand and gets backs. The rects are the same
	# either way, but the frame has to be the picture he sent, or the proof is of another board.
	_viewer._visual.hidden_hand = true
	var t: DuelCardTable = _viewer._visual.table
	# THE ROW THAT CAN BE COVERED. Face-down set cards in the opponent's S/T row. The S/T row is z 5-9
	# for both seats (DuelGeometry puts the opponent's at y 140 and the own at y 460); z 0-4 is the
	# monster row. Checked against his screenshot: his own Fissure/Magic cards sit in the bottom row
	# (y 460) and the row his arrow points at is the opponent's y 140.
	for z in range(5, 10):
		t.field[1][z] = {"card": 1002, "face": false, "defense": false}
	t.revision += 1
	_viewer._redraw()
	if hover:
		# A touch on the row lifts the card under the finger: DuelGeometry.hand(..., raised) moves the
		# rival's card DOWN 32 px, toward the field. Same overlap, in a state the player can trigger.
		_viewer._hover_card = {"p": 1, "loc": 11, "i": 2, "id": 0, "known": false, "rect": Rect2()}
		for k in 12:
			_viewer._advance_hands(1.0 / 60.0)
		_viewer._redraw()
	print("  WINDOW %dx%d stretch=%.4f hover=%s" % [w, h, stretch, str(hover)])
	print("  HAND memory p0=%d p1=%d  table p0=%d p1=%d" % [
		DuelCardTable.memory_hand(duel, 0).size(), DuelCardTable.memory_hand(duel, 1).size(),
		t.hand[0].size(), t.hand[1].size()])
	# THE HAND ROW'S RECT, FROM THE SPRITES THAT ARE ON THE BOARD. A hand sprite is centred=false with
	# offset (-50,-72) (replay_viewer.gd _card), so its footprint is position + (-50,-72) .. +50,+73.
	var hand_rect := Rect2()
	var hand_n := 0
	for entry: Array in _viewer._hand_sprites:
		var key := int(entry[0])
		if key / 256 != 1: continue
		var sp: Sprite2D = entry[1]
		var r := Rect2(sp.position + Vector2(-50, -72), Vector2(100, 145))
		hand_rect = r if hand_n == 0 else hand_rect.merge(r)
		hand_n += 1
	# THE S/T ROW'S RECT, FROM DuelGeometry (the function the drawing places the cards with).
	var st_rect := Rect2()
	for z in range(5, 10):
		var c := DuelGeometry.zone(1, z, "yugi")
		var r := Rect2(c - DuelGeometry.FIELD_SIZE / 2.0, DuelGeometry.FIELD_SIZE)
		st_rect = r if z == 5 else st_rect.merge(r)
	var gap := st_rect.position.y - hand_rect.end.y
	print("  HANDROW p1 n=%d rect=%s bottom=%.1f" % [hand_n, _fmt(hand_rect), hand_rect.end.y])
	print("  STROW   p1 rect=%s top=%.1f bottom=%.1f" % [_fmt(st_rect), st_rect.position.y, st_rect.end.y])
	print("  GAP logical=%.1f px (negative = the hand rect is inside the S/T row)  at %.4f stretch = %.1f px" % [gap, stretch, gap * stretch])
	print("  VERDICT %s" % ("A: the hand row is LAID OUT over the S/T row" if gap < 0.0 else "B: the rows are clear in layout"))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = _vp.get_texture().get_image()
	if img == null or img.get_width() <= 0:
		print("  !! SHOT: the viewport produced no image")
		failed += 1
		return
	var path := "/downloads/handrow_%dx%d%s.png" % [w, h, "_hover" if hover else ""]
	img.save_png(path)
	print("  SHOT %s %dx%d" % [path, img.get_width(), img.get_height()])
