class_name DuelLevel
extends RefCounted
## Nivel del duelista: cada nivel son varios grupos, cada grupo con su dificultad, y el nivel
## solo sube cuando estan ganados TODOS los grupos del nivel actual.
##
## Los numeros son datos (LEVEL_TIERS): el nivel 1 tiene 4 grupos, el 2 cinco, el 3 cinco y el 4
## seis, y dentro de cada nivel los grupos van de facil a dificil. Cambiar cuantos grupos tiene
## un nivel o que dificultad lleva cada uno es editar esa lista; el panel nunca escribe 4, 5, 6
## ni 9, cuenta los grupos del nivel en curso.
##
## Guardado (aditivo, sin tocar nada existente):
##   stats.<game>.level                     indice de nivel, 1..MAX_LEVEL
##   stats.<game>.progress = {"level": N, "beaten": ["L1G0", "L1G2", ...]}
## `progress.level` es el nivel al que pertenecen las casillas ganadas: si no coincide con el
## nivel actual, se lee como vacio (un nivel nuevo empieza limpio sin borrar nada a mano).
##
## Los mazos de cada grupo salen de los mazos rival que ya existen y de su dificultad ya
## declarada (RivalDeckChoice.PRESET_DECKS): no se inventa ningun mazo. Dentro de un nivel, si
## hay que repetir dificultad, se recorren los mazos de esa dificultad en orden.
##
## Joey conserva su nivel nativo (SaveData stats.joey.level y RivalDeckChoice.joey_after_result):
## este archivo solo lo lee.

const MAX_LEVEL := 8
const REGISTRY := "res://assets/decks/new_ladder.json"

## Un grupo por nivel: cada nivel tiene SU mazo, autentico, del pack original. La tabla vive en
## assets/decks/new_ladder.json ("original"), para que el orden y los mazos se lean en un sitio.
static var _decks := {}


static func deck_table() -> Dictionary:
	if _decks.is_empty():
		# Same guard as NewLadder.registry(): a table that is not in this build is a state, not an error.
		if not FileAccess.file_exists(REGISTRY):
			return _decks
		var text := FileAccess.get_file_as_string(REGISTRY)
		if text.strip_edges() == "":
			return _decks
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			var original: Variant = parsed.get("original", {})
			if original is Dictionary:
				_decks = original
			else:
				push_error("duel_level: %s has no \"original\" object; the ladder deck table stays empty" % REGISTRY)
		else:
			push_error("duel_level: %s did not parse to an object; the ladder deck table stays empty" % REGISTRY)
	return _decks


static func group_count(_level: int) -> int:
	return 1


static func deck_for(game: String, level: int) -> String:
	var list: Array = deck_table().get(game, [])
	for entry: Dictionary in list:
		if int(entry.get("level", 0)) == level:
			return str(entry.get("deck", ""))
	return ""


static func current(game: String) -> int:
	if game == "" or not SaveData.data.has("stats"):
		return 1
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	return clampi(int(stats.get("level", 1)), 1, MAX_LEVEL)


## Grupos del nivel: [{key, index, tier, deck}]. El mazo sale del pool de esa dificultad.
## El grupo del nivel: uno solo, con el mazo autentico que le toca en la tabla.
static func groups_for(game: String, level: int) -> Array:
	var out: Array = []
	if game == "":
		return out
	var deck := deck_for(game, level)
	if deck == "":
		return out
	out.append({"key": "L%dG0" % level, "index": 0, "tier": "ladder", "deck": deck})
	return out


## Primer grupo del nivel que sigue sin ganarse: es el mazo que el rival debe usar.
## Vacio si el nivel esta completo (entonces el nivel ya habria subido) o si el personaje no
## tiene grupos (Joey).
static func next_group(game: String) -> Dictionary:
	var level := current(game)
	var done := beaten(game)
	for group: Dictionary in groups_for(game, level):
		if not done.has(str(group["key"])):
			return group
	return {}


## Casilla ganada para ese mazo, o {} si ese mazo no es de ningun grupo del nivel.
## Un nivel puede repetir mazo (hay menos mazos por dificultad que grupos), asi que se devuelve
## la primera casilla de ese mazo que siga sin ganarse: si no, una casilla repetida no se podria
## ganar nunca y el nivel no subiria.
static func cell_for(game: String, level: int, deck_path: String) -> Dictionary:
	var done := beaten(game)
	for group: Dictionary in groups_for(game, level):
		if str(group["deck"]) == deck_path and not done.has(str(group["key"])):
			return group
	return {}


## Casillas ganadas del nivel en curso. Si el guardado apunta a otro nivel, se lee vacio.
static func beaten(game: String) -> Array:
	if game == "" or not SaveData.data.has("stats"):
		return []
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	var raw: Variant = stats.get("progress", {})
	if not (raw is Dictionary):
		return []
	var p: Dictionary = raw
	if int(p.get("level", 0)) != current(game):
		return []
	var valid := {}
	for group: Dictionary in groups_for(game, current(game)):
		valid[str(group["key"])] = true
	var out: Array = []
	for key: Variant in p.get("beaten", []):
		if valid.has(str(key)):
			out.append(str(key))
	return out


static func beaten_count(game: String) -> int:
	return beaten(game).size()


static func total_cells(game: String) -> int:
	return group_count(current(game)) if game != "" and game != "joey" else 0


## Aplica una victoria al nivel. Devuelve true si la casilla contaba y no estaba ganada.
## Escribe nivel y progreso en el guardado (el llamador ya ha guardado el resto de stats).
static func apply_result(game: String, result: int, deck_path: String) -> bool:
	if game == "" or game == "joey" or result != 1:
		return false
	var level := current(game)
	var cell := cell_for(game, level, deck_path)
	if cell.is_empty():
		return false
	var done := beaten(game)
	var key := str(cell["key"])
	if done.has(key):
		return false
	done.append(key)
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	if done.size() >= group_count(level):
		stats["level"] = mini(MAX_LEVEL, level + 1)
		stats["progress"] = {"level": int(stats["level"]), "beaten": []}
	else:
		stats["progress"] = {"level": level, "beaten": done}
	SaveData.data["stats"][game] = stats
	return true


static func band_for(level: int) -> String:
	var tier := "easy"
	for band: Dictionary in [
			{"tier": "easy", "from": 1},
			{"tier": "normal", "from": 3},
			{"tier": "hard", "from": 5},
			{"tier": "expert", "from": 7}]:
		if level >= int(band["from"]):
			tier = str(band["tier"])
	return tier
