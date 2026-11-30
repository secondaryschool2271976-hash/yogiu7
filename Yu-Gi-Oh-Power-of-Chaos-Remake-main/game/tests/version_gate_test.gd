extends SceneTree
## Compuerta de version de red: el saludo de Lan se acepta solo con el mismo PROTOCOL_VERSION.
##   godot --headless --path game --script res://tests/version_gate_test.gd
## lan.gd menciona al autoload Online, asi que la carga debe esperar al registro de autoloads:
## por eso el cuerpo va diferido (call_deferred), como en online_turn_timer_test.gd.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fail += 1


func _hello(magic: String, game_id: String, player: String, version := "") -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(2)
	p.encode_u16(0, 0xfe01)
	var text := "%s\n%s\n%s" % [magic, game_id, player]
	if version != "":
		text += "\n" + version
	p.append_array(text.to_utf8_buffer())
	return p


func _fresh(script: GDScript) -> Node:
	var lan: Node = script.new()
	lan.game = "yugi"
	return lan


func _run() -> void:
	var script: GDScript = load("res://autoload/lan.gd")
	if script == null:
		_check("lan.gd compila", false)
		print("version gate: 1 fallo")
		quit(1)
		return
	var cur: String = str(script.PROTOCOL_VERSION)
	var a := _fresh(script)
	a._on_hello(_hello("POCLAN3", "yugi", "Ana", cur))
	_check("misma version aceptada", a._hello_received and a.status_error == "" and not a._lost_pending)
	var b := _fresh(script)
	b._on_hello(_hello("POCLAN3", "yugi", "Ana", str(int(cur) + 1)))
	_check("version rival mas nueva rechazada", not b._hello_received and b.status_error == "version_mismatch" and b._lost_pending)
	var c := _fresh(script)
	c._on_hello(_hello("POCLAN3", "yugi", "Ana", str(int(cur) - 1)))
	_check("version rival mas vieja rechazada", not c._hello_received and c.status_error == "version_mismatch")
	var d := _fresh(script)
	d._on_hello(_hello("POCLAN2", "yugi", "Ana"))
	_check("compilacion antigua (sin version) rechazada", not d._hello_received and d.status_error == "version_mismatch" and d.status_detail == "old")
	var e := _fresh(script)
	e._on_hello(_hello("POCLAN3", "kaiba", "Ana", cur))
	_check("otro juego sigue invalido, no es error de version", not e._hello_received and e.status_error == "" and e._lost_pending)
	var f := _fresh(script)
	f._send_hello()
	_check("enviar saludo sin par no rompe ni marca enviado", not f._hello_sent)
	for n in [a, b, c, d, e, f]:
		n.free()
	print("version gate: %s" % ("ok" if _fail == 0 else "%d fallos" % _fail))
	quit(1 if _fail > 0 else 0)
