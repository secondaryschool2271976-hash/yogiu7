extends SceneTree
## The bundled Arabic pack (translations/arabic-cards.json) is keyed by INTERNAL_ID, not by passcode.
## reward_modals.gd used to search that dictionary by PASSCODE directly (dict.has(padded)), which answers
## a different card or nothing, with no error; it now goes through CardTranslations.by_passcode (6b2d12f5).
## This test pins the two facts that fix rests on:
##   1. by_passcode(n) answers the card whose PASSWORD is n, and nothing else.
##   2. a number that is an internal_id and NOT a passcode answers NOTHING - the old direct search would
##      have answered a stranger there, and that is the silently-wrong class this guards.
## Run: godot --headless --path game -s res://tests/card_translations_keyspace_test.gd
var failures: Array[String] = []

func _init() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)
	print(("GREEN " if ok else "RED   ") + label)

func _run() -> void:
	await process_frame
	var ct: Node = root.get_node_or_null("CardTranslations")
	check(ct != null, "CardTranslations autoload is present")
	if ct == null:
		quit(1)
		return
	var entries: Dictionary = ct.entries()
	check(entries.size() >= 1400, "the pack loaded (%d entries)" % entries.size())

	var sample_pass := ""
	var sample_name := ""
	for k: Variant in entries.keys():
		var e: Variant = entries[k]
		if not (e is Dictionary):
			continue
		var p := str((e as Dictionary).get("password", "")).strip_edges()
		if p == "" or p == "ffffffff":
			continue
		sample_pass = p.lpad(8, "0")
		sample_name = str((e as Dictionary).get("name", ""))
		break
	check(sample_pass != "", "the pack carries at least one real passcode")
	if sample_pass != "":
		var hit: Dictionary = ct.by_passcode(sample_pass)
		check(not hit.is_empty(), "by_passcode(%s) resolves" % sample_pass)
		check(str(hit.get("name", "")) == sample_name, "by_passcode(%s) answers the card that owns that passcode" % sample_pass)

	# The trap: a key that is an internal_id and not any card's passcode. The old dict search answered a
	# stranger here; by_passcode must answer nothing.
	# 1924 is the case that was measured by hand: the pack has an entry under that key (Ojama Token) and
	# nothing about it is the pool's index-1924 row. Fall back to the largest such key if it is ever absent.
	var id_like := ""
	if entries.has("1924"):
		id_like = "1924"
	else:
		for k: Variant in entries.keys():
			var key := str(k)
			if not key.is_valid_int():
				continue
			var e2: Variant = entries[k]
			if not (e2 is Dictionary):
				continue
			var p2 := str((e2 as Dictionary).get("password", "")).strip_edges()
			if p2 == "" or p2 == "ffffffff" or p2.lpad(8, "0") == key.lpad(8, "0"):
				continue
			if id_like == "" or int(key) > int(id_like):
				id_like = key
	check(id_like != "", "found an internal_id that is not its own passcode (%s)" % id_like)
	if id_like != "":
		var bad: Dictionary = ct.by_passcode(id_like)
		check(bad.is_empty(), "by_passcode(%s) answers NOTHING for an internal_id key, not a stranger" % id_like)
		var direct: Dictionary = entries
		print("NOTE the pack key %s exists in the raw dictionary: %s (that is why a direct search was wrong)" % [id_like, str(direct.has(id_like))])

	quit(0 if failures.is_empty() else 1)
