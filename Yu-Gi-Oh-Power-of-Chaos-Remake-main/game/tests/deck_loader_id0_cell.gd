extends SceneTree
## Cell del cargador de dikes: EL ID 0 ES UNA CARTA (Blue-Eyes White Dragon en este paquete).
##
##   A (defecto) un dike que nombra la carta 0 se rechazaba entero. Dos lineas lo hacian, en
##               core/deck_code.gd: `cid <= 0` daba el id 0 por invalido en unresolved_ids() y en
##               deck_from_json_report(), y `idx == 0` daba por ausente la fila 0 de la tabla. El
##               id 0 no resuelve al indice 0 (resuelve al 816, y la fila 0 del paquete lleva el
##               centinela 0xffff), asi que la comprobacion con 0 no protegia nada y nombraba una
##               carta que si estaba. _load_deck devolvia antes de escribir nada y el mazo quedaba
##               a cero: Kaiba L8 etapa 3 perdia sus 40 cartas, y Blue-Eyes es la carta mas jugada.
##   OJO, la colision que esta celda NO arregla: el id 0 es a la vez una carta de verdad y el valor
##               que devuelve una zona vacia. Aqui se le enseña al CARGADOR que 0 es una carta; el
##               resto del arbol sigue con las dos lecturas a la vez (ver card_tables.gd, NOT_FOUND).
##               Es otra fila, a proposito.
##   B (control) un id que el paquete NO trae sigue nombrandose, y un valor que no es un numero
##               sigue rechazandose. Una validacion que lo acepta todo pareceria una correccion.
##
##   godot --headless --path game --script res://tests/deck_loader_id0_cell.gd

const DECKS := 0xa112c0
const DECK_SIZE := 0xe2
const ABSENT := 3999

var _fail := 0
var _tables = null


func _init() -> void:
	_run.call_deferred()


func _check(title: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", title, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_fail += 1


## Las 40 cartas de una etapa del tiron nuevo, tal como las lee el cargador.
func _stage_deck(game: String, level: int, stage: int) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/decks/new_ladder.json"))
	if not parsed is Dictionary:
		return {}
	var groups: Dictionary = (parsed as Dictionary).get("characters", {}).get(game, {}).get("groups", {})
	var rows: Array = groups.get(str(level), [])
	if stage >= rows.size():
		return {}
	var main: Array = []
	for c: Variant in (rows[stage] as Dictionary).get("cards", []):
		main.append(int(c))
	var fusion: Array = []
	for c: Variant in (rows[stage] as Dictionary).get("fusion", []):
		fusion.append(int(c))
	return {"main": main, "fusion": fusion, "side": []}


func _run() -> void:
	var mounted: bool = ProjectSettings.load_resource_pack("res://bundled_data.pck", true)
	print("pack mounted: ", mounted)
	_tables = load("res://duel/core/card_tables.gd").new()
	if not _tables.load_from("res://data"):
		print("FAIL no card tables: the data pack is missing")
		quit(1)
		return
	var code = load("res://core/deck_code.gd")

	# --- la tabla: "no encontrada" y "la fila 0" son dos cosas distintas ---
	var idx0: int = int(_tables.index_of(0))
	_check("tables: card id 0 resolves to a real row", idx0 > 0 and int(_tables.id_of(idx0)) == 0,
			"index=%d id_of=%d" % [idx0, int(_tables.id_of(idx0))])
	_check("tables: NOT_FOUND is not index 0", int(_tables.NOT_FOUND) != 0 and int(_tables.id_of(0)) == int(_tables.NOT_FOUND),
			"NOT_FOUND=%d id_of(0)=%d" % [int(_tables.NOT_FOUND), int(_tables.id_of(0))])
	_check("tables: index_of_exact says -1 for a card the pack does not have",
			int(_tables.index_of_exact(ABSENT)) == -1, "got=%d" % int(_tables.index_of_exact(ABSENT)))
	_check("tables: index_of_exact says the row for card 0", int(_tables.index_of_exact(0)) == idx0,
			"got=%d want=%d" % [int(_tables.index_of_exact(0)), idx0])

	# --- A: un dike que nombra la carta 0 resuelve ---
	var with0 := {"main": [0, 0, 0, 2000, 2500], "fusion": [], "side": []}
	var bad0: Array = code.unresolved_ids(with0, _tables)
	_check("A: a deck naming card 0 resolves", bad0.is_empty(), "unresolved=" + code.describe(bad0))

	# --- A: la etapa que estaba muerta ---
	var kaiba8s3 := _stage_deck("kaiba", 8, 3)
	_check("A: Kaiba L8 stage 3 is 40 cards with Blue-Eyes x3", (kaiba8s3.get("main", []) as Array).size() == 40
			and (kaiba8s3["main"] as Array).count(0) == 3,
			"n=%d zeros=%d" % [(kaiba8s3.get("main", []) as Array).size(), (kaiba8s3.get("main", []) as Array).count(0)])
	var bad_stage: Array = code.unresolved_ids(kaiba8s3, _tables)
	_check("A: Kaiba L8 stage 3 resolves", bad_stage.is_empty(), "unresolved=" + code.describe(bad_stage))

	# --- A: y el punto de carga del duelo escribe las 40 ---
	var duel_script = load("res://duel/core/duel.gd")
	var loaded = duel_script.new(_tables)
	loaded._load_deck(1, kaiba8s3)
	var count := int(loaded.m.u16(DECKS + DECK_SIZE + 0xdc))
	_check("A: Kaiba L8 stage 3 loads 40 cards at the load site", count == 40, "count=%d" % count)

	# --- B (control): lo que si debe rechazarse sigue rechazandose ---
	var broken := {"main": [0, 2000, ABSENT], "fusion": [], "side": []}
	var bad: Array = code.unresolved_ids(broken, _tables)
	_check("B control: an absent id is still named", bad.size() == 1 and bad.has(ABSENT), "named=" + code.describe(bad))
	_check("B control: a non-numeric id is still refused",
			code.deck_from_json({"main": ["x"], "fusion": [], "side": []}).is_empty())
	_check("B control: a deck code carrying card 0 imports", not code.deck_from_json(
			{"main": [0, 0, 0, 2000], "fusion": [], "side": []}).is_empty())
	var refused = duel_script.new(_tables)
	refused._load_deck(0, broken)
	var refused_count := int(refused.m.u16(DECKS + 0xdc))
	_check("B control: an absent-id deck is still refused at the load site", refused_count == 0,
			"count=%d" % refused_count)

	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fail == 0 else "FAIL", _fail])
	quit(1 if _fail > 0 else 0)
