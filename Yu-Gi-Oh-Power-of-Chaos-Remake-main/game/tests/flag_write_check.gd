extends SceneTree
## Gate: no effect file may write a flag dictionary directly, in either shape.
##
## A direct pflags(duel,p)[k] = v / zflags(duel,p,z)[k] = v write stays on the machine that made it, so the other
## client never learns the flag. That is the whole class of "online does this, offline doesn't" reports: the flag
## exists on one board and not the other. Effects must go through CustomDuelOps.set_pflag_net / set_zflag_net, which
## set locally and then send - legacy op 13/14 for the keys in NET_FLAG_KEYS, and op 23 carrying the key NAME so any
## flag travels without a whitelist entry.
##
## TWO SHAPES ARE CHECKED:
##   1. the write on one line: pflags(...)[k] = v, zflags(...)[k] = v.
##   2. the write through a local alias: var X = pflags(...) then X[k] = v, whatever X is called. This shape was
##      invisible to the first rule, and a lane correctly rewrote a direct write into it within hours of the gate
##      landing (fc9878d2, the Wiseman pass) with both gates staying silent. A gate that cannot see the shape most
##      of the code uses is the same defect as a rig that never mounted the field: it passes because it cannot look.
##
## WHAT IS STILL NOT COVERED: an alias that is not declared in the same function (passed in, stored on state, or
## built by a helper). That needs a type or data-flow analysis, not a line rule. A green here is a statement about
## these two shapes, never a promise that every flag reaches the peer.
##
## THE ONE EXEMPTION is the enforce pass: flags written in on_continuous_enforce are recomputed on BOTH clients from
## the replicated board state every frame, so there is nothing to replicate and a set_*_net call there would put a
## packet per zone per frame on the wire. The count of the writes it carries is printed, so it cannot grow quietly.
##
## DIRECT_ALLOWED is the same record for the one-line shape, and it exists because one write is local by
## design and says so in its own comment: duel_prims.gd f5422b0 writes summoned_by from the pending native
## intent, and a replayed move on the peer has no intent, so the peer must not name the replayer. Sending it
## would be a behaviour change with no arm behind it, so it is named here instead of routed. An entry that
## stops matching a write FAILS the gate, like the alias records do.
##
## ALIAS_ALLOWED is the record of the aliased writes that exist today, one entry per file/function/key, with the
## reason each one is not a bug. It is a record, not a hole: an entry that stops matching a write FAILS the gate,
## because a record that outlives the code it describes is the same lie as a gate that cannot fail.
##
## Run: godot --headless --path <game> --script res://tests/flag_write_check.gd
## Exit codes: 0 clean, 1 offenders listed, 2 the scan found no files (a gate that examined nothing must never
## look like a pass - that false green has already happened once in this project).
##
## This gate is a superset of tests/tools/check_flags.py: same scan root, same core file skipped, same allowed
## function, same direct-write shape, plus the alias shape. A python pass with a red here means the alias rule
## found something, never that the two disagree.

const SCAN_ROOT := "res://duel"
const CORE := "res://duel/core/custom_duel_ops.gd"

## Functions whose flag writes are derived and therefore local by design. Name them here, never by line number.
const LOCAL_BY_DESIGN := ["on_continuous_enforce"]

const RE_DIRECT := "(?:pflags|zflags)\\([^)]*\\)\\[\\s*\"([a-z0-9_]+)\"\\s*\\]\\s*="
const RE_ALIAS_DECL := "var\\s+([A-Za-z_]\\w*)\\s*(?::\\s*[A-Za-z_]\\w*\\s*)?:?=\\s*CustomDuelOps\\.(?:pflags|zflags)\\("
const RE_ALIAS_WRITE := "\\b%s\\[\\s*\"([a-z0-9_]+)\"\\s*\\]\\s*="
const RE_FUNC := "^\\s*(?:static\\s+)?func\\s+([A-Za-z0-9_]+)"

## Buckets: D = both machines derive it from replicated state; T = value is a turn number read locally, so the two
## machines can store different numbers and each is right for itself; C = counter incremented from an event on both
## sides; L = local latch between two hooks; W = the key is whitelisted, so op 13/14 would overwrite the peer.
## 17 writes, 16 entries: extra_atk_n is written twice in one function and one entry covers both. The Wiseman
## rewrite (fc9878d2) is NOT one of these - it is inside the enforce pass, which is exempt by function.
const DIRECT_ALLOWED: Array[Dictionary] = [
	{"file": "res://duel/core/duel_prims.gd", "func": "f5422b0", "key": "summoned_by", "why": "local by design, in the code's own words: a replayed move (net_apply_zone_move) has no pending intent, so it writes nothing and cannot name the replayer. Moving it needs an arm proving the peer should learn the source record; there is none"},
]

