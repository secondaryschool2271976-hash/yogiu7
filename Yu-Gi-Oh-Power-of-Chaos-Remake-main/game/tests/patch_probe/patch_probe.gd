extends Node
## Medidor del parche: corre gestos reales contra core/mobile_pointer.gd y dice cual implementacion
## esta viva. Sirve para probar un parche montado sobre un build base, no solo el build.
##
##   godot --headless --main-pack base.pck res://tests/patch_probe/patch_probe.tscn -- \
##       --mobile-controls=true --report=/tmp/probe.json
##
## Las armas 1-2 y 4 son CONTROL: tienen que dar lo mismo en el build base y con el parche montado.
## El arma 3 es la que distingue 1.9.7 de 1.9.8: un arrastre de 20 px con la suelta dentro de la
## espera de _begin_drag (2/NativeClock.HZ = 66 ms a 30 Hz). Sin el parche la suelta se la come
## _drag_starting y no hay toque; con el parche el arrastre no llega a abrirse (DRAG_SLOP=24) y la
## suelta es un toque. Sale con codigo 1 si alguna arma falla.

const Stub := preload("res://tests/tap_intent/deck_editor.gd")
const PROBE_ARMS := {
	"tap": true,
	"jitter12": true,
	"drift20": false,  # esperado en el build base; con el parche pasa a true
	"drag40": false,
}

var _fails := 0
var _rows: Array = []
var _stub: Node2D
var _mp: CanvasLayer


func _ready() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])
	_rows.append({"arm": name, "ok": ok, "detail": detail})
	if not ok:
		_fails += 1


func _touch(pos: Vector2, pressed: bool, idx := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	_mp._input(e)


func _drag(pos: Vector2, rel: Vector2, idx := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	e.relative = rel
	_mp._input(e)


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


## Suelta en el MISMO frame que el arrastre: cae dentro de la espera de _begin_drag por construccion,
## no por suerte de temporizador.
func _gesture_release_immediately(path: Array) -> void:
	_touch(path[0], true)
	await _frames()
	for i in range(1, path.size()):
		_drag(path[i], path[i] - path[i - 1])
	_touch(path[path.size() - 1], false)
	await _frames(12)


func _gesture(path: Array) -> void:
	_touch(path[0], true)
	await _frames()
	for i in range(1, path.size()):
		_drag(path[i], path[i] - path[i - 1])
		await _frames(1)
	_touch(path[path.size() - 1], false)
	await _frames(12)


func _reset() -> void:
	_stub.taps.clear()
	_stub.mouse_events.clear()
	_stub._trunk_scroll = 0
	_mp.cancel()


func _live_script() -> String:
	# La evidencia de que corre el script compilado correcto sale del motor, no de una creencia:
	# el .gdc que esta en el sistema de archivos virtual en este momento.
	for path in ["res://core/mobile_pointer.gdc", "res://core/mobile_pointer.gd"]:
		if FileAccess.file_exists(path):
			return "%s sha256=%s bytes=%d" % [path, FileAccess.get_sha256(path),
				FileAccess.get_file_as_bytes(path).size()]
	return "core/mobile_pointer: not found in the mounted filesystem"


func _run() -> void:
	for i in 10:
		await get_tree().process_frame
	var boot_state := "no PatchBoot autoload"
	var boot: Node = get_tree().root.get_node_or_null("PatchBoot")
	if boot != null:
		boot_state = "mounted=%s reason=%s" % [str(boot.mounted), str(boot.reason)]
	print("PATCHBOOT_STATE %s" % boot_state)
	var script_line := _live_script()
	print("LIVE_SCRIPT %s" % script_line)
	var live: Script = load("res://core/mobile_pointer.gd")
	var has_drag_slop: bool = live != null and "DRAG_SLOP" in live.get_script_constant_map()
	var drag_slop: float = float(live.get_script_constant_map().get("DRAG_SLOP", -1.0)) if has_drag_slop else -1.0
	print("LIVE_CONSTANT DRAG_SLOP=%s" % str(drag_slop))
	_mp = Game._mobile_pointer
	if not is_instance_valid(_mp):
		print("FAIL  no mobile pointer (pass --mobile-controls=true)")
		get_tree().quit(1)
		return
	_stub = Stub.new()
	Game._screen = _stub
	add_child(_stub)
	await _frames()
	var card_a := Vector2(740, 100)

	# 1. toque corto: selecciona (control)
	_reset()
	await _gesture([card_a])
	_check("tap", _stub.taps.size() == 1 and _stub.taps[0]["key"] == -2, str(_stub.taps))

	# 2. temblor de 12 px: sigue siendo toque (control)
	_reset()
	await _gesture([Vector2(740, 138), Vector2(740, 143), Vector2(740, 150)])
	_check("jitter12", _stub.taps.size() == 1 and int(_stub.taps[0]["key"]) == -2, str(_stub.taps))

	# 3. EL ARMA QUE DISTINGUE: la suelta cae dentro de la espera de _begin_drag (2/30 s = 66 ms)
	#    despues de una deriva de 20 px que SALE de la tarjeta pulsada (x 770 -> 790, el bag llega a
	#    780). Sin el parche eso abre el arrastre (20 > TAP_SLOP=16) y la suelta se convierte en un
	#    drop pendiente: el toque desaparece. Con el parche 20 < DRAG_SLOP=24 y la suelta es un toque.
	_reset()
	await _gesture_release_immediately([Vector2(770, 100), Vector2(790, 100), Vector2(790, 100)])
	# Se MIDE, no se juzga: en el build base esta arma no toca y con el parche si. El reporte lo
	# lleva como observacion para que la comparacion entre los dos arranques sea el dato.
	print("OBSERVED  drift20  taps=%d drag_starting=%s" % [_stub.taps.size(), str(_mp._drag_starting)])
	_rows.append({"arm": "drift20", "observed_taps": _stub.taps.size(), "drag_starting": _mp._drag_starting})

	# 4. arrastre de verdad: no selecciona y mueve la lista (control)
	_reset()
	await _gesture([card_a, Vector2(740, 120), Vector2(740, 150), Vector2(740, 180), Vector2(740, 260), Vector2(740, 180)])
	_check("drag40", _stub.taps.is_empty() and _stub._trunk_scroll > 0,
		"taps=%d scroll=%d" % [_stub.taps.size(), _stub._trunk_scroll])

	var report := {
		"patch_boot": boot_state,
		"live_script": script_line,
		"drag_slop": drag_slop,
		"arms": _rows,
		"failed": _fails,
	}
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			out = arg.substr("--report=".length())
	if out != "":
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  "))
		file.close()
	print("== %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
