extends SceneTree
## Black Luster Soldier 363 + Black Luster Ritual 669: obtainable (pack, face) and granted by SaveData.unlock_all on a fresh collection.
##   godot --headless --path . --script res://tests/ritual_pair_obtainable_test.gd -- --data=/path/to/data
## LIMITS: the two "texture loads" checks are VACUOUS. CardDB.card_texture returns a generated fallback face when art is
## missing, so they pass with and without the fix (verified: they pass on the base tree). They stay only to catch a crash in
## card_texture; the face is really proven by "has art" and by a screenshot of the real duel scene.
## Not covered: online play, and a full duel from a fresh save with the pair drawn from a deck.
var fails := 0

func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		fails += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data="):
			root.get_node("/root/Paths").data_dir = a.substr(7)
	var db: Node = root.get_node("/root/CardDB")
	db.load_db()
	var sd: Node = root.get_node("/root/SaveData")
	sd.data["collection"] = {}
	sd.unlock_all()
	for iid in [363, 669]:
		var c: Dictionary = db.by_id(iid)
		_check("%d row exists" % iid, not c.is_empty(), "")
		_check("%d pack != 0" % iid, int(c.get("pack", 0)) != 0, str(c.get("pack", 0)))
		_check("%d has art" % iid, db.has_card_art(c), str(c.get("image", "")))
		_check("%d playable" % iid, sd.is_playable_card(iid), "")
		_check("%d unlock_all grants >=3" % iid, int(sd.data["collection"].get(str(iid), 0)) >= 3, str(sd.data["collection"].get(str(iid), 0)))
		_check("%d in card list filter" % iid, c.get("image") != null and (int(c.get("pack", 0)) & db.ALL_PACK_BITS) != 0, "")
		_check("%d texture loads (VACUOUS, crash guard only)" % iid, db.card_texture(iid) != null, "")
	print("== TRAILER checks=%d failed=%d" % [14, fails])
	quit(1 if fails > 0 else 0)
