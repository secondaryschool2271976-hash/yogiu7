extends Node
## Real-UI driver (dev tool, tests/ is excluded from APK builds). Starts a Card Effect Test duel through the real
## Game.open_card_effect_test (normal_duel scene, real presentation) and plays a step list:
##   godot --path game res://tests/ui_driver/ui_driver.tscn -- --data=... --storage=... --ui=/abs/steps.json --shots=/abs/dir
## steps.json: {"game":"yugi","opts":{...open_card_effect_test opts...},"steps":[...]}
## steps: {"wait":frames} {"shot":"name"} {"click":[x,y]} {"rclick":[x,y]} {"move":[x,y]} {"key":"Enter"}
##        {"eval":"gd expression on duel d"} {"log":"text"} {"phase":n}
var _steps: Array = []
var _i := 0
var _wait := 0
var _shots := "/tmp/shots"
var _started := false
var _events_seen := 0
var _log_events := true
var _fails := 0   # any FAIL line below makes the exit code 1
var _unjudged := 0  # steps that let a dialog answer itself: NOT a pass (exit 1), and named in the log
var _dlg_prev := false  # dialog state at the previous frame, for the answered-itself detector
const KNOWN := ["wait", "shot", "waitfor", "log", "click", "rclick", "move", "key", "inengine", "eval", "expect", "unjudged", "wait_visual", "attack_hook", "press", "listbuttons", "phase", "core_summon"]
var Ops = CustomDuelOps
var Fx = CustomCardEffects
var PortFx = preload("res://scenes/duel/duel_portrait_effects.gd")


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_arg("ui")))
	if not parsed is Dictionary:
		printerr("UI: cannot read steps")
		get_tree().quit(2)
		return
	_shots = _arg("shots", "/tmp/shots")
	DirAccess.make_dir_recursive_absolute(_shots)
	var opts: Dictionary = parsed.get("opts", {})
	opts["game"] = parsed.get("game", "yugi")
	# An unknown id would be silently coerced to yugi by open_card_effect_test and every shot this
	# driver writes would be yugi. Refuse it instead of producing a plausible wrong run.
	if str(opts["game"]) not in Game.GAMES:
		printerr("!! ui_driver: unknown game id '%s' (known: %s); refusing to run" % [str(opts["game"]), str(Game.GAMES)])
		get_tree().quit(6)
		return
	_steps = parsed.get("steps", [])
	if parsed.has("lang"):
		Assets.set_language(str(parsed["lang"]))
	var boot := str(parsed.get("boot", ""))
	if boot.begins_with("duel:"):
		var dg := boot.substr(5)
		var dl: Array = parsed.get("deck_cards", [])
		if not dl.is_empty():
			var ids: Array = []
			for c in dl:
				ids.append(int(c))
			var res: Dictionary = SaveData.apply_ready_made_deck({"main": ids, "fusion": [], "side": []}, "rig", true)
			var after: Dictionary = SaveData.deck(dg)
			print("UI: deck for %s applied %d card(s), stored main=%d, result=%s" % [dg, ids.size(), int((after.get("main", []) as Array).size()), JSON.stringify(res)])
		Game.open_normal_duel(dg)
	else:
		Game.open_card_effect_test(opts)
	_started = true


func _duel() -> Object:
	var s: Node = Game._screen
	if s != null and "_duel" in s:
		return s._duel
	return null


func _screen() -> Node:
	return Game._screen


## The duel screen's visual layer is the only thing that knows a cutscene is playing. _visual_state() answers
## "busy" while it is, "clear" when it is not, and "absent" when there is no layer to ask - and active names
## what: {"kind":"summon","mode":"summon","card":21,"zone":0,"cmd":60,"frames":33,...}.
## There is deliberately no boolean wrapper here. A bool has to fold "absent" into false, and "no visual layer"
## is not "clear": that is the hole the three-state answer closes, and a wrapper reintroduces it silently.


## Three states, because "no visual layer" is not "clear": a wait_visual that treats an absent layer as clear passes
## green having observed nothing - the same shape as a cell that passes on its own starting state. "absent" is
## UNJUDGED and names the reason; only "clear" is a pass.
func _visual_state() -> String:
	var scr = _screen()
	if scr == null:
		return "absent"
	if not ("_visual" in scr):
		return "absent"
	var v = scr.get("_visual")
	if v == null or not v.has_method("busy"):
		return "absent"
	return "busy" if bool(v.call("busy")) else "clear"


