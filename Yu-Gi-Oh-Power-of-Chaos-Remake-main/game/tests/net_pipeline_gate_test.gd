extends SceneTree
## Gate for the online command pipeline (autoload/lan.gd PROTOCOL_VERSION 4, duel/core/duel_port_f.gd).
##
## Two runs of the same rig action are compared: the pipeline run and a control run with
## YOGIU7_NET_PIPELINE=0, which restores the old strict one-in-flight protocol.
## It fails unless:
##   1. no NET_DESYNC fault was printed in either peer's log,
##   2. the pipeline run spends less wall time per engine command than the control run (the old
##      protocol waited a full round trip before sending the next command),
##   3. the pipeline run actually sends commands back to back while acks are still in flight.
## Usage:
##   godot --headless --script res://tests/net_pipeline_gate_test.gd -- --log=<pipe> --control=<ctrl> --peers=<hostlog>,<guestlog>
const MIN_PER_COMMAND_GAIN := 0.15

func _arg(name: String, dflt: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return dflt

func _actions(path: String) -> Array:
	var out := []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line := f.get_line()
		if not line.begins_with("action "):
			continue
		var parts := line.split(" | ", true, 1)
		var head := parts[0].substr(7).strip_edges().split(" ", true, 1)
		var ms := int(head[0]) if head.size() > 0 else 0
		var body := parts[1] if parts.size() > 1 else ""
		var sends := body.count("tx:f041=")
		if ms < 200 or sends == 0:
			continue
		out.append({"ms": ms, "sends": sends})
	return out

func _init() -> void:
	var log_path := _arg("log", "")
	var ctrl_path := _arg("control", "")
	var peers := _arg("peers", "").split(",", false)
	var checks := 0
	var failed := 0
	# 1. desync faults
	for p in peers:
		checks += 1
		var n := 0
		var pf := FileAccess.open(p, FileAccess.READ)
		if pf != null:
			while not pf.eof_reached():
				if pf.get_line().contains("NET_DESYNC"):
					n += 1
		if n != 0:
			failed += 1
			print("  FAIL %s: %d NET_DESYNC faults" % [p, n])
		else:
			print("  OK   %s: no desync fault" % p)
	# 2/3. per-command cost and pipelined bursts
	var pipe := _actions(log_path)
	var ctrl := _actions(ctrl_path)
	checks += 1
	if pipe.is_empty() or ctrl.is_empty():
		failed += 1
		print("  FAIL no measured action in %s or %s" % [log_path, ctrl_path])
	else:
		var pm := 0.0
		var pn := 0
		for a in pipe:
			pm += float(a["ms"]) / float(a["sends"])
			pn += 1
		pm /= pn
		var cm := 0.0
		for a in ctrl:
			cm += float(a["ms"]) / float(a["sends"])
		cm /= ctrl.size()
		print("  pipeline: %d actions, %.0f ms per command" % [pn, pm])
		print("  control : %d actions, %.0f ms per command" % [ctrl.size(), cm])
		var gain := (cm - pm) / maxf(cm, 1.0)
		if gain < MIN_PER_COMMAND_GAIN:
			failed += 1
			print("  FAIL per-command gain %.0f%% < %.0f%%" % [gain * 100.0, MIN_PER_COMMAND_GAIN * 100.0])
		else:
			print("  OK   per-command gain %.0f%%" % (gain * 100.0))
	# 3. a pipelined send is one that goes out before the previous ack arrives
	checks += 1
	var bursts := 0
	var f2 := FileAccess.open(log_path, FileAccess.READ)
	if f2 != null:
		while not f2.eof_reached():
			var line := f2.get_line()
			if not line.begins_with("action "):
				continue
			var body := line.split(" | ", true, 1)
			var txt := body[1] if body.size() > 1 else ""
			var sends: Array[int] = []
			var acks: Array[int] = []
			for tok in txt.split(" ", false):
				if tok.begins_with("tx:f041="):
					sends.append(int(tok.substr(8)))
				elif tok.begins_with("rx:f043="):
					acks.append(int(tok.substr(7)))
			for i in range(1, sends.size()):
				var s := sends[i]
				var prior := 0
				for a in acks:
					if a < s:
						prior = maxi(prior, a)
				# the previous send had no ack yet when this one went out
				if prior < sends[i - 1]:
					bursts += 1
	if bursts == 0:
		failed += 1
		print("  FAIL no command was sent while an ack was still in flight: not pipelined")
	else:
		print("  OK   %d commands sent while an ack was in flight" % bursts)
	print("PIPELINE GATE: checks=%d failed=%d" % [checks, failed])
	print("PIPELINE GATE ", "PASS" if failed == 0 else "FAIL")
	quit(0 if failed == 0 else 1)
