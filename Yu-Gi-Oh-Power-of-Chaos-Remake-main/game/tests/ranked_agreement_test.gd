extends SceneTree
## Ranked points: two-client agreement, forfeit credit, offline guard, non-blocking wait.
## Two clients are modelled by two Lan instances exchanging the real claim packets
## (RankedDuel.claim_packet -> Lan._handle_game_packet -> custom_inbox -> parse_claim -> decide).
## There is no real relay and no real duel engine here. Headless, no save file is written:
##   godot --headless --path game --script res://tests/ranked_agreement_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


## What client `to` ends up scoring given what client `from` claimed.
func _exchange(RD: GDScript, to_lan: Node, from_outcome: int, to_outcome: int) -> int:
	to_lan.custom_inbox = {}
	to_lan._handle_game_packet(RD.claim_packet(from_outcome))
	return RD.decide(to_outcome, RD.parse_claim(to_lan.custom_inbox.get(RD.CLAIM_SEQ)))


func _run() -> void:
	var R: GDScript = load("res://core/ranked_points.gd")
	var RD: GDScript = load("res://core/ranked_duel.gd")
	var S: GDScript = load("res://core/ranked_store.gd")
	var lan_script: GDScript = load("res://autoload/lan.gd")
	var lan_a: Node = lan_script.new()
	var lan_b: Node = lan_script.new()
	# 1. Both machines settle the same duel: A computed WIN, B computed LOSS.
	var base := 100   # mid-ladder, so the -LOSS_POINTS step is visible above the floor
	var a_pts: int = base
	var b_pts: int = base
	var a_score: int = _exchange(RD, lan_a, R.LOSS, R.WIN)   # A receives B's claim (LOSS)
	var b_score: int = _exchange(RD, lan_b, R.WIN, R.LOSS)   # B receives A's claim (WIN)
	a_pts = R.apply(a_pts, a_score)
	b_pts = R.apply(b_pts, b_score)
	_check("agree: winner +WIN_POINTS", a_pts == base + R.WIN_POINTS, str(a_pts))
	_check("agree: loser -LOSS_POINTS", b_pts == base - R.LOSS_POINTS, str(b_pts))
	_check("agree, loser at the floor stays at MIN_POINTS", R.apply(R.MIN_POINTS, b_score) == R.MIN_POINTS)
	_check("both clients scored (no side missed)", a_score == R.WIN and b_score == R.LOSS)
	# 2. Disagreement: both think they won / both think they lost -> nobody scores.
	_check("both claim win: nobody scores",
			_exchange(RD, lan_a, R.WIN, R.WIN) == RD.NO_POINTS and _exchange(RD, lan_b, R.WIN, R.WIN) == RD.NO_POINTS)
	_check("both claim loss: nobody scores",
			_exchange(RD, lan_a, R.LOSS, R.LOSS) == RD.NO_POINTS and _exchange(RD, lan_b, R.LOSS, R.LOSS) == RD.NO_POINTS)
	_check("peer draw vs my win: nobody scores", _exchange(RD, lan_a, R.DRAW, R.WIN) == RD.NO_POINTS)
	_check("both draw: both score the draw", _exchange(RD, lan_a, R.DRAW, R.DRAW) == R.DRAW and _exchange(RD, lan_b, R.DRAW, R.DRAW) == R.DRAW)
		# 3. Missing / malformed claims never block and follow AGREEMENT_MISSING_SCORES.
	var missing: int = RD.AGREEMENT_MISSING_SCORES
	_check("no claim: decide returns at once", RD.decide(R.WIN, 0) == (R.WIN if missing else RD.NO_POINTS))
	_check("malformed claim (wrong size) = missing", RD.parse_claim([1]) == 0 and RD.parse_claim("x") == 0 and RD.parse_claim(null) == 0)
	_check("malformed claim (bad magic) = missing", RD.parse_claim([R.WIN, 12345]) == 0)
	_check("malformed claim (bad outcome) = missing", RD.parse_claim([9, RD.CLAIM_MAGIC]) == 0)
	var short := PackedByteArray([0xc0, 0xf0, 0xf0, 0xff])   # truncated CUSTOM_PICK
	lan_a.custom_inbox = {}
	lan_a._handle_game_packet(short)
	_check("truncated packet leaves the inbox empty", not lan_a.custom_inbox.has(RD.CLAIM_SEQ))
	# 4. Claim packet shape: an old build stores it in custom_inbox, never in the engine queue.
	var pkt: PackedByteArray = RD.claim_packet(R.WIN)
	_check("claim is a CUSTOM_PICK packet", pkt.size() == 12 and pkt.decode_u16(0) == lan_script.CUSTOM_PICK)
	var before: int = lan_a._incoming.size()
	lan_a._handle_game_packet(pkt)
	_check("claim does not enter the engine queue", lan_a._incoming.size() == before)
	# 5. Online path guard: offline / direct LAN / sandbox / non-online duel mode never score.
	var game: Node = root.get_node("/root/Game")
	var lan: Node = root.get_node("/root/Lan")
	var sd: Node = root.get_node("/root/SaveData")
	var keep: Dictionary = sd.data
	sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
	RD.persist = false
	game.duel_mode = 0
	lan.transport = lan.Transport.ENET
	_check("offline: inactive", not RD.active())
	RD.begin_result(1, 1)
	RD.settle_forfeit(2, false)
	_check("offline: no points, no record", S.points() == R.START_POINTS and not S.has_record())
	game.duel_mode = 3
	_check("direct LAN duel: inactive", not RD.active())
	lan.transport = lan.Transport.RELAY
	lan.online_pool = R.POOL_SANDBOX
	_check("sandbox pool: active on its own board", RD.active())
	RD.settle_forfeit(3, false)
	_check("sandbox: scores the sandbox board only",
			S.points(R.POOL_SANDBOX) == R.START_POINTS + R.WIN_POINTS and not S.has_record(R.POOL_COMPETITIVE),
			"%d / %d" % [S.points(R.POOL_SANDBOX), S.points(R.POOL_COMPETITIVE)])
	lan.online_pool = R.RANKED_POOL
	_check("relay + competitive + duel mode 3: active", RD.active())
	# 6. Forfeit credit: the one who stays wins, the one who leaves loses; once per duel.
	RD.settle_forfeit(10, false)
	_check("forfeit, I stayed: win", S.points() == R.START_POINTS + R.WIN_POINTS, str(S.points()))
	RD.settle_forfeit(10, true)
	_check("same duel cannot score twice", S.points() == R.START_POINTS + R.WIN_POINTS)
	RD.settle_forfeit(11, true)
	_check("forfeit, I left: loss", S.points() == R.START_POINTS + R.WIN_POINTS - R.LOSS_POINTS, str(S.points()))
	# 7. Result with the peer's claim already waiting: scores at once and keeps agreement.
	var p0: int = S.points()
	lan.custom_inbox = {}
	lan._handle_game_packet(RD.claim_packet(R.LOSS))
	RD.begin_result(12, 1)
	_check("result + agreeing claim: win scored", S.points() == p0 + R.WIN_POINTS, str(S.points()))
	var p1: int = S.points()
	lan.custom_inbox = {}
	lan._handle_game_packet(RD.claim_packet(R.WIN))
	RD.begin_result(13, 1)   # both claim a win
	_check("result + conflicting claim: nothing scored", S.points() == p1, str(S.points()))
	# 8. No claim ever arrives: begin_result returns at once and scores after the wait, not before.
	lan.custom_inbox = {}
	var p2: int = S.points()
	var t0: int = Time.get_ticks_msec()
	RD.begin_result(14, 2)
	var spent: int = Time.get_ticks_msec() - t0
	_check("begin_result does not block", spent < 200, "%d ms" % spent)
	_check("not scored before the wait ends", S.points() == p2)
	await create_timer(RD.AGREEMENT_WAIT_SEC + 1.0).timeout
	var expect: int = R.apply(p2, R.LOSS) if RD.AGREEMENT_MISSING_SCORES else p2
	_check("missing claim: result scored by AGREEMENT_MISSING_SCORES after the wait", S.points() == expect, str(S.points()))
	sd.data = keep
	print("ranked agreement: %s" % ("ok" if _fail == 0 else "%d FAIL" % _fail))
	quit(1 if _fail > 0 else 0)
