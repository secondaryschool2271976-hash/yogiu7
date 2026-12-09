extends Node
## Probe: an old save must load without granting cards.
##   godot --headless --path game res://tests/save_grant_probe.tscn -- --storage=/tmp/sgp/<case> --case=<fresh|withflag|noflag>
## Three cases: a fresh save, an old save that still carries the retired extra_cards_granted flag, and an old save
## without it. The third is the one that used to hand out 3 copies of every added card on first launch.
## It prints the per-id delta as well as the total, because a total that stays the same while the composition
## changes would pass a count check and still be wrong.

const Store := preload("res://core/save_store.gd")

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _granted_save() -> Dictionary:
	## A save as the retired one-time grant left it: 3 copies of every added card, and one card the save's
	## own deck uses. After the un-grant the added cards must be gone and the deck's card must stay.
	return {
		"version": 2,
		"collection": {"2500": 3, "2501": 3, "2502": 3, "3053": 1},
		"decks": {"yugi": {"main": [3053], "fusion": [], "side": []}},
		"stats": {},
		"seen": {},
		"extra_cards_granted": true,
	}


func _old_save() -> Dictionary:
	return {
		"version": 2,
		"collection": {"3053": 1, "3700": 2},
		"decks": {},
		"stats": {},
		"seen": {},
	}


func _ready() -> void:
	var case_name := _arg("case", "noflag")
	var save_path := SaveData.path()
	var fixture: Dictionary = {}
	match case_name:
		"fresh":
			pass
		"withflag":
			fixture = _old_save()
			fixture["extra_cards_granted"] = true
		"ungrant":
			fixture = _granted_save()
		_:
			fixture = _old_save()
	if not fixture.is_empty():
		DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
		var err := Store.write_save(save_path, fixture)
		print("WROTE %s err=%d" % [save_path, err])
	SaveData.load_or_create()
	var col: Dictionary = SaveData.data.get("collection", {})
	var ids: Array = []
	var total := 0
	for k in col:
		ids.append(int(k))
		total += int(col[k])
	ids.sort()
	print("CASE %s cards=%d total_copies=%d ids=%s" % [case_name, ids.size(), total, str(ids)])
	var keys: Dictionary = {}
	var before: Dictionary = fixture.get("collection", {})
	for k in before:
		keys[k] = true
	for k in col:
		keys[k] = true
	var delta: Dictionary = {}
	for k in keys:
		var a := int(before.get(k, 0))
		var b := int(col.get(k, 0))
		if a != b:
			delta[k] = b - a
	print("CASE %s delta=%s" % [case_name, JSON.stringify(delta)])
	var ok := true
	if case_name == "ungrant":
		var gone := true
		for id in [2500, 2501, 2502]:
			var n := int(col.get(str(id), 0))
			if n != 0:
				gone = false
				print("CASE ungrant STILL_GRANTED id=%d copies=%d" % [id, n])
		var kept := int(col.get("3053", 0))
		print("CASE ungrant deck_card_3053=%d added_cards_gone=%s" % [kept, str(gone)])
		if not gone or kept < 1:
			ok = false
	elif case_name != "fresh" and not delta.is_empty():
		ok = false
	print("VERDICT %s %s" % [case_name, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)
