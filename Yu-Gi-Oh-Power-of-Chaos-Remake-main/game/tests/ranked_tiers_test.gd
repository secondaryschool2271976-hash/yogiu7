extends SceneTree
## Ranked tiers and the duelorigins-style scoring (win +10, draw +5, loss -5, floor 0, 7 tiers),
## run for each edition (yugi, kaiba, joey) on the online path and with the offline guard.
## The duel hook in normal_duel.gd is shared by the three editions; these tests drive the same
## RankedDuel entry points with each edition's game id. They do not play a real duel (the
## repository has no game data). Headless, no save file is written:
##   godot --headless --path game --script res://tests/ranked_tiers_test.gd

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
	# Scoring numbers
	_check("win +10", R.delta_for(R.WIN) == 10)
	_check("draw +5", R.delta_for(R.DRAW) == 5)
	_check("loss -5", R.delta_for(R.LOSS) == -5)
	_check("floor: loss at 0 stays 0", R.apply(0, R.LOSS) == 0 and R.apply(3, R.LOSS) == 0)
	_check("start 0, floor 0", R.START_POINTS == 0 and R.MIN_POINTS == 0)
	# Tiers: 7, thresholds exactly as observed
	var want := [["bronze", 0], ["silver", 100], ["gold", 250], ["platinum", 500], ["diamond", 800], ["legend", 1200], ["king", 2000]]
	_check("7 tiers", R.TIERS.size() == 7)
	for t: Array in want:
		var id: String = t[0]
		var at: int = t[1]
		_check("tier %s starts at %d" % [id, at], R.tier_of(at) == id and R.tier_min(id) == at)
		if at > 0:
			_check("tier below %s at %d" % [id, at - 1], R.tier_of(at - 1) != id)
	_check("tier_of(0) bronze, 99 bronze, 100 silver", R.tier_of(0) == "bronze" and R.tier_of(99) == "bronze" and R.tier_of(100) == "silver")
	_check("tier_of(1999) legend, 2000 king, 999999 king", R.tier_of(1999) == "legend" and R.tier_of(2000) == "king" and R.tier_of(999999) == "king")
	_check("tier_of tolerates garbage", R.tier_of(-5) == "bronze")
	var nx: Dictionary = R.next_tier(0)
	_check("next tier from 0 is silver at 100", nx.get("id") == "silver" and nx.get("at") == 100)
	_check("next tier from 250 is platinum", R.next_tier(250).get("id") == "platinum")
	_check("king has no next tier", R.next_tier(2000).is_empty())
	_check("progress 0 at tier start, 0.5 midway, 1 at king",
			is_equal_approx(R.tier_progress(100), 0.0) and is_equal_approx(R.tier_progress(175), 0.5) and is_equal_approx(R.tier_progress(5000), 1.0))
	_check("points to next tier", R.points_to_next(0) == 100 and R.points_to_next(95) == 5 and R.points_to_next(2000) == 0)
	_check("win rate counts draws as duels played",
			is_equal_approx(R.win_rate(3, 1, 0), 0.75) and is_equal_approx(R.win_rate(2, 1, 1), 0.5) and R.win_rate(0, 0, 0) == 0.0)
	# Matchmaking window: starts at 50, ends as "any rank"
	_check("window starts at 50", R.MATCH_WINDOW_START == 50 and R.window_for(0.0) == 50)
	_check("window reaches any rank", R.can_pair(0, 0.0, 100000, R.MATCH_ANY_RANK_AFTER_SEC + 1.0))
	_check("not any rank before the limit", not R.can_pair(0, 0.0, 100000, 1.0))
	# Draw agreement
	_check("both draw: draw scores", RD.decide(R.DRAW, R.DRAW) == R.DRAW)
	_check("draw vs win: nobody scores", RD.decide(R.DRAW, R.WIN) == RD.NO_POINTS and RD.decide(R.WIN, R.DRAW) == RD.NO_POINTS)
	_check("my draw, no claim: draw scores", RD.decide(R.DRAW, 0) == R.DRAW)
	_check("win/loss agreement unchanged", RD.decide(R.WIN, R.LOSS) == R.WIN and RD.decide(R.LOSS, R.WIN) == R.LOSS and RD.decide(R.WIN, R.WIN) == RD.NO_POINTS)
	# Per edition, online path and the offline guard
	var game: Node = root.get_node("/root/Game")
	var lan: Node = root.get_node("/root/Lan")
	var sd: Node = root.get_node("/root/SaveData")
	var keep: Dictionary = sd.data
	var keep_game: String = game.current_game
	RD.persist = false
	var token := 100
	for ed: String in ["yugi", "kaiba", "joey"]:
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		# offline / hot-seat first
		game.duel_mode = 0
		lan.transport = lan.Transport.ENET
		token += 1
		RD.begin_result(token, 1)
		RD.settle_forfeit(token + 1000, false)
		_check("%s offline: untouched" % ed, not S.has_record() and S.points() == 0)
		# online, competitive pool
		game.duel_mode = 3
		lan.transport = lan.Transport.RELAY
		lan.online_pool = R.RANKED_POOL
		_check("%s online: active" % ed, RD.active())
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s online win with agreeing claim: +10" % ed, S.points() == 10, str(S.points()))
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.DRAW))
		RD.begin_result(token, 3)
		_check("%s online draw, both agree: +5" % ed, S.points() == 15, str(S.points()))
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.WIN))
		RD.begin_result(token, 2)
		_check("%s online loss with agreeing claim: -5" % ed, S.points() == 10, str(S.points()))
		token += 1
		RD.settle_forfeit(token, true)
		RD.settle_forfeit(token + 1, true)
		RD.settle_forfeit(token + 2, true)
		_check("%s forfeits (left) floor at 0" % ed, S.points() == 0, str(S.points()))
		token += 5
		RD.settle_forfeit(token, false)
		_check("%s forfeit (stayed): +10" % ed, S.points() == 10, str(S.points()))
		lan.online_pool = "sandbox"
		token += 1
		RD.settle_forfeit(token, false)
		_check("%s sandbox pool: untouched" % ed, S.points() == 10)
	sd.data = keep
	game.current_game = keep_game
	print("ranked tiers: %s" % ("ok" if _fail == 0 else "%d FAIL" % _fail))
	quit(1 if _fail > 0 else 0)
