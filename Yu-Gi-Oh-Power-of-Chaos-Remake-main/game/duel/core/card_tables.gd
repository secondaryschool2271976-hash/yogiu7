class_name CardTables
extends RefCounted
## Tablas de cartas tal como las consulta el motor del duelo (data/common/bin).
##
## El motor guarda en memoria el INDICE de la carta (12 bits) y lo traduce cuando hace falta:
##   id_of(indice)     = CARD_ID.bin[indice]   (FUN_00401a70; 0xffff si se sale de la tabla)
##   index_of(id)      = CARD_IntID.bin[id % 2000] + (id >= 2000)   (FUN_00401ad0;
##                       0xffff si el id es de una fila de extra_cards.json que no se cargo)
##   prop(indice)      = CARD_Prop.bin[indice]  (FUN_00401a20)
## Los .ydc, los .ydr y los argumentos de los comandos usan el id ("internal_id" en cards.json).
##
## Campos de prop: bits 0-8 DEF/10, 9-17 ATK/10, 18-19 clase de monstruo, 20-24 tipo
## (21 = trampa, 22 = magia, < 21 monstruo), 25-28 nivel, 29-31 atributo.

## The engine keeps a card INDEX in twelve bits, so 4095 (0xfff) is the last value a card reference can
## carry. MAX_INDEX stops one below it: the merge refuses anything above MAX_INDEX, so no row can ever
## reach a value the twelve-bit reference would truncate. Raised from 0x7fe (2046) on 2026-12-09 with the
## mask below; the pool had 49 free slots and fills about 17 a night.
const MAX_INDEX := 0xffe
## El valor de "esta tabla no tiene esa carta". La fila 0 del paquete lo lleva tal cual
## (card_id.bin: ids[0] == 0xffff), asi que el centinela y un indice valido ya no comparten valor:
## ningun indice 0 es una carta, y ningun id real vale 0xffff. Un validador no puede confundir
## "no encontrada" con "la carta del indice 0".
##
## LA COLISION QUE ESTE CENTINELA NO ARREGLA, y que hay que leer antes de tocar nada de esto: el id 0
## es a la vez una carta de verdad (Blue-Eyes White Dragon, fila 816 de este paquete) y el valor que
## devuelve una zona vacia. El cambio del cargador le enseña al cargador que 0 es una carta; el resto
## del arbol sigue partido en dos: lo que comprueba `cid > 0` para decidir "hay carta" trata a
## Blue-Eyes como zona vacia, y lo que comprueba `== 0` para decidir "vacio" puede leer Blue-Eyes.
## Eso NO se toca aqui a proposito: es otra fila. Los dikes del propio paquete nombran 0 cero veces,
## y el unico dike del tiron nuevo que lo hace es newladder:kaiba:8:3, con tres copias - que es lo que
## se espera de un dike de Kaiba, tres Blue-Eyes.
const NOT_FOUND := 0xffff
## prop() reads the index with twelve bits (`index &= PROP_INDEX_MASK`). This was 0x7ff, which meant a row
## at 0x800 or above read ANOTHER card's stats with no error at all - a wrong ATK that looks like a real
## ATK. The mask is now the full width of the engine's card reference, and MAX_INDEX is one below it, so
## the two can no longer disagree: a legal row is always readable, and an unreadable row is never legal.
const PROP_INDEX_MASK := 0xfff
const EXTRA_CARDS_PATH := "res://assets/cards/extra_cards.json"