func _visual_active() -> String:
	var scr = _screen()
	if scr == null or not ("_visual" in scr):
		return "(no visual layer)"
	var v = scr.get("_visual")
	if v == null:
		return "(no visual layer)"
	return str(v.get("active"))


## Punto del lienzo (800x600) -> pixeles de la ventana. El proyecto estira el lienzo al tamaño de la
## ventana (stretch canvas_items, aspect keep) y Input.parse_input_event trabaja en pixeles de
## ventana: un punto del lienzo usado tal cual cae corto en cualquier ventana que no sea 800x600, y
## el clic no llega a su objetivo.
func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos

func _process(_dt: float) -> void:
	if not _started:
		return
	var d := _duel()
	if d != null and _log_events and "events" in d:
		var evs: Array = d.events
		while _events_seen < evs.size():
			var e = evs[_events_seen]
			if e is Dictionary:
				print("UIEV #%d %s" % [_events_seen, str(e).substr(0, 200)])
			_events_seen += 1
	# A DIALOG THAT CLOSES WITHOUT BEING ANSWERED HAS BEEN ANSWERED FOR US. The engine's confirm prompts read a
	# dismissal (including a click that is not on one of their buttons) as No, and nothing else in the log says so:
	# the board comes back unchanged and the run reads as a pass. Detected as a frame-level transition, so it is
	# caught whether the close happened during a wait, a click or an idle frame.
	var _now_dlg: bool = _dlg_is_open()
	if _dlg_prev and not _now_dlg:
		var _cur: Dictionary = _steps[_i - 1] if _i >= 1 and _i - 1 < _steps.size() else {}
		if not (_cur.has("key") or _cur.has("press")):
			_unjudged += 1
			print("UI UNJUDGED: an open dialog closed during step %d without that step answering it (%s) - the engine reads that as No" % [_i - 1, str(_cur).substr(0, 140)])
	_dlg_prev = _now_dlg
	if _wait > 0:
		_wait -= 1
		return
	if _i >= _steps.size():
		print("UI: done, %d failed, %d unjudged" % [_fails, _unjudged])
		if _unjudged > 0:
			print("UI NOT A PASS: %d unjudged step(s), so this cell has no result - see the UI UNJUDGED lines above" % _unjudged)
		get_tree().quit(1 if (_fails > 0 or _unjudged > 0) else 0)
		return
	var st: Dictionary = _steps[_i]
	_i += 1
	var _dlg_before: bool = _dlg_is_open()
	# A STEP THAT CARRIES BOTH eval AND shot RUNS BOTH. The dispatch below is an if/elif chain, so "shot" matched
	# first and the eval never ran: a run's final board evals were dropped, the log showed only the picture, and the
	# cell read as a pass with no numbers in it.
	if st.has("eval") and st.has("shot"):
		_step_eval(st)
		_step_shot(st)
		return
	var known := false
	for k in KNOWN:
		known = known or st.has(k)
	if not known:
		_fails += 1
		print("UI FAIL unknown step (typo?): ", str(st))
	if st.has("wait"):
		_wait = int(st["wait"])
	elif st.has("shot"):
		_step_shot(st)
	elif st.has("waitfor"):
		# {"waitfor":"gd expr on d,s,e that must be true","max":frames}: re-queues itself until true or max frames passed.
		var ex2 := Expression.new()
		var ok2 := false
		if ex2.parse(str(st["waitfor"]), ["d", "s", "e"]) == OK:
			var r2 = ex2.execute([_duel(), _screen(), (_duel().engine if _duel() != null and "engine" in _duel() else _duel())], self)
			ok2 = (not ex2.has_execute_failed()) and bool(r2)
		var left: int = int(st.get("_left", st.get("max", 600)))
		if not ok2 and left > 0:
			st["_left"] = left - 1
			_i -= 1
		else:
			print("UI: waitfor ", "ok" if ok2 else "TIMEOUT", " ", str(st["waitfor"]))
			if not ok2:
				# A WAIT THAT EXPIRES IS NOT ALWAYS A CELL FAILURE. When the condition is "the engine is accepting
				# input" or "the hand has settled", an expiry means the cell had no result to measure - not that the
				# card is wrong. Declared with "unjudged": true the step reports that, names what it waited for and
				# what it found, and cannot read as a pass; without the flag a timeout is still a hard FAIL, so no
				# existing cell changes verdict.
				if bool(st.get("unjudged", false)):
					_unjudged += 1
					print("UI UNJUDGED step %d: waitfor expired after %d frames and the condition is still false: %s" % [_i - 1, int(st.get("max", 600)), str(st["waitfor"])])
				else:
					_fails += 1
					print("UI FAIL waitfor timed out: ", str(st["waitfor"]))
	elif st.has("wait_visual"):
		# {"wait_visual": maxframes} waits until the duel screen's visual layer is not busy. A summon or attack
		# cutscene refuses input while it plays, and a hover during it reads cursor_action 0 - which is exactly what
		# a card that cannot activate reads, so the board cannot tell "the engine was busy" from "the card refused".
		# A timeout is UNJUDGED and names what is still playing, because a cell that acted during a cutscene has no
		# result rather than a red.
		var vmax: int = int(st.get("max", st["wait_visual"]))
		var vleft: int = int(st.get("_vleft", vmax))
		var vst: String = _visual_state()
		if vst == "absent":
			# No visual layer at all: this run is not on a duel screen, so the gate observed nothing. Not a pass.
			_unjudged += 1
			print("UI UNJUDGED step %d: wait_visual found no visual layer (screen=%s), so nothing was observed - this is not a duel screen" % [_i - 1, str(_screen())])
		elif vst == "busy" and vleft > 0:
			st["_vleft"] = vleft - 1
			_i -= 1
		elif vst == "busy":
			_unjudged += 1
			print("UI UNJUDGED step %d: waited %d frames for the visual layer to clear and it is still busy with %s" % [_i - 1, vmax, _visual_active()])
		else:
			print("UI: visual clear after %d frame(s)" % (vmax - vleft))
	elif st.has("log"):
		print("UI: ", st["log"])
	elif st.has("click") or st.has("rclick") or st.has("move"):
		var key := "click" if st.has("click") else ("rclick" if st.has("rclick") else "move")
		var pos := Vector2(float(st[key][0]), float(st[key][1]))
		var at := _to_window(pos)
		print("CLICK canvas=", pos, " window=", at, " button=", key)
		var mm := InputEventMouseMotion.new()
		mm.position = at
		mm.global_position = at
		Input.parse_input_event(mm)
		if key != "move":
			var b := InputEventMouseButton.new()
			b.position = at
			b.global_position = at
			b.button_index = MOUSE_BUTTON_LEFT if key == "click" else MOUSE_BUTTON_RIGHT
			b.pressed = true
			Input.parse_input_event(b.duplicate())
			var b_up: InputEventMouseButton = b.duplicate()
			b_up.pressed = false
			get_tree().create_timer(0.15).timeout.connect(func() -> void: Input.parse_input_event(b_up))
	elif st.has("key"):
		var k := InputEventKey.new()
		k.keycode = OS.find_keycode_from_string(str(st["key"]))
		if k.keycode == 0:
			_fails += 1
			print("UI FAIL unknown key name (sent keycode 0): ", str(st["key"]))
		k.physical_keycode = k.keycode
		k.pressed = true
		Input.parse_input_event(k)
		var k2 := k.duplicate()
		k2.pressed = false
		get_tree().create_timer(0.15).timeout.connect(func() -> void: Input.parse_input_event(k2))
	elif st.has("press"):
		# {"press":"Button text"}: presses the visible Button with that exact text (the real picker button, not a harness answer).
		var hit := _find_button(get_tree().root, str(st["press"]))
		print("UI press ", str(st["press"]), " -> ", "found" if hit != null else "NOT FOUND")
		if hit != null:
			hit.emit_signal("pressed")
	elif st.has("listbuttons"):
		var names: Array = []
		_collect_buttons(get_tree().root, names)
		print("UI buttons: ", str(names))
	elif st.has("attack_hook"):
		# {"attack_hook":[p,z,opp,dz]}: the attack-declaration hook of the monster, run inside the next engine tick like the real battle code.
		var eng_a = _duel().engine if _duel() != null and "engine" in _duel() else _duel()
		var a: Array = st["attack_hook"]
		CustomDuelOps.after_queue(eng_a, func() -> void: CustomEffectsMonsters1.on_attack_declare(eng_a, int(a[0]), int(a[1]), int(a[2]), int(a[3])))
	elif st.has("core_summon"):
		# {"core_summon":[p, hand_i, action]}: a real Normal Summon through the port, the same call the UI makes after
		# the menu pick (harness core_hand_action): mask f570450, card action handler f53a400. action 0 = Normal Summon.
		var cs: Array = st["core_summon"]
		var cp := int(cs[0])
		var chi := int(cs[1])
		var cact := int(cs[2]) if cs.size() > 2 else 0
		var eng_s = _duel().engine if _duel() != null and "engine" in _duel() else _duel()
		var cidx := CustomDuelOps.pile_idx(eng_s, cp, 11, chi)
		eng_s.m.set_u8(0xa133f2, (eng_s.m.u8(0xa133f2) & ~0xe) | (2 << 1))
		var cmask: int = eng_s.f570450(cp, chi, cidx)
		eng_s.m.set_u32(0xa13408, (eng_s.m.u32(0xa13408) & ~0x3c) | (cact << 2))
		eng_s.m.set_u8(0xa1340f, (11 << 1) | (cp & 1))
		eng_s.m.set_u8(0xa13410, chi)
		eng_s.m.set_u16(0xa13404, cidx)
		eng_s.m.set_u8(0xa1340d, 0)
		var cret: int = eng_s.f53a400()
		print("UI core_summon p=%d hand_i=%d id=%d mask=0x%x ret=%d" % [cp, chi, CustomDuelOps.raw_id(eng_s, cidx), cmask, cret])
	elif st.has("inengine"):
		# Run a CustomDuelOps function inside the next engine tick (Joey clears engine.events at the start of every tick, so
		# events appended between ticks are lost; real card effects run inside the tick). args: "$e" = the engine.
		var eng_obj = _duel().engine if _duel() != null and "engine" in _duel() else _duel()
		var args: Array = []
		for a in st.get("args", []):
			args.append(eng_obj if str(a) == "$e" else a)
		var fn: String = str(st["inengine"])
		var cb := func() -> void:
			var r = Callable(CustomDuelOps, fn).callv(args)
			print("UI inengine ", fn, " -> ", str(r))
		CustomDuelOps.after_queue(eng_obj, cb)
	elif st.has("eval"):
		_step_eval(st)
	elif st.has("expect"):
		# {"expect":"gd expr on d,s,e"}: the step FAILS unless the expression runs and is true.
		var exx := Expression.new()
		var good := false
		if exx.parse(str(st["expect"]), ["d", "s", "e"]) == OK:
			var rx = exx.execute([_duel(), _screen(), (_duel().engine if _duel() != null and "engine" in _duel() else _duel())], self)
			good = (not exx.has_execute_failed()) and bool(rx)
		if not good:
			_fails += 1
		print("UI ", "PASS" if good else "FAIL", " expect: ", str(st["expect"]))


