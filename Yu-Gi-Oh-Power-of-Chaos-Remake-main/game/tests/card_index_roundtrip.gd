extends SceneTree
## Build gate: index_of() must never answer with a different card's index.
##
## The native formula (duel/core/card_tables.gd, FUN_00401ad0) is
##   int_ids[id % 2000] + (id >= 2000)
## For an id the tables do not carry, that formula returns the index of ANOTHER card and the duel
## then plays the wrong card with no error anywhere: an id 2050 resolved to index 4, and a deck
## naming it loaded as whatever index 4 holds. A row that extra_cards.json declares but the merge
## rejected has the same shape, which is why the refusal has to be a property of index_of and not
## a list of known-bad ids.
##
## The property below needs no knowledge of which ids exist: every id either resolves to ITSELF
## or is refused with 0xffff. Never to a third card.
##
## Run: godot --headless --path <game> --script res://tests/card_index_roundtrip.gd -- --data=<PoC Data dir>
## Exit code 0 = the property holds, 1 = at least one id resolves to a different card.

const MAX_PROBED := 3999
const EXTRA_CARDS := "res://assets/cards/extra_cards.json"
const MAX_LISTED := 40

var _failures := 0
var _listed := 0
var _resolved := 0
var _refused := 0
var _cards: CardTables


func _init() -> void:
	var data_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data_dir = arg.substr("--data=".length())
	if data_dir == "":
		printerr("GATE ERROR: falta --data=<PoC Data dir>")
		quit(1)
		return
	_cards = CardTables.new()
	if not _cards.load_from(data_dir):
		printerr("GATE ERROR: no se pudieron leer las tablas de cartas de %s" % data_dir)
		quit(1)
		return
	print("gate: tables loaded, ids=%d props=%d extra=%d" % [
			_cards.ids.size(), _cards.props.size(), _cards.extra_id_to_index.size()])
	_check_no_foreign_index()
	_check_declared_rows()
	# Una tabla que rechaza de mas tambien es un fallo: cada fila que el merge acepto tiene que
	# resolver, asi que el numero de ids que resuelven no puede quedar por debajo de eso.
	if _resolved < _cards.extra_id_to_index.size():
		_fail("solo %d ids resuelven y %d filas se cargaron: index_of rechaza de mas" % [
				_resolved, _cards.extra_id_to_index.size()])
	print("gate: %d ids resolve, %d refuse, %d failures" % [_resolved, _refused, _failures])
	quit(1 if _failures > 0 else 0)


## La propiedad: un id resuelve a si mismo o se rechaza. Nunca a otra carta.
func _check_no_foreign_index() -> void:
	for id in range(0, MAX_PROBED + 1):
		var index := _cards.index_of(id)
		if index == 0xffff:
			_refused += 1
			continue
		_resolved += 1
		if index < 0 or index > CardTables.MAX_INDEX or index >= _cards.ids.size():
			_fail("id %d -> index %d fuera de la tabla" % [id, index])
			continue
		var back := _cards.id_of(index)
		if back != id:
			_fail("id %d -> index %d -> id %d: resuelve a OTRA carta" % [id, index, back])


## Control: cada fila de extra_cards.json sigue resolviendo, y a su propio index.
func _check_declared_rows() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EXTRA_CARDS))
	if not (parsed is Dictionary) or not (parsed as Dictionary).get("cards") is Array:
		_fail("extra_cards.json no se pudo leer")
		return
	var checked := 0
	for raw: Variant in (parsed as Dictionary)["cards"]:
		if not raw is Dictionary:
			continue
		var row: Dictionary = raw
		var iid := int(row.get("internal_id", 0))
		var want := int(row.get("index", 0))
		checked += 1
		var index := _cards.index_of(iid)
		if index != want:
			_fail("internal %d -> index %d, la fila dice %d" % [iid, index, want])
		elif _cards.id_of(index) != iid:
			_fail("internal %d -> index %d -> id %d" % [iid, index, _cards.id_of(index)])
	print("gate: extra_cards rows checked=%d" % checked)


func _fail(message: String) -> void:
	_failures += 1
	_listed += 1
	if _listed <= MAX_LISTED:
		printerr("GATE FAIL %s" % message)
	elif _listed == MAX_LISTED + 1:
		printerr("GATE FAIL ... (mas de %d, no se listan mas)" % MAX_LISTED)
