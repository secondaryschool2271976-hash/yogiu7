extends Node
## Proof harness for the Diagnostico row in scenes/launcher/launcher_controls.gd.
## Opens the real panel, walks it, presses the row, reads the clipboard back, and shoots the panel.

var out_dir := "/tmp/diagshots"
var panel: Node2D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	Assets.lang = "a"
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	panel = load("res://scenes/launcher/launcher_controls.gd").new()
	add_child(panel)
	await get_tree().process_frame
	panel._open_panel(true)
	await get_tree().process_frame
	print("ROW open=%s last=%d reset=%d backup=%d diag=%d revert=%d has_revert=%s" % [
		str(panel.panel_open), panel._last_row(), panel._reset_row(), panel._backup_row(),
		panel._diag_row(), panel._revert_row(), str(panel._has_revert_row())])
	var pr: Rect2 = panel._panel_rect()
	var last_box: Rect2 = panel._control_rect(panel._last_row())
	print("ROW panel_bottom=%.1f last_row_bottom=%.1f inside=%s" % [
		pr.end.y, last_box.end.y, str(last_box.end.y <= pr.end.y)])
	var seen := {}
	panel._focused_row = -1
	panel._step_focus(1)
	var first: int = panel._focused_row
	for i in panel._last_row() + 1:
		seen[panel._focused_row] = true
		panel._step_focus(1)
	var after_wrap: int = panel._focused_row
	panel._step_focus(-1)
	var back_wrap: int = panel._focused_row
	var missing := []
	for r in range(0, panel._last_row() + 1):
		if not seen.has(r): missing.append(r)
	print("ROW nav first=%d after_wrap=%d back_wrap=%d missing=%s" % [first, after_wrap, back_wrap, str(missing)])
	var hit: String = panel._hit(panel._diag_rect().get_center())
	print("ROW hit_center=%s" % hit)
	panel._focused_row = panel._diag_row()
	panel._copy_diagnostics()
	await get_tree().process_frame
	var clip: String = DisplayServer.clipboard_get()
	print("ROW status='%s' clip_chars=%d" % [panel._diag_status, clip.length()])
	print("ROW clip_has_start=%s clip_has_clean_exit=%s" % [str(clip.contains("start ")), str(clip.contains("clean_exit "))])
	print("ROW clip_head=%s" % clip.substr(0, 120).replace("\n", " | "))
	# The last marker line is the run that died: it must be a start with no clean_exit after it.
	var mlines := PackedStringArray()
	for line in clip.split("\n"):
		if line.begins_with("start ") or line.begins_with("clean_exit ") or line.begins_with("paused "):
			mlines.append(line)
	print("ROW marker_last=%s last_is_start=%s" % [
		mlines[mlines.size() - 1] if mlines.size() > 0 else "(none)",
		str(mlines.size() > 0 and mlines[mlines.size() - 1].begins_with("start "))])
	print("ROW still_open=%s" % str(panel.panel_open))
	await _shot("open")
	panel._open_panel(false)
	await get_tree().process_frame
	print("ROW after_close open=%s status='%s'" % [str(panel.panel_open), panel._diag_status])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://session_marker.txt"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://logs/godot.log"))
	panel._open_panel(true)
	await get_tree().process_frame
	panel._copy_diagnostics()
	await get_tree().process_frame
	var clip2: String = DisplayServer.clipboard_get()
	print("ROW wiped status='%s' clip_chars=%d not_there=%s panel_open=%s" % [
		panel._diag_status, clip2.length(), str(clip2.contains("(not there")), str(panel.panel_open)])
	print("ROW DONE")
	get_tree().quit(0)


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("panel_%s.png" % tag))
	print("ROW shot=%s size=%s" % [tag, str(img.get_size())])
