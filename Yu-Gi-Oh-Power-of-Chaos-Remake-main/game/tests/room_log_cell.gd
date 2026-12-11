extends Node
## A hosted (room code) duel must leave a match row, exactly like a matchmade one.
##
## Two false starts this cell is written against, both of which made an earlier version assert nothing:
##   1. reading a directory of its own making instead of the engine's match log path;
##   2. writing into a save directory that did not exist, so the write failed silently and the
##      assertion fired for a reason that had nothing to do with the claim.
## So: the path is printed and its directory is created before anything is asserted, and the row is
## read back through Online.match_log(), the same reader the profile uses.
##
## Roles, two processes against one relay:
##   --role=host  opens a room the way the hub's Host button does (Lan.host_online, no claim code,
##                so the relay mints the code) and writes the minted code to --out-code for the guest
##   --role=guest joins that code, then does what duel_result.gd:127 does and asserts the row
## RED FIRST: run the guest against a relay that does not send opponentId on the ready message. The
## guest must report NO_OPPONENT_ID and exit 4, because a cell that passes without reaching the write
## is not measuring the defect.

var _role := "guest"
var _code := "770001"
var _url := "ws://127.0.0.1:10000"
var _tok := ""
var _expect_opp := ""
var _out_code := ""
var _code_written := false
var _host_recorded := false
var _t := 0.0
var _done := false
var _fails := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			_role = arg.trim_prefix("--role=")
		elif arg.begins_with("--code="):
			_code = arg.trim_prefix("--code=")
		elif arg.begins_with("--url="):
			_url = arg.trim_prefix("--url=")
		elif arg.begins_with("--token="):
			_tok = arg.trim_prefix("--token=")
		elif arg.begins_with("--expect-opp="):
			_expect_opp = arg.trim_prefix("--expect-opp=")
		elif arg.begins_with("--out-code="):
			_out_code = arg.trim_prefix("--out-code=")
	DirAccess.make_dir_recursive_absolute(Paths.save_dir)
	var log_path: String = Online._match_log_path()
	print("CELL role=%s save_dir=%s exists=%s log=%s" % [_role, Paths.save_dir, str(DirAccess.dir_exists_absolute(Paths.save_dir)), log_path])
	Online.token = _tok
	Online.player_id = "probe-" + _role
	Online.display_name = "HostProbe" if _role == "host" else "GuestProbe"
	if _role == "host":
		var err: int = Lan.host_online(_url, "HostProbe", "yugi", "sandbox")
		print("HOST host_online err=%d (relay mints the code)" % err)
	else:
		var err2: int = Lan.join_online(_url, _code, "GuestProbe", "yugi", "sandbox")
		print("GUEST join err=%d code=%s" % [err2, _code])


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _role == "host":
		if not _code_written and Lan.room_code != "" and _out_code != "":
			var f := FileAccess.open(_out_code, FileAccess.WRITE)
			if f != null:
				f.store_string(Lan.room_code)
				f.close()
				_code_written = true
				print("HOST code=%s written to %s" % [Lan.room_code, _out_code])
		# The host seat is a player too: the duel ends on its screen as well, so its row must exist.
		if not _host_recorded and Online.opponent_id != "":
			_host_recorded = true
			print("HOST paired opponent=%s id=%s" % [Online.opponent_name, Online.opponent_id])
			Online.record_online_match(1, "yugi", Lan.online_pool)
		if _t > 16.0:
			_done = true
			var hrows: Array = Online.match_log()
			print("HOST rows=%d %s" % [hrows.size(), JSON.stringify(hrows)])
			_expect(hrows.size() == 1, "the host seat also writes exactly one row")
			if hrows.size() == 1:
				_expect(str(hrows[0].get("opp", "")) != "", "the host's row carries the guest's id")
				if _expect_opp != "":
					_expect(str(hrows[0].get("opp", "")) == _expect_opp, "the host's row opponent id is the guest's id")
			print("CELL %s fails=%d" % ["PASS" if _fails == 0 else "FAIL", _fails])
			get_tree().quit(0 if _fails == 0 else 1)
		return
	# guest: wait for the ready message to have told us who we are playing
	if Online.opponent_id == "":
		if _t > 10.0:
			_done = true
			print("GUEST NO_OPPONENT_ID after %.1fs: the ready message carried no opponentId, so no row can exist" % _t)
			get_tree().quit(4)
		return
	_done = true
	print("GUEST paired opponent=%s id=%s" % [Online.opponent_name, Online.opponent_id])
	# What duel_result.gd:127 does when the duel ends.
	Online.record_online_match(1, "yugi", Lan.online_pool)
	var rows: Array = Online.match_log()
	print("GUEST rows=%d %s" % [rows.size(), JSON.stringify(rows)])
	_expect(rows.size() == 1, "a hosted duel writes exactly one row")
	if rows.size() == 1:
		_expect(str(rows[0].get("opp", "")) == Online.opponent_id, "the row carries the opponent id")
		_expect(str(rows[0].get("name", "")) != "", "the row carries the opponent name")
		if _expect_opp != "":
			_expect(str(rows[0].get("opp", "")) == _expect_opp, "the row's opponent id is the host's id")
	print("CELL %s fails=%d" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
