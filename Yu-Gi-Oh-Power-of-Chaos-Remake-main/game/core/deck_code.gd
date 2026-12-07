class_name DeckCode
extends RefCounted
## Codigos de dike para compartir mazos entre jugadores.
##
## El APK y el paquete de datos (307 MB) se envian por separado, asi que un dike creado con
## un paquete mas nuevo puede nombrar cartas que la otra instalacion no tiene. Aqui vive la
## comprobacion que lo detecta ANTES de escribir nada.

## Sin 0/O/1/I/L: un codigo se lee en voz alta y se teclea desde una foto.
const ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_MIN := 4
const CODE_MAX := 12
const CODE_LEN := 8
const ZONE_LIMITS := {"main": 80, "fusion": 15, "side": 15}


## Mayusculas, sin espacios ni guiones. "" si no es un codigo aceptable.
static func normalize_code(raw: String) -> String:
	var out := ""
	for ch: String in raw.strip_edges().to_upper():
		if ch == " " or ch == "-" or ch == "_":
			continue
		if ALPHABET.contains(ch):
			out += ch
	if out.length() < CODE_MIN or out.length() > CODE_MAX:
		return ""
	return out


## Caracteres que un codigo no admite, ya en mayusculas. Espacios, guiones y guiones bajos no
## cuentan: esos se quitan. Se informa de lo que sobra; nunca se sustituye por otra letra.
static func invalid_chars(raw: String) -> Array:
	var bad: Array = []
	for ch: String in raw.strip_edges().to_upper():
		if ch == " " or ch == "-" or ch == "_":
			continue
		if not ALPHABET.contains(ch) and not bad.has(ch):
			bad.append(ch)
	return bad


## El alfabeto tal cual, para que el mensaje de error diga lo que si se admite.
static func alphabet() -> String:
	return ALPHABET


static func generate_code(rng: RandomNumberGenerator) -> String:
	var out := ""
	for i in CODE_LEN:
		out += ALPHABET[rng.randi_range(0, ALPHABET.length() - 1)]
	return out


## Ids de carta que el paquete de `tables` no puede resolver.
##
## index_of() NUNCA devuelve -1 (duel/core/card_tables.gd:100): un id que el paquete no trae
## cae en int_ids[id % 2000] + 1, el indice de una carta BASE, y el dike se carga con la carta
## equivocada y sin ningun error. La unica prueba honesta es que el indice vuelva al mismo id.
static func unresolved_ids(deck: Dictionary, tables) -> Array:
	var bad: Array = []
	if tables == null:
		return bad
	for zone: String in ["main", "fusion", "side"]:
		for raw: Variant in deck.get(zone, []):
			var cid := int(raw)
			if cid <= 0 or cid > 0xffff:
				if not bad.has(cid):
					bad.append(cid)
				continue
			var idx := int(tables.index_of(cid))
			if idx == 0 or int(tables.id_of(idx)) != cid:
				if not bad.has(cid):
					bad.append(cid)
	return bad


## Ids que resuelven en el paquete pero el importador tiraria sin decir nada.
##
## import_ydc_to_all_games (autoload/save_data.gd) salta toda carta con is_playable_card(id)
## falsa: el dike se guarda con menos cartas y el jugador lee que se importo. Un codigo que
## viene de otra instalacion puede traerlas, asi que se nombran antes de escribir nada.
static func unplayable_ids(deck: Dictionary, is_playable: Callable) -> Array:
	var bad: Array = []
	for zone: String in ["main", "fusion", "side"]:
		for raw: Variant in deck.get(zone, []):
			var cid := int(raw)
			if cid <= 0:
				continue
			if not bool(is_playable.call(cid)):
				if not bad.has(cid):
					bad.append(cid)
	return bad


static func describe(ids: Array) -> String:
	var parts := PackedStringArray()
	for id: Variant in ids:
		parts.append(str(int(id)))
	return ", ".join(parts)


## {"main": [...], "fusion": [...], "side": [...]} desde la respuesta del relay, o {} si el
## cuerpo no es un dike valido.
static func deck_from_json(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var src: Dictionary = value
	var out := {"main": [], "fusion": [], "side": []}
	for zone: String in ["main", "fusion", "side"]:
		var list: Variant = src.get(zone, [])
		if not list is Array:
			return {}
		var ids: Array = []
		for raw: Variant in list:
			var cid := int(raw)
			if cid <= 0 or cid > 0xffff:
				return {}
			if ids.size() >= int(ZONE_LIMITS[zone]):
				return {}
			ids.append(cid)
		out[zone] = ids
	var total: int = (out["main"] as Array).size() + (out["fusion"] as Array).size() + (out["side"] as Array).size()
	return out if total > 0 else {}


## Payload que viaja al relay: solo las tres listas de ids.
static func payload(deck: Dictionary) -> Dictionary:
	var out := {"main": [], "fusion": [], "side": []}
	for zone: String in ["main", "fusion", "side"]:
		var ids: Array = []
		for raw: Variant in deck.get(zone, []):
			ids.append(int(raw))
		out[zone] = ids
	return out