## Accept or refuse ONE extra_cards.json row's index. Empty string = accepted; anything else is the
## reason, printed by the merge. Static and table-free on purpose: a row with index 0x800 cannot be
## shipped to test the refusal, so the decision has to be callable on its own (tests/prop_index_guard_test.gd).
static func row_index_refusal(iid: int, index: int, taken_by: int = 0) -> String:
	if index <= 0:
		return "internal_id %d con index %d no se carga: el index debe ser 1 o mas (0 es la ranura vacia). La carta no se puede jugar." % [iid, index]
	if index > PROP_INDEX_MASK:
		# prop() masks with PROP_INDEX_MASK, so this row would read the stats of a card one mask-width below
		# it, silently.
		return "internal_id %d con index %d no se carga: prop() lee el indice con 12 bits (0x%x), asi que ese index leeria las estadisticas de OTRA carta sin ningun error. El index mas alto que la tabla puede servir es %d. La carta no se puede jugar." % [iid, index, PROP_INDEX_MASK, PROP_INDEX_MASK]
	if index > MAX_INDEX:
		return "internal_id %d con index %d no se carga: el index maximo de esta tabla es %d. La carta no se puede jugar." % [iid, index, MAX_INDEX]
	if iid <= 0:
		return "internal_id %d con index %d no se carga: el internal_id debe ser mayor que 0. La carta no se puede jugar." % [iid, index]
	# MEASURED 2026-12-08: six rows placed at 2030-2034 evicted the five Legendary Knights that already held
	# those slots. ids[idx] = iid overwrote them in file order, extra_id_to_index still pointed 3500-3504 at the
	# slots, and the engine answered "UNKNOWN CARD 3504" while every gate stayed green (leg_all.json: 10 GREEN
	# before, 4 GREEN and 44 failures after). The slot is the card, so a second row on it is a silent eviction.
	if taken_by > 0 and taken_by != iid:
		return "internal_id %d con index %d no se carga: ese index ya lo ocupa internal_id %d (la tabla base o una fila anterior de este mismo archivo). Dos filas en el mismo index se pisan (ids[idx] = iid) y la carta que ya estaba desaparece sin ningun error. La carta no se puede jugar." % [iid, index, taken_by]
	return ""

var ids := PackedInt32Array()
var int_ids := PackedInt32Array()
var props := PackedInt64Array()
var packs := PackedInt32Array()
var extra_id_to_index := {}
var effect_aliases := {}
## Ids que extra_cards.json declara y el merge rechazo (index fuera de la tabla).
## index_of() los rechaza con 0xffff en vez de caer en el indice de otra carta.
var refused_extra_ids := {}


func load_from(data_dir: String) -> bool:
	var bin_dir := data_dir.path_join("common/bin")
	var id_bytes := FileAccess.get_file_as_bytes(bin_dir.path_join("card_id.bin"))
	var int_bytes := FileAccess.get_file_as_bytes(bin_dir.path_join("card_intid.bin"))
	var prop_bytes := FileAccess.get_file_as_bytes(bin_dir.path_join("card_prop.bin"))
	var pack_bytes := FileAccess.get_file_as_bytes(bin_dir.path_join("card_pack.bin"))
	if id_bytes.is_empty() or int_bytes.is_empty() or prop_bytes.is_empty() or pack_bytes.is_empty():
		return false
	ids.resize(id_bytes.size() / 2)
	for i in ids.size():
		ids[i] = id_bytes.decode_u16(i * 2)
	int_ids.resize(int_bytes.size() / 2)
	for i in int_ids.size():
		int_ids[i] = int_bytes.decode_u16(i * 2)
	props.resize(prop_bytes.size() / 4)
	for i in props.size():
		props[i] = prop_bytes.decode_u32(i * 4)
	packs.resize(pack_bytes.size() / 2)
	for i in packs.size():
		packs[i] = pack_bytes.decode_u16(i * 2)
	_merge_extra_cards()
	return true