## True when a dialog is open on the duel. A confirm prompt (the tribute summon's "Do you wish to Summon?") is a
## dialog with buttons; the engine reads a dismissal, including a click that is not on one of its buttons, as No.
func _dlg_is_open() -> bool:
	var d = _duel()
	return d != null and ("dialog_open" in d) and not d.dialog_open.is_empty()


func _step_shot(st: Dictionary) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shots, str(st["shot"])]
	img.save_png(path)
	print("UI: shot ", path)


func _step_eval(st: Dictionary) -> void:
	var ex := Expression.new()
	if ex.parse(str(st["eval"]), ["d", "s", "e"]) == OK:
		var r = ex.execute([_duel(), _screen(), (_duel().engine if _duel() != null and "engine" in _duel() else _duel())], self)
		print("UI eval: ", str(st["eval"]), " -> ", str(r).substr(0, 400))
		if ex.has_execute_failed():
			_fails += 1
			print("UI FAIL eval failed at execute: ", str(st["eval"]))
	else:
		_fails += 1
		print("UI FAIL eval parse error: ", ex.get_error_text())


## A step that lets an OPEN dialog close without answering it has answered it for the cell: the engine's default is
## No, the board comes back unchanged and nothing else in the log says why. Called after every step.
func _check_dialog_answered_itself(st: Dictionary, was_open: bool) -> void:
	if not was_open or _dlg_is_open():
		return
	if st.has("key") or st.has("press"):
		return
	_unjudged += 1
	print("UI UNJUDGED step %d: a dialog was open and closed during this step, and the step did not answer it (%s) - the engine reads that as No" % [_i - 1, str(st).substr(0, 140)])


