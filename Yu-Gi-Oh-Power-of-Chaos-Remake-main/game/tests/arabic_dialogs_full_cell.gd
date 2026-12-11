extends SceneTree
## Cell: no player-facing dialog line is half Arabic or English-only.
##
## SITE UNDER TEST: translations/arabic_dialogs.gd - `localize_dialog_array`, which is what
## `Assets.dialog_texts()` returns for lang "a" and what every surface reads: the duel dialog box
## (normal_duel.gd:189 -> duel_dialog_text.format), the tutorial overlay (tutorial_overlay.gd:40),
## the tutorial lesson box (tutorial_lesson.gd:121), the quick messages
## (joey_native_quick_messages.gd:55), the deck editor labels (deck_editor.gd:3721) and the
## replay viewer (replay_viewer.gd:890).
##
## WHAT IT ASSERTS, per dialog id in common/db/dlg_eng.json that is not "reserved.":
##   1. the Arabic render contains Arabic script, and
##   2. after removing the <BR>/<HR>/<B>/<FONT> tags and the %s/%d slots, it contains no Latin
##      letter at all - so a rule that translates half a sentence fails here.
## The render is the same two calls the box makes: localize_dialog_array, then
## translate_formatted (duel_dialog_text.format's last line).
##
## ALLOWED IN ENGLISH, by id, and why: 2100 is the Nintendo licence notice; 4000-4005 are the
## language names, each shown in its own language (Assets.LANGUAGES does the same).
##
## WHY IT NEEDS THE PACK: the English source is the player's own data (common/db/dlg_eng.json from
## YU_GI_OH_DATA.pck), not the repo. Without --data it says so and exits 2 rather than passing.
##
## ARGS --data=DIR (default: res://data)
## RUN  <godot> --headless --path . --script res://tests/arabic_dialogs_full_cell.gd -- --data=/path/to/data

const AD := preload("res://translations/arabic_dialogs.gd")
const ALLOWED_ENGLISH := [2100, 4000, 4001, 4002, 4003, 4004, 4005]
const SURFACES := {"duel dialog box": [1, 272], "tutorial": [4189, 4314], "quick messages": [2500, 2523]}

var _fails := 0
var _checked := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _has_arabic(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0x0600 and c <= 0x06FF:
			return true
	return false


func _has_latin(s: String) -> bool:
	var bare: String = RegEx.create_from_string("</?(BR|HR|B|FONT)[^>]*>").sub(s, "", true)
	bare = bare.replace("%s", "").replace("%d", "")
	for i in bare.length():
		var c := bare.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			return true
	return false


## Nothing to translate: empty, digits only, punctuation only ("[", "]", "---"). Those are not
## a language and are skipped rather than failed.
func _is_language(s: String) -> bool:
	return _has_arabic(s) or _has_latin(s)


func _in_surface(i: int) -> bool:
	for name in SURFACES:
		var span: Array = SURFACES[name]
		if i >= int(span[0]) and i <= int(span[1]):
			return true
	return false


func _init() -> void:
	var dir := _arg("data", "res://data")
	var path := dir.path_join("common/db/dlg_eng.json")
	if not FileAccess.file_exists(path):
		print("CHECK REFUSED no data pack: %s is not there. Pass --data=DIR." % path)
		quit(2)
		return
	var f := FileAccess.open(path, FileAccess.READ)
	var raw: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if raw == null or not (raw is Array):
		print("CHECK FAIL dlg_eng.json did not parse as an array")
		quit(1)
		return
	var ar: Array = AD.localize_dialog_array(raw)
	for name in SURFACES:
		var span: Array = SURFACES[name]
		var bad: Array = []
		var seen := 0
		for i in range(int(span[0]), int(span[1]) + 1):
			if i >= ar.size():
				break
			if str(raw[i]).strip_edges().to_lower() == "reserved.":
				continue
			seen += 1
			var rendered: String = AD.translate_formatted(str(ar[i]))
			if _is_language(rendered) and (not _has_arabic(rendered) or _has_latin(rendered)):
				bad.append([i, rendered])
		_checked += seen
		print("SURFACE %s ids %d-%d: %d checked, %d not fully Arabic" % [name, int(span[0]), int(span[1]), seen, bad.size()])
		for b in bad:
			print("   NOT ARABIC %d | %s" % [b[0], b[1]])
		_fails += bad.size()
	for i in raw.size():
		if ALLOWED_ENGLISH.has(i) or _in_surface(i):
			continue
		if str(raw[i]).strip_edges().to_lower() == "reserved.":
			continue
		var t: String = AD.translate_formatted(str(ar[i]))
		if _is_language(t) and (not _has_arabic(t) or _has_latin(t)):
			_fails += 1
			print("   NOT ARABIC (outside the three surfaces) %d | %s" % [i, t])
	if _fails == 0:
		print("CHECK PASS every non-reserved line outside the %d allowed English ids is Arabic" % ALLOWED_ENGLISH.size())
	else:
		print("CHECK FAIL %d line(s) still half Arabic or English-only" % _fails)
	quit(1 if _fails > 0 else 0)
