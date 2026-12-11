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
## Nombre de cada zona como lo lee el jugador. El dike se llama "ديك" en toda la app.
const ZONE_NAMES_AR := {"main": "الديك الأساسي", "side": "الديك الجانبي", "fusion": "ديك الدمج"}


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
			# El id 0 ES una carta: Blue-Eyes White Dragon en este paquete. "Sin carta" es un id
			# negativo, y el valor 0xffff es el centinela de la tabla (card_tables.NOT_FOUND), no un
			# id. Un `cid <= 0` aqui tiraba cualquier dike que nombrara a Blue-Eyes, entero.
			if cid < 0 or cid >= 0xffff:
				if not bad.has(cid):
					bad.append(cid)
				continue
			var idx := int(tables.index_of(cid))
			# El centinela de "no hay carta" es NOT_FOUND (0xffff, card_tables.gd), NO el indice 0:
			# la fila 0 del paquete lleva justo ese 0xffff, asi que 0 nunca es una carta y un
			# `idx == 0` daba por ausente una carta que si resolviera a la fila 0. La prueba que
			# vale es la misma de siempre y ya cubre el centinela: que la tabla devuelva ESE MISMO id.
			if idx < 0 or int(tables.id_of(idx)) != cid:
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
			# Id 0 es una carta (Blue-Eyes): solo un id negativo es "sin carta". Con `cid <= 0` la
			# carta 0 nunca se comprobaba, y el importador la tiraba sin decir nada.
			if cid < 0:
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
	var report: Dictionary = deck_from_json_report(value)
	var deck: Variant = report.get("deck", {})
	return deck if deck is Dictionary else {}


## Igual que deck_from_json, pero diciendo POR QUE se rechaza: {"ok", "deck", "error"}.
##
## Un rechazo sin motivo deja al jugador sin saber que arreglar, asi que "error" nombra la regla
## que se rompe: que zona, que carta y de que clase es en realidad.
##
## Cada zona solo admite las clases de carta que el editor deja poner en ella
## (CardDB.deck_zones_of, la misma tabla que usa _rule_ok al mover una carta): una fusion solo
## cabe en la zona de fusion. No se repara nada al cargar: mover la carta a la zona de fusion
## cambiaria el dike del jugador y tirarla le perderia una carta, y las dos cosas son peores que
## un rechazo que se explica.
static func deck_from_json_report(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return _refusal("هذا الكود لا يحتوي ديكاً صالحاً.")
	var src: Dictionary = value
	var out := {"main": [], "fusion": [], "side": []}
	for zone: String in ["main", "fusion", "side"]:
		var list: Variant = src.get(zone, [])
		if not list is Array:
			return _refusal("%s في الكود ليس قائمة بطاقات." % _zone_ar(zone))
		var ids: Array = []
		for raw: Variant in list:
			# int("x") es 0 en GDScript, y 0 ES una carta aqui (Blue-Eyes): sin esta puerta, un
			# valor no numerico se colaba como Blue-Eyes en vez de rechazarse. Un numero, o una
			# cadena que sea un entero, es un id; cualquier otra cosa no.
			if not (raw is int or raw is float or (raw is String and (raw as String).is_valid_int())):
				return _refusal("%s في الكود فيه قيمة ليست رقم بطاقة: %s." % [_zone_ar(zone), str(raw)])
			var cid := int(raw)
			# Id 0 es una carta (Blue-Eyes): el rango empieza en 0, y 0xffff es el centinela de la
			# tabla, no un id. Con `cid <= 0` un codigo de dike con Blue-Eyes se rechazaba al importar.
			if cid < 0 or cid >= 0xffff:
				return _refusal("رقم البطاقة %d في %s خارج المدى (0 إلى %d)." % [cid, _zone_ar(zone), 0xfffe])
			if ids.size() >= int(ZONE_LIMITS[zone]):
				return _refusal("%s فيه أكثر من %d بطاقة." % [_zone_ar(zone), int(ZONE_LIMITS[zone])])
			var why: String = misplaced_reason(zone, cid)
			if why != "":
				return _refusal(why)
			ids.append(cid)
		out[zone] = ids
	var total: int = (out["main"] as Array).size() + (out["fusion"] as Array).size() + (out["side"] as Array).size()
	if total <= 0:
		return _refusal("هذا الكود لا يحتوي ديكاً صالحاً.")
	return {"ok": true, "deck": out, "error": ""}


## "" si la carta cid cabe en la zona; si no, el motivo con nombre: la zona, la carta y la clase
## que de verdad tiene. Un id que el paquete instalado no trae devuelve "": de ese ya se ocupa
## unresolved_ids().
static func misplaced_reason(zone: String, cid: int) -> String:
	if not is_instance_valid(CardDB):
		return ""
	var card: Dictionary = CardDB.by_id(cid)
	if card.is_empty():
		return ""
	var zones: Array = CardDB.deck_zones_of(card)
	if zone in zones:
		return ""
	var named := str(cid)
	var card_name: String = CardDB.name_of(cid)
	if card_name != "" and card_name != "?":
		named = "%d (%s)" % [cid, card_name]
	var kind: String = CardDB.type_text(card)
	if kind == "":
		return "البطاقة %s لا يمكن وضعها في %s، ومكانها %s." % [named, _zone_ar(zone), _zones_ar(zones)]
	return "البطاقة %s من نوع %s لا يمكن وضعها في %s، ومكانها %s." % [named, kind, _zone_ar(zone), _zones_ar(zones)]


static func _refusal(reason: String) -> Dictionary:
	return {"ok": false, "deck": {}, "error": reason}


static func _zone_ar(zone: String) -> String:
	return str(ZONE_NAMES_AR.get(zone, zone))


## "ديك الدمج" o "الديك الأساسي أو الديك الجانبي", en el orden de la tabla compartida.
static func _zones_ar(zones: Array) -> String:
	var parts := PackedStringArray()
	for zone: Variant in zones:
		parts.append(_zone_ar(str(zone)))
	return " أو ".join(parts)


## Payload que viaja al relay: solo las tres listas de ids.
static func payload(deck: Dictionary) -> Dictionary:
	var out := {"main": [], "fusion": [], "side": []}
	for zone: String in ["main", "fusion", "side"]:
		var ids: Array = []
		for raw: Variant in deck.get(zone, []):
			ids.append(int(raw))
		out[zone] = ids
	return out
