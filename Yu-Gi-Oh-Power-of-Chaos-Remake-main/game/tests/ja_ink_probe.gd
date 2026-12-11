extends Node
## Does Japanese RENDER through the wired UI font, and where do its gaps come from?
## Every arm draws one string into a transparent SubViewport the way a widget does (draw_string on a Font, the call
## poc_dialog.gd:78 makes), reads the pixels back and keeps a per-column ink signature.
## Each arm builds its OWN FontFile instances: load() returns a shared cached resource, so an arm that mutated one
## would silently change the next arm's chain - that bug produced a wrong "system fallback adds nothing" reading once.
##   xvfb-run -a godot --path . res://tests/ja_ink_probe.tscn -- --out=/tmp/ja_ink
var _out := "/tmp/ja_ink"
const KANA := "ゲームを選択"
const PUA := "\uE000\uE001\uE002\uE003\uE004\uE005"
const DEJAVU := "res://assets/fonts/DejaVuSans.ttf"
const JA := "res://assets/fonts/DroidSansFallback-ja-subset.ttf"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

## A fresh FontFile from a res:// or absolute path. Nothing is shared with any other arm.
func _mk(path: String, sys := true) -> FontFile:
	var f := FontFile.new()
	var abs := ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	f.load_dynamic_font(abs)
	f.allow_system_fallback = sys
	return f

func _ink(font: Font, text: String, size: int, nm: String) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(1400, 96)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := Control.new()
	c.size = Vector2(vp.size)
	c.draw.connect(func() -> void:
		c.draw_string(font, Vector2(8, 64), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 1))
	)
	vp.add_child(c)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	var ink := 0
	var sig := PackedInt32Array()
	for x in img.get_width():
		var col := 0
		for y in img.get_height():
			if img.get_pixel(x, y).a > 0.15:
				col += 1
		sig.append(col)
		ink += col
	DirAccess.make_dir_recursive_absolute(_out)
	img.save_png("%s/%s.png" % [_out, nm])
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	vp.queue_free()
	return {"ink": ink, "sig": sig, "text_size": Vector2i(int(ts.x), int(ts.y))}

func _line(nm: String, d: Dictionary, boxes: Dictionary) -> void:
	print("== ARM %-26s ink=%-5d size=%s  boxes=%s" % [nm, d["ink"], d["text_size"], "YES" if d["sig"] == boxes["sig"] else "no"])

func _ready() -> void:
	_out = _arg("out", _out)
	Assets.lang = "j"
	await get_tree().process_frame
	# --dlg= points at the extracted pack; without it the probe uses a built-in line so it runs on any machine.
	var dlg_path := _arg("dlg", "/home/sandbox/data2/common/db/dlg_jpn.json")
	var line := "このモンスターは相手のＬＰに直接攻撃をすることができます。"
	if FileAccess.file_exists(dlg_path):
		var raw: Array = JSON.parse_string(FileAccess.get_file_as_string(dlg_path))
		line = RegEx.create_from_string("@[0-9]").sub(String(raw[223]), "", true)
	else:
		print("== NOTE dlg_jpn.json not found at ", dlg_path, " - using the built-in line")
	print("== REAL LINE 223 = ", line)
	print("== SHIPPED wired font: class=", Assets.ui_font(400).get_class(), " fallbacks=", Assets.ui_font(400).fallbacks.size(), " path=", Assets.ui_font(400).resource_path)
	# the box signature every arm is compared against: the private-use string, which no face here has
	var boxes: Dictionary = await _ink(_mk(DEJAVU, false), PUA, 28, "00_boxes")
	print("== BOX SIGNATURE from pua, ink=", boxes["ink"], " size=", boxes["text_size"])
	# 1 shipped: exactly what the game hands a widget, defaults untouched (OS face allowed)
	_line("1 shipped(OS on)", await _ink(Assets.ui_font(400), line, 28, "01_shipped_line"), boxes)
	# 2 bundled chain only: both faces, no OS
	var b1: FontFile = _mk(DEJAVU, false)
	b1.fallbacks = [_mk(JA, false)]
	var bundled: Dictionary = await _ink(b1, line, 28, "02_bundled_line")
	_line("2 bundled(OS off)", bundled, boxes)
	# 3 MUST-FAIL CONTROL: same chain with the ja face removed
	var c1: FontFile = _mk(DEJAVU, false)
	var noface: Dictionary = await _ink(c1, line, 28, "03_noface_line")
	_line("3 noface(OS off) CONTROL", noface, boxes)
	# 4 does the OS face fill the gaps? DejaVu alone, OS allowed
	var osface: Dictionary = await _ink(_mk(DEJAVU, true), line, 28, "04_osface_line")
	_line("4 osface(no ja, OS on)", osface, boxes)
	# 5 the corpus-covering subset, as the candidate fix
	# --corpus-face= points at a face that covers the corpus; skipped when absent, so the probe stays portable.
	var corpus_path := _arg("corpus-face", "/tmp/fonts/DroidFull-corpus.ttf")
	var corpus: Dictionary = {}
	if FileAccess.file_exists(corpus_path):
		corpus = await _ink(_mk(corpus_path, false), line, 28, "05_corpus_line")
		_line("5 corpus subset", corpus, boxes)
	else:
		print("== ARM 5 corpus subset        SKIPPED (no face at %s)" % corpus_path)
	# 6/7 kana and pua on the bundled chain
	var kana: Dictionary = await _ink(b1, KANA, 28, "06_bundled_kana")
	_line("6 bundled kana", kana, boxes)
	# which characters of the line the bundled chain cannot draw
	var jaonly: FontFile = _mk(JA, false)
	var dvonly: FontFile = _mk(DEJAVU, false)
	var uncovered := ""
	for ch in line:
		if not jaonly.has_char(ch.unicode_at(0)) and not dvonly.has_char(ch.unicode_at(0)):
			uncovered += ch
	print("== LINE chars outside the bundled chain = ", uncovered, " (", uncovered.length(), " of ", line.length(), ")")
	print("== SAME_SIG shipped==bundled=", (await _ink(Assets.ui_font(400), line, 28, "01b_shipped_line"))["sig"] == bundled["sig"], " bundled==noface=", bundled["sig"] == noface["sig"], " osface==noface=", osface["sig"] == noface["sig"], " corpus==noface=", (corpus["sig"] == noface["sig"] if corpus else "skipped"))
	# 7 the engine's own default font - what an UNWIRED control draws with, since project.godot sets no theme font
	var dflt: Font = ThemeDB.fallback_font
	var dk: Dictionary = await _ink(dflt, KANA, 28, "07_defaulttheme_kana")
	_line("7 default-theme kana", dk, boxes)
	# 8 an empty FontFile with the OS allowed: does this build consult system fonts at all?
	var empty: FontFile = FontFile.new()
	var ea: Dictionary = await _ink(empty, "攻撃", 28, "08_empty_attack")
	var ep: Dictionary = await _ink(empty, "\uE000\uE001", 28, "08b_empty_pua")
	_line("8 empty+OS 攻撃", ea, ep)
	var named: SystemFont = SystemFont.new()
	named.font_names = PackedStringArray(["Droid Sans Fallback"])
	var nk: Dictionary = await _ink(named, "攻撃", 28, "09_named_droid_attack")
	_line("9 SystemFont(Droid) 攻撃", nk, ep)
	var sf: SystemFont = SystemFont.new()
	sf.font_names = PackedStringArray(["sans-serif"])
	print("== SYSTEM SystemFont(sans-serif).has_char(攻)=", sf.has_char(0x653B), " OS.get_system_fonts()=", OS.get_system_fonts().size())
	get_tree().quit()
