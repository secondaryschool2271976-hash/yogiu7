extends SceneTree
## Cell de los codigos de dike (importar por codigo).
##
##   A (defecto) un dike que nombra una carta que este paquete NO trae debe rechazarse y decir
##               que id falla. index_of() no devuelve -1: sin esta comprobacion el id cae en el
##               indice de una carta BASE y el dike se carga con la carta equivocada, sin error.
##   B (control) un dike legal debe seguir importando. Una validacion que lo rechaza todo
##               pareceria una correccion; el control es lo que la distingue.
##
##   godot --headless --path game --script res://tests/deck_code_import_test.gd

const DECKS := 0xa112c0
const DECK_SIZE := 0xe2

var _fail := 0
var _tables = null


func _init() -> void:
	_run.call_deferred()


func _check(title: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", title, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_fail += 1


func _run() -> void:
	var mounted: bool = ProjectSettings.load_resource_pack("res://bundled_data.pck", true)
	print("pack mounted: ", mounted)
	_tables = load("res://duel/core/card_tables.gd").new()
	if not _tables.load_from("res://data"):
		print("FAIL no card tables: the data pack is missing")
		quit(1)
		return
	var code = load("res://core/deck_code.gd")

	# --- B (control): un dike legal ---
	var legal := {"main": [1, 2, 100, 2500], "fusion": [], "side": []}
	var bad_legal: Array = code.unresolved_ids(legal, _tables)
	_check("B control: legal deck resolves", bad_legal.is_empty(), "unresolved=" + code.describe(bad_legal))

	# --- A (defecto): un id que este paquete no trae ---
	var absent := 3999
	var broken := {"main": [1, 2, absent], "fusion": [], "side": []}
	var bad: Array = code.unresolved_ids(broken, _tables)
	_check("A: absent id is named", bad.has(absent), "named=" + code.describe(bad))
	_check("A: only the absent id is named", bad.size() == 1, "named=" + code.describe(bad))

	# --- payload del relay ---
	_check("payload round trip", code.deck_from_json(code.payload(legal)) == legal)
	_check("empty deck refused", code.deck_from_json({"main": [], "fusion": [], "side": []}).is_empty())
	_check("non-numeric id refused", code.deck_from_json({"main": ["x"], "fusion": [], "side": []}).is_empty())

	# --- E: el campo normaliza lo que se puede arreglar y nombra lo que no ---
	_check("E: lowercase and separators normalise", code.normalize_code("ab-cd 2345") == "ABCD2345",
			"got=" + code.normalize_code("ab-cd 2345"))
	_check("E: the 1 in 11234b is what is named, not the b", code.invalid_chars("11234b") == ["1"],
			"named=" + code.describe(code.invalid_chars("11234b")))
	_check("E: a well formed code names nothing", code.invalid_chars("PKY4M2").is_empty(),
			"named=" + code.describe(code.invalid_chars("PKY4M2")))

	# --- C (defecto): un id que resuelve pero el importador tiraria en silencio ---
	var sd = root.get_node_or_null("/root/SaveData")
	if sd == null:
		_check("C: SaveData autoload is available", false, "autoload missing")
	else:
		var is_playable := Callable(sd, "is_playable_card")
		var dropped: Array = code.unplayable_ids({"main": [1, 2, 100, 2500], "fusion": [], "side": []}, is_playable)
		_check("C: unplayable id is named", dropped.has(100), "named=" + code.describe(dropped))
		_check("C: only the unplayable id is named", dropped.size() == 1, "named=" + code.describe(dropped))
		var clean: Array = code.unplayable_ids({"main": [1, 2, 3, 2500], "fusion": [], "side": []}, is_playable)
		_check("D control: a playable deck names nothing", clean.is_empty(), "named=" + code.describe(clean))

	# --- el punto de carga del duelo ---
	var duel_script = load("res://duel/core/duel.gd")
	var good = duel_script.new(_tables)
	good._load_deck(0, legal)
	var good_count := _deck_count(good, 0)
	_check("B control: legal deck still loads at the load site", good_count == 4, "count=%d" % good_count)
	var refused = duel_script.new(_tables)
	refused._load_deck(0, broken)
	var refused_count := _deck_count(refused, 0)
	_check("A: absent-id deck refused at the load site", refused_count == 0, "count=%d" % refused_count)

	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fail == 0 else "FAIL", _fail])
	quit(1 if _fail > 0 else 0)


func _deck_count(duel, p: int) -> int:
	return int(duel.m.u16(DECKS + p * DECK_SIZE + 0xdc))
