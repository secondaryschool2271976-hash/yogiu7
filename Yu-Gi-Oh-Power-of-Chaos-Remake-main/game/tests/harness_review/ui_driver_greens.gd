extends Node
## Test-only demo: drives the REAL tests/ui_driver/ui_driver.gd step interpreter with steps that must go red and shows exit code and input it emits.
var d
var keys := []
var evs := 0
func _ready() -> void:
	var gs := GDScript.new()
	# unmodified ui_driver.gd except _ready no longer boots the card-effect-test scene (needs the data pack)
	gs.source_code = FileAccess.get_file_as_string("res://tests/ui_driver/ui_driver.gd").replace("_start.call_deferred()", "pass")
	gs.reload()
	var drv = gs.new()
	add_child(drv)
	d = drv
	drv._started = true
	drv._log_events = false
	drv._steps = [
		{"waitfor": "false", "max": 3},                 # condition never true
		{"key": "Entr"},                                # typo of Enter
		{"clik": [10, 10]},                             # typo of click
		{"eval": "d.no_such_member"},                   # fails at execute
		{"eval": "((("},                                # parse error
		{"move": [100, 100]},
	]
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed: keys.append(e.keycode)
	if e is InputEventMouseMotion: evs += 1
func _exit_tree() -> void:
	print("RESULT keys_seen=", keys, " mouse_motion_events=", evs)
