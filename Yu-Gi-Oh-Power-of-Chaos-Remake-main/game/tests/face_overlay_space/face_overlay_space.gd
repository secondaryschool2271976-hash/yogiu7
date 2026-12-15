extends Node

## The face overlay asks the engine for a glyph texture that does not exist whenever the name
## contains a SPACE, and the engine prints "Index p_texture_index = -1 is out of bounds" on every
## composite. This cell proves three things:
##
##   1. the same composite call emits that error for a name WITH a space (counted from the run's own
##      log by the caller, since the error is the engine's, not ours), and the composited image is
##      still the right one;
##   2. with the guard in core/card_face_overlay.gd the call emits none of them AND the composited
##      image is BYTE-IDENTICAL to the one the unguarded code produced - if the pixels moved, the
##      guard changed the drawing and that is a failure;
##   3. a name with NO space emits no error on either side, so the error is the space and not
##      something else.
##
## The image hash is printed so the two sides can be compared by number. A synthetic face is used
## (a light panel in the lower half of a dark card) so the cell needs no card art and no data pack.
##
##   xvfb-run -a <godot> --path game res://tests/face_overlay_space/face_overlay_space.tscn -- --sample=spaces
##   xvfb-run -a <godot> --path game res://tests/face_overlay_space/face_overlay_space.tscn -- --sample=nospaces

const OVERLAY := preload("res://core/card_face_overlay.gd")

const SAMPLES := {
	"spaces": "Thunder Dragon",
	"nospaces": "ThunderDragon",
}

var _checks := 0
var _fails := 0

func _sample_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sample="):
			return arg.trim_prefix("--sample=")
	return "all"

## A face the box detector can see: dark card, light panel in the lower half, light at the paper's
## own left and right edges (_box_rect_edges samples 7% and 93% of the width).
func _face() -> Image:
	var img := Image.create(240, 340, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.15, 0.15, 0.15, 1.0))
	for y in range(170, 331):
		for x in range(8, 233):
			img.set_pixel(x, y, Color(0.92, 0.90, 0.82, 1.0))
	return img

func _md5(data: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(data)
	return ctx.finish().hex_encode()

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if ok:
		print("  ok   %s" % name)
	else:
		_fails += 1
		print("  FAIL %s%s" % [name, "" if detail == "" else "  -> " + detail])

func _run_sample(key: String) -> void:
	var text: String = SAMPLES[key]
	var face := _face()
	var box: Rect2i = OVERLAY.box_rect(face)
	print("SAMPLE %s text=%s box=%s" % [key, text, str(box)])
	if box.size.x <= 0:
		_check("%s the synthetic face has a text box" % key, false, "box_rect found nothing")
		return
	var res: Dictionary = OVERLAY.composite(face, text, Assets.ui_font(), TextServer.DIRECTION_RTL)
	print("SAMPLE %s ok=%s reason=%s lines=%s size=%s" % [
			key, str(res.get("ok", false)), str(res.get("reason", "")),
			str(res.get("lines", -1)), str(res.get("size", -1))])
	_check("%s the composite draws the name" % key, bool(res.get("ok", false)), str(res.get("reason", "")))
	print("IMAGE %s md5=%s bytes=%d" % [key, _md5(face.get_data()), face.get_data().size()])

func _ready() -> void:
	var which := _sample_arg()
	var keys: Array = SAMPLES.keys() if which == "all" else [which]
	for key: String in keys:
		if not SAMPLES.has(key):
			print("!! unknown sample %s (use spaces, nospaces or all)" % key)
			get_tree().quit(2)
			return
		_run_sample(key)
	print("RESULT %s fails=%d checks=%d samples=%s" % [
			"RED" if _fails > 0 else "GREEN", _fails, _checks, ",".join(keys)])
	get_tree().quit(1 if _fails > 0 else 0)
