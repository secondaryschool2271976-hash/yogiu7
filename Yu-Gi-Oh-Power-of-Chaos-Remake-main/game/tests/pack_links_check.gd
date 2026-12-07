extends Node
## Reads the wired target of every button on the add-your-games screen (the meta "url" the press
## handler closes over, not the label) and fails by name when one does not match the destination
## the design gave. Labels are Arabic, so the expected pairs are written once here.

const EXPECT := {
	"تحميل من تليجرام": "https://t.me/games2creator/2",
	"تحميل من ميديا فاير": "https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file",
	"قناة تليجرام": "https://t.me/games2creator",
	"كيفية التشغيل": "https://t.me/howinstalyugi/96",
}


func _ready() -> void:
	Assets.lang = "a"
	var screen: Control = load("res://scenes/launcher/android_content_setup.gd").new()
	add_child(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	var seen := {}
	var failures := 0
	for b in screen.find_children("*", "Button", true, false):
		var btn := b as Button
		var url := str(btn.get_meta("url", ""))
		print("BTN %s -> %s" % [btn.text, url if url != "" else "(no url: %s)" % btn.text])
		seen[btn.text] = url
	for label: String in EXPECT.keys():
		var want: String = EXPECT[label]
		if not seen.has(label):
			print("FAIL missing button: %s" % label)
			failures += 1
		elif str(seen[label]) != want:
			print("FAIL %s: wired to '%s', design says '%s'" % [label, str(seen[label]), want])
			failures += 1
		else:
			print("ok   %s -> %s" % [label, want])
	# Los dos botones de media anchura: los que llevan url y no son los dos de fila completa.
	var row_buttons: Array = []
	for b in screen.find_children("*", "Button", true, false):
		var btn := b as Button
		if str(btn.get_meta("url", "")) == "":
			continue
		if EXPECT.has(btn.text) and (btn.text == "قناة تليجرام" or btn.text == "كيفية التشغيل"):
			row_buttons.append(btn)
	if row_buttons.size() == 2:
		var a: Button = row_buttons[0]
		var b2: Button = row_buttons[1]
		var ra := Rect2(a.global_position, a.size)
		var rb := Rect2(b2.global_position, b2.size)
		print("ROW %s %s | %s %s overlap=%s gap=%.1f" % [a.text, str(ra), b2.text, str(rb), str(ra.intersects(rb)), rb.position.x - (ra.position.x + ra.size.x)])
		if ra.intersects(rb):
			print("FAIL the two half-width buttons overlap")
			failures += 1
		if a.get_parent() != b2.get_parent() or not (a.get_parent() is HBoxContainer):
			print("FAIL the two half-width buttons are not in one row")
			failures += 1
	else:
		print("FAIL expected two half-width buttons, found %d" % row_buttons.size())
		failures += 1
	# Etiqueta recortada: el texto medido no puede pasar del ancho del boton.
	for b in screen.find_children("*", "Button", true, false):
		var btn := b as Button
		if str(btn.get_meta("url", "")) == "":
			continue
		var font: Font = btn.get_theme_font("font")
		var fs: int = btn.get_theme_font_size("font_size")
		var tw := font.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		print("FIT %s text=%.1f box=%.1f" % [btn.text, tw, btn.size.x])
		if tw > btn.size.x - 8.0:
			print("FAIL label does not fit: %s" % btn.text)
			failures += 1
	print("PACK_LINKS %s failures=%d" % ["FAIL" if failures > 0 else "PASS", failures])
	get_tree().quit(1 if failures > 0 else 0)
