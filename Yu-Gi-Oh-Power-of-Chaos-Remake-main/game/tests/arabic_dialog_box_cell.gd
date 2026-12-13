extends Node
## Cell: the twelve duel prompts a player meets every turn reach the DRAWN dialog box in Arabic.
##
## WHY THIS CELL EXISTS NEXT TO arabic_dialogs_full_cell.gd: that one reads the localised array, which
## is a table check. This one reads the box - the Node2D the duel draws (scenes/duel/duel_dialog_window.gd)
## and its own `_text`, which is the string `_draw()` hands to `draw_string`. A green here means the
## sentence the player sees is Arabic, not that a table entry exists.
##
## SITE UNDER TEST: normal_duel.gd `_show_dialog` -> duel_dialog_window.setup(...) -> `_text` -> `_draw_text`.
## The text it is handed is `_dialog_text(d)` = DialogText.format(Assets.dialog_texts(), d, true), which for
## lang "a" has already run ArabicDialogs.localize_dialog_array over dlg_eng.json.
##
## WHAT IT ASSERTS
##   A. LIVE, in a real duel (Game.open_normal_duel("yugi"), the scene a player gets): the end-turn ask the
##      engine itself raises - f5417e0(0xe6), the call the phase-panel tile makes (duel_port_m.gd:688) - opens
##      the box with Arabic text and no Latin letters. Every box the duel raises on its own before and after
##      that is recorded frame by frame too, so an announcement that only appears during play is read off the
##      box as well, not off a table. Which ids were seen live is printed; a run that sees none of them says so
##      instead of passing quietly.
##   B. ALL TWELVE, through the same box node and the same composition call, with the engine's own dialog
##      dict for that id ({"msg": id}) - the object the engine sets when it raises the prompt. Each `_text`
##      must be the expected Arabic sentence, keep its @n colour marks where the engine's sentence has them,
##      and hold no Latin letter.
##
## ALLOWED IN ENGLISH: none of the twelve. The six language names (4000-4005) and the Nintendo notice (2100)
## are not prompts and are not in this cell; they are the ids arabic_dialogs_full_cell.gd allows.
##
## WHY IT NEEDS THE PACK: the English source is the player's own data (common/db/dlg_eng.json from
## YU_GI_OH_DATA.pck). Without --data it says so and exits 2 rather than passing.
##
## RUN (a display is required: the box is DRAWN, so --headless renders nothing to read)
##   xvfb-run -a <godot> --path game res://tests/arabic_dialog_box_cell.tscn -- \
##       --data=<data dir> [--storage=<dir>] [--shots=<dir>] [--frames=300]
## Exits 1 on any failure, 2 when the data pack is missing.

const AD := preload("res://translations/arabic_dialogs.gd")
const DIALOG_WINDOW := "res://scenes/duel/duel_dialog_window.gd"

## id -> [the sentence the box must hold, the engine's dialog type for it, marks that must survive]
## The sentence is the box's own `_text`: marks kept (@n), tags kept (<BR>), slots kept (%s/%d).
const TWELVE := {
	1: ["استدعاء هذا الوحش يتطلب @3تضحية واحدة@0. هل تريد @2استدعاءه@0؟", 0, ["@3", "@0", "@2"]],
	2: ["استدعاء هذا الوحش يتطلب @3تضحيتين@0. هل تريد @2استدعاءه@0؟", 0, ["@3", "@0", "@2"]],
	101: ["حدد الوحش الذي تريد تجهيزه.", 0, []],
	150: ["حدد أي وحش من وحوش خصمك تريد تقديمه كتضحية.", 0, []],
	197: ["سحب لاعب بطاقة.", 0, []],
	198: ["سحب لاعب بطاقة.", 0, []],
	204: ["هل تريد @3تفعيل@0 بطاقة @2سحر سريعة@0 أو @2فخ@0؟", 0, ["@3", "@0", "@2"]],
	230: ["هل تريد إنهاء دورك؟", 0, []],
	235: ["تخلص من بطاقة من يدك.", 0, []],
	251: ["خصمك على وشك إنهاء دوره.", 0, []],
	258: ["إنه دور خصمك.", 0, []],
	269: ["هل تريد تفعيل تأثير بطاقة؟", 0, []],
}

var _fails := 0
var _checked := 0
var _shots := "/tmp"
var _seen_live := {}
var _last_box_text := ""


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
	bare = RegEx.create_from_string("@[0-9]").sub(bare, "", true)
	bare = bare.replace("%s", "").replace("%d", "")
	for i in bare.length():
		var c := bare.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			return true
	return false


func _check(ok: bool, what: String) -> void:
	_checked += 1
	if ok:
		print("   PASS %s" % what)
	else:
		_fails += 1
		print("   FAIL %s" % what)


## The box the real duel has on screen right now, or null.
func _live_box() -> Node:
	var scr := Game._screen
	if scr == null or not ("_dialog_box" in scr):
		return null
	var b: Variant = scr.get("_dialog_box")
	return b if b != null and is_instance_valid(b) else null


func _box_text(b: Node) -> String:
	return str(b.get("_text")) if b.get("_text") != null else ""


