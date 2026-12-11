extends SceneTree
## Proof cell for the widened card index ceiling (2026-12-09): a row ABOVE 2047 is legal, and its
## ATK/DEF/level/attribute read back through prop().
##
## Why this is not a duel cell: proving it through the pool would mean shipping a row at index 3000, which is
## a real card slot. This proves the three things the ceiling decides, on a loaded table, without touching
## the pool file:
##   1. row_index_refusal() accepts index 3000. With the old MAX_INDEX 0x7fe it refused it and the row never
##      reached the table at all - that is the silent drop the widening removes.
##   2. prop(3000) returns the word the merge would have written there. With the old eleven-bit mask it
##      returned props[3000 & 0x7ff] = props[952], a different card's stats, with no error anywhere.
##   3. The four fields a player sees decode correctly out of that word.
##   4. The control: an index the twelve-bit mask cannot carry is refused by the ceiling, so no legal row can
##      reach a value that would read another slot.
##
## Run: godot --headless --path <game> --script res://tests/index_ceiling_proof_test.gd -- <data_dir>
## Exit 0 = the ceiling carries a row above 2047; 1 = it does not.

var _failures := 0
const PROOF_INDEX := 3000
const PROOF_ATK := 2500
const PROOF_DEF := 2100
const PROOF_LEVEL := 8
const PROOF_ATTR := 1


func _fail(why: String) -> void:
	_failures += 1
	printerr("  !! " + why)


func _init() -> void:
	var data_dir := "/home/sandbox/data2"
	for a in OS.get_cmdline_user_args():
		if not str(a).begins_with("--"):
			data_dir = str(a)
	var tables := CardTables.new()
	if not tables.load_from(data_dir):
		_fail("CardTables.load_from(%s) failed: the proof needs a real table" % data_dir)
		printerr("CEILING PROOF FAILED: no table")
		quit(1)
		return
	print("  table loaded: %d slots" % tables.ids.size())

	# 1. The ceiling accepts the row.
	var why := CardTables.row_index_refusal(3900, PROOF_INDEX)
	if why != "":
		_fail("index %d was REFUSED, so no row above 2047 can exist: %s" % [PROOF_INDEX, why])
	else:
		print("  accepted index %d" % PROOF_INDEX)

	# 2. What _merge_extra_cards does with such a row: grow the arrays to it and write its prop word. The
	#    growth is gated on idx <= MAX_INDEX, which is the same gate step 1 proves.
	if tables.props.size() < PROOF_INDEX + 1:
		tables.props.resize(PROOF_INDEX + 1)
	var word := int(PROOF_DEF / 10) | (int(PROOF_ATK / 10) << 9) | (17 << 20) | (PROOF_LEVEL << 25) | (PROOF_ATTR << 29)
	tables.props[PROOF_INDEX] = word
	var back: int = tables.prop(PROOF_INDEX)
	if back != word:
		_fail("prop(%d) returned 0x%x, not the word written there (0x%x): the index mask does not carry twelve bits" % [PROOF_INDEX, back, word])
	else:
		print("  prop(%d) = 0x%x" % [PROOF_INDEX, back])

	# 3. The four fields decode. If the mask truncated, these would be another card's stats.
	var atk: int = ((back >> 9) & 0x1ff) * 10
	var dfn: int = (back & 0x1ff) * 10
	var lvl: int = (back >> 25) & 0x0f
	var attr: int = (back >> 29) & 0x07
	if atk != PROOF_ATK:
		_fail("ATK read back %d, expected %d" % [atk, PROOF_ATK])
	if dfn != PROOF_DEF:
		_fail("DEF read back %d, expected %d" % [dfn, PROOF_DEF])
	if lvl != PROOF_LEVEL:
		_fail("level read back %d, expected %d" % [lvl, PROOF_LEVEL])
	if attr != PROOF_ATTR:
		_fail("attribute read back %d, expected %d" % [attr, PROOF_ATTR])
	print("  decoded ATK %d DEF %d level %d attr %d" % [atk, dfn, lvl, attr])

	# 4. Control: 0x1000 is one past the mask, and the ceiling refuses it. If it were accepted, prop() would
	#    mask it to 0 and answer with slot 0's stats - the silent wrong-ATK read this ceiling exists to stop.
	if CardTables.row_index_refusal(3900, 0x1000) == "":
		_fail("index 0x1000 was ACCEPTED by the ceiling, but the twelve-bit mask reads it as slot 0")
	if tables.props.size() < 0x1001:
		tables.props.resize(0x1001)
	tables.props[0x1000] = 0x1  # a word prop(0x1000) must NOT return, because it masks to slot 0
	if tables.prop(0x1000) == 0x1:
		_fail("prop(0x1000) read the row at 0x1000: the mask is wider than the ceiling")
	print("  control: 0x1000 refused by the ceiling")

	if _failures == 0:
		print("CEILING OK: a row above 2047 is accepted and reads back through prop()")
		quit(0)
	else:
		printerr("CEILING PROOF FAILED: %d problem(s)" % _failures)
		quit(1)