func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text and (n as Button).is_visible_in_tree():
		return n
	for c in n.get_children():
		var r := _find_button(c, text)
		if r != null:
			return r
	return null


func _collect_buttons(n: Node, out: Array) -> void:
	if n is Button and (n as Button).is_visible_in_tree() and (n as Button).text != "":
		out.append((n as Button).text)
	for c in n.get_children():
		_collect_buttons(c, out)


## Test helper for expect/eval steps: number of Labels under root whose text contains needle (case-insensitive).
func count_labels(root: Node, needle: String) -> int:
	var n := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		if x is Label and (x as Label).text.to_lower().contains(needle.to_lower()):
			n += 1
		for c in x.get_children():
			stack.append(c)
	return n

# --- probe helpers (measurement rig only, no product code) ---
var _ptr_cache: Node = null
var _probe: Dictionary = {}

func _ptr_node(root: Node) -> Node:
	for c in root.get_children():
		if c.has_method("_response_selection"):
			return c
	return null

func probe(s: Node) -> Dictionary:
	if _ptr_cache == null or not is_instance_valid(_ptr_cache):
		_ptr_cache = _ptr_node(s.get_tree().root)
	var r: Dictionary = {}
	if _ptr_cache != null:
		var sp: String = ""
		var scr = _ptr_cache.get_script()
		if scr != null: sp = str(scr.resource_path)
		r["ptr"] = sp
		r["rs"] = bool(_ptr_cache._response_selection(s))
	else:
		r["ptr"] = "<none>"
		r["rs"] = null
	r["wp"] = bool(s._waiting_for_player())
	if s.get("_duel") != null:
		r["running"] = bool(s._duel.is_running())
		r["dialog"] = s._duel.dialog_open.size()
		r["list"] = s._duel.list_open.size()
	return r

