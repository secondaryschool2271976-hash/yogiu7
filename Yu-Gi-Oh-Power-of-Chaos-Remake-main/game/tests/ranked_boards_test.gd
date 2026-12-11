extends SceneTree
## Two ranked boards: competitive and sandbox, with separate points that never mix. Only random
## matchmaking scores, in the pool it was played in; a room-code duel scores nothing in either.
## Driven through the real entry points (Lan.claim_online_match / Lan.join_online) and the real
## result hooks in RankedDuel, for each edition. Headless, no relay:
##   godot --headless --path game --script res://tests/ranked_boards_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _run() -> void:
	var R: GDScript = load("res://core/ranked_points.gd")
	var RD: GDScript = load("res://core/ranked_duel.gd")
	var S: GDScript = load("res://core/ranked_store.gd")
	var game: Node = root.get_node("/root/Game")
	var lan: Node = root.get_node("/root/Lan")
	var sd: Node = root.get_node("/root/SaveData")
	RD.persist = false
	var keep: Dictionary = sd.data
	var keep_game: String = game.current_game
	var token := 900

	# Store level: the two records are independent.
	sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
	S.apply_outcome(R.WIN, R.POOL_COMPETITIVE, false)
	S.apply_outcome(R.WIN, R.POOL_COMPETITIVE, false)
	S.apply_outcome(R.LOSS, R.POOL_SANDBOX, false)
	_check("competitive and sandbox points are separate",
			S.points(R.POOL_COMPETITIVE) == 2 * R.WIN_POINTS and S.points(R.POOL_SANDBOX) == 0,
			"%d / %d" % [S.points(R.POOL_COMPETITIVE), S.points(R.POOL_SANDBOX)])
	_check("records count per pool",
			int(S.record(R.POOL_COMPETITIVE)["wins"]) == 2 and int(S.record(R.POOL_SANDBOX)["losses"]) == 1,
			"%s / %s" % [str(S.record(R.POOL_COMPETITIVE)), str(S.record(R.POOL_SANDBOX))])
	_check("streak is per pool",
			int(S.record(R.POOL_COMPETITIVE)["streak"]) == 2 and int(S.record(R.POOL_SANDBOX)["streak"]) == 0)
	_check("a flat save from before the second board reads as competitive",
			_legacy_reads_as_competitive(S, R, sd))
	_check("both pool ids are listed", R.POOLS.size() == 2 and R.POOLS.has(R.POOL_COMPETITIVE) and R.POOLS.has(R.POOL_SANDBOX))

	for ed: String in ["yugi", "kaiba", "joey"]:
		# A) Matchmaking win in the competitive pool.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		lan.claim_online_match("http://127.0.0.1:1", "123456", true, "me", ed, R.POOL_COMPETITIVE)
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s competitive matchmaking win: competitive board +10, sandbox untouched" % ed,
				S.points(R.POOL_COMPETITIVE) == R.WIN_POINTS and S.points(R.POOL_SANDBOX) == 0,
				"%d / %d" % [S.points(R.POOL_COMPETITIVE), S.points(R.POOL_SANDBOX)])

		# B) Matchmaking win in the sandbox pool.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		lan.claim_online_match("http://127.0.0.1:1", "123456", true, "me", ed, R.POOL_SANDBOX)
		_check("%s sandbox matchmaking: session is ranked" % ed, RD.active())
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s sandbox matchmaking win: sandbox board +10, competitive untouched" % ed,
				S.points(R.POOL_SANDBOX) == R.WIN_POINTS and S.points(R.POOL_COMPETITIVE) == 0,
				"%d / %d" % [S.points(R.POOL_SANDBOX), S.points(R.POOL_COMPETITIVE)])
		token += 1
		RD.settle_forfeit(token, true)
		_check("%s sandbox forfeit loss: sandbox board back to 5" % ed,
				S.points(R.POOL_SANDBOX) == R.WIN_POINTS - R.LOSS_POINTS, str(S.points(R.POOL_SANDBOX)))

		# C) Room-code duel in the sandbox pool: scores on the sandbox board only.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		lan.join_online("http://127.0.0.1:1", "123456", "me", ed, R.POOL_SANDBOX)
		_check("%s sandbox room: ranked on the sandbox board" % ed,
				lan.is_online() and lan.online_pool == R.POOL_SANDBOX and RD.active())
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s sandbox room duel win: sandbox board +10, competitive untouched" % ed,
				S.points(R.POOL_SANDBOX) == R.WIN_POINTS and S.points(R.POOL_COMPETITIVE) == 0,
				"%d / %d" % [S.points(R.POOL_SANDBOX), S.points(R.POOL_COMPETITIVE)])

		# D) Tiers are read per board.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		S.apply_outcome(R.WIN, R.POOL_SANDBOX, false)
		_check("%s sandbox tier follows the sandbox points" % ed,
				R.tier_of(S.points(R.POOL_SANDBOX)) == "bronze" and R.tier_of(S.points(R.POOL_COMPETITIVE)) == "bronze")

	sd.data = keep
	game.current_game = keep_game
	print("ranked boards: %s" % ("ok" if _fail == 0 else "%d FAIL" % _fail))
	quit(1 if _fail > 0 else 0)


## A save written before the second board has the record at the top of data["ranked"]; it must be
## read as the competitive record, with the sandbox board starting at zero.
func _legacy_reads_as_competitive(S: GDScript, R: GDScript, sd: Node) -> bool:
	sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {},
			"ranked": {"points": 340, "wins": 7, "losses": 2, "draws": 1, "streak": 3, "best_streak": 5}}
	return S.points(R.POOL_COMPETITIVE) == 340 and S.points(R.POOL_SANDBOX) == 0 \
			and int(S.record(R.POOL_COMPETITIVE)["wins"]) == 7 and S.has_record(R.POOL_COMPETITIVE) \
			and not S.has_record(R.POOL_SANDBOX)
