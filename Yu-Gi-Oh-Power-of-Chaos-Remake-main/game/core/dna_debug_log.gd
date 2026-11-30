class_name DnaDebugLog
extends RefCounted
## TEMPORAL: muestra en pantalla las ultimas lineas de entrada del selector de tipo (DNA Surgery).
static var _lines: Array[String] = []
static var _label: Label = null
static var _layer: CanvasLayer = null
static var _stamp: int = 0


## Console only (no on-screen overlay): for lines that fire in normal play.
static func note(text: String) -> void:
	print("[diag] ", text)


## On-screen overlay is off by default. Enable with env var YGO_DIAG_OVERLAY=1. Console output always stays.
static var overlay_enabled: bool = OS.get_environment("YGO_DIAG_OVERLAY") == "1"


static func add(text: String) -> void:
	print("[diag] ", text)
	if not overlay_enabled:
		return
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var tree: SceneTree = loop as SceneTree
	_lines.append(text)
	while _lines.size() > 9:
		_lines.remove_at(0)
	if _layer == null or not is_instance_valid(_layer):
		_layer = CanvasLayer.new()
		_layer.layer = 200
		_label = Label.new()
		_label.position = Vector2(8, 60)
		_label.add_theme_font_size_override("font_size", 16)
		_label.add_theme_color_override("font_color", Color(1, 1, 0))
		_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_label.add_theme_constant_override("outline_size", 5)
		_layer.add_child(_label)
		tree.root.add_child(_layer)
	_label.text = "\n".join(_lines)
	_stamp += 1
	var mine: int = _stamp
	tree.create_timer(20.0).timeout.connect(func() -> void:
		if mine == _stamp and _layer != null and is_instance_valid(_layer):
			_layer.queue_free()
			_layer = null
			_lines.clear())
