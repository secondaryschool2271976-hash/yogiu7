extends Node
## The anti-blank face hold must outlive a pending load and must not outlive the cache drop.
##
## CardDB._last_good_face keeps the last real face per "<id>:<mini>" so a deferred load cannot
## flash the empty frame. It is read only under Assets.card_defer_pending(), so once a frame
## settles with nothing pending it is holding textures nobody needs. Measured 2026-12-12 before
## any release: 200 ids at both sizes left 400 holds, 47.0MB of VRAM and 46.9MB of texture memory
## that survived invalidate_card_face_cache(), about 117KB a face, and the pool is 2015 cards.
##
## The ids are taken from the 764 whose classic and arab faces are different files, and both
## resolved rel paths are printed: a run that re-resolves one style and calls it two never
## exercised different art, which is how the 2026-12-12 probe's step 5 read as a pass.
##
## What this cell asserts:
##   HOLD    drawing 20 ids at both sizes leaves 40 holds - the table records what it drew.
##   WINDOW  after a style change with the frame budget spent, every id draws the face it drew
##           before the change and the holds are still there; with a partly spent frame the cards
##           that deferred keep the held face.
##   RELEASE after a style change where only some keys are redrawn, the table empties once a frame
##           settles, and texture memory comes back against the same sequence run with the release
##           off. The keys nobody redrew are the ones the sweep is for.
##   RED-OFF with the release switched off, that same sequence leaves every hold in place and the
##           memory high, so the RELEASE checks can fail.
##   RED-ONCALL with the release back at the per-call shape it had on 2026-12-12, the WINDOW
##           check fails: the frame drops the holds and every card draws the empty frame. That arm
##           is why the sweep runs at the end of a settled frame instead of the top of a call.
## Run with a display: the VRAM/texture monitors are read from the renderer.
##   xvfb-run -a godot --path game --rendering-driver opengl3 --audio-driver Dummy \
##     res://tests/card_db/face_hold_release_test.tscn -- --data=<data dir>

const N := 20
const RESIDENCY_N := 100
const STALE_IDS := [2508, 2520, 2524, 2530, 2556, 2584, 2629, 2642, 2696, 2709, 2714, 2727, 2760, 2766, 2775, 2784, 2789, 2793, 2797, 2803, 2806, 2817, 2818, 2827, 2838, 2850, 2852, 2856, 2872, 2873, 2882, 2886, 2887, 2891, 2905, 2918, 2919, 2921, 2928, 2936, 2969, 2983, 2999, 3013, 3017, 3022, 3040, 3042, 3069, 3072, 3073, 3093, 3097, 3118, 3122, 3123, 3126, 3129, 3142, 3146, 3177, 3178, 3654, 3657, 3659, 3660]

var _fails := 0
var _picked: Array = []
var _residency: Array = []
var _old_sig := {}
var _baseline_tex := 0.0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1


func _tex_mb() -> float:
	return float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0


func _ready() -> void:
	_run.call_deferred()


func _rel_of(id: int, classic: bool) -> String:
	var card := CardDB.by_id(id)
	if card.is_empty():
		return ""
	var field := "image" if classic else "arab_image"
	var raw: Variant = card.get(field, null)
	if raw == null or str(raw) == "" or CardDB.is_card_back_image(raw, card):
		return ""
	return "common/card/" + str(raw)


func _sig(t: Texture2D) -> String:
	if t == null:
		return "null"
	var img: Image = t.get_image()
	if img == null:
		return "noimg"
	var data := img.get_data()
	var h := 0
	for i in mini(data.size(), 4096):
		h = (h * 33 + int(data[i])) & 0x7fffffff
	return "%dx%d:%08x" % [img.get_width(), img.get_height(), h]


## Ids whose classic and arab faces are genuinely different files and both exist.
func _pick() -> void:
	var ids: Array = []
	for k in CardDB._by_internal_id.keys():
		var id := int(k)
		if id <= 0 or STALE_IDS.has(id):
			continue
		var classic := _rel_of(id, true)
		var arab := _rel_of(id, false)
		if classic == "" or arab == "" or classic == arab:
			continue
		if not Assets.exists(classic) or not Assets.exists(arab):
			continue
		ids.append(id)
	ids.sort()
	_picked = ids.slice(0, N)
	_residency = ids.slice(0, RESIDENCY_N)


## Draw the faces in the arab style at both sizes so the table holds them, then switch to classic
## (LauncherSettings.set_card_style drops every card face, which is the path the holds must survive).
func _arm_holds() -> void:
	Assets.card_defer_budget_override = -1
	CardDB._last_good_face.clear()
	LauncherSettings.set_card_style("arab")
	for id in _picked:
		CardDB.card_texture(int(id), false, false)
	_old_sig.clear()
	for id in _picked:
		_old_sig[int(id)] = _sig(CardDB._card_texture_raw(int(id), false, false))
	print("ARMED holds=%d texture_mb=%.2f" % [CardDB._last_good_face.size(), _tex_mb()])
	LauncherSettings.set_card_style("classic")


## Re-resolve the same ids with the frame budget spent: nothing can land, so every id has to draw
## the face it drew before the change. Returns how many did.
func _pending_window(budget: int) -> int:
	Assets.card_defer_budget_override = budget
	var held_face := 0
	var shown := 0
	for id in _picked:
		var t: Texture2D = CardDB.card_texture(int(id), false, true)
		var s := _sig(t)
		var is_old: bool = s == str(_old_sig.get(int(id), ""))
		if is_old:
			held_face += 1
		if shown < 4:
			shown += 1
			print("  WINDOW id=%d pending=%s holds=%d sig=%s old=%s" % [
				int(id), str(Assets.card_defer_pending()), CardDB._last_good_face.size(), s,
				str(_old_sig.get(int(id), ""))])
	print("WINDOW budget=%d held_face=%d of %d holds=%d texture_mb=%.2f" % [
		budget, held_face, _picked.size(), CardDB._last_good_face.size(), _tex_mb()])
	Assets.card_defer_budget_override = -1
	return held_face


