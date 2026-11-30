extends SceneTree
## Card Effect Test hot-seat: solo el duelo normal Core usa el modo de dos humanos.
##   godot --headless --path game --script res://tests/hot_seat_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fail += 1


func _run() -> void:
	# Cargar despues del registro de autoloads: el motor usa Assets/Paths en sus dependencias.
	var duel_script: GDScript = load("res://duel/core/duel.gd")
	var tables_script: GDScript = load("res://duel/core/card_tables.gd")
	if duel_script == null or tables_script == null:
		_check("scripts del motor cargan", false)
		quit(1)
		return
	var mode_hot_seat: int = duel_script.MODE_HOT_SEAT
	var game_network: int = duel_script.GAME_NETWORK

	var normal = duel_script.new(tables_script.new())
	normal.rules_game = "yugi"
	normal.f541850(0)
	_check("duelo normal: P0 humano", normal.f5720d0(0) == 1)
	_check("duelo normal: P1 sigue CPU", normal.f5720d0(1) == 0)
	_check("duelo normal: mano rival oculta", not normal.hand_face_up(1))

	var hot = duel_script.new(tables_script.new())
	hot.rules_game = "yugi"
	hot.hot_seat = true
	hot.f541850(0)
	_check("hot-seat activa modo dos humanos", ((hot.m.u32(0xa114b4) >> 10) & 3) == mode_hot_seat)
	_check("hot-seat: P0 humano", hot.f5720d0(0) == 1)
	_check("hot-seat: P1 humano", hot.f5720d0(1) == 1)
	_check("hot-seat: mano P0 visible", hot.hand_face_up(0))
	_check("hot-seat: mano P1 visible", hot.hand_face_up(1))

	var net = duel_script.new(tables_script.new())
	net.rules_game = "yugi"
	net.hot_seat = true
	net.game_mode = game_network
	net.f541850(0)
	_check("red: hot-seat no cambia el modo", ((net.m.u32(0xa114b4) >> 10) & 3) != mode_hot_seat)
	_check("red: P1 sigue remoto/CPU", net.f5720d0(1) == 0)

	print("hot-seat: %s" % ("ok" if _fail == 0 else "%d fallos" % _fail))
	quit(1 if _fail > 0 else 0)
