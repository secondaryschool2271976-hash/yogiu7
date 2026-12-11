extends SceneTree
## Gate: a player byte off the wire must be CONVERTED before it indexes memory.
##
## THE SEAT MODEL (duel_port_f.gd:1960): each machine is player 0 in its own memory, and the
## boundary handlers invert the player bytes on the way in. So a player byte that arrives in a packet
## is the SENDER's numbering, and the receiving machine must either invert it (Core, mirrored) or read
## it absolutely (Joey, which carries its own net_local_player). A handler that decodes byte 3 or byte
## 6 and then indexes memory with it, without one of those, reads the peer's seat as its own. The
## symptom is not a crash: it is a card that works on one client and not the other.
##
## THE CONVERSION, and this is the line a new handler should copy:
##     var p: int = packet.decode_u8(3) if joey else 1 - packet.decode_u8(3)
## or ask net_remote_owner(duel, p) when the question is "is this the peer". Nothing centralises it
## today, which is why this gate exists: the idiom is copied per handler, so one handler written
## without it is invisible.
##
## THE EXAMPLE THIS GATE IS WRITTEN AROUND: _net_ctrl_defer (custom_duel_ops.gd:6243-6256) reads byte
## 6 raw and is correct only because it returns immediately unless the duel is Joey. Correct by
## GUARD, not by construction - and a guard is exactly what a copy of that code will leave out.
##
## WHY THE GATE IS SCOPED BY PACKET KIND, and this is the whole reason it is not a byte-index rule:
## byte 3 is a PLAYER in the 0xf0c2 move family and a CARD COUNT in the 0xf0c3 deck-order family
## (custom_duel_ops.gd:6573 decodes it as `n` two lines below a converted `p`). A rule that flags every
## decode of byte 3 fires on working code, and a check that fires on working code teaches people to
## ignore it. So the layouts are written down here and the check reads them.
##
## WHAT THIS GATE CANNOT SEE, stated so a green is not read as a promise: it is a line-and-scope rule,
## not data flow. The hand request/response family converts in another function (net_hand_tick,
## :6660), and a byte stored in a dictionary and read back later is invisible here; both are named in
## NAMED_CROSS_FUNCTION rather than silently trusted. It also cannot tell whether the inversion is the
## RIGHT one for a given packet - only that one happened.
##
## Run: godot --headless --path <game> --script res://tests/net_seat_check.gd
## Exit codes: 0 clean, 1 offenders listed, 2 the scan found no files.

const SCAN_DIR := "res://duel"
const MEMORY_TOKENS := ["zone(", "zone_idx(", "zone_id(", "pile_count(", "pile_idx(", "pile_addr(",
	"pl(", "raw_id(", "m.u8(", "m.u16(", "m.u32(", "memory_zone("]

## Which byte carries a PLAYER in each packet family. Offsets not listed are not players and are never
## flagged. The 0xf0c2 move family writes the player at 3 and 6 (net_rep_send_move); the 0xf0c3
## deck-order family writes it at 2 and puts the card count at 3.
const PLAYER_OFFSETS := {
	"NET_MOVE_KIND": [3, 6],
	"NET_ORDER_KIND": [2],
	"NET_HANDREQ_KIND": [2],
}

## Decodes that are converted somewhere this line rule cannot follow, with where.
const NAMED_CROSS_FUNCTION: Array[Dictionary] = [
	{"file": "res://duel/core/custom_duel_ops.gd", "func": "net_hand_receive", "why": "stores the raw player byte in net_hand_req_in; the conversion happens in net_hand_tick (:6660, `if joey else 1 - rq[\"p\"]`) before it indexes anything"},
]

## Functions that read a player byte raw and are correct anyway, each with the reason it is safe.
## An entry that stops matching a decode FAILS the gate, so a record cannot outlive the code.
const NAMED_ABSOLUTE: Array[Dictionary] = [
	{"file": "res://duel/core/custom_duel_ops.gd", "func": "_net_ctrl_defer", "why": "returns immediately unless the duel is Joey (custom_duel_ops.gd:6247), and Joey player bytes are absolute, so the raw read is correct by guard"},
]

const RE_FUNC := "^\\s*(?:static\\s+)?func\\s+([A-Za-z0-9_]+)"
const RE_DECODE := "decode_u8\\((3|6)\\)"
const RE_ASSIGN := "var\\s+([A-Za-z_][A-Za-z0-9_]*)[^=]*=\\s*(?:packet\\.)?decode_u8\\((?:3|6)\\)"
const RE_CONVERTED := "if\\s+joey\\s+else\\s+1\\s*-|1\\s*-\\s*(?:packet\\.)?decode_u8\\("
const RE_KIND := "kind\\s*==\\s*(NET_[A-Z_]+_KIND)"

var _re_func := RegEx.new()
var _re_decode := RegEx.new()
var _re_assign := RegEx.new()
var _re_converted := RegEx.new()
var _re_kind := RegEx.new()
var _offenders: Array[String] = []
var _scanned := 0
var _decodes := 0
var _converted := 0
var _named_hits: Array[String] = []