func probe_tick(s: Node) -> bool:
	_probe = probe(s)
	return bool(_probe.get("wp", false))

func probe_dump(s: Node) -> String:
	_probe = probe(s)
	return "PROBE " + JSON.stringify(_probe)

var _tap_at: Vector2 = Vector2.ZERO

func tap_hand(s: Node, i: int, count: int) -> String:
	var p: Vector2 = s._visual.hand(0, i, count)
	var hit: Dictionary = s._hit_card(p)
	_tap_at = _to_window(p)
	var ra = null
	var acts = null
	if _ptr_cache != null and is_instance_valid(_ptr_cache):
		ra = bool(_ptr_cache._has_right_action(p))
		var ex: Array = _ptr_cache._extract_actions(s._duel)
		acts = ex.size()
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = _tap_at
	get_viewport().push_input(touch)
	var during := probe(s)
	_probe = during
	var mask := -1
	var cname := ""
	var ctype := ""
	if s.get("_duel") != null:
		mask = int(s._duel.m.u16(0xa1340a))
		var cid: int = int(hit.get("id", 0))
		cname = str(CardDB.card_name(cid)) if CardDB.has_method("card_name") else ""
		var cr = CardDB.card(cid) if CardDB.has_method("card") else null
		if cr != null and cr is Dictionary:
			ctype = str(cr.get("type", cr.get("kind", "")))
	return "TAP_PRESS hand=%d count=%d card=%s type=%s mask=0x%x canvas=%s hit=%s right_action=%s actions=%s state=%s" % [i, count, cname, ctype, mask, str(p), JSON.stringify(hit), str(ra), str(acts), JSON.stringify(during)]

func tap_release() -> String:
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = _tap_at
	get_viewport().push_input(up)
	return "TAP_RELEASE at " + str(_tap_at)

