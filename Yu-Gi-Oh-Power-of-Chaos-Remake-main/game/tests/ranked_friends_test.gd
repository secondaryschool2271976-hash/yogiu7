extends SceneTree
## Ranked points come from every online duel except a duel between friends. Matchmaking, a room
## code typed by hand and a challenge between non-friends all score; a challenge sent to or
## accepted from a player in my friend list scores nothing. Driven through the real entry points
## (Lan.claim_online_match, Lan.join_online, Online.accept_duel_invite, Online.send_duel_invite)
## and the real result hooks, for each edition. Headless, no relay: sockets point at a closed port.
##   godot --headless --path game --script res://tests/ranked_friends_test.gd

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
	var online: Node = root.get_node("/root/Online")
	RD.persist = false
	var keep: Dictionary = sd.data
	var keep_game: String = game.current_game
	var keep_friends: Dictionary = online.friend_ids
	var token := 800
	var friend_id := "555001"
	var stranger_id := "999002"

	for ed: String in ["yugi", "kaiba", "joey"]:
		# A) Random matchmaking scores.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		online.friend_ids = {friend_id: true}
		lan.claim_online_match("http://127.0.0.1:1", "123456", true, "me", ed, "competitive")
		_check("%s matchmaking: ranked" % ed, RD.active())
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s matchmaking win: +10" % ed, S.points() == R.WIN_POINTS, str(S.points()))

		# B) A room code typed by hand scores too.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		lan.join_online("http://127.0.0.1:1", "123456", "me", ed, "competitive")
		_check("%s room code: ranked" % ed, RD.active())
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s room code win: +10" % ed, S.points() == R.WIN_POINTS, str(S.points()))
		token += 1
		RD.settle_forfeit(token, false)
		_check("%s room code forfeit win: +10 more" % ed, S.points() == 2 * R.WIN_POINTS, str(S.points()))

		# C) A challenge from a friend scores nothing.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		online.friend_ids = {friend_id: true}
		online.accept_duel_invite("123456", ed, "competitive", friend_id)
		_check("%s friend challenge: not ranked" % ed, not RD.active() and lan.friend_duel)
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s friend challenge win: 0 points" % ed, S.points() == 0, str(S.points()))
		token += 1
		RD.settle_forfeit(token, false)
		_check("%s friend challenge forfeit win: 0 points" % ed, S.points() == 0, str(S.points()))

		# D) A challenge from someone who is not a friend scores.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		online.friend_ids = {friend_id: true}
		online.accept_duel_invite("123456", ed, "competitive", stranger_id)
		_check("%s stranger challenge: ranked" % ed, RD.active() and not lan.friend_duel)
		token += 1
		lan.custom_inbox = {}
		lan._handle_game_packet(RD.claim_packet(R.LOSS))
		RD.begin_result(token, 1)
		_check("%s stranger challenge win: +10" % ed, S.points() == R.WIN_POINTS, str(S.points()))

		# E) Unknown friend list (never fetched): the duel scores, the safe side.
		sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
		game.current_game = ed
		game.duel_mode = 3
		online.friend_ids = {}
		online.accept_duel_invite("123456", ed, "competitive", friend_id)
		_check("%s unknown friend list: the challenge scores" % ed, RD.active())

		# F) The challenger side: inviting a friend marks the session as friendly.
		online.friend_ids = {friend_id: true}
		online.send_duel_invite(friend_id, "123456", ed, "competitive")
		_check("%s inviting a friend: friendly session" % ed, lan.friend_duel)
		online.send_duel_invite(stranger_id, "123456", ed, "competitive")
		_check("%s inviting a stranger: ranked session" % ed, not lan.friend_duel)

	sd.data = keep
	game.current_game = keep_game
	online.friend_ids = keep_friends
	print("ranked friends: %s" % ("ok" if _fail == 0 else "%d FAIL" % _fail))
	quit(1 if _fail > 0 else 0)
