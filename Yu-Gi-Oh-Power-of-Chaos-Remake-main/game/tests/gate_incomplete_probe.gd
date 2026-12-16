extends Node

## Gate probe for the "release": "incomplete" row flag (3992).
## P1: the lucky-wheel pool and the reward hand-out resolver must not offer 3992, and must still
##     offer a complete card (3989) as the positive control.
## P2: the ownership predicate and unlock_all must skip 3992, and still grant the control.
## P3: the deck editor trunk must not list 3992 even when the save already holds a copy.
## Every line is printed as "PROBE <id> ...". Run with a scratch user:// (XDG_DATA_HOME).

func _say(s: String) -> void:
	print("PROBE ", s)


func _ready() -> void:
	CardDB.load_db()
	_say("P0 cards=%d incomplete_ids=%s" % [CardDB.cards.size(), str(CardDB.incomplete_ids())])
	_say("P0b row3992_release=%s row3989_release=%s" % [
		str(CardDB.by_id(3992).get(CardDB.INCOMPLETE_KEY, "<none>")),
		str(CardDB.by_id(3989).get(CardDB.INCOMPLETE_KEY, "<none>"))])

	# ---- P1: wheel pool + hand-out resolver
	var modal_script: Script = load("res://scenes/launcher/reward_modals.gd")
	if modal_script == null:
		_say("P1 FAIL could not load reward_modals.gd")
	else:
		var modal: Node = modal_script.new()
		modal._ensure_pool()
		var pool: Array = modal._eligible_pool
		var p1_3992 := false
		var p1_3989 := false
		for c: Dictionary in pool:
			var i := int(c.get("internal_id", -1))
			if i == 3992:
				p1_3992 = true
			if i == 3989:
				p1_3989 = true
		_say("P1 pool_size=%d has_3992=%s has_3989=%s" % [pool.size(), str(p1_3992), str(p1_3989)])
		_say("P1b resolve('3992')=%d resolve('3989')=%d resolve('Slifer the Sky Dragon')=%d" % [
			int(modal._resolve_card_id("3992")),
			int(modal._resolve_card_id("3989")),
			int(modal._resolve_card_id("Slifer the Sky Dragon"))])
		modal.free()

	# ---- P2: ownership predicate + unlock_all
	_say("P2 is_playable(3992)=%s is_playable(3989)=%s" % [
		str(SaveData.is_playable_card(3992)), str(SaveData.is_playable_card(3989))])
	SaveData.data["collection"] = {}
	SaveData.unlock_all()
	_say("P2b save_path=%s" % OS.get_user_data_dir())
	_say("P2b after_unlock_all count_3992=%d count_3989=%d" % [
		SaveData.card_count(3992), SaveData.card_count(3989)])

	# ---- P3: deck editor trunk, with a copy of 3992 already in the save
	SaveData.add_card(3992, 1)
	SaveData.add_card(3989, 1)
	SaveData.save()
	_say("P3a seeded count_3992=%d count_3989=%d" % [SaveData.card_count(3992), SaveData.card_count(3989)])
	var de_script: Script = load("res://scenes/deck_editor/deck_editor.gd")
	if de_script == null:
		_say("P3 FAIL could not load deck_editor.gd")
	else:
		var de: Node = de_script.new("yugi")
		de.game = "yugi"
		de._online = false
		de._build_trunk()
		var trunk: Array = de._trunk
		var p3_3992 := false
		var p3_3989 := false
		for c: Dictionary in trunk:
			var i := int(c.get("internal_id", -1))
			if i == 3992:
				p3_3992 = true
			if i == 3989:
				p3_3989 = true
		_say("P3 trunk_size=%d has_3992=%s has_3989=%s" % [trunk.size(), str(p3_3992), str(p3_3989)])
		de.free()

	_say("DONE")
	get_tree().quit()
