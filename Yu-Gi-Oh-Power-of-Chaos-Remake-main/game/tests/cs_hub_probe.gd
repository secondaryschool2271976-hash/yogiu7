extends Node
## Photographs the online hub on a named tab at phone size, in Arabic, and measures the tab bar.
##
## A RENDER AT A CANVAS THE APP NEVER USES IS NOT EVIDENCE. The launcher sets
## content_scale_aspect = EXPAND (launcher.gd:105, launcher_android.gd:96), so a 540x960 phone gets
## an 800 wide, 1422 tall LOGICAL canvas drawn at 0.675, and the hub is built for that 800 px width
## (online_hub.gd:4098). This probe reproduces exactly that: content_scale_size 800x600, aspect
## EXPAND, window = the physical screen. An earlier version forced a 540 wide logical canvas and
## produced four layout defects that do not exist on the phone.
##
## SESSION IS FAKED. open_hub() refuses to build the hub without a session (online_hub.gd:977-980
## sends the caller to the login screen), so the probe sets token/player_id/display_name on the
## Online singleton locally, with no network and no account, then drives the hub's own layout:
## backdrop and hub panel shown, _fit_panels_to_viewport(), _switch_tab(tab). Everything the hub
## fills from the server (friend list, chat, ranked ladder, player search, live tab, the profile's
## win/loss counters) is therefore EMPTY here. An empty list is unproven content, not a defect.
##
## Prints, per tab: the logical rect and the label's text width against the button's width, the
## brightest ink pixel of each label (for contrast), and every control whose right edge is past the
## logical viewport. Usage:
##   godot --path . res://tests/cs_hub_probe.tscn -- --physical=540x960 --tab=settings --out=/downloads/x.png

var _out := ""
var _physical := Vector2i(540, 960)
var _wait := 2.5
var _tab := "settings"
var _t := 0.0
var _done := false
var _hub: CanvasLayer


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--tab="):
			_tab = arg.trim_prefix("--tab=")
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--physical="):
			var p: PackedStringArray = arg.trim_prefix("--physical=").split("x")
			_physical = Vector2i(int(p[0]), int(p[1]))
	Assets.lang = "a"
	Online.startup_prompt_dismissed = true
	get_tree().root.content_scale_size = Vector2i(800, 600)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	DisplayServer.window_set_size(_physical)
	_hub = load("res://scenes/launcher/online_hub.gd").new()
	if _hub.get("_hub_status_label") == null:
		_hub.set("_hub_status_label", Label.new())
	add_child(_hub)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	# Fake session, set after the autoloads have finished loading any saved state so it is the
	# state the hub actually renders.
	Online.token = "probe-fake-session"
	Online.player_id = "000000000"
	Online.display_name = "PROBE"
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var scale: float = float(_physical.x) / maxf(vp.x, 1.0)
	print("PROBE physical=%dx%d logical_canvas=%s draw_scale=%.3f lang=%s session=FAKED(no network)" % [_physical.x, _physical.y, str(vp), scale, Assets.lang])
	var back: Node = _hub.get("_backdrop")
	if back != null and back.has_method("show"):
		back.show()
	var panel: Node = _hub.get("_hub_panel")
	if panel != null and panel.has_method("show"):
		panel.show()
	_hub.call("_fit_panels_to_viewport")
	_hub.call("_switch_tab", _tab)
	for i in 20:
		await get_tree().process_frame
	_hub.call("_fit_panels_to_viewport")
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var p_rect: Rect2 = (panel as Control).get_global_rect() if panel is Control else Rect2()
	print("HUB panel_visible=%s rect=%s inside_canvas=%s tab_now=%s" % [str(panel.visible if panel != null else false), str(p_rect), str(p_rect.size.x <= vp.x + 0.5 and p_rect.size.y <= vp.y + 0.5), str(_hub.get("_hub_tab"))])
	var tabs: Node = _hub.find_child("HubTabs", true, false)
	if tabs == null:
		print("!! NO HubTabs NODE on this screen")
	else:
		var block: Control = tabs as Control
		print("TABBAR block=%s canvas_w=%d rows=%d children=%d" % [str(block.get_global_rect()), int(vp.x), block.get_child_count(), block.get_child_count()])
		var btns: Array[Button] = []
		for r: Node in block.get_children():
			for c: Node in r.get_children():
				if c is Button:
					btns.append(c as Button)
		var shot0 := get_viewport().get_texture().get_image()
		var right_edge := 0.0
		for b: Button in btns:
			var rect: Rect2 = b.get_global_rect()
			right_edge = maxf(right_edge, rect.position.x + rect.size.x)
			var f: Font = b.get_theme_font("font")
			var fs: int = b.get_theme_font_size("font_size")
			var tw: float = f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var pad: float = b.get_theme_stylebox("normal").get_minimum_size().x
			# brightest ink in the label band, for contrast
			var best := Color(0, 0, 0)
			var y0: int = int(rect.position.y + rect.size.y * 0.5 - 4.0)
			var y1: int = int(rect.position.y + rect.size.y * 0.5 + 4.0)
			for yy in range(maxi(y0, 0), mini(y1, shot0.get_height())):
				for xx in range(maxi(int(rect.position.x), 0), mini(int(rect.position.x + rect.size.x), shot0.get_width())):
					var px := shot0.get_pixel(xx, yy)
					if px.r + px.g + px.b > best.r + best.g + best.b:
						best = px
			print("  TAB '%s' x=%.1f..%.1f w=%.1f h=%.1f font_px=%d (=%.1f physical) text_w=%.1f pad=%.1f fits=%s room=%.1f ink=#%s" % [b.text, rect.position.x, rect.position.x + rect.size.x, rect.size.x, rect.size.y, fs, float(fs) * scale, tw, pad, str(tw + pad <= rect.size.x + 0.5), rect.size.x - tw - pad, best.to_html(false)])
		print("TABBAR right_edge=%.1f canvas_w=%.0f overflow=%s height=%.1f (%.1f%% of canvas height)" % [right_edge, vp.x, str(right_edge > vp.x + 0.5), block.size.y, 100.0 * block.size.y / maxf(vp.y, 1.0)])
	# Vertical room: how much of the canvas the content actually needs, and whether it runs past the bottom.
	var content: Node = _hub.get("_hub_content")
	if content is Control:
		var cr: Rect2 = (content as Control).get_global_rect()
		var deepest: float = cr.position.y
		for n: Node in (content as Control).find_children("*", "Control", true, false):
			var rr: Rect2 = (n as Control).get_global_rect()
			deepest = maxf(deepest, rr.position.y + rr.size.y)
		print("CONTENT rect=%s deepest_child_bottom=%.1f canvas_h=%.0f content_box_h=%.1f fits_vertically=%s" % [str(cr), deepest, vp.y, cr.size.y, str(deepest <= cr.position.y + cr.size.y + 0.5)])
	if _hub.get("_hub_panel") is Control:
		var over: Array = []
		for n: Node in (_hub.get("_hub_panel") as Control).find_children("*", "Control", true, false):
			var c: Control = n as Control
			var r: Rect2 = c.get_global_rect()
			if r.size.x > 1.0 and r.position.x + r.size.x > vp.x + 0.5:
				over.append("%s(%s) rect=%s" % [c.name, c.get_class(), str(r)])
		print("OFFSCREEN count=%d (right edge past %.0f)" % [over.size(), vp.x])
		for i in mini(over.size(), 10):
			print("  " + str(over[i]))
	if _out != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(_out)
		print("SHOT %s %dx%d tab=%s" % [_out, img.get_width(), img.get_height(), _tab])
	get_tree().quit()
