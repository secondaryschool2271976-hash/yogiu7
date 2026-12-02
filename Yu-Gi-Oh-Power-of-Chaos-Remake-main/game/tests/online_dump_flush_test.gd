extends SceneTree
## The Joey online event dump must not rewrite user://online_events.txt when nothing new was recorded,
## and not more often than every ONLINE_DUMP_FLUSH_MSEC. Run: godot --headless --path . -s res://tests/online_dump_flush_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _run() -> void:
	var A: GDScript = load("res://scenes/duel/joey_presentation_adapter.gd")
	A.online_dump_start(true)
	A.online_dump.append("#1 event")
	A._online_dump_dirty = true
	A._online_dump_flush_msec = -100000
	A.online_dump_flush()
	var first: int = int(A.online_dump_writes)
	_check("first flush with a new event writes once", first == 1, str(first))
	A._online_dump_flush_msec = -100000   # interval elapsed, but no new event
	A.online_dump_flush()
	_check("no new event: no second write", int(A.get("online_dump_writes")) == 1, str(A.get("online_dump_writes")))
	A.online_dump.append("#2 event")
	A._online_dump_dirty = true
	A._online_dump_flush_msec = -100000
	A.online_dump_flush()
	_check("a new event after the interval writes again", int(A.get("online_dump_writes")) == 2, str(A.get("online_dump_writes")))
	A.online_dump.append("#3 event")
	A._online_dump_dirty = true
	A.online_dump_flush()
	_check("a new event inside the interval waits", int(A.get("online_dump_writes")) == 2, str(A.get("online_dump_writes")))
	A.online_dump_flush(true)
	_check("forced flush (end of duel) writes the pending event", int(A.get("online_dump_writes")) == 3)
	_check("CONTROL: the counter is not stuck", int(A.get("online_dump_writes")) != 1)
	A.online_dump_on = false
	DirAccess.remove_absolute(A.ONLINE_DUMP_FILE)
	print("online dump flush: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