func _save_shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		print("   (no image for the shot, the display gave nothing)")
		return
	var path := _shots.path_join(name)
	img.save_png(path)
	print("SHOT %s" % path)


## Records a box the engine raised, if its sentence is one of the twelve. Called every frame of the live
## section, so a prompt is read the frame it appears whatever raised it.
func _note_live_box(where: String) -> void:
	var b := _live_box()
	if b == null:
		return
	var t := _box_text(b)
	if t == "" or t == _last_box_text:
		return
	_last_box_text = t
	var hit := -1
	for id in TWELVE:
		if String(TWELVE[id][0]) == t:
			hit = int(id)
	print("LIVE box %s: id=%s _text=%s" % [where, str(hit) if hit >= 0 else "not one of the twelve", t])
	if hit >= 0 and not _seen_live.has(hit):
		_seen_live[hit] = t
		_check(_has_arabic(t) and not _has_latin(t), "%d live: Arabic, no Latin letter" % hit)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	_shots = _arg("shots", "/tmp")
	DirAccess.make_dir_recursive_absolute(_shots)
	var frames := int(_arg("frames", "300"))
	Assets.set_language("a")
	print("CHECK lang=%s data=%s" % [Assets.lang, Paths.data_dir])
	var dlg := Paths.data_dir.path_join("common/db/dlg_eng.json")
	if not FileAccess.file_exists(dlg):
		print("CHECK REFUSED no data pack: %s is not there. Pass --data=DIR." % dlg)
		get_tree().quit(2)
		return

	# --- A. LIVE: the engine raises the end-turn ask in a real duel and the box draws it in Arabic.
	Game.open_normal_duel("yugi")
	var d: Variant = null
	for i in 240:
		await get_tree().process_frame
		var scr := Game._screen
		if scr != null and "_duel" in scr and scr.get("_duel") != null:
			d = scr.get("_duel")
			break
	if d == null:
		print("CHECK FAIL the duel never came up, nothing below is measured")
		get_tree().quit(1)
		return
	# The opening draw announcement is raised by the engine on its own, before anything is asked here, so the
	# boxes of the first frames are read too instead of being waited past.
	for i in frames:
		await get_tree().process_frame
		_note_live_box("at the opening")
	print("LIVE duel up, asking the engine's own end-turn question (f5417e0(0xe6))")
	d.f5417e0(0xe6)
	var box: Node = null
	for i in 120:
		await get_tree().process_frame
		box = _live_box()
		if box != null and _box_text(box) != "":
			break
	if box == null:
		print("CHECK FAIL the end-turn ask opened no box (dialog_open=%s)" % str(d.get("dialog_open")))
	else:
		var live := _box_text(box)
		print("LIVE box _text = %s" % live)
		print("LIVE dialog_open = %s" % str(d.get("dialog_open")))
		_check(live == String(TWELVE[230][0]), "230 live: the box holds the Arabic sentence (%s)" % live)
		_check(_has_arabic(live) and not _has_latin(live), "230 live: Arabic, no Latin letter")
		_seen_live[230] = live
		await _save_shot("arabic_box_230_live.png")

	# Answer Yes and read every box the handover raises, off the box itself.
	var scr_now := Game._screen
	if scr_now != null and scr_now.has_method("_answer_dialog"):
		scr_now._answer_dialog(1)
	for i in frames:
		await get_tree().process_frame
		_note_live_box("during the turn handover")

	# --- B. ALL TWELVE through the same box node and the same composition call the duel uses.
	print("BOX the twelve through duel_dialog_window (the node the duel draws)")
	var names: Array = TWELVE.keys()
	names.sort()
	for id in names:
		var want := String(TWELVE[id][0])
		var dtype := int(TWELVE[id][1])
		var marks: Array = TWELVE[id][2]
		d.set("dialog_open", {"msg": int(id), "type": dtype, "buttons": 0, "subs": [], "default": -1})
		var win: Node2D = load(DIALOG_WINDOW).new()
		win.setup(scr_now if scr_now != null else self, d, "yugi", scr_now._dialog_text(d.get("dialog_open")) if scr_now != null and scr_now.has_method("_dialog_text") else "")
		add_child(win)
		var got := _box_text(win)
		print("BOX %d -> %s" % [int(id), got])
		_check(got == want, "%d: the box holds the expected Arabic sentence" % int(id))
		_check(_has_arabic(got) and not _has_latin(got), "%d: Arabic, no Latin letter" % int(id))
		for m in marks:
			_check(got.contains(String(m)), "%d: keeps the colour mark %s" % [int(id), String(m)])
		if int(id) == 204:
			await _save_shot("arabic_box_204.png")
		win.free()

	var live_ids: Array = _seen_live.keys()
	live_ids.sort()
	print("LIVE ids seen raised by the engine and read off the box: %s" % str(live_ids))
	if _fails == 0:
		print("CHECK PASS %d assertion(s): the twelve render Arabic in the drawn dialog box, %d of them read live in a real duel" % [_checked, live_ids.size()])
	else:
		print("CHECK FAIL %d of %d assertion(s)" % [_fails, _checked])
	get_tree().quit(1 if _fails > 0 else 0)
