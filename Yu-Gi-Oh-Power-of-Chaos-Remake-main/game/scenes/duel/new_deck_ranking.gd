class_name NewDeckRanking
extends RefCounted
## Orden y eleccion aleatoria de los mazos nuevos (ids 2500+).
##
## ATENCION: el orden de esta tabla es un PROXY MEDIDO, no un resultado de duelos.
## No se ha jugado ningun duelo IA contra IA: eso solo lo puede hacer el driver de tablero.
## La metrica sale de los datos de carta y del registro de pruebas del proyecto:
##   avg_atk  = media de ATK de los monstruos del mazo (dato de carta)
##   proven   = cartas distintas cuyo efecto aparece en un escenario del harness (tests/duel_harness)
##   lvl4     = monstruos distintos de nivel 4 o menos (se bajan sin sacrificio)
## Orden ascendente por avg_atk, luego proven, luego lvl4. avg_atk domina, y eso SUBESTIMA los
## mazos que ganan por efecto y no por ATK (el HERO de trampas, el Red-Eyes de cementerio).
## Cuando el rig mida un duelo por mazo contra kaiba_k, el resultado medido sustituye a la fila
## que discrepe: basta reordenar esta tabla, ningun mazo lleva el orden dentro.
##
## Las bandas (tier) son la dificultad declarada de cada mazo y NO siempre coinciden con el
## puesto del proxy: new_hero_city es "normal" pero cae por debajo de un "easy". La eleccion
## aleatoria usa la banda, no el puesto, para no romper la progresion declarada.

const DECKS := [
	{"rank": 1, "path": "joey/file/new_red_eyes_rookie.json", "game": "joey", "tier": "easy", "avg_atk": 1060.7, "proven": 4, "lvl4": 13, "main": 40},
	{"rank": 2, "path": "yugi/file/new_hero_rookie.json", "game": "yugi", "tier": "easy", "avg_atk": 1133.3, "proven": 7, "lvl4": 15, "main": 40},
	{"rank": 3, "path": "yugi/file/new_hero_city.json", "game": "yugi", "tier": "normal", "avg_atk": 1550.0, "proven": 5, "lvl4": 7, "main": 42},
	{"rank": 4, "path": "kaiba/file/new_armed_rookie.json", "game": "kaiba", "tier": "easy", "avg_atk": 1607.1, "proven": 3, "lvl4": 12, "main": 40},
	{"rank": 5, "path": "kaiba/file/new_cyber_core.json", "game": "kaiba", "tier": "normal", "avg_atk": 1625.0, "proven": 8, "lvl4": 5, "main": 40},
	{"rank": 6, "path": "joey/file/new_red_eyes_core.json", "game": "joey", "tier": "normal", "avg_atk": 1781.2, "proven": 11, "lvl4": 5, "main": 41},
	{"rank": 7, "path": "yugi/file/new_hero_legend.json", "game": "yugi", "tier": "hard", "avg_atk": 1800.0, "proven": 8, "lvl4": 6, "main": 41},
	{"rank": 8, "path": "joey/file/new_red_eyes_apex.json", "game": "joey", "tier": "hard", "avg_atk": 2033.3, "proven": 12, "lvl4": 2, "main": 43},
	{"rank": 9, "path": "kaiba/file/new_chaos_apex.json", "game": "kaiba", "tier": "hard", "avg_atk": 3055.6, "proven": 13, "lvl4": 0, "main": 40},
	{"rank": 10, "path": "yugi/file/new_gods_judgment.json", "game": "yugi", "tier": "hard", "avg_atk": 3500.0, "proven": 18, "lvl4": 0, "main": 40},
]

## Peso de cada banda en la eleccion aleatoria: se sortea banda primero (facil pesa mas, para que
## un principiante no caiga en el mazo mas duro) y despues un mazo dentro de la banda.
const BAND_WEIGHTS := {"easy": 3, "normal": 2, "hard": 1}


## `game` vacio = cualquier personaje. Con personaje, el rival solo puede sacar mazos de su propio
## juego: el rival es el personaje y su mazo debe parecer suyo (decision de producto, 5 dic).
static func decks_in_band(band: String, game := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in DECKS:
		if game != "" and str(entry.get("game", "")) != game:
			continue
		if band == "" or str(entry.get("tier", "")) == band:
			out.append(entry)
	return out


## Ruta de un mazo nuevo al azar. `draw` es el mismo generador que usa el resto del titulo.
static func random_deck(draw: Callable, band := "", game := "") -> String:
	var chosen_band := band
	if chosen_band == "":
		var total := 0
		for b in BAND_WEIGHTS:
			total += int(BAND_WEIGHTS[b])
		var roll := int(draw.call()) % maxi(1, total)
		for b in ["easy", "normal", "hard"]:
			roll -= int(BAND_WEIGHTS[b])
			if roll < 0:
				chosen_band = b
				break
		if chosen_band == "":
			chosen_band = "easy"
	var pool: Array[Dictionary] = decks_in_band(chosen_band, game)
	if pool.is_empty():
		for entry: Dictionary in DECKS:
			if game == "" or str(entry.get("game", "")) == game:
				pool.append(entry)
	if pool.is_empty():
		pool = decks_in_band("", game)
	return str(pool[int(draw.call()) % pool.size()].get("path", ""))


## Ids de un mazo que las tablas del motor no pueden resolver. Un id asi juega otra carta en
## silencio, que es peor que un error: se valida antes de dejar el mazo en la lista.
static func invalid_ids(deck: Dictionary, tables: CardTables) -> Array[int]:
	var bad: Array[int] = []
	for zone in ["main", "fusion", "side"]:
		for raw in deck.get(zone, []):
			var cid := int(raw)
			var card: Dictionary = CardDB.by_id(cid)
			if card.is_empty() or int(card.get("pack", 0)) & 7 == 0 or not CardDB.has_card_art(card) or tables.index_of_exact(cid) < 0:  # index_of() contesta NOT_FOUND, nunca 0
				if not bad.has(cid):
					bad.append(cid)
	return bad