func _init() -> void:
	_re_func.compile(RE_FUNC)
	_re_decode.compile(RE_DECODE)
	_re_assign.compile(RE_ASSIGN)
	_re_converted.compile(RE_CONVERTED)
	_re_kind.compile(RE_KIND)
	_scan_dir(SCAN_DIR)
	var mech := _check_mechanism()
	for entry in NAMED_ABSOLUTE:
		var tag: String = "%s|%s" % [entry["file"], entry["func"]]
		if not _named_hits.has(tag):
			_offenders.append("STALE NAMED-ABSOLUTE ENTRY (no raw player decode there any more, remove it): %s in %s()" % [entry["file"], entry["func"]])
	for entry in NAMED_CROSS_FUNCTION:
		var ctag: String = "%s|%s" % [entry["file"], entry["func"]]
		if not _named_hits.has(ctag):
			_offenders.append("STALE CROSS-FUNCTION ENTRY (no raw player decode there any more, remove it): %s in %s()" % [entry["file"], entry["func"]])
	print("net_seat_check: scanned %d .gd files under %s" % [_scanned, SCAN_DIR])
	print("net_seat_check: %d decode(s) of byte 3/6, %d already converted, %d exempted by name" % [_decodes, _converted, _named_hits.size()])
	print("net_seat_check: %d offender(s)" % _offenders.size())
	for line in _offenders:
		print("  " + line)
	if _scanned == 0:
		printerr("NET SEAT CHECK FAIL: scanned nothing, a gate that examined nothing must never look like a pass")
		quit(2)
		return
	if _offenders.size() + mech > 0:
		printerr("NET SEAT CHECK FAIL: %d offender(s), %d mechanism problem(s)" % [_offenders.size(), mech])
		quit(1)
		return
	print("NET SEAT CHECK PASS: every wire player byte is converted before it indexes memory, in the shapes this gate can see")
	quit(0)

## The gate is only worth its exit code if the conversion still exists somewhere: a tree where every
## handler was rewritten to the absolute read would pass this gate while breaking Core.
func _check_mechanism() -> int:
	var problems := 0
	var seen_conversion := 0
	var seen_helper := 0
	for path in _files(SCAN_DIR):
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null: continue
		var text := f.get_as_text()
		f.close()
		if _re_converted.search(text) != null: seen_conversion += 1
		if text.find("net_remote_owner(") >= 0: seen_helper += 1
	if seen_conversion == 0:
		printerr("net_seat_check: MECHANISM no `if joey else 1 - decode_u8(...)` conversion found anywhere")
		problems += 1
	if seen_helper == 0:
		printerr("net_seat_check: MECHANISM net_remote_owner( is called nowhere")
		problems += 1
	return problems

func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null: return out
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		var full := dir.path_join(name)
		if d.current_is_dir():
			if not name.begins_with("."):
				out.append_array(_files(full))
		elif name.ends_with(".gd"):
			out.append(full)
		name = d.get_next()
	d.list_dir_end()
	return out

func _scan_dir(dir: String) -> void:
	for path in _files(dir):
		_scan_file(path)

func _scan_file(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_offenders.append("%s: unreadable" % path)
		return
	var lines := f.get_as_text().split("\n")
	f.close()
	_scanned += 1
	var current_kind := ""
	for i in lines.size():
		var line: String = lines[i]
		var km := _re_kind.search(line)
		if km != null:
			current_kind = km.get_string(1)
		var dm := _re_decode.search(line)
		if dm == null:
			continue
		var offset := int(dm.get_string(1))
		var fn := _enclosing(lines, i)
		# A named function is a record that covers every decode inside it, whatever the offset: the
		# record says the read is safe and says why, and an entry that stops matching fails the gate.
		if _named(path, fn) or _named_cross(path, fn):
			_named_hits.append("%s|%s" % [path, fn])
			continue
		if not _is_player_offset(current_kind, offset):
			continue
		_decodes += 1
		if _re_converted.search(line) != null:
			_converted += 1
			continue
		var m := _re_assign.search(line)
		if m == null:
			_offenders.append("%s:%d in %s()  player byte %d decoded without a conversion: %s" % [path, i + 1, fn, offset, line.strip_edges()])
			continue
		_offenders.append("%s:%d in %s()  player byte %d decoded raw into %s: %s" % [path, i + 1, fn, offset, m.get_string(1), line.strip_edges()])

func _is_player_offset(kind: String, offset: int) -> bool:
	if not PLAYER_OFFSETS.has(kind):
		return false
	var offs: Array = PLAYER_OFFSETS[kind]
	return offs.has(offset)

func _named_cross(path: String, fn: String) -> bool:
	for entry in NAMED_CROSS_FUNCTION:
		if path == String(entry["file"]) and fn == String(entry["func"]):
			return true
	return false

func _named(path: String, fn: String) -> bool:
	for entry in NAMED_ABSOLUTE:
		if path == String(entry["file"]) and fn == String(entry["func"]):
			return true
	return false

## True when `var_name` is used in a memory-index call anywhere later in the same function.
func _used_for_memory(lines: PackedStringArray, idx: int, var_name: String, fn: String) -> bool:
	var end := _func_end(lines, idx)
	for k in range(idx, end):
		var line: String = lines[k]
		if line.find(var_name) < 0:
			continue
		for token in MEMORY_TOKENS:
			if line.find(token) >= 0:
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
