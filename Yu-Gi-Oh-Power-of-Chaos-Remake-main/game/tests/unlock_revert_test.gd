extends SceneTree
## Revertir el desbloqueo por codigo: unlock_all guarda la coleccion real y
## revert_unlock_all la devuelve intacta; sin copia previa no toca nada.
##   godot --headless --path game --script res://tests/unlock_revert_test.gd
## El cuerpo va diferido para que los autoloads (CardDB, Paths) ya esten listos.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fail += 1


func _run() -> void:
	# Carga en runtime: en modo -s los autoloads (Paths, CardDB) aun no existen
	# cuando se compila el propio test, asi que preload fallaria aqui.
	var SaveDataScript: GDScript = load("res://autoload/save_data.gd")

	# Desbloquear y revertir devuelve la coleccion identica.
	var sd: Node = SaveDataScript.new()
	sd.data = {"version": 2, "collection": {"100": 1, "200": 2}}
	sd.unlock_all()
	_check("unlock guarda copia pre_unlock", sd.has_unlock_snapshot())
	_check("la copia tiene la coleccion real", sd.data["pre_unlock"] == {"100": 1, "200": 2})
	# Lo que haria el codigo con cartas disponibles: todo sube a 3 copias.
	sd.data["collection"] = {"100": 3, "200": 3, "300": 3}
	sd.data["all_cards_unlocked"] = true
	_check("revertir devuelve true", sd.revert_unlock_all())
	_check("coleccion identica a la real", sd.data["collection"] == {"100": 1, "200": 2})
	_check("marca all_cards_unlocked limpia", sd.data["all_cards_unlocked"] == false)
	_check("copia pre_unlock consumida", not sd.has_unlock_snapshot())

	# Segundo desbloqueo no pisa la copia de la coleccion real.
	var sd2: Node = SaveDataScript.new()
	sd2.data = {"version": 2, "collection": {"100": 1}}
	sd2.unlock_all()
	sd2.data["collection"] = {"100": 3, "300": 3}
	sd2.unlock_all()
	_check("re-desbloquear conserva la primera copia", sd2.data["pre_unlock"] == {"100": 1})

	# Sin copia previa: revertir es seguro y no toca la coleccion.
	var sd3: Node = SaveDataScript.new()
	sd3.data = {"version": 2, "collection": {"100": 2}}
	_check("sin copia, revertir devuelve false", not sd3.revert_unlock_all())
	_check("sin copia, coleccion intacta", sd3.data["collection"] == {"100": 2})
	_check("sin copia, no crea marca", not sd3.data.has("all_cards_unlocked") or sd3.data["all_cards_unlocked"] != true)

	if _fail == 0:
		print("revertir desbloqueo: ok")
	else:
		print("revertir desbloqueo: %d fallos" % _fail)
	quit(1 if _fail > 0 else 0)
