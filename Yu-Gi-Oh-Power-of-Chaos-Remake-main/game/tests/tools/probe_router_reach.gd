extends Node
## Probe: for every pool card that prints an effect, which of three states is it in?
##
##   ROUTED    CustomCardEffects.handles(id) is true - the router reaches a can_activate/resolve arm.
##   HOOKONLY  the router does not reach it, but the id is NAMED in duel code: a hook arm (on_summon_or_flip,
##             on_destroyed, on_battle_end...), a continuous modifier in ExtraCardEffects, or a reader table.
##             Not dead: handles() is not the gate for a hook, and only a cell can say whether the clause fires.
##   DEAD      the router does not reach it and the id is named nowhere in duel code. No code can run for it.
##
## WHY: a registry count and a behavioural count disagree in both directions. Counting match arms misses hook-only
## cards; counting handles() alone reports every hook-only card as dead (measured 2026-12-09: 26 pool cards failed
## handles(), 25 of them are named in code, 1 is not).
##
## Run: xvfb-run -a <godot> --path game res://tests/tools/probe_router_reach.tscn -- --data=<data dir>
func _id_named_in_code(cid: int) -> bool:
	var needle := str(cid)
	var dir := DirAccess.open("res://duel/core")
	if dir == null:
		return false
	for f in dir.get_files():
		if not f.ends_with(".gd"):
			continue
		var txt := FileAccess.get_file_as_string("res://duel/core/" + f)
		var at := txt.find(needle)
		while at >= 0:
			var before_ok: bool = at == 0 or not ("0123456789".contains(txt[at - 1]))
			var after_i: int = at + needle.length()
			var after_ok: bool = after_i >= txt.length() or not ("0123456789".contains(txt[after_i]))
			if before_ok and after_ok:
				return true
			at = txt.find(needle, at + 1)
	return false


func _ready() -> void:
	var f := FileAccess.open("res://assets/cards/extra_cards.json", FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	var cards: Array = parsed.get("cards", [])
	var routed: Array = []
	var hookonly: Array = []
	var dead: Array = []
	for c in cards:
		var cid: int = int(c.get("internal_id", 0))
		if cid <= 0:
			continue
		var cl: Array = []
		if typeof(c.get("classifications")) == TYPE_ARRAY:
			cl = c["classifications"]
		if not (("effect" in cl) or ("ritual" in cl) or ("fusion" in cl)):
			continue
		var nm := str(c["names"]["eng"])
		if CustomCardEffects.handles(cid):
			routed.append("%d|%s" % [cid, nm])
		elif _id_named_in_code(cid):
			hookonly.append("%d|%s" % [cid, nm])
		else:
			dead.append("%d|%s" % [cid, nm])
	print("PROBE routed=%d hookonly=%d dead=%d of %d effect-classified pool cards" % [routed.size(), hookonly.size(), dead.size(), routed.size() + hookonly.size() + dead.size()])
	for r in dead:
		print("DEADROW ", r)
	for r in hookonly:
		print("HOOKROW ", r)
	get_tree().quit()
