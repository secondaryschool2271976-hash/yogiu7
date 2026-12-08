class_name OnlineAbsence
## Absence in an online duel (460).
##
## An absent player's machine does not stop: it auto-ends its turns, answers its prompts and
## keeps syncing, so nothing ever stalls and no packet-based stall clock can fire. The one
## signal that separates an absent player from a slow one is the auto-ended turn, and both
## sides can see it. The side whose clock ran out marks the turn it lost in a notice; the other
## side counts its rival's consecutive auto-ended turns.
##
## The count alone never decides a duel. A decision also needs the local idle clock to have run
## out over the same span, and, for a win, evidence that the local player is there. All three
## inputs are local, so a modified client that spams auto-end notices cannot force a result
## faster than the idle clock allows.
##
## Turn indices are counted the same way on both machines (one per turn, in the order the duel
## plays them), so an index means the same turn on both sides. That makes the notice idempotent:
## a duplicate for a turn already counted is a no-op, and a notice that arrives before or after
## the turn-ending command lands on the right turn either way.

const NOTHING := 0
const I_WIN := 1
const I_CONCEDE := 2
const DRAW := 3

## Consecutive auto-ended turns before a side counts as absent. Measured, not guessed: the 460
## report states what a genuinely slow player reaches and what the count costs them.
const THRESHOLD := 3
## Seconds of uninterrupted auto-end run before any outcome is declared.
const IDLE_SPAN_SEC := 130.0
## How recently the local player must have touched the duel to count as present.
const PRESENT_SEC := 120.0

var turn_index := 0
var my_turns: Array[int] = []
var peer_turns: Array[int] = []
var my_auto_ended := {}
var peer_auto_ended := {}
var idle_span := 0.0
var local_input_msec := -1


func reset() -> void:
	turn_index = 0
	my_turns.clear()
	peer_turns.clear()
	my_auto_ended.clear()
	peer_auto_ended.clear()
	idle_span = 0.0
	local_input_msec = -1


## A turn begins. Returns its index.
func note_turn(owner: int) -> int:
	turn_index += 1
	if owner == 0:
		my_turns.append(turn_index)
	else:
		peer_turns.append(turn_index)
	return turn_index


## My own clock ran out and my machine ended my turn. `turn` is the index of the turn that ended.
func note_local_auto_end(turn: int) -> void:
	if turn > 0:
		my_auto_ended[turn] = true


## The rival announced that one of its turns was auto-ended. Idempotent by turn index.
func note_peer_auto_end(turn: int) -> void:
	if turn > 0:
		peer_auto_ended[turn] = true


func note_local_input(now_msec: int) -> void:
	local_input_msec = now_msec


## Consecutive auto-ended turns at the end of the rival's turn list.
func peer_run() -> int:
	return _run(peer_turns, peer_auto_ended)


## Consecutive auto-ended turns at the end of my own turn list.
func my_run() -> int:
	return _run(my_turns, my_auto_ended)


func _run(turns: Array[int], ended: Dictionary) -> int:
	var run := 0
	for i in range(turns.size() - 1, -1, -1):
		if not ended.has(turns[i]):
			break
		run += 1
	return run


func local_present(now_msec: int) -> bool:
	if local_input_msec < 0:
		return false
	return now_msec - local_input_msec <= int(PRESENT_SEC * 1000.0)


## Counts idle time while either side has an open auto-end run, and drops it to zero when the
## duel is back to real play. This is the local clock the decision waits on.
func step(delta: float) -> void:
	if peer_run() > 0 or my_run() > 0:
		idle_span += delta
	else:
		idle_span = 0.0
## One decision, three outcomes, in one place.
##
## `peer_has_turn` gates the win: the existing forfeit notice is only accepted by a receiver
## that holds the turn, so a win claimed while I hold it would be refused and become a draw.
static func decide(peer_run: int, my_run: int, idle_span: float, present: bool,
		peer_has_turn: bool) -> int:
	if idle_span < IDLE_SPAN_SEC:
		return NOTHING
	var peer_idle := peer_run >= THRESHOLD
	var me_idle := my_run >= THRESHOLD
	if not peer_idle and not me_idle:
		return NOTHING
	# Whoever carries more turns closed by their own clock is the side that is not there. This is
	# the lead, not a tie-break: it does not need the local player to have touched anything, so it
	# works even while he is only watching the duel.
	if peer_run > my_run:
		return I_WIN if peer_has_turn else NOTHING
	if my_run > peer_run:
		return I_CONCEDE
	# Level: both sides have been absent the same amount. A draw, unless I am demonstrably here.
	if peer_idle and me_idle:
		if present:
			return I_WIN if peer_has_turn else NOTHING
		return DRAW
	return NOTHING
