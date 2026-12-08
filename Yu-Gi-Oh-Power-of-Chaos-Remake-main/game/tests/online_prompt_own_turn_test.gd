extends SceneTree
## Un aviso abierto con MI turno tiene que responderse solo antes de que el rival pueda reclamar
## abandono, no al agotarse mi reloj de turno (120 s), que llega despues de su reclamacion (130 s).
##   godot --headless --path game --script res://tests/online_prompt_own_turn_test.gd

const STEP := 1.0 / 30.0
var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		failures.append("%s: %s" % [name, detail])
	print("%s %s%s" % ["ok  " if ok else "FALLA", name, "" if ok else " -> " + detail])


func _advance(t: OnlineTurnTimer, seconds: float, owner: int, prompt: bool) -> void:
	var e := 0.0
	while e < seconds:
		t.step(STEP, owner, prompt, false, false, false, false)
		e += STEP


func _run() -> void:
	await process_frame
	var t := OnlineTurnTimer.new()
	_advance(t, 24.0, 0, true)
	_check("aviso en mi turno no se cierra antes de 25 s", not t.auto_decline, "auto_decline=true a los 24 s")
	_advance(t, 2.0, 0, true)
	_check("aviso en mi turno se responde a los 25 s", t.auto_decline, "auto_decline=false a los 26 s")
	_check("el aviso no llega a agotar mi reloj de turno", t.turn_left > 100.0, "turn_left=%f" % t.turn_left)
	if failures.is_empty():
		print("aviso con mi turno: todas las comprobaciones pasan")
		quit(0)
	else:
		print("aviso con mi turno: %d fallos" % failures.size())
		for f in failures:
			print("  - " + f)
		quit(1)
