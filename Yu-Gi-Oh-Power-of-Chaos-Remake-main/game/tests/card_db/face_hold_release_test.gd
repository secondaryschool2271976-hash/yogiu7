extends Node
## The anti-blank face hold must not outlive the pending load it covers.
##
## CardDB._last_good_face keeps the last real face per "<id>:<mini>" so a deferred load cannot
## flash the empty frame. It is read only under Assets.card_defer_pending(), so once nothing is
## pending it is holding textures nobody needs. Measured 2026-12-12 before the release: 200 ids at
## both sizes left 400 holds, 47.0MB of VRAM and 46.9MB of texture memory that survived
## invalidate_card_face_cache(), about 117KB a face, and the pool is 2015 cards.
##
## What this asserts, with the baseline it names:
##   - drawing 100 ids at both sizes leaves at most 2 holds (it was 200 before the release);
##   - after invalidate_card_face_cache() and one re-resolve, the hold table is at most 2 entries
##     and texture memory is back within 3MB of the pre-draw baseline, which is the number that
##     says the old style is no longer pinned.
## Run with a display: the VRAM/texture monitors are read from the renderer.
##   xvfb-run -a godot --path game --rendering-driver opengl3 --audio-driver Dummy \
##     res://tests/card_db/face_hold_release_test.tscn -- --data=<data dir>

var _fails := 0

func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1


func _tex_mb() -> float:
	return float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: Array = []
	for k in CardDB._by_internal_id.keys():
		var card: Dictionary = CardDB._by_internal_id[k]
		if str(card.get("image", "")) != "" or str(card.get("arab_image", "")) != "":
			ids.append(int(k))
	ids.sort()
	var picked: Array = ids.slice(0, 100)
	var baseline_tex := _tex_mb()
	print("BASELINE holds=0 texture_mb=%.2f picked=%d" % [baseline_tex, picked.size()])
	for id in picked:
		CardDB.card_texture(id, false)
		CardDB.card_texture(id, true)
	var held_after := CardDB._last_good_face.size()
	print("AFTER_DRAW holds=%d texture_mb=%.2f" % [held_after, _tex_mb()])
	_check("drawing 200 faces does not pin them", held_after <= 2, str(held_after))
	Assets.invalidate_card_face_cache()
	CardDB.card_texture(int(picked[0]), false)
	var held_idle := CardDB._last_good_face.size()
	var tex_idle := _tex_mb()
	print("AFTER_INVALIDATE holds=%d texture_mb=%.2f baseline=%.2f" % [held_idle, tex_idle, baseline_tex])
	_check("the hold table is empty once nothing is pending", held_idle <= 2, str(held_idle))
	_check("texture memory returns to the baseline", tex_idle <= baseline_tex + 3.0, "%.2f vs %.2f" % [tex_idle, baseline_tex])
	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
