extends SceneTree
## Reclamacion de abandono en red: a quien se le cobra la derrota cuando el rival avisa.
##   godot --headless --path game --script res://tests/online_forfeit_claim_test.gd
## La pregunta del jugador: "el rival no juega, se acaba el tiempo y pierdo yo". Un jugador que
## espera NO puede perder por un aviso que no cuadra con su propio estado.

var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		failures.append("%s: %s" % [name, detail])
	print("%s %s%s" % ["ok  " if ok else "FALLA", name, "" if ok else " -> " + detail])


func _run() -> void:
	await process_frame
	# El rival reclama porque cree que tengo el turno. Yo se lo estoy esperando a el: no pierdo.
	_check("el que espera no pierde por un aviso del rival",
		not OnlineTurnTimer.accept_forfeit_claim(1, 1, false), "acepto la derrota esperando al rival")
	# Mismo caso con el motor esperando su respuesta (carta o cadena): tampoco pierdo.
	_check("el que espera una respuesta no pierde",
		not OnlineTurnTimer.accept_forfeit_claim(0, 0, true), "acepto la derrota esperando una respuesta")
	# Control: si de verdad tengo el turno y no espero a nadie, el aviso es bueno y pierdo.
	_check("el que retiene el turno si pierde",
		OnlineTurnTimer.accept_forfeit_claim(1, 0, false), "rechace un aviso que era cierto")
	# Compatibilidad: un aviso de una compilacion antigua no trae datos y se acepta como antes.
	_check("aviso antiguo sin datos se acepta",
		OnlineTurnTimer.accept_forfeit_claim(-1, 1, false), "rechace un aviso antiguo")

	if failures.is_empty():
		print("reclamacion de abandono: todas las comprobaciones pasan")
		quit(0)
	else:
		print("reclamacion de abandono: %d fallos" % failures.size())
		for f in failures:
			print("  - " + f)
		quit(1)