const ALIAS_ALLOWED: Array[Dictionary] = [
	{"file": "res://duel/core/custom_card_effects.gd", "func": "double_summon_refresh", "key": "double_summon_used", "why": "T - stamped with the local turn; this refresh runs when the hand menu is built on both engines (its own comment says so), so the peer writes it too"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "on_attack_declare", "key": "first_attacker_turn", "why": "T - stamped with the local turn at attack declare, an engine event both machines raise"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "on_attack_declare", "key": "first_attacker_idx", "why": "D - the attacking zone index is identical on both machines"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "on_attack_declare", "key": "blaze_cannon_gain_used", "why": "T - stamped with the local turn, gated on blaze_cannon_turn which both machines hold"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "on_battle_end", "key": "extra_atk_turn", "why": "T - stamped with the local turn at battle end, an engine event both machines raise"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "on_battle_end", "key": "extra_atk_n", "why": "C - reset and incremented per battle on both machines; a missed battle drifts it and nothing repairs it"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "on_battle_end", "key": "extra_atk_tgts", "why": "D - the array is rebuilt from the same battle record on both machines"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "on_battle_end", "key": "blaze_cannon_wipe_used", "why": "D - a once-per-turn latch set at the same battle end on both machines"},
	{"file": "res://duel/core/custom_card_effects.gd", "func": "_prepare_draw_phase", "key": "skip_draw_phases", "why": "W+C - both machines decrement once per Draw Phase under the prev_t/prev_ph guard, so the counters move in lockstep; a missed phase leaves one side skipping a draw it should not, and op 13/14's unconditional overwrite is the only repair the mechanism offers"},
	{"file": "res://duel/core/custom_effects_monsters_1.gd", "func": "on_damage_calc", "key": "indest_battle", "why": "T - the per-battle marker, not the persistent bool: battle_indestructible (custom_duel_ops.gd:2194) tests the int form against turn_number, and it is swept at battle end (monsters_2:2376) and end phase (monsters_2:3102)"},
	{"file": "res://duel/core/custom_effects_monsters_1.gd", "func": "on_damage_calc", "key": "mm2601_battle", "why": "T+L - the turn stamp that tells the battle-end sweep the int above is Maiden 2601's and must be cleared"},
	{"file": "res://duel/core/custom_effects_monsters_1.gd", "func": "on_standby_tick", "key": "lv5_direct_turn", "why": "D - a sentinel clear (999999) run on both machines; the value itself is set through set_zflag_net at monsters_1:2306"},
	{"file": "res://duel/core/custom_effects_monsters_1.gd", "func": "on_standby_tick", "key": "lv_bonus", "why": "W+C - incremented per Standby Phase on both machines; note monsters_1:2684 increments the same key through set_zflag_net, so the two idioms disagree"},
	{"file": "res://duel/core/custom_effects_monsters_2.gd", "func": "on_battle_end", "key": "dezard_kills", "why": "C - incremented per battle on both machines and read as >= 2 to allow the evolution, so a missed battle leaves one client unable to evolve"},
	{"file": "res://duel/core/custom_effects_monsters_2.gd", "func": "on_sent_to_gy", "key": "zolga_destroyed", "why": "L - cleared by the same hook that reads it; on_destroyed sets it through set_pflag_net. Sending the clear would be wrong in principle, not just useless"},
	{"file": "res://duel/core/custom_effects_spells.gd", "func": "resolve", "key": "double_summon_turn", "why": "T - stamped with the local turn; the resolution body runs on both machines because resolve_gate only decides whether owner_resolve is raised"},
]

var _re_direct := RegEx.new()
var _re_alias_decl := RegEx.new()
var _re_func := RegEx.new()

var _scanned := 0
var _offenders: Array[String] = []
var _exempt_direct_named := 0
var _direct_matched: Array[String] = []
var _exempt_direct := 0
var _exempt_alias := 0
var _alias_hits := 0
var _alias_matched: Array[String] = []


func _initialize() -> void:
	_re_direct.compile(RE_DIRECT)
	_re_alias_decl.compile(RE_ALIAS_DECL)
	_re_func.compile(RE_FUNC)

	var files: Array[String] = []
	_walk(SCAN_ROOT, files)
	if files.is_empty():
		printerr("flag_write_check: NO FILES under %s - refusing to report a pass" % SCAN_ROOT)
		quit(2)
		return

	for path in files:
		if path == CORE:
			continue
		_scan_file(path)

	# An allowlist entry that no longer matches a write is a stale record, and a stale record is a lie.
	for entry in DIRECT_ALLOWED:
		var dtag: String = "%s|%s|%s" % [entry["file"], entry["func"], entry["key"]]
		if not _direct_matched.has(dtag):
			_offenders.append("STALE DIRECT ALLOWLIST ENTRY (no such write any more, remove it): %s in %s()" % [entry["key"], entry["func"]])
	for entry in ALIAS_ALLOWED:
		var tag: String = "%s|%s|%s" % [entry["file"], entry["func"], entry["key"]]
		if not _alias_matched.has(tag):
			_offenders.append("STALE ALIAS ALLOWLIST ENTRY (no such write any more, remove it): %s in %s()" % [entry["key"], entry["func"]])

	print("flag_write_check: scanned %d .gd files under %s (%d outside the core)" % [_scanned + 1, SCAN_ROOT, _scanned])
	print("flag_write_check: %d writes inside %s (derived, local by design): %d direct, %d aliased" % [_exempt_direct + _exempt_alias, str(LOCAL_BY_DESIGN), _exempt_direct, _exempt_alias])
	print("flag_write_check: %d aliased writes matched against %d allowlist entries" % [_alias_hits, ALIAS_ALLOWED.size()])
	print("flag_write_check: %d direct write(s) exempted by name against %d entries" % [_exempt_direct_named, DIRECT_ALLOWED.size()])
	print("flag_write_check: %d offenders outside the op-23 path" % _offenders.size())
	for line in _offenders:
		print("  " + line)

	var mech := _check_mechanism()
	if _offenders.size() + mech > 0:
		printerr("FLAG WRITE CHECK FAIL: %d offender(s), %d mechanism problem(s)" % [_offenders.size(), mech])
		quit(1)
		return
	print("FLAG WRITE CHECK PASS: no flag write bypasses the op-23 path, in either shape")
	quit(0)