## The row's own sequence: many faces in the old style, a style change, and only some keys
## redrawn in the new one. The keys nobody redrew are what the sweep is for.
## Returns {holds, tex} after the frames it takes for the redrawn faces to land.
func _residency_sequence() -> Dictionary:
	Assets.card_defer_budget_override = -1
	CardDB._last_good_face.clear()
	LauncherSettings.set_card_style("arab")
	for id in _residency:
		CardDB.card_texture(int(id), false, false)
		CardDB.card_texture(int(id), true, false)
	var armed := CardDB._last_good_face.size()
	var armed_tex := _tex_mb()
	LauncherSettings.set_card_style("classic")
	# A real screen repaints every frame while the faces land. The sweep only runs on a frame that
	# drew something and left nothing pending, and under llvmpipe a frame can defer on the 7ms
	# budget alone, so the redrawn keys need several passes before one of them is clean.
	var passes := 0
	while passes < 12:
		passes += 1
		for id in _picked:
			CardDB.card_texture(int(id), false, true)
		await get_tree().process_frame
		if CardDB._last_good_face.is_empty():
			break
	var holds := CardDB._last_good_face.size()
	var tex := _tex_mb()
	print("RESIDENCY armed=%d armed_tex=%.2f passes=%d holds_after=%d tex_after=%.2f" % [
		armed, armed_tex, passes, holds, tex])
	return {"armed": armed, "holds": holds, "tex": tex}


func _run() -> void:
	_pick()
	print("PICKED %d ids whose classic and arab faces are different files: %s" % [_picked.size(), str(_picked)])
	for id in _picked.slice(0, 4):
		print("  REL id=%d classic=%s arab=%s" % [int(id), _rel_of(int(id), true), _rel_of(int(id), false)])
	if _picked.size() < N or _residency.size() < RESIDENCY_N:
		print("RESULT RED fails=1 (only %d ids with two different faces)" % _residency.size())
		get_tree().quit(1)
		return
	_baseline_tex = _tex_mb()
	print("BASELINE texture_mb=%.2f" % _baseline_tex)

	# HOLD: the table records what it drew, at both sizes.
	CardDB.face_hold_release_mode = "settled"
	Assets.card_defer_budget_override = -1
	CardDB._last_good_face.clear()
	LauncherSettings.set_card_style("arab")
	for id in _picked:
		CardDB.card_texture(int(id), false, false)
		CardDB.card_texture(int(id), true, false)
	var held_after := CardDB._last_good_face.size()
	print("AFTER_DRAW holds=%d texture_mb=%.2f" % [held_after, _tex_mb()])
	_check("drawing %d faces at both sizes leaves %d holds" % [_picked.size(), 2 * _picked.size()],
		held_after == 2 * _picked.size(), str(held_after))

	# WINDOW: the guarantee the hold exists for.
	_arm_holds()
	var drawn := _pending_window(0)
	_check("a spent frame draws the held face, not the empty frame", drawn == _picked.size(),
		"%d of %d" % [drawn, _picked.size()])
	_check("the holds are still there during the pending window",
		CardDB._last_good_face.size() == _picked.size(), str(CardDB._last_good_face.size()))
	var drawn_partial := _pending_window(3)
	_check("a partly spent frame keeps the held face for the cards that deferred",
		drawn_partial >= _picked.size() - 3, "%d of %d" % [drawn_partial, _picked.size()])

	# RELEASE: the keys nobody redrew must not keep the old style.
	var green: Dictionary = await _residency_sequence()
	_check("the table is empty once a frame settles", int(green["holds"]) == 0, str(green["holds"]))

	# RED-OFF: no release at all, same sequence, so the RELEASE checks must be able to fail.
	CardDB.face_hold_release_mode = "off"
	var red: Dictionary = await _residency_sequence()
	_check("RED with the release off: every hold is still there",
		int(red["holds"]) == int(red["armed"]), "%d of %d" % [int(red["holds"]), int(red["armed"])])
	_check("RED with the release off: texture memory stays up",
		float(red["tex"]) > float(green["tex"]) + 3.0, "%.2f vs %.2f" % [float(red["tex"]), float(green["tex"])])
	print("MEMORY release_on=%.2f release_off=%.2f baseline=%.2f" % [
		float(green["tex"]), float(red["tex"]), _baseline_tex])

	# RED-ONCALL: the release at the top of every call, the shape it had on 2026-12-12. That shape
	# decided on Assets.card_defer_pending(), which only describes the LAST deferred call, so what it
	# did at a style change depended on whatever the previous face draw left in the flag. One cache
	# hit puts the flag in the state the 2026-12-13 reading was taken in, and the flag is printed
	# with the reading so the dependence stays visible.
	CardDB.face_hold_release_mode = "on_call"
	_arm_holds()
	Assets.texture_card_deferred(_rel_of(int(_picked[0]), false), "")
	print("PRIMED pending_at_window_entry=%s" % str(Assets.card_defer_pending()))
	var on_call_drawn := _pending_window(0)
	_check("RED with the release per call: the pending window draws the empty frame",
		on_call_drawn == 0, "%d of %d still drew the held face" % [on_call_drawn, _picked.size()])

	CardDB.face_hold_release_mode = "settled"
	Assets.card_defer_budget_override = -1
	CardDB._last_good_face.clear()
	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
