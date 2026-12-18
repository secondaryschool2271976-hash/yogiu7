# TEST-ONLY control for zz_throw_exit0.gd: same shape, comparison type-tested, exits 0 with no script error.
extends Node

func _ready() -> void:
	_ok.call_deferred()
	get_tree().create_timer(0.2).timeout.connect(_finish)

func _ok() -> void:
	print("== OK before the comparison")
	var v: Variant = {"a": 1}
	var b: bool = (typeof(v) == TYPE_BOOL and bool(v) == false)
	print("== OK after the comparison (b=%s)" % str(b))

func _finish() -> void:
	print("== OK process finished normally, quitting 0")
	get_tree().quit(0)
