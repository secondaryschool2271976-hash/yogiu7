extends SceneTree
## What a patch does to an autoload's state, and whether the pool comes back.
## The hazard: patch_boot._rescript_autoloads set_script()s every autoload whose .gdc the patch
## ships. set_script does not re-run _ready but DOES reset instance state, and CardDB keeps the
## whole pool in `cards`. This measures the wipe, then measures the two guards that put it back.

var _fail := 0

func _init() -> void:
	_run.call_deferred()

func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1

## Mirrors patch_boot._reload_scripts exactly: a fresh Script object (a copy of the file, loaded
## from a different path) taken over the real path, then set_script on the live autoload.
## set_script with the CACHED resource is a no-op - the first two versions of this test proved that
## and nothing else, which is why the copy exists.
func _swap(db: Node) -> bool:
	var src := FileAccess.get_file_as_string("res://autoload/card_db.gd")
	var tmp := "res://autoload/card_db_swapcopy.gd"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(src)
	f.close()
	var fresh: Script = ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_REPLACE)
	if fresh == null:
		return false
	fresh.take_over_path("res://autoload/card_db.gd")
	db.set_script(fresh)
	return true


func _run() -> void:
	var db: Node = root.get_node_or_null("/root/CardDB")
	_check("CardDB autoload is present", db != null)
	if db == null:
		print("RESULT fails=%d" % _fail)
		quit(1)
		return
	var n0: int = db.cards.size()
	_check("pool is loaded at boot", n0 > 100, "cards=%d" % n0)
	var probe: int = int(db.cards[0].get("internal_id", 0)) if n0 > 0 else 0

	# The swap patch_boot performs.
	_check("the swap could be built", _swap(db))
	var n1: int = db.cards.size()
	_check("set_script resets the pool (the hazard is real)", n1 == 0, "cards=%d" % n1)
	var missed: Dictionary = db._by_internal_id.get(probe, {})
	_check("after the swap the internal-id map is empty too", missed.is_empty())

	# Guard 1: the accessor path.
	var hit: Dictionary = db.by_id(probe)
	var n2: int = db.cards.size()
	_check("by_id() reloads the pool", n2 == n0, "cards=%d want=%d" % [n2, n0])
	_check("by_id() still finds the card after the swap", not hit.is_empty(), "probe=%d" % probe)

	# Guard 2: the field path card_list uses, wiped again first.
	_swap(db)
	_check("second swap empties it again", db.cards.size() == 0, "cards=%d" % db.cards.size())
	if db.cards.is_empty():
		db.ensure_loaded()
	var rows := 0
	for card: Dictionary in db.cards:
		rows += 1
	_check("the field guard refills the pool before a direct read", rows == n0, "rows=%d want=%d" % [rows, n0])

	# Guard 3: structural - card_list must ask before each of its direct reads.
	var src := FileAccess.get_file_as_string("res://scenes/card_list/card_list.gd")
	var loops := src.count("for card: Dictionary in CardDB.cards:")
	var guarded := 0
	var lines := src.split("\n")
	for i in lines.size():
		if lines[i].strip_edges() == "for card: Dictionary in CardDB.cards:":
			for back in range(1, 5):
				if i - back >= 0 and lines[i - back].contains("CardDB.ensure_loaded()"):
					guarded += 1
					break
	_check("every direct field read in card_list is guarded", loops == guarded and loops > 0, "loops=%d guarded=%d" % [loops, guarded])

	print("RESULT fails=%d" % _fail)
	quit(1 if _fail else 0)
