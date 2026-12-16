extends Node
## Cell watchdog: a cell that cannot exit must fail the run instead of hanging it.
##
## A cell whose own script fails to PARSE cannot protect itself: the scene still loads, the node runs
## with no script behaviour, and the app stays alive until something kills it (measured 2026-12-16: a
## cell with a parse error hung for 110 s, twice, and had to be killed). A red names a cell; a hang
## takes the whole suite down with it, so the guard has to live in the SCENE, in a second node with
## its own script, not in the cell it is guarding.
##
##   --watchdog=<secs>   seconds before it fires (default 45; the pack arms take about 7, a corpus budget is 100)
##
## It quits 3, so a suite reads it as a failure and not as a pass.

var _secs := 45.0
var _elapsed := 0.0
var _armed := true


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--watchdog="):
			_secs = maxf(1.0, float(arg.trim_prefix("--watchdog=")))


func _process(delta: float) -> void:
	if not _armed:
		return
	_elapsed += delta
	if _elapsed < _secs:
		return
	_armed = false
	print("CELL WATCHDOG: the cell did not exit in %.0f s - failing rather than hanging" % _secs)
	get_tree().quit(3)