func hand_scan(s: Node) -> String:
	if not _visual_ready(s):
		return "SCAN no visual layer yet"
	if _ptr_cache == null or not is_instance_valid(_ptr_cache):
		_ptr_cache = _ptr_node(s.get_tree().root)
	var out: Array = []
	var mask := -1
	var cur := -1
	if s.get("_duel") != null:
		mask = int(s._duel.m.u16(0xa1340a))
		cur = int(s._duel.cursor_action)
	out.append("mask=0x%x" % mask)
	out.append("cursor_action=%d" % cur)
	out.append("wp=%s" % str(s._waiting_for_player()))
	if _ptr_cache != null:
		out.append("rs=%s" % str(_ptr_cache._response_selection(s)))
		out.append("ptr=%s" % str(_ptr_cache.get_script().resource_path))
	else:
		out.append("ptr=<none>")
	var acts := -1
	if _ptr_cache != null and s.get("_duel") != null:
		acts = (_ptr_cache._extract_actions(s._duel) as Array).size()
	out.append("actions=%d" % acts)
	var keys: Array = []
	for k in s._visual.hand_positions.keys():
		if int(k) / 256 == 0:
			keys.append(int(k))
	keys.sort()
	for k in keys:
		var p: Vector2 = s._visual.hand_positions[k]
		var hit: Dictionary = s._hit_card(p)
		var ra = null
		if _ptr_cache != null:
			ra = bool(_ptr_cache._has_right_action(p))
		out.append("h%d=%s ra=%s" % [int(k) % 256, (("id%d" % int(hit.get("id", 0))) if not hit.is_empty() else "no-hit"), str(ra)])
	return "SCAN " + " ".join(out)

var _mask_max := 0
var _mask_frames := 0
var _mask_hits := 0

func mask_tick(s: Node) -> bool:
	var mask := 0
	if s.get("_duel") != null:
		mask = int(s._duel.m.u16(0xa1340a))
	_mask_frames += 1
	if mask > _mask_max:
		_mask_max = mask
	if mask != 0:
		_mask_hits += 1
		return true
	return false

func mask_report() -> String:
	return "MASKWATCH frames=%d hits=%d max=0x%x" % [_mask_frames, _mask_hits, _mask_max]

func _visual_ready(s: Node) -> bool:
	return s != null and s.get("_visual") != null

func hover_hand(s: Node, i: int) -> String:
	if not _visual_ready(s):
		return "HOVER no visual layer yet"
	var keys: Array = []
	for k in s._visual.hand_positions.keys():
		if int(k) / 256 == 0:
			keys.append(int(k))
	keys.sort()
	if i >= keys.size():
		return "HOVER no hand slot %d" % i
	var p: Vector2 = s._visual.hand_positions[keys[i]]
	var at := _to_window(p)
	var mm := InputEventMouseMotion.new()
	mm.position = at
	mm.global_position = at
	get_viewport().push_input(mm)
	return "HOVER slot=%d canvas=%s hit=%s" % [i, str(p), JSON.stringify(s._hit_card(p))]

var _hovered := false

## Rueda del raton sobre un punto del lienzo: es la interaccion que usa cualquiera con raton.
func wheel_at(x: float, y: float, dir: int) -> String:
	var at := _to_window(Vector2(x, y))
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv)
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_WHEEL_DOWN if dir > 0 else MOUSE_BUTTON_WHEEL_UP
	b.pressed = true
	b.position = at
	b.global_position = at
	get_viewport().push_input(b)
	var r := InputEventMouseButton.new()
	r.button_index = b.button_index
	r.pressed = false
	r.position = at
	r.global_position = at
	get_viewport().push_input(r)
	return "WHEEL %s at %s" % ["down" if dir > 0 else "up", str(at)]


func hover_once(s: Node) -> bool:
	if _hovered:
		return true
	_hovered = true
	print("UI: ", hover_hand(s, 0))
	return true

func press_hand(s: Node, i: int) -> String:
	if not _visual_ready(s):
		return "PRESS no visual layer yet"
	var keys: Array = []
	for k in s._visual.hand_positions.keys():
		if int(k) / 256 == 0:
			keys.append(int(k))
	keys.sort()
	if i >= keys.size():
		return "PRESS no hand slot %d" % i
	var p: Vector2 = s._visual.hand_positions[keys[i]]
	var at := _to_window(p)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = at
	get_viewport().push_input(t)
	var st := hand_scan(s)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = at
	get_viewport().push_input(up)
	return "PRESS slot=%d hit=%s | at_press %s" % [i, JSON.stringify(s._hit_card(p)), st]