func _merge_extra_cards() -> void:
	extra_id_to_index.clear()
	effect_aliases.clear()
	refused_extra_ids.clear()
	if not FileAccess.file_exists(EXTRA_CARDS_PATH):
		push_warning("card_tables: %s is missing - the duel runs without the extra card rows" % EXTRA_CARDS_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EXTRA_CARDS_PATH))
	if not parsed is Dictionary:
		push_warning("card_tables: %s did not parse as an object (%s) - the duel runs without the extra card rows" % [EXTRA_CARDS_PATH, type_string(typeof(parsed))])
		return
	var list: Variant = parsed.get("cards", [])
	if not list is Array:
		return
	var refused: Array[int] = []
	var slot_owner: Dictionary = {}
	# ids.size() before the pool is grown: a row inside this range sits on a card_id.bin slot, and a row on an
	# occupied one evicts that card exactly the way a duplicate pack row does.
	var base_slots := ids.size()
	var max_idx := ids.size()
	for raw: Variant in list:
		if raw is Dictionary:
			var idx := int(raw.get("index", 0))
			if idx > 0 and idx <= MAX_INDEX and idx + 1 > max_idx:
				max_idx = idx + 1
	if max_idx > ids.size():
		var old_n := ids.size()
		ids.resize(max_idx)
		props.resize(max_idx)
		packs.resize(max_idx)
		for i in range(old_n, max_idx):
			ids[i] = 0
			props[i] = 0
			packs[i] = 0
	for raw: Variant in list:
		if not raw is Dictionary:
			continue
		var idx := int(raw.get("index", 0))
		var iid := int(raw.get("internal_id", 0))
		# One decision, one function: row_index_refusal() says yes or says why, and a test can call it
		# with an index the pool does not contain (see tests/prop_index_guard_test.gd).
		var taken := int(slot_owner.get(idx, 0))
		if taken == 0 and idx > 0 and idx < base_slots:
			taken = int(ids[idx])
		var why := row_index_refusal(iid, idx, taken)
		if why != "":
			push_error("extra_cards.json: %s" % why)
			if iid > 0:
				refused.append(iid)
			continue
		ids[idx] = iid
		props[idx] = int(raw.get("prop", 0))
		packs[idx] = int(raw.get("pack", 7))
		slot_owner[idx] = iid
		extra_id_to_index[iid] = idx
		var alias_id := int(raw.get("effect_alias", 0))
		if alias_id > 0:
			effect_aliases[iid] = alias_id
	for refused_id in refused:
		if not extra_id_to_index.has(refused_id):
			refused_extra_ids[refused_id] = true


## FUN_00401a70
func id_of(index: int) -> int:
	index &= 0xffff
	if index > MAX_INDEX or index >= ids.size():
		return NOT_FOUND
	return ids[index]


## FUN_00401ad0
func index_of(card_id: int) -> int:
	card_id &= 0xffff
	if extra_id_to_index.has(card_id):
		return int(extra_id_to_index[card_id])
	# (NOT_FOUND, no 0, es "no encontrada": ver la constante. El indice 0 es la fila centinela del
	# paquete y ninguna carta vive ahi.)
	# Fila declarada por extra_cards.json que el merge rechazo: no se cae al id nativo, porque
	# int_ids[id % 2000] devuelve el indice de OTRA carta y la carta se juega como esa. 0xffff
	# es el mismo centinela que id_of() y ya lo comprueban deck_code.unresolved_ids y el gate.
	if refused_extra_ids.has(card_id):
		return NOT_FOUND
	# Un id que no tiene fila no se resuelve con la formula nativa a ciegas: int_ids[id % 2000]
	# devuelve el indice de OTRA carta y la carta se juega como esa, sin ningun error (un id
	# 2050 daba el indice 4). Solo se acepta el indice si la tabla devuelve ESE MISMO id; si no,
	# 0xffff, que es lo que ya devuelve id_of() cuando el indice se sale de la tabla.
	if card_id > 3999:
		return NOT_FOUND
	var base := card_id % 2000
	if base >= int_ids.size():
		return NOT_FOUND
	var index := int_ids[base] + (1 if card_id > 1999 else 0)
	if index >= 0 and index < ids.size() and ids[index] == card_id:
		return index
	return NOT_FOUND


## El indice de la carta, o -1 si esta tabla no la tiene.
##
## index_of() contesta NOT_FOUND (0xffff) a proposito - el motor compara asi - y ese es tambien el
## id de la fila centinela, asi que un validador que compare con 0 o que use el resultado como
## booleano se equivoca con las dos puntas. Esta es la forma que un validador puede comparar con < 0.
func index_of_exact(card_id: int) -> int:
	var index := index_of(card_id)
	if index == NOT_FOUND or index >= ids.size():
		return -1
	return index if int(ids[index]) == (card_id & 0xffff) else -1


func effect_id_of(card_id: int) -> int:
	return int(effect_aliases.get(card_id, card_id))


## FUN_00401a20
func prop(index: int) -> int:
	index &= PROP_INDEX_MASK
	return props[index] if index < props.size() else 0


## Tipo (bits 20-24): < 21 monstruo, 21 trampa, 22 magia.
func type_of(index: int) -> int:
	return (prop(index) >> 20) & 0x1f
