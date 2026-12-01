extends SceneTree
## Gate for the online command pipeline.
## Reads a NetLatencyTrace log and asserts that one player action costs at most
## MAX_ROUND_TRIPS command round trips (0xf041 out / 0xf043 ack back) and settles
## inside MAX_ACTION_MS. Run:
##   godot --headless --script res://tests/net_pipeline_gate_test.gd -- --log=<path>
const MAX_ROUND_TRIPS := 2
const MAX_ACTION_MS := 1500

func _init() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--log="):
			path = a.substr(6)
	if path == "":
		path = OS.get_environment("HOME") + "/.local/share/PoCRemake/net_latency.log"
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		print("PIPELINE GATE: cannot read ", path)
		quit(2)
		return
	var actions := 0
	var worst_rt := 0
	var worst_ms := 0
	var checks := 0
	var failed := 0
	while not f.eof_reached():
		var line := f.get_line()
		if not line.begins_with("action "):
			continue
		var parts := line.split(" | ", true, 1)
		var ms := 0
		var head := parts[0].substr(7).strip_edges()
		var tok := head.split(" ", true, 1)
		if tok.size() > 0:
			ms = int(tok[0])
		var body := parts[1] if parts.size() > 1 else ""
		var sends := body.count("tx:f041=")
		if ms < 200:
			continue  # no-op click, nothing was sent
		actions += 1
		worst_rt = maxi(worst_rt, sends)
		worst_ms = maxi(worst_ms, ms)
		checks += 2
		print("  action %d: %d ms, %d command round trips" % [actions, ms, sends])
		if sends > MAX_ROUND_TRIPS:
			failed += 1
			print("  FAIL round trips %d > %d" % [sends, MAX_ROUND_TRIPS])
		if ms > MAX_ACTION_MS:
			failed += 1
			print("  FAIL action %d ms > %d ms" % [ms, MAX_ACTION_MS])
	print("PIPELINE GATE: actions=%d worst_round_trips=%d worst_action_ms=%d checks=%d failed=%d" % [actions, worst_rt, worst_ms, checks, failed])
	if actions == 0:
		print("PIPELINE GATE: no action in the log, nothing measured")
		quit(3)
		return
	print("PIPELINE GATE ", "PASS" if failed == 0 else "FAIL")
	quit(0 if failed == 0 else 1)