## Pulsa una zona del campo como lo haria un dedo: movimiento, toque, y el estado del motor en ese instante.
## Existe para la secuencia de sacrificios, que es una pulsacion sobre monstruos y no un boton.
## A point from DuelGeometry is ALREADY in the space the renderer draws in, and it must not be
## scaled again. Measured 2026-12-11 on a 1000x700 window: the card's own hit rect is
## P(333,327) S(72,50), centre (369,352), and DuelGeometry.zone(0,0) returns (369,352) - the same
## numbers. Passing it through _to_window multiplied by the canvas scale (x1.25, y1.1667) and aimed
## (461.25,410.67), 92 px right and 58 px below a 72x50 card: a press that hit-tests the card and
## then clicks a different part of the board. Render space passes through; only a point a step file
## writes in canvas coordinates goes through _to_window.
func _render_to_window(pos: Vector2) -> Vector2:
	return pos


func press_zone(s: Node, p: int, z: int) -> String:
	if not _visual_ready(s):
		return "PRESSZONE no visual layer yet"
	var pos: Vector2 = DuelGeometry.zone(p, z)
	var at := _render_to_window(pos)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = at
	get_viewport().push_input(t)
	var st := "state=%d a13408=0x%x dlg=%d" % [s._duel.m.u8(0xa1340d), s._duel.m.u32(0xa13408), s._duel.dialog_open.size()]
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = at
	get_viewport().push_input(up)
	return "PRESSZONE p%d z%d at=%s hit=%s | %s" % [p, z, str(at), JSON.stringify(s._hit_card(pos)), st]

## Solo movimiento sobre una zona: para leer el panel de detalle de lo que hay en el campo.
func hover_zone(s: Node, p: int, z: int) -> String:
	if not _visual_ready(s):
		return "HOVERZONE no visual layer yet"
	var pos: Vector2 = DuelGeometry.zone(p, z)
	var at := _render_to_window(pos)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv)
	return "HOVERZONE p%d z%d at=%s hit=%s" % [p, z, str(at), JSON.stringify(s._hit_card(pos))]

var _scan_slot := -1
var _scan_state := 0
var _scan_wait := 0
var _scan_result := ""

func act_scan(s: Node) -> bool:
	if _scan_result != "":
		return true
	if _scan_state == 0:
		_scan_slot += 1
		if _scan_slot > 5:
			_scan_result = "ACTSCAN none: no hand slot offers Activate"
			return true
		print("UI: ", hover_hand(s, _scan_slot))
		_scan_state = 1
		_scan_wait = 0
		return false
	if _scan_state == 1:
		_scan_wait += 1
		if _scan_wait < 10:
			return false
		print("UI: ", press_hand(s, _scan_slot))
		_scan_state = 2
		_scan_wait = 0
		return false
	_scan_wait += 1
	if _scan_wait < 25:
		return false
	if _find_button(get_tree().root, "Activate") != null:
		_scan_result = "ACTSCAN slot=%d offers Activate (left open)" % _scan_slot
		return true
	var c := _find_button(get_tree().root, "✕ Cancel")
	if c != null:
		c.emit_signal("pressed")
	_scan_state = 0
	return false

func act_report() -> String:
	return _scan_result

func detail_probe(s: Node) -> String:
	var pid := int(s.get("_preview_card_id"))
	var c1: Dictionary = CardDB.by_id(pid)
	var t1 := CardDB.text(c1, "descriptions")
	var c2: Dictionary = CardDB.by_index(pid) if CardDB.has_method("by_index") else {}
	var t2 := CardDB.text(c2, "descriptions") if not c2.is_empty() else ""
	return "DETAIL preview_id=%d by_id internal=%s db_len=%d | by_index internal=%s db_len=%d | label_len=%d" % [pid, str(c1.get("internal_id")), t1.length(), str(c2.get("internal_id")), t2.length(), s._description.text.length()]
