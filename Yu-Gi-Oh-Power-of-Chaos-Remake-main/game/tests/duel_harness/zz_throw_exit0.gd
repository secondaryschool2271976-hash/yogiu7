# TEST-ONLY: a deliberate script error whose process still exits 0. This is the false green the classifier must
# block: the throw happens inside a deferred call, so it aborts only that call, the tree keeps running, the timer
# fires and quits 0. A runner that reads only the exit code calls this a pass.
extends Node

func _ready() -> void:
	_boom.call_deferred()
	get_tree().create_timer(0.2).timeout.connect(_finish)

func _boom() -> void:
	print("== BOOM before the throw")
	var v: Variant = {"a": 1}
	var b: bool = (v == false)
	print("== BOOM after the throw (b=%s) - THIS LINE MUST NOT PRINT" % str(b))

func _finish() -> void:
	print("== BOOM process finished normally, quitting 0")
	get_tree().quit(0)
