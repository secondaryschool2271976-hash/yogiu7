extends SceneTree
## Gate: no effect file may write a flag dictionary directly, in the two shapes this rule can see from a line.
##
## A direct pflags(duel,p)[k] = v / zflags(duel,p,z)[k] = v write stays on the machine that made it, so the other
## client never learns the flag. That is the whole class of "online does this, offline doesn't" reports: the flag
## exists on one board and not the other. Effects must go through CustomDuelOps.set_pflag_net / set_zflag_net, which
## set locally and then send - legacy op 13/14 for the keys in NET_FLAG_KEYS, and op 23 carrying the key NAME so any
## flag travels without a whitelist entry.
##
## The one exemption is the enforce pass. Flags written in on_continuous_enforce are recomputed on BOTH clients, from
## the replicated board state, every frame: there is nothing to replicate, and a set_*_net call there would put a
## packet per zone per frame on the wire. Those functions are listed in LOCAL_BY_DESIGN below, and the count of the
## writes they carry is printed, so an exemption cannot grow quietly.
##
## This mirrors tests/tools/check_flags.py rule for rule, so the two gates cannot disagree: same scan root (res://duel),
## same core file skipped, same allowed functions, same two shapes. tests/ is outside the scan because the duel harness
## seeds flags on a local probe engine that has no peer, and build scripts drop tests/.
##
## WHAT THIS DOES NOT COVER: an aliased write - var pf = CustomDuelOps.pflags(duel, p) and then pf["key"] = v, or the
## same through any other local name that does not start with "zf". That is a data-flow shape, not a line shape, so a
## green here is not a promise that no write bypasses the send. Writes of that shape exist today (custom_card_effects,
## custom_effects_monsters_1/2, custom_effects_spells) and each one needs the derived-versus-resolution call before it
## is converted: derived ones stay local like the enforce pass, resolution ones must go through set_pflag_net.
##
## Run: godot --headless --path <game> --script res://tests/flag_write_check.gd
## Exit codes: 0 clean, 1 offenders listed, 2 the scan found no files (a gate that examined nothing must never
## look like a pass - that false green has already happened once in this project).

const SCAN_ROOT := "res://duel"
const CORE := "res://duel/core/custom_duel_ops.gd"

## Functions whose flag writes are derived and therefore local by design. Name them here, never by line number.
const LOCAL_BY_DESIGN := ["on_continuous_enforce"]

const RE_DIRECT := "(?:pflags|zflags)\\([^)]*\\)\\[\\s*\"[a-z0-9_]+\"\\s*\\]\\s*="
const RE_ALIAS := "\\bzf\\w*\\[\\s*\"[a-z0-9_]+\"\\s*\\]\\s*="
const RE_FUNC := "^\\s*(?:static\\s+)?func\\s+([A-Za-z0-9_]+)"

var _re_direct := RegEx.new()
var _re_alias := RegEx.new()
var _re_func := RegEx.new()

var _scanned := 0
var _offenders: Array[String] = []
var _exempt := 0


func _initialize() -> void:
	_re_direct.compile(RE_DIRECT)
	_re_alias.compile(RE_ALIAS)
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

	print("flag_write_check: scanned %d .gd files under %s (%d outside the core)" % [_scanned + 1, SCAN_ROOT, _scanned])
	print("flag_write_check: %d direct writes inside %s (derived, local by design)" % [_exempt, str(LOCAL_BY_DESIGN)])
	print("flag_write_check: %d direct flag writes outside %s" % [_offenders.size(), CORE.get_file()])
	for line in _offenders:
		print("  " + line)

	var mech := _check_mechanism()
	var bad: int = _offenders.size() + mech
	if bad > 0:
		printerr("FLAG WRITE CHECK FAIL: %d offender(s), %d mechanism problem(s)" % [_offenders.size(), mech])
		quit(1)
		return
	print("FLAG WRITE CHECK PASS: no flag write bypasses the op-23 path")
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
		var direct := _re_direct.search(line) != null
		var alias := _re_alias.search(line) != null
		if not direct and not alias:
			continue
		var fn := _enclosing(lines, i)
		if LOCAL_BY_DESIGN.has(fn):
			_exempt += 1
			continue
		_offenders.append("%s:%d in %s()  %s" % [path, i + 1, fn, line.strip_edges()])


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