## Every .gd under res://duel, recursively. Same root as tests/tools/check_flags.py.
func _walk(path: String, out: Array[String]) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name.begins_with("."):
			name = d.get_next()
			continue
		var full := path.path_join(name)
		if d.current_is_dir():
			_walk(full, out)
		elif name.ends_with(".gd"):
			out.append(full)
		name = d.get_next()
	d.list_dir_end()


func _scan_file(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		printerr("flag_write_check: cannot read %s" % path)
		_offenders.append("%s: unreadable" % path)
		return
	var lines := f.get_as_text().split("\n")
	f.close()
	_scanned += 1
	for i in lines.size():
		var line := lines[i]
		var fn := _enclosing(lines, i)
		var direct := _re_direct.search(line)
		if direct != null:
			if LOCAL_BY_DESIGN.has(fn):
				_exempt_direct += 1
			elif _allowed_direct(path, fn, direct.get_string(1)):
				_exempt_direct_named += 1
			else:
				_offenders.append("%s:%d in %s()  %s" % [path, i + 1, fn, line.strip_edges()])
		var m := _re_alias_decl.search(line)
		if m != null:
			_scan_alias(path, lines, i, m.get_string(1), fn)


## Shape 2: var X = pflags/zflags(...) on line idx, then X["k"] = v anywhere later in the same function.
func _scan_alias(path: String, lines: PackedStringArray, idx: int, var_name: String, fn: String) -> void:
	var re_write := RegEx.new()
	re_write.compile(RE_ALIAS_WRITE % var_name)
	var end := _func_end(lines, idx)
	for k in range(idx + 1, end):
		var w := re_write.search(lines[k])
		if w == null:
			continue
		var key := w.get_string(1)
		_alias_hits += 1
		if LOCAL_BY_DESIGN.has(fn):
			_exempt_alias += 1
			continue
		var tag: String = "%s|%s|%s" % [path, fn, key]
		if _allowed(tag):
			_alias_matched.append(tag)
			continue
		_offenders.append("%s:%d in %s()  aliased write through %s: %s" % [path, k + 1, fn, var_name, lines[k].strip_edges()])


func _allowed_direct(path: String, fn: String, key: String) -> bool:
	var tag: String = "%s|%s|%s" % [path, fn, key]
	for entry in DIRECT_ALLOWED:
		if tag == "%s|%s|%s" % [entry["file"], entry["func"], entry["key"]]:
			_direct_matched.append(tag)
			return true
	return false


func _allowed(tag: String) -> bool:
	for entry in ALIAS_ALLOWED:
		if tag == "%s|%s|%s" % [entry["file"], entry["func"], entry["key"]]:
			return true
	return false


func _func_end(lines: PackedStringArray, idx: int) -> int:
	for k in range(idx + 1, lines.size()):
		if _re_func.search(lines[k]) != null:
			return k
	return lines.size()


func _enclosing(lines: PackedStringArray, idx: int) -> String:
	for i in range(idx, -1, -1):
		var m := _re_func.search(lines[i])
		if m != null:
			return m.get_string(1)
	return "?"


## The gate is only worth its exit code if the mechanism it protects is still there: both setters still send the
## name form, and the receiver still applies op 23. A tree where someone deleted the send would otherwise pass.
func _check_mechanism() -> int:
	var f := FileAccess.open(CORE, FileAccess.READ)
	if f == null:
		printerr("flag_write_check: cannot read %s" % CORE)
		return 1
	var src := f.get_as_text()
	f.close()
	var problems := 0
	var needed := {
		"static func set_zflag_net(": 1,
		"static func set_pflag_net(": 1,
		"_net_flag_send_name(duel": 2,
		"elif op == 23:": 1,
	}
	for needle in needed.keys():
		var want: int = int(needed[needle])
		var got := src.count(needle)
		if got < want:
			printerr("flag_write_check: MECHANISM %s appears %d time(s), expected at least %d" % [needle, got, want])
			problems += 1
	return problems