func detail_geom(s: Node) -> String:
	var d: RichTextLabel = s._description
	var sc: ScrollContainer = d.get_parent()
	var bar := sc.get_v_scroll_bar()
	var st: Label = s._detail_stats
	var sg: Rect2 = sc.get_global_rect()
	var dg: Rect2 = d.get_global_rect()
	var tg: Rect2 = st.get_global_rect()
	var col := Rect2()
	for ch in s.get_children():
		var ia = ch.get("_input_area")
		if ia is Control:
			col = Rect2(ia.get_global_position(), ia.size)
	var maximum := int(bar.max_value - bar.page)
	return "DETAIL_GEOM lang=%s view=%s scroll=%s label=%s lines=%d bar_max=%.1f page=%.1f value=%.1f range=%d stats=%s stats_text='%s' column=%s column_bottom=%.1f gap_label_to_stats=%.1f text_bottom=%.1f stats_min=%s column_active=%s clip=%s" % [
		str(Assets.lang), str(s.get_viewport().get_visible_rect().size), str(sg), str(dg), d.get_line_count(),
		bar.max_value, bar.page, bar.value, maximum, str(tg), st.text, str(col), col.position.y + col.size.y,
		tg.position.y - (sg.position.y + sg.size.y), dg.position.y + dg.size.y, str(st.get_combined_minimum_size()), str(maximum > 0), str(sc.clip_contents)]


func detail_scroll_to(s: Node, v: int) -> String:
	var d: RichTextLabel = s._description
	var sc: ScrollContainer = d.get_parent()
	sc.get_v_scroll_bar().value = v
	sc.scroll_vertical = v
	return detail_geom(s)


## PROBE (added by the FLIP lane, tests only): put a card straight into a monster zone the way
## public_view_feed_probe.gd does, because opts.field_p/field_o did not land on 1.4.9 - the board
## stayed empty and the AI summoned its own monster instead.
func zz_place(p: int, z: int, cid: int, faceup: bool) -> String:
	var d = _duel()
	if d == null:
		return "ZZPLACE no duel"
	var idx: int = d.cards.index_of(cid)
	if idx <= 0:
		return "ZZPLACE no index for %d" % cid
	var m = d.m
	m.set_u16(DuelMem.zone(p, z), idx)
	m.set_u16(DuelMem.zone(p, z) + PublicView.ZONE_FLAGS, 2 if faceup else 0)
	return "ZZPLACE p%d z%d id=%d idx=%d up=%s zone_id_now=%d" % [p, z, cid, idx, str(faceup), CustomDuelOps.zone_id(d, p, z)]

func zz_click(x: float, y: float) -> String:
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(x, y)
	mm.global_position = mm.position
	Input.parse_input_event(mm)
	var b := InputEventMouseButton.new()
	b.position = Vector2(x, y)
	b.global_position = b.position
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	Input.parse_input_event(b.duplicate())
	var up: InputEventMouseButton = b.duplicate()
	up.pressed = false
	get_tree().create_timer(0.12).timeout.connect(func() -> void: Input.parse_input_event(up))
	return "ZZCLICK window=(%s,%s)" % [str(x), str(y)]

func zz_touch(x: float, y: float) -> String:
	var d = _duel()
	var at := Vector2(x, y)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = at
	get_viewport().push_input(t)
	var st := "mask=0x%x state=%d dlg=%d" % [d.m.u32(0xa13408), d.m.u8(0xa1340d), d.dialog_open.size()]
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = at
	get_viewport().push_input(up)
	return "ZZTOUCH at=(%s,%s) %s" % [str(x), str(y), st]

func zz_where(s: Node) -> String:
	var d = s._duel
	if d == null:
		return "ZZWHERE no duel"
	var turn_p: int = d.m.u16(0xa133f2) & 1
	var phase_bits: int = (d.m.u16(0xa133f2) >> 1) & 7
	var state: int = d.m.u8(0xa133f4)
	var waiting := false
	if s.has_method("_waiting_for_player"):
		waiting = bool(s.call("_waiting_for_player"))
	var can_act: int = CustomDuelOps.zone_id(d, 0, 0)
	var mask: int = d.m.u32(0xa13408)
	return "ZZWHERE turn_p=%d phase_bits=%d state=%d waiting_for_player=%s mask=0x%x card_in_z0=%d dlg=%d" % [
		turn_p, phase_bits, state, str(waiting), mask, can_act, d.dialog_open.size()]

func zz_phase(s: Node, ph: int) -> String:
	var d = s._duel
	if d == null:
		return "ZZPHASE no duel"
	var v: int = d.m.u16(0xa133f2)
	d.m.set_u16(0xa133f2, (v & ~0xe) | ((ph & 7) << 1))
	return "ZZPHASE wrote phase=%d (was bits=%d now bits=%d)" % [ph, (v >> 1) & 7, (d.m.u16(0xa133f2) >> 1) & 7]
