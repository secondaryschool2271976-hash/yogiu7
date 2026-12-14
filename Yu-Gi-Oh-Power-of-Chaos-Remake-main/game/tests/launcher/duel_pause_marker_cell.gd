extends Node
## A duel paused for an online match survives the clears that an online match runs on its way out.
## Run: godot --headless --path game res://tests/launcher/duel_pause_marker_cell.tscn
##
## The three clears this protects are normal_duel.gd:733 (the _finished branch of the step loop),
## normal_duel.gd:800 (_start_result) and autoload/game.gd:1242 (finish_normal_duel, which is called
## for duel_mode 0, 1 and 3). They all go through DuelResume.clear(), so they are exercised here as
## clear() and clear(false), the two argument shapes those sites use.

var _failures := 0
var _saved_dir := ""
var _cell_dir := ""


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_saved_dir = Paths.save_dir
	_cell_dir = ProjectSettings.globalize_path("user://duel_pause_marker_cell")
	DirAccess.make_dir_recursive_absolute(_cell_dir)
	Paths.save_dir = _cell_dir
	var snap := {"version": DuelResume.VERSION, "game": "yugi", "kind": "classic", "timestamp": 1}
	_check("a snapshot can be written", DuelResume.save_snapshot(snap), DuelResume.file_path())
	_check("nothing is paused before a pause", not DuelResume.pause_pending())
	_check("a pause can be marked on a saved snapshot", DuelResume.mark_paused())
	_check("the pause reads back as pending", DuelResume.pause_pending())

	# The clears an online match runs while it is on its way out. Every one of them must be a no-op.
	DuelResume.clear()
	_check("clear() leaves the paused snapshot on disk", FileAccess.file_exists(DuelResume.file_path()), DuelResume.file_path())
	DuelResume.clear(false)
	_check("clear(false) leaves the paused snapshot on disk", FileAccess.file_exists(DuelResume.file_path()), DuelResume.file_path())
	_check("the pause is still pending after both", DuelResume.pause_pending())

	# The owner's clear: a new duel from the menu, or a resume that has taken the pause.
	DuelResume.clear(true, true)
	_check("a forced clear removes the snapshot", not FileAccess.file_exists(DuelResume.file_path()), DuelResume.file_path())
	_check("a forced clear removes the marker", not DuelResume.pause_pending())

	# A pause with nothing behind it is refused, so a marker can never block every later clear.
	_check("a pause cannot be marked with no snapshot", not DuelResume.mark_paused())
	_check("no marker is left behind", not FileAccess.file_exists(DuelResume.pause_path()), DuelResume.pause_path())

	# A marker whose snapshot was removed is litter, not a pause.
	DuelResume.save_snapshot(snap)
	DuelResume.mark_paused()
	DirAccess.remove_absolute(DuelResume.file_path())
	_check("a marker without a snapshot is not a pause", not DuelResume.pause_pending())
	_check("a marker without a snapshot is cleared", not FileAccess.file_exists(DuelResume.pause_path()))
	DuelResume.clear()
	_check("the slot is usable again after the litter is cleared", not FileAccess.file_exists(DuelResume.file_path()))

	Paths.save_dir = _saved_dir
	_remove_dir(_cell_dir)
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _remove_dir(dir_path: String) -> void:
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var name: String = d.get_next()
	while name != "":
		if not d.current_is_dir():
			d.remove(name)
		name = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(dir_path)
