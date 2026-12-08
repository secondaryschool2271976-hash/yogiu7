extends SceneTree
## Descarte sin respuesta en red: el motor pide descartar y el jugador no contesta.
##   godot --headless --path game --script res://tests/online_auto_discard_test.gd
## Un "No" no cierra ese dialogo; hay que elegir una carta. La eleccion es la primera ranura
## elegible, nunca la mejor: la maquina completa la accion, no juega por el jugador.

var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		failures.append("%s: %s" % [name, detail])
	print("%s %s%s" % ["ok  " if ok else "FALLA", name, "" if ok else " -> " + detail])


func _run() -> void:
	await process_frame
	_check("una mano con cartas se descarta sola", OnlineTurnTimer.auto_hand_slot(5) == 0,
		"slot=%d" % OnlineTurnTimer.auto_hand_slot(5))
	_check("la eleccion no depende del tamano de la mano", OnlineTurnTimer.auto_hand_slot(2) == 0,
		"slot=%d" % OnlineTurnTimer.auto_hand_slot(2))
	_check("mano vacia no pulsa nada", OnlineTurnTimer.auto_hand_slot(0) == -1,
		"slot=%d" % OnlineTurnTimer.auto_hand_slot(0))
	if failures.is_empty():
		print("descarte automatico: todas las comprobaciones pasan")
		quit(0)
	else:
		print("descarte automatico: %d fallos" % failures.size())
		for f in failures:
			print("  - " + f)
		quit(1)
