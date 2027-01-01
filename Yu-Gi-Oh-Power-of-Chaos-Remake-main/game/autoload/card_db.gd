extends Node
## Base de datos de cartas (data/common/db/cards.json, generada por pocx).
##
## Reparto por juego, como en el original (card_pack.bin es un campo de bits):
## - se GANAN solo las cartas del juego al que se esta jugando;
## - se pueden USAR las del juego en curso y las de los anteriores:
##   Yugi=1, Kaiba=3, Joey=7 (mascaras acumulativas del validador nativo).

## type_id de card_prop.bin (deducido de cartas conocidas, ver docs/INVENTARIO.md 4)
const TYPE_NAMES := {
	1: "Dragón", 2: "Zombi", 3: "Demonio", 4: "Piro", 5: "Serpiente Marina", 6: "Roca",
	7: "Máquina", 8: "Pez", 9: "Dinosaurio", 10: "Insecto", 11: "Bestia",
	12: "Guerrero-Bestia", 13: "Planta", 14: "Aqua", 15: "Guerrero", 16: "Bestia Alada",
	17: "Hada", 18: "Lanzador de Conjuros", 19: "Trueno", 20: "Reptil",
}
const KIND_SUFFIX := {"effect": "/Efecto", "fusion": "/Fusión", "ritual": "/Ritual"}
const TYPE_NAMES_AR := {
	1: "تنين", 2: "زومبي", 3: "شيطان", 4: "ناري", 5: "ثعبان بحر", 6: "صخري",
	7: "آلة", 8: "سمك", 9: "ديناصور", 10: "حشرة", 11: "وحش",
	12: "وحش محارب", 13: "نبات", 14: "مائي", 15: "محارب", 16: "وحش مجنح",
	17: "جنية", 18: "ساحر", 19: "رعد", 20: "زاحف",
	21: "بطاقة فخ", 22: "بطاقة سحر", 23: "طقوس", 24: "زعيم",
}
const KIND_SUFFIX_AR := {"effect": "/تأثير", "fusion": "/اندماج", "ritual": "/طقوس"}
const TYPE_NAMES_EN := {
	1: "Dragon", 2: "Zombie", 3: "Fiend", 4: "Pyro", 5: "Sea Serpent", 6: "Rock",
	7: "Machine", 8: "Fish", 9: "Dinosaur", 10: "Insect", 11: "Beast",
	12: "Beast-Warrior", 13: "Plant", 14: "Aqua", 15: "Warrior", 16: "Winged Beast",
	17: "Fairy", 18: "Spellcaster", 19: "Thunder", 20: "Reptile", 24: "Boss-Beast",
}
## Razas de monstruo ofrecidas en el filtro (type_id de card_prop.bin; 24 = divino)
const RACE_FILTER_IDS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 24]

## Grupos del editor de mazos, en el orden de las gemas del original:
## oro = normal, rojo = efecto, verde = magia, rosa = trampa, azul = ritual.
enum Group { NORMAL, EFFECT, SPELL, TRAP, RITUAL, FUSION }

## Zonas del dike en las que cabe cada grupo: la regla del editor de mazos (_rule_ok, 541950:
## una fusion solo va a la zona de fusion, el resto a cualquier zona menos esa), escrita una sola
## vez para que el editor y la carga de un codigo de dike no puedan discrepar. Las zonas se
## nombran como en DeckCode: "main", "side", "fusion".
const DECK_ZONES_BY_GROUP := {
	Group.NORMAL: ["main", "side"],
	Group.EFFECT: ["main", "side"],
	Group.RITUAL: ["main", "side"],
	Group.SPELL: ["main", "side"],
	Group.TRAP: ["main", "side"],
	Group.FUSION: ["fusion"],
}
const DECK_ZONES_MAIN := ["main", "side"]

const ALL_PACK_BITS := 1 | 2 | 4
const ORIGINAL_PACK_BITS := {"yugi": 1, "kaiba": 2, "joey": 4}
const PACK_BITS := {"yugi": ALL_PACK_BITS, "kaiba": ALL_PACK_BITS, "joey": ALL_PACK_BITS}
const USABLE_BITS := {"yugi": ALL_PACK_BITS, "kaiba": ALL_PACK_BITS, "joey": ALL_PACK_BITS}
const EXTRA_CARDS_PATH := "res://assets/cards/extra_cards.json"

var cards: Array[Dictionary] = []
var extra_cards: Array[Dictionary] = []
var _by_internal_id := {}
var _type_labels := {}
var _orig_art_map := {}
## Original rows the base game ships in no pack and without a face (pack 0, no image): internal_id -> {pack, image}.
## Gives them a pack and a face so they can be obtained and unlock_all grants them.
var _original_rows := {}
var _extra_props := {}
var _effect_aliases := {}
var _search_cache := {}
## Effect text only (no names), folded: the haystack the related-cards lookup reads.
var _text_cache := {}
## internal_id -> Array[Dictionary] of the cards whose text names it. Cleared with the pool.
var _related_cache := {}
var _name_sort_ranks := {}

## Materiales de fusion (filtros "fusion_mat" y "fusion_mat_generic"). El juego base solo los nombra
## en las tablas del motor (duel_port_e.gd FUSION2/FUSION3, leidas por fusion_recipes()); el pack
## extra los nombra en ExtraCardEffects y en las fusiones por contacto. Los ids se comparan PLEGADOS
## como los pliega el motor (2000..2499 -> +0xf830): cards.json trae 14 y 2014 para la misma carta y
## una de las dos es pack 0, asi que comparar el id crudo perderia todas las cartas plegadas.
const FUSION_WILDCARDS := [108, 257, 268, 641]  # f563b40: Diosa del Tercer Ojo, Rey de los Pantanos, Versago, Oveja Mistica #1
const FUSION_EXTRA_WILDCARDS := [2596]          # King of the Swamp: texto impreso "substitute for any 1 Fusion Material"
var _fusion_materials := {}
var _fusion_generics := {}
var _fusion_built := false
## "ok" cuando la tabla del motor se leyo; si no, el motivo (una linea en el log, nunca silencio).
var _fusion_base_state := ""


func _ready() -> void:
	load_db()


func _load_extra_pack() -> void:
	extra_cards.clear()
	_orig_art_map.clear()
	_original_rows.clear()
	_extra_props.clear()
	_effect_aliases.clear()
	if not FileAccess.file_exists(EXTRA_CARDS_PATH):
		push_warning("card_db: %s is missing - no extra cards, no original art, no effect aliases" % EXTRA_CARDS_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EXTRA_CARDS_PATH))
	if not parsed is Dictionary:
		push_warning("card_db: %s did not parse as an object (%s) - no extra cards, no original art, no effect aliases" % [EXTRA_CARDS_PATH, type_string(typeof(parsed))])
		return
	var art_map: Variant = parsed.get("original_art", {})
	if art_map is Dictionary:
		_orig_art_map = art_map
	var rows: Variant = parsed.get("original_rows", {})
	if rows is Dictionary:
		_original_rows = rows
	var extra_list: Variant = parsed.get("cards", [])
	if extra_list is Array:
		for raw: Variant in extra_list:
			if not raw is Dictionary:
				continue
			var card: Dictionary = raw
			extra_cards.append(card)
			var idx := int(card.get("index", 0))
			var iid := int(card.get("internal_id", 0))
			if idx > 0 and card.has("prop"):
				_extra_props[idx] = int(card["prop"])
			var alias_id := int(card.get("effect_alias", 0))
			if alias_id > 0:
				_effect_aliases[iid] = alias_id


func _db_cache_path() -> String:
	if Paths.storage_error or Paths.storage_dir.is_empty():
		return ""
	return Paths.storage_dir.path_join("content/card_db.cache")


func _db_cache_key() -> String:
	# El tamano del JSON no basta como clave: una edicion que conserva la longitud (2046 -> 2048,
	# 300 -> 400) daba la misma clave y servia las filas viejas. Un digest del contenido si cambia.
	# Se lee una vez por arranque, el mismo archivo que antes solo se medía.
	var extra_digest := ""
	if FileAccess.file_exists(EXTRA_CARDS_PATH):
		extra_digest = FileAccess.get_md5(EXTRA_CARDS_PATH)
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	var stamp := Paths.content_pack_stamp()
	var cards_path := Assets.resolve("common/db/cards.json")
	if stamp == "" and cards_path != "" and not cards_path.begins_with("res://"):
		stamp = "%d" % FileAccess.get_modified_time(cards_path)
	return "%s|%s|%s|%s|%s" % [Paths.data_dir, stamp, extra_digest, ver, cards_path]


func _try_load_db_cache() -> bool:
	var cache_file := _db_cache_path()
	if cache_file == "" or not FileAccess.file_exists(cache_file):
		return false
	var f := FileAccess.open(cache_file, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = f.get_var(false)
	f.close()
	if not (parsed is Dictionary) or int(parsed.get("v", 0)) != 7:
		return false
	if str(parsed.get("key", "")) != _db_cache_key():
		return false
	var cached_cards: Variant = parsed.get("cards", null)
	var cached_extra: Variant = parsed.get("extra_cards", null)
	if not (cached_cards is Array) or not (cached_extra is Array):
		return false
	cards.assign(cached_cards)
	extra_cards.assign(cached_extra)
	_orig_art_map = parsed.get("orig_art_map", {})
	_extra_props = parsed.get("extra_props", {})
	_effect_aliases = parsed.get("effect_aliases", {})
	for card: Dictionary in cards:
		_by_internal_id[int(card["internal_id"])] = card
	return true


func _save_db_cache() -> void:
	var cache_file := _db_cache_path()
	if cache_file == "" or cards.is_empty():
		return
	if DirAccess.make_dir_recursive_absolute(cache_file.get_base_dir()) != OK:
		return
	var tmp := cache_file + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_var({
		"v": 7,
		"key": _db_cache_key(),
		"cards": cards,
		"extra_cards": extra_cards,
		"orig_art_map": _orig_art_map,
		"extra_props": _extra_props,
		"effect_aliases": _effect_aliases,
	}, false)
	var err := f.get_error()
	f.close()
	if err == OK:
		DirAccess.rename_absolute(tmp, cache_file)
	else:
		DirAccess.remove_absolute(tmp)


## Las cartas base traen kind_bits (2 bits de (prop>>18)&3), que no distingue
## campo de equipo ni continuo de juego rapido, y ningun campo prop. El subtipo
## exacto (prop>>17)&7 si esta en common/bin/card_prop.bin, una palabra por index.
## Se rellena subcategory al cargar para que los filtros clasifiquen por el flag
## real de la carta y no por su nombre. Sin card_prop.bin no cambia nada.
var _native_prop_words := PackedByteArray()
var _native_prop_words_read := false


func _native_prop_word(card: Dictionary) -> int:
	var idx := int(card.get("index", 0))
	if idx <= 0:
		return 0
	if not _native_prop_words_read:
		_native_prop_words_read = true
		var path := Assets.resolve("common/bin/card_prop.bin")
		if path != "":
			_native_prop_words = FileAccess.get_file_as_bytes(path)
	if (idx + 1) * 4 > _native_prop_words.size():
		return 0
	return _native_prop_words.decode_u32(idx * 4)


func _fill_native_subcategory(card: Dictionary) -> void:
	if str(card.get("category", "")) != "spell" and str(card.get("category", "")) != "trap":
		return
	if str(card.get("subcategory", "")).strip_edges() != "":
		return
	if int(card.get("prop", 0)) != 0:
		return
	match (_native_prop_word(card) >> 17) & 7:
		1: card["subcategory"] = "counter"
		2: card["subcategory"] = "field"
		3: card["subcategory"] = "equip"
		4: card["subcategory"] = "continuous"
		5: card["subcategory"] = "quickplay"
		6: card["subcategory"] = "ritual"


func load_db() -> void:
	cards.clear()
	extra_cards.clear()
	_by_internal_id.clear()
	_type_labels.clear()
	_orig_art_map.clear()
	_extra_props.clear()
	_effect_aliases.clear()
	_search_cache.clear()
	_text_cache.clear()
	_related_cache.clear()
	_name_sort_ranks.clear()
	if _try_load_db_cache():
		return
	_load_extra_pack()
	var data: Variant = Assets.read_json("common/db/cards.json")
	if data != null:
		for card: Dictionary in data:
			var iid := int(card["internal_id"])
			if is_card_back_image(card.get("image", null), card):
				card["image"] = null
			var art_key := str(iid)
			# THIS REPAIR IS KEYED ON THE ROW, NOT ON THE ID, AND IT ONLY FIRES ON A ROW THAT ARRIVES WITH PACK 0 AND NO
			# IMAGE. A cards.json that ever ships a face for one of these ids leaves that row at pack 0 and it silently
			# becomes unobtainable again - the failure is quiet because the row still renders, so nothing looks wrong
			# until a player cannot find a card the data says exists.
			# Measured 2026-12-14 against the pack in /downloads/yogiu7: 344 base ids read pack 0 in
			# common/bin/card_pack.bin; original_rows (356 entries, every one patched to pack 7 with a face) covers 338
			# of them; the six it does not are 65535 (a sentinel row, not a card), 1903 (no text in either language, no
			# image, no pack - nothing reaches it) and the four tokens 1920-1923 (summoned, never owned).
			var orow: Variant = _original_rows.get(art_key, null)
			# A ROW HELD OUT OF THE PACKS ON PURPOSE IS NOT A ROW THAT LOST ITS PACK (2027-01-01). A held row carries
			# INCOMPLETE_KEY and pack 0, so this restore could hand it its pack back the moment someone emptied its image
			# field - a hold that undoes itself quietly, for a reason nobody would connect to the hold. The marker is the
			# row saying "this is deliberate", so the restore skips it. A row without the marker restores exactly as before.
			if orow is Dictionary and int(card.get("pack", 0)) == 0 and card.get("image", null) == null \
					and not card.has(INCOMPLETE_KEY):
				card["pack"] = int(orow.get("pack", 0))
				card["image"] = str(orow.get("image", ""))
			if _orig_art_map.has(art_key):
				var arab_img := str(_orig_art_map[art_key])
				if not is_card_back_image(arab_img, card):
					card["arab_image"] = arab_img
			elif card.has("arab_image") and is_card_back_image(card.get("arab_image", null), card):
				card.erase("arab_image")
			_fill_native_subcategory(card)
			cards.append(card)
			_by_internal_id[iid] = card
	for extra: Dictionary in extra_cards:
		var iid := int(extra["internal_id"])
		if is_card_back_image(extra.get("image", null), extra):
			extra["image"] = null
		if not _by_internal_id.has(iid):
			cards.append(extra)
			_by_internal_id[iid] = extra
	_save_db_cache()


func prop_bytes_with_extras(base_bytes: PackedByteArray) -> PackedByteArray:
	if _extra_props.is_empty():
		return base_bytes
	var max_index := base_bytes.size() / 4
	for idx: int in _extra_props:
		if idx + 1 > max_index:
			max_index = idx + 1
	var out := base_bytes.duplicate()
	if out.size() < max_index * 4:
		out.resize(max_index * 4)
	for idx: int in _extra_props:
		out.encode_u32(idx * 4, int(_extra_props[idx]))
	return out


func effect_alias_for(internal_id: int) -> int:
	return int(_effect_aliases.get(internal_id, internal_id))


## Un parche que reescribe ESTE script reinicializa el estado de instancia - set_script no vuelve a
## correr _ready - asi que `cards` puede llegar vacio a cualquier entrada publica. Medido 2026-12-19
## en 4.7.2 (ver patch_boot.gd:_rescript_autoloads): x=7 -> x=5, arr=[1] -> arr=[].
## Por eso la recarga vive aqui y no en quien llama: viaja con el script que el parche sustituye.
func ensure_loaded() -> void:
	if cards.is_empty():
		load_db()


func by_id(internal_id: int) -> Dictionary:
	ensure_loaded()
	return _by_internal_id.get(internal_id, {})


## English printed text of a card; "" when the card or its text is missing.
## MATCHING ALWAYS RUNS ON THE ENGLISH TEXT, never on the displayed one. A card is matched by the name printed on
## it, and translations are not word for word, so a match run against the Arabic or Spanish text would miss cards
## in an Arabic UI and pass in an English one - the same effect working or not depending on the language setting.
## Display stays localised; matching does not.
func text_of(internal_id: int, lang := "eng") -> String:
	var card := by_id(internal_id)
	if card.is_empty():
		return ""
	return text(card, "descriptions", lang)


## True when this card's TEXT names a specific Destiny HERO monster, e.g. "Destiny HERO - Dreadmaster".
## The test is the printed "Destiny HERO - " form, NOT the bare archetype phrase: a card that says
## "a 'Destiny HERO' monster" generically names nothing and answers false. Same rule as the offline dump in
## tools/gen_card_text_dump.py (has_specific_destiny_hero), so the two cannot drift.
## A card with no text answers false: missing text is read as "names nothing", never as "unknown".
func names_a_destiny_hero(internal_id: int) -> bool:
	return text_of(internal_id).contains("Destiny HERO - ")


## The three Sacred Beasts by printed name. Opening of the Spirit Gates (80312545) searches "1 'Uria, Lord of Searing
## Flames', 'Hamon, Lord of Striking Thunder', or 'Raviel, Lord of Phantasms', OR 1 monster that specifically lists any
## of those cards in its text", so the names are the search key and the text test below is run against them.
const SACRED_BEAST_NAMES := ["Uria, Lord of Searing Flames", "Hamon, Lord of Striking Thunder", "Raviel, Lord of Phantasms"]


## True when this card's TEXT names one of the three Sacred Beasts in full, e.g. "Hamon, Lord of Striking Thunder".
## Same rule as names_a_destiny_hero and the same rule as the offline dump in game/tools/gen_card_text_dump.py
## (lists_sacred_beast): the PRINTED NAME, not a generic phrase, so a card that says "a Sacred Beast" answers false and
## the clause cannot silently widen to the archetype. A card with no text answers false - missing text is read as
## "names nothing", never as "unknown".
func lists_a_sacred_beast(internal_id: int) -> bool:
	var t := text_of(internal_id)
	if t.is_empty():
		return false
	for n in SACRED_BEAST_NAMES:
		if t.contains(n):
			return true
	return false


## Names of every "Elemental HERO" monster in the pool, built once. Elemental HERO names carry NO dash
## ("Elemental HERO Burstinatrix"), so the by-name test cannot be one prefix string the way names_a_destiny_hero's
## "Destiny HERO - " is: it has to look for each printed name.
var _elemental_hero_names: Array[String] = []


## True when this card's TEXT names a specific "Elemental HERO" monster, e.g. "Elemental HERO Burstinatrix".
## Same rule as names_a_destiny_hero: the printed card NAME, not the bare archetype phrase, so a card that says
## 'an "Elemental HERO" monster' generically names nothing and answers false. English text, so the match does not
## move with the UI language; a card with no row answers false, which reads as "names nothing", never "unknown".
func mentions_an_elemental_hero_name(internal_id: int) -> bool:
	var t := text_of(internal_id)
	if t == "":
		return false
	if _elemental_hero_names.is_empty():
		for card in _by_internal_id.values():
			var nm := str((card.get("names", {}) as Dictionary).get("eng", ""))
			if nm.begins_with("Elemental HERO "):
				_elemental_hero_names.append(nm)
	for hero_name in _elemental_hero_names:
		if t.contains(hero_name):
			return true
	return false


func name_of(internal_id: int, lang := "") -> String:
	var card := by_id(internal_id)
	return text(card, "names", lang) if card else "?"


## Filling a language field: leave the key out when there is no text, and never write null.
## A missing key falls through to English in the line below. A key present with null returns null
## here, and str(null) prints "<null>" on the card panel instead of any text.
## A null is also invisible to a coverage check that counts absent keys: the card scores as covered
## while showing nothing. The 231 extra cards with no Spanish description are missing the key, which
## is the safe shape; copy that rather than "completing" the field with a null.
func text(card: Dictionary, field: String, language := "") -> String:
	if language == "":
		language = Assets.text_language()
	var improved := CardTranslations.text(card, field, language)
	if improved != "":
		return improved
	var values: Dictionary = card.get(field, {})
	return str(values.get(language, values.get("eng", values.get("spa", ""))))


func obtainable_in(game: String) -> Array[Dictionary]:
	return _filter(PACK_BITS[game])


func usable_in(game: String) -> Array[Dictionary]:
	return _filter(USABLE_BITS[game])


func is_usable(internal_id: int, game: String) -> bool:
	var card := by_id(internal_id)
	return not card.is_empty() and (int(card["pack"]) & USABLE_BITS[game]) != 0


const CARD_LIMITS := preload("res://core/native_card_limits.gd")


## A row the player cannot legally hold in this game: its copy limit is 0. The ORIGINAL printing of a
## card the pack also ships is one of these. 1910, 1911 and 1912 are the base table's God rows (0/0,
## type 24, password ffffffff) and OLD_FORBIDDEN gives them 0 copies in Yugi and Kaiba, while the pack's
## own rows 2500, 2501 and 2502 carry the same card at 4000/4000; original_rows gives BOTH the same face,
## so the player cannot tell them apart and can neither deck the twin nor tell why it is there. Such a
## row must not appear in the collection or in the deck editor's search. It is a view filter, not a data
## removal: the row still resolves, so a save that already references it keeps working, and a game where
## the row IS legal (1910/1911/1912 in Joey, which lists neither in JOEY_FORBIDDEN nor JOEY_LIMITED)
## keeps showing it.
## The stat a card PRINTS, for the panels that show a card's own text. A row has to store a number for the
## engine, and two God rows store 4000/4000 because that is a placeholder the duel then replaces: 2501's ATK/DEF
## come from the monsters Tributed for its summon and 2502's from the cards in your hand. Printing the stored
## 4000 in the collection and in the deck editor showed the player a number the duel never uses (measured
## 2026-12-11: panels 4000/4000, field 3600/3000 and 5000/5000). The printed forms here are the user's own
## card images, which are the authority for what these three read.
## Only the two rows his images cover are listed. 2500 Obelisk prints 4000/4000 and is not here because its
## stored value already matches.
const PRINTED_STATS := {2501: ["?", "?"], 2502: ["X000", "X000"]}


## The ATK/DEF text for a card's detail panel: the printed form when the row's number is a placeholder, the
## row's number otherwise. Returned as text so the panel does not have to know which cards are special.
##
## THIS IS THE ONLY HOME FOR THE PRINTED FORM. Two things a future reader will be tempted to change, and
## must not: (a) the DUEL FIELD is not a caller and must not become one - duel_card_stats.gd draws the LIVE
## value from the engine, and a live Slifer at 6000 with six cards in hand is the right thing to show on the
## field; the printed form belongs on the card and in the panels. (b) the POOL ROW stays numeric - the
## engine, the deck validator and the search filters all read atk/defense as numbers, so "X000" belongs to
## this formatter and never to extra_cards.json. A row holding "X000" breaks every reader of it.
func printed_stat(card: Dictionary, use_def: bool) -> String:
	var id := int(card.get("internal_id", 0))
	if PRINTED_STATS.has(id):
		return str(PRINTED_STATS[id][1 if use_def else 0])
	return str(int(card.get("defense", 0) if use_def else int(card.get("atk", 0))))


## 2026-12-19: the base table's God rows are hidden in EVERY game, not only where the copy limit is 0. His decision
## (11 Dec, by voice): keep the original printing, hide the fake. OLD_FORBIDDEN already gives 1910/1911/1912 zero
## copies in Yugi and Kaiba, but Joey lists neither as forbidden nor limited, so the pair still showed there - and
## Joey is where he owns them, which is how six rows that look like three cards reached his collection. This is a
## VIEW filter and nothing else: the row still resolves (Millennium Revelation 2610 names 1912 in
## CustomDuelOps.RA_IDS, and the 2619 cells still search 1910 out of the Deck), a save that references it keeps
## working, and the pack's own rows 2500/2501/2502 are the ones the player sees and decks.
const HIDDEN_FROM_VIEW := [1910, 1911, 1912]


func is_holdable(card: Dictionary, game: String, native: Dictionary) -> bool:
	var id := int(card.get("internal_id", 0))
	if id <= 0:
		return true
	if id in HIDDEN_FROM_VIEW:
		return false
	return CARD_LIMITS.copy_limit(game, id, native) > 0


var _fallback_face_cache: Dictionary = {}


static func card_subcategory(card: Dictionary) -> String:
	var sub := str(card.get("subcategory", "")).strip_edges().to_lower()
	if sub != "":
		return sub
	var cat := str(card.get("category", ""))
	if cat == "spell" or cat == "trap":
		var prop := int(card.get("prop", 0))
		match (prop >> 17) & 7:
			1: return "counter"
			2: return "field"
			3: return "equip"
			4: return "continuous"
			5: return "quickplay"
			6: return "ritual"
	return "normal"


static func card_abilities(card: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var raw: Variant = card.get("abilities", null)
	if raw is Array:
		for item: Variant in raw:
			var tok := str(item).strip_edges().to_lower()
			if tok != "" and tok not in out:
				out.append(tok)
	return out


## Monstruo de volteo (flip): se reconoce por el dato, no por el grupo. La bandera `abilities` trae
## "flip" en 21 cartas; otras 40 solo lo dicen en el texto impreso (Man-Eater Bug, Penguin Soldier,
## Morphing Jar...), asi que mirar solo la bandera dejaria fuera la mayoria del arquetipo.
static func is_flip_monster(card: Dictionary) -> bool:
	if str(card.get("category", "")) != "monster":
		return false
	if card_abilities(card).has("flip"):
		return true
	var desc: Dictionary = card.get("descriptions", {})
	for lang in ["eng", "spa", "ara"]:
		var raw := str(desc.get(lang, "")).strip_edges()
		if raw == "":
			continue
		var head := raw.to_upper()
		if head.begins_with("FLIP") or head.begins_with("VOLTEO"):
			return true
		if raw.begins_with("انقلاب") or raw.begins_with("قلب"):
			return true
	return false


static func card_shape_of(card: Dictionary) -> String:
	var explicit := str(card.get("card_shape", "")).strip_edges().to_lower()
	if explicit != "":
		return explicit
	var cat := str(card.get("category", ""))
	if cat == "spell" or cat == "trap":
		return "%s_%s" % [cat, card_subcategory(card)]
	if bool(card.get("divine", false)) or int(card.get("type_id", 0)) == 24:
		var iid := int(card.get("internal_id", 0))
		if iid == 2502:
			return "god_red"
		if iid == 2500:
			return "god_blue"
		return "god_gold"
	match str(card.get("monster_kind", "normal")):
		"effect": return "effect"
		"fusion": return "fusion"
		"ritual": return "ritual"
	return "normal"


func _shape_frame_colors(shape: String) -> Dictionary:
	match shape:
		"god_red":
			return {"frame": Color(0.76, 0.19, 0.17, 1.0), "trim": Color(0.95, 0.78, 0.34, 1.0), "box": Color(0.92, 0.78, 0.72, 1.0)}
		"god_blue":
			return {"frame": Color(0.18, 0.33, 0.68, 1.0), "trim": Color(0.86, 0.88, 0.96, 1.0), "box": Color(0.76, 0.82, 0.94, 1.0)}
		"god_gold":
			return {"frame": Color(0.84, 0.67, 0.22, 1.0), "trim": Color(1.0, 0.92, 0.56, 1.0), "box": Color(0.96, 0.90, 0.70, 1.0)}
		"fusion":
			return {"frame": Color(0.55, 0.35, 0.72, 1.0), "trim": Color(0.82, 0.68, 0.94, 1.0), "box": Color(0.88, 0.82, 0.92, 1.0)}
		"ritual":
			return {"frame": Color(0.28, 0.52, 0.82, 1.0), "trim": Color(0.70, 0.85, 0.98, 1.0), "box": Color(0.84, 0.90, 0.96, 1.0)}
		"effect":
			return {"frame": Color(0.80, 0.46, 0.23, 1.0), "trim": Color(0.94, 0.72, 0.52, 1.0), "box": Color(0.93, 0.84, 0.74, 1.0)}
		_:
			if shape.begins_with("spell_"):
				return {"frame": Color(0.12, 0.58, 0.50, 1.0), "trim": Color(0.54, 0.88, 0.78, 1.0), "box": Color(0.79, 0.91, 0.86, 1.0)}
			if shape.begins_with("trap_"):
				return {"frame": Color(0.70, 0.25, 0.50, 1.0), "trim": Color(0.92, 0.62, 0.78, 1.0), "box": Color(0.92, 0.80, 0.87, 1.0)}
			return {"frame": Color(0.83, 0.71, 0.41, 1.0), "trim": Color(0.95, 0.87, 0.64, 1.0), "box": Color(0.94, 0.89, 0.76, 1.0)}


func _attr_badge_color(attr_key: String, category: String) -> Color:
	if category == "spell":
		return Color(0.12, 0.74, 0.58, 1.0)
	if category == "trap":
		return Color(0.82, 0.26, 0.58, 1.0)
	match attr_key:
		"light": return Color(0.97, 0.87, 0.32, 1.0)
		"dark": return Color(0.46, 0.22, 0.62, 1.0)
		"water": return Color(0.22, 0.62, 0.95, 1.0)
		"fire": return Color(0.92, 0.28, 0.18, 1.0)
		"earth": return Color(0.62, 0.44, 0.24, 1.0)
		"wind": return Color(0.24, 0.78, 0.46, 1.0)
		"divine": return Color(0.96, 0.80, 0.26, 1.0)
	return Color(0.60, 0.58, 0.54, 1.0)


func _fill_circle(img: Image, cx: int, cy: int, radius: int, col: Color) -> void:
	var r2 := radius * radius
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if dx * dx + dy * dy <= r2:
				var px := cx + dx
				var py := cy + dy
				if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
					img.set_pixel(px, py, col)


func _fallback_face_texture(card: Dictionary, mini: bool) -> Texture2D:
	var shape := card_shape_of(card)
	var cat := str(card.get("category", "monster"))
	var attr_key := card_attribute_key(card)
	var level = clampi(int(card.get("level", 0)), 0, 12)
	var sub := card_subcategory(card)
	var key := "%s_%s_%d_%s_%d" % [shape, attr_key, level, sub, 1 if mini else 0]
	if _fallback_face_cache.has(key):
		return _fallback_face_cache[key] as Texture2D
	var w := 50 if mini else 200
	var h := 72 if mini else 290
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var palette := _shape_frame_colors(shape)
	var frame: Color = palette["frame"]
	var trim: Color = palette["trim"]
	var text_bg: Color = palette["box"]
	var border := Color(0.11, 0.10, 0.10, 1.0)
	var inner_border := frame.darkened(0.38)
	var art_bg := Color(0.08, 0.09, 0.14, 1.0)
	img.fill(border)
	var pad := 2 if mini else 6
	img.fill_rect(Rect2i(pad, pad, w - pad * 2, h - pad * 2), frame)
	if not mini:
		# Inner bevel highlight and shadow for realistic card frame depth
		img.fill_rect(Rect2i(pad, pad, w - pad * 2, 2), trim)
		img.fill_rect(Rect2i(pad, pad, 2, h - pad * 2), trim)
		img.fill_rect(Rect2i(pad, h - pad - 2, w - pad * 2, 2), inner_border)
		img.fill_rect(Rect2i(w - pad - 2, pad, 2, h - pad * 2), inner_border)
		# Title nameplate
		img.fill_rect(Rect2i(14, 12, w - 28, 22), inner_border)
		img.fill_rect(Rect2i(16, 14, w - 32, 18), trim.lightened(0.15))
		# Attribute orb
		_fill_circle(img, w - 25, 23, 8, inner_border)
		_fill_circle(img, w - 25, 23, 6, _attr_badge_color(attr_key, cat))
		if cat == "monster":
			var stars := maxi(1, level)
			var start_x := w - 20 - stars * 12
			for i in stars:
				_fill_circle(img, start_x + i * 12, 42, 4, Color(0.92, 0.25, 0.14, 1.0))
				_fill_circle(img, start_x + i * 12, 42, 2, Color(1.0, 0.88, 0.28, 1.0))
		else:
			var badge_col := Color(0.95, 0.88, 0.42, 1.0) if sub != "normal" else trim
			img.fill_rect(Rect2i(20, 38, w - 40, 8), inner_border)
			img.fill_rect(Rect2i(w - 36, 37, 14, 10), badge_col)
	var ax := 6 if mini else 20
	var ay := 12 if mini else 52
	var aw := w - ax * 2
	var ah := 36 if mini else 148
	img.fill_rect(Rect2i(ax - 1, ay - 1, aw + 2, ah + 2), inner_border)
	img.fill_rect(Rect2i(ax, ay, aw, ah), art_bg)
	var tx := 5 if mini else 16
	var ty := ay + ah + (4 if mini else 12)
	var tw := w - tx * 2
	var th := maxi(6, h - ty - (5 if mini else 14))
	img.fill_rect(Rect2i(tx - 1, ty - 1, tw + 2, th + 2), inner_border)
	img.fill_rect(Rect2i(tx, ty, tw, th), text_bg)
	if not mini and cat == "monster":
		img.fill_rect(Rect2i(tx + 6, ty + th - 14, tw - 12, 1), inner_border)
	var tex := ImageTexture.create_from_image(img)
	_fallback_face_cache[key] = tex
	return tex


static func is_card_back_image(raw_name: Variant, card: Dictionary = {}) -> bool:
	if raw_name == null:
		return true
	var base := str(raw_name).strip_edges().replace("\\", "/").get_file().get_basename().to_lower()
	if base == "" or base == "null":
		return true
	if base == "card_ura":
		return true
	if base == "token_sl":
		var names: Variant = card.get("names", {})
		var en := str(names.get("eng", "")) if names is Dictionary else ""
		return not en.ends_with(" Token")
	return false


## Ids que la fila marca como solo-offline: existen para el juego offline y el versus local, y el
## duelo online los rechaza. La marca vive en la fila ("online": "offline_only") para que la proxima
## carta la lleve consigo y no haya una lista en codigo que se quede atras.
const OFFLINE_ONLY_KEY := "online"
const OFFLINE_ONLY_VALUE := "offline_only"


func offline_only_ids() -> Array:
	var out: Array = []
	for card in cards:
		if str(card.get(OFFLINE_ONLY_KEY, "")) == OFFLINE_ONLY_VALUE:
			out.append(int(card.get("internal_id", 0)))
	return out


## Ids que la fila marca como INCOMPLETAS: la carta existe, se puede medir en el arnes, y no se
## puede ganar, ni desbloquear, ni meter en un dike hasta que sus clausulas impresas esten
## medidas. La marca vive en la fila ("release": "incomplete") por la misma razon que
## OFFLINE_ONLY_KEY: se levanta borrando un campo del dato y no hay lista en codigo que se quede
## atras. Medido 2026-12-16: 3992 se ganaba en la ruleta con dos de sus tres clausulas sin medir.
const INCOMPLETE_KEY := "release"
const INCOMPLETE_VALUE := "incomplete"


func incomplete_ids() -> Array:
	var out: Array = []
	for card in cards:
		if str(card.get(INCOMPLETE_KEY, "")) == INCOMPLETE_VALUE:
			out.append(int(card.get("internal_id", 0)))
	return out


static func is_released(card: Dictionary) -> bool:
	return str(card.get(INCOMPLETE_KEY, "")) != INCOMPLETE_VALUE


static func has_card_art(card: Dictionary) -> bool:
	if card.is_empty():
		return false
	return (not is_card_back_image(card.get("image", null), card)) or (not is_card_back_image(card.get("arab_image", null), card))


static var _face_trace_flag := -1
static var _face_trace_seen := {}


## Diagnostico del arte: por que una carta acabo dibujando el sustituto. Apagado por defecto,
## porque una linea por carta y por fotograma inunda el log. Se enciende con YGO_FACE_TRACE=1 o
## con --face-trace. Existe porque una carta sin arte y una carta que no carga dan el MISMO
## dibujo: sin esta linea, una foto no distingue las dos.
static func _face_trace_on() -> bool:
	if _face_trace_flag < 0:
		var on := OS.get_environment("YGO_FACE_TRACE") == "1"
		if not on:
			on = "--face-trace" in OS.get_cmdline_args() or "--face-trace" in OS.get_cmdline_user_args()
		_face_trace_flag = 1 if on else 0
	return _face_trace_flag == 1


static func _note_face_fallback(internal_id: int, why: String, detail: String) -> void:
	if not _face_trace_on():
		return
	var key := "%d|%s" % [internal_id, why]
	if _face_trace_seen.has(key):
		return
	_face_trace_seen[key] = true
	print("FACETRACE id=%d %s %s" % [internal_id, why, detail])


## Las caras empaquetadas en arabe llevan la descripcion IMPRESA en los pixeles, asi que una correccion hecha en
## translations/arabic-cards.json no llega al duelo: el panel muestra la fila corregida y la carta en juego sigue
## imprimiendo la vieja. core/card_face_overlay.gd dibuja la fila corregida sobre la caja de texto de la propia cara,
## solo para los ids de assets/cards/face_text_stale.json (los que la transcripcion de la cara y la fila mostrada
## discrepan). La textura compuesta se cachea por carta; el zip no se toca.
const FACE_OVERLAY_SCRIPT := preload("res://core/card_face_overlay.gd")
const FACE_STALE_PATH := "res://assets/cards/face_text_stale.json"

var _face_stale := {}
var _face_stale_loaded := false
var _face_overlay_cache := {}


func _face_is_stale(internal_id: int) -> bool:
	if not _face_stale_loaded:
		_face_stale_loaded = true
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(FACE_STALE_PATH))
		if raw is Dictionary and raw.get("ids") is Array:
			for id in raw["ids"]:
				_face_stale[int(id)] = true
		else:
			# Silent here meant "the overlay draws nothing" looked exactly like "no card needs it".
			push_warning("card_db: %s is missing or has no ids array (%s) - the face overlay draws nothing" % [FACE_STALE_PATH, type_string(typeof(raw))])
	return _face_stale.has(internal_id)


func _face_overlay(internal_id: int, tex: Texture2D, mini: bool) -> Texture2D:
	if mini or tex == null or internal_id <= 0:
		return tex
	if not _face_is_stale(internal_id):
		return tex
	if _face_overlay_cache.has(internal_id):
		return _face_overlay_cache[internal_id]
	var card := by_id(internal_id)
	var text := text(card, "descriptions", "ara")
	if text.strip_edges() == "":
		_face_overlay_cache[internal_id] = tex
		return tex
	var img: Image = tex.get_image()
	if img == null:
		_face_overlay_cache[internal_id] = tex
		return tex
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var res: Dictionary = FACE_OVERLAY_SCRIPT.composite(img, text, Assets.ui_font(), TextServer.DIRECTION_RTL)
	if not bool(res.get("ok", false)):
		# No cabe a un tamano legible: se deja la cara como esta (una linea cortada es peor que la palabra vieja).
		# Se registra el motivo: sin esto no se distingue un salto deliberado de una carta que el overlay olvido.
		push_warning("face overlay: %d left as it is (%s)" % [internal_id, str(res.get("reason", "?"))])
		_face_overlay_cache[internal_id] = tex
		return tex
	var out := ImageTexture.create_from_image(img)
	_face_overlay_cache[internal_id] = out
	return out


func card_texture(internal_id: int, mini := false, allow_defer := false) -> Texture2D:
	_queue_face_hold_sweep()
	return _face_overlay(internal_id, _card_texture_raw(internal_id, mini, allow_defer), mini)


## Decodifica ya las caras que una pantalla esta a punto de dibujar, sin pasar por el presupuesto
## diferido: las mini de `ids` y, si se pasa, la completa de `full_id`.
##
## Lo que ya esta en cache no se vuelve a decodificar, asi que repetir una pagina que se solapa con
## la anterior solo cuesta las caras nuevas. Medido el 2026-12-13 en el tip (540x960): una tecla
## nueva en la lista pedia hasta 41 mini que el cargador entregaba a 2-3 por fotograma, o sea 14-20
## fotogramas dibujando el reverso; el retroceso, con las caras ya en cache, pedia 0 caras y costaba
## 11-20 ms. La completa del panel (200x290, 16x los pixeles de una mini) va en la misma pasada
## porque es la decodificacion mas cara de la pantalla, y va siempre, aunque el tope de mini se
## haya agotado.
##
## Diagnostico: la sonda res://tests/perf_probe/type_probe.gd apaga `warm_faces_on_input` para la
## corrida de control y usa `warm_max_new` para medir el tope.
var warm_faces_on_input := true
## Caras NUEVAS por llamada; 0 = todas. Las que ya estan en cache no cuentan.
var warm_max_new := 0


func warm_faces(ids: Array, full_id := -1) -> int:
	if not warm_faces_on_input:
		return 0
	var done := 0
	var seen := {}
	for id: Variant in ids:
		var i := int(id)
		if i <= 0 or seen.has(i):
			continue
		seen[i] = true
		var before := Assets.card_face_generation()
		card_texture(i, true)
		if Assets.card_face_generation() != before:
			done += 1
			if warm_max_new > 0 and done >= warm_max_new:
				break
	if full_id > 0:
		card_texture(int(full_id), false)
	return done


## Las retenciones de _last_good_face solo existen para tapar una carga diferida pendiente:
## se leen bajo `Assets.card_defer_pending()`. En cuanto no queda nada pendiente no hay ventana
## que tapar, y seguir guardandolas es memoria que nadie suelta - medido 2026-12-12: 200 ids x
## dos tamanos dejan 400 texturas y 47.0 MB de VRAM que sobreviven a
## invalidate_card_face_cache(), y el techo del fondo es el mazo entero (2015 cartas).
## No se limita el numero de claves: el tamano ya lo limita el fondo, y un tope desalojaria
## justo la cara que una carga pendiente necesita.
##
## El barrido no puede correr al principio de una llamada: `Assets.card_defer_pending()` habla de
## la ULTIMA peticion, no del fotograma. Medido 2026-12-13 con el barrido por llamada: tras
## cambiar de estilo, la primera cara del fotograma borraba las 20 retenciones y las 20 siguientes
## dibujaban el marco vacio (las 20 con la misma firma) - justo el destello que la retencion evita,
## y con el presupuesto del fotograma gastado le pasaba a toda cara despues de la octava. Por eso
## el barrido se encola una vez por fotograma y corre al final, cuando ya se sabe si ese fotograma
## dejo alguna carga pendiente.
var _face_hold_sweep_frame := -1
## Ultimo fotograma que dejo una carga diferida pendiente (lo pone _card_texture_raw).
var _face_hold_defer_frame := -1
## Sonda (la usa tests/card_db/face_hold_release_test.gd): "settled" es el barrido normal,
## "on_call" reproduce el barrido por llamada para enseñar que rompe la garantia, y "off" deja
## las retenciones puestas para el brazo rojo de memoria.
var face_hold_release_mode := "settled"


func _queue_face_hold_sweep() -> void:
	if _last_good_face.is_empty():
		return
	if face_hold_release_mode == "off":
		return
	if face_hold_release_mode == "on_call":
		if not Assets.card_defer_pending():
			_last_good_face.clear()
		return
	var frame := Engine.get_process_frames()
	if _face_hold_sweep_frame == frame:
		return
	_face_hold_sweep_frame = frame
	_drop_face_holds_when_idle.call_deferred(frame)


func _drop_face_holds_when_idle(frame: int) -> void:
	if _last_good_face.is_empty():
		return
	# Un fotograma que tuvo que diferir una carga sigue dentro de la ventana que tapan las
	# retenciones, aunque la ultima peticion de ese fotograma haya salido bien.
	if _face_hold_defer_frame >= frame or Assets.card_defer_pending():
		return
	_last_good_face.clear()


## Ultima cara real ya cargada, por id y tamano ("<id>:<mini>"). Una carga diferida
## pendiente NO puede sustituir el marco vacio: se sigue dibujando esta hasta que la
## nueva llegue. Son referencias a texturas que Assets ya tiene en cache, no VRAM nueva.
var _last_good_face := {}


## Idioma en el que se pinta el texto, que es el que decide si se usa la cara inglesa.
func _face_language() -> String:
	if is_instance_valid(Assets) and Assets.has_method("text_language"):
		return str(Assets.text_language())
	return ""


func _card_texture_raw(internal_id: int, mini := false, allow_defer := false) -> Texture2D:
	var fallback := "common/mini/card_ura.png" if mini else "common/card/card_ura.png"
	var card := by_id(internal_id)
	if card.is_empty():
		return Assets.texture(fallback) if internal_id < 0 else _fallback_face_texture({}, mini)
	var use_classic := is_instance_valid(LauncherSettings) and LauncherSettings.card_style == "classic"
	var raw_orig: Variant = card.get("image", null)
	var raw_arab: Variant = card.get("arab_image", null)
	var orig_str := str(raw_orig) if not is_card_back_image(raw_orig, card) else ""
	var arab_str := str(raw_arab) if not is_card_back_image(raw_arab, card) else ""
	var primary_prefix := "common/mini/" if mini else "common/card/"
	var alt_prefix := "common/card/" if mini else "common/mini/"
	var candidates: Array[String] = []
	var ordered: Array[String] = []
	if use_classic:
		if orig_str != "":
			ordered.append(orig_str)
		if arab_str != "":
			ordered.append(arab_str)
	else:
		# El idioma manda tambien sobre la cara ORIGINAL de la carta, no solo sobre en_<passcode>.
		# La fila de una carta del pack puede traer dos caras: la suya (image, el arte original que
		# ya viaja instalado en el arbol de datos y esta impreso en ingles) y el escaneo arabe de
		# arab-duelists (arab_image). Con el orden de siempre el ad_ existe, gana, y el original no
		# se alcanza NUNCA: medido con el motor (2026-12-17, 4.7.2, id 1504) la cara que se dibujaba
		# en ingles era ad_67105242 y lon055.webp estaba resuelto y a un paso. 773 cartas del pack
		# tienen esa cara original, asi que en ingles va primero y el escaneo queda de respaldo.
		var english_first := _face_language() == "eng"
		if english_first and orig_str != "":
			ordered.append(orig_str)
		if arab_str != "":
			ordered.append(arab_str)
		if not english_first and orig_str != "":
			ordered.append(orig_str)
	# El idioma manda sobre la cara cuando la carta tiene cara inglesa propia: en ingles se
	# prueba en_<passcode> antes que nada y, si esa carta no la tiene, se cae a la cara de
	# siempre. La caida es por carta, no por build: ninguna carta se queda sin cara por una
	# que todavia no se ha dibujado.
	#
	# Cuando el idioma es ingles y card_style es "arab" los dos ajustes piden cosas distintas y
	# gana el IDIOMA, porque la cara es lo que el jugador tiene que poder leer; el estilo sigue
	# decidiendo el orden de las demas caras. No es un empate resuelto en silencio: se resuelve
	# aqui, y quien toque card_style tiene que leer esto antes de "arreglarlo".
	var english_faces: Array[String] = []
	if _face_language() == "eng":
		for img_name in ordered:
			var stem := img_name.get_file().get_basename()
			if stem.begins_with("ad_"):
				english_faces.append("en_" + stem.substr(3) + ".webp")
	for img_name in english_faces:
		candidates.append(primary_prefix + img_name)
	for img_name in english_faces:
		candidates.append(alt_prefix + img_name)
	for img_name in ordered:
		candidates.append(primary_prefix + img_name)
	for img_name in ordered:
		candidates.append(alt_prefix + img_name)
	var rel := ""
	for cand in candidates:
		if Assets.exists(cand):
			rel = cand
			break
	if rel == "":
		_note_face_fallback(internal_id, "no candidate", str(candidates))
		return _fallback_face_texture(card, mini)
	var face_key := "%d:%d" % [internal_id, 1 if mini else 0]
	if allow_defer:
		var deferred := Assets.texture_card_deferred(rel, "")
		if deferred != null:
			_last_good_face[face_key] = deferred
			return deferred
		# Pendiente no es lo mismo que sin arte: si la carga solo espera turno, se sigue
		# dibujando la cara anterior. El marco vacio queda para cuando no hay nada que dibujar.
		if Assets.card_defer_pending():
			_face_hold_defer_frame = Engine.get_process_frames()
			var held: Variant = _last_good_face.get(face_key, null)
			if held != null:
				return held as Texture2D
		_note_face_fallback(internal_id, "load failed (deferred):", rel)
		return _fallback_face_texture(card, mini)
	var tex := Assets.texture(rel)
	if tex != null:
		_last_good_face[face_key] = tex
		return tex
	_note_face_fallback(internal_id, "load failed:", rel)
	return _fallback_face_texture(card, mini)


func group_of(card: Dictionary) -> Group:
	match str(card.get("category", "")):
		"spell":
			return Group.SPELL
		"trap":
			return Group.TRAP
	match str(card.get("monster_kind", "normal")):
		"effect":
			return Group.EFFECT
		"fusion":
			return Group.FUSION
		"ritual":
			return Group.RITUAL
	return Group.NORMAL


## Zonas del dike ("main", "side", "fusion") donde el editor acepta esta carta. La usan el
## propio editor al mover una carta y la carga de un codigo de dike al rechazarlo.
func deck_zones_of(card: Dictionary) -> Array:
	return DECK_ZONES_BY_GROUP.get(group_of(card), DECK_ZONES_MAIN)


## Rotulos nativos dlg_text: tipos501..524 y sufijos550..554, en los seis idiomas.
func type_name(type_id: int) -> String:
	if type_id < 1 or type_id > 24:
		return "?"
	if Assets.lang == "a":
		return TYPE_NAMES_AR.get(type_id, "?")
	return _dialog_label(500 + type_id, TYPE_NAMES.get(type_id, "?"))


func _dialog_label(index: int, fallback: String) -> String:
	if not _type_labels.has(Assets.lang):
		_type_labels[Assets.lang] = Assets.dialog_texts()
	var labels: Variant = _type_labels[Assets.lang]
	if labels is Array and index < labels.size():
		return str(labels[index])
	return fallback


func type_text(card: Dictionary) -> String:
	var cat := str(card.get("category", ""))
	var sub := card_subcategory(card)
	if cat == "spell":
		var st_suffix := ""
		if sub != "normal" and sub != "":
			if Assets.lang == "a":
				st_suffix = "/" + str({
					"quickplay": "لعب سريع", "continuous": "مستمر", "equip": "تجهيز",
					"field": "ملعب", "ritual": "طقوس",
				}.get(sub, ""))
			elif Assets.lang == "s":
				st_suffix = "/" + str({
					"quickplay": "Juego Rápido", "continuous": "Continua", "equip": "Equipo",
					"field": "Campo", "ritual": "Ritual",
				}.get(sub, ""))
			else:
				st_suffix = "/" + str({
					"quickplay": "Quick-Play", "continuous": "Continuous", "equip": "Equip",
					"field": "Field", "ritual": "Ritual",
				}.get(sub, ""))
		return "[%s%s]" % [type_name(22), st_suffix]
	if cat == "trap":
		var tr_suffix := ""
		if sub != "normal" and sub != "":
			if Assets.lang == "a":
				tr_suffix = "/" + str({"continuous": "مستمر", "counter": "مضاد"}.get(sub, ""))
			elif Assets.lang == "s":
				tr_suffix = "/" + str({"continuous": "Continua", "counter": "Contraefecto"}.get(sub, ""))
			else:
				tr_suffix = "/" + str({"continuous": "Continuous", "counter": "Counter"}.get(sub, ""))
		return "[%s%s]" % [type_name(21), tr_suffix]

	var kind := str(card.get("monster_kind", ""))
	var abil := card_abilities(card)
	var base_type := ""
	if bool(card.get("divine", false)) or int(card.get("type_id", 0)) == 24:
		base_type = "وحش زعيم" if Assets.lang == "a" else ("Bestia Divina" if Assets.lang == "s" else "Boss-Beast")
	else:
		base_type = type_name(int(card.get("type_id", 0)))

	var abil_parts := ""
	for a in abil:
		if Assets.lang == "a":
			var ar_ab := str({"flip": "قلب", "toon": "كارتون", "spirit": "روح", "union": "اتحاد", "gemini": "توأم"}.get(a, ""))
			if ar_ab != "":
				abil_parts += "/" + ar_ab
		elif Assets.lang == "s":
			var es_ab := str({"flip": "Volteo", "toon": "Toon", "spirit": "Spirit", "union": "Unión", "gemini": "Géminis"}.get(a, ""))
			if es_ab != "":
				abil_parts += "/" + es_ab
		else:
			abil_parts += "/" + a.capitalize()

	if Assets.lang == "a":
		return "[%s%s%s]" % [base_type, KIND_SUFFIX_AR.get(kind, ""), abil_parts] if kind in ["fusion", "ritual"] else "[%s%s%s]" % [base_type, abil_parts, KIND_SUFFIX_AR.get(kind, "")]
	var suffix_index: int = {"effect": 550, "fusion": 551, "ritual": 552}.get(kind, -1)
	var suffix = _dialog_label(suffix_index, KIND_SUFFIX.get(kind, "")) if suffix_index >= 0 else ""
	if kind in ["fusion", "ritual"]:
		return "[%s%s%s]" % [base_type, suffix, abil_parts]
	return "[%s%s%s]" % [base_type, abil_parts, suffix]


func _filter(bits: int) -> Array[Dictionary]:
	# Same reason as related_cards: after a patch rescripts this script the pool can arrive empty, and
	# this is the door the deck editor opens first (usable_in -> _filter -> cards).
	ensure_loaded()
	var out: Array[Dictionary] = []
	for card in cards:
		if int(card["pack"]) & bits:
			out.append(card)
	return out


static var _norm_marks_re: RegEx = null


static func normalize_search_text(raw: String) -> String:
	## Same folding as the old per-character loop, done with native String/RegEx calls
	## (the loop cost ~0.5 s per 3200 cards on a PC, so the first search froze the UI).
	var s := raw.strip_edges().to_lower()
	if s.is_empty():
		return ""
	if _norm_marks_re == null:
		_norm_marks_re = RegEx.new()
		# Arabic diacritics (tashkeel), superscript alef and tatweel.
		_norm_marks_re.compile("[\u064b-\u065f\u0670\u0640]")
	s = _norm_marks_re.sub(s, "", true)
	# Alef variants, Ta Marbuta, Alef Maksura / Hamza-on-Ya, Hamza-on-Waw.
	for alef: String in ["\u0622", "\u0623", "\u0625", "\u0671"]:
		s = s.replace(alef, "\u0627")
	s = s.replace("\u0629", "\u0647").replace("\u0649", "\u064a").replace("\u0626", "\u064a").replace("\u0624", "\u0648")
	# Arabic-Indic and Extended Arabic-Indic digits fold to ASCII, so "٢٥٠٠" finds 2500.
	for d in 10:
		s = s.replace(String.chr(0x0660 + d), str(d)).replace(String.chr(0x06f0 + d), str(d))
	return s


func _card_search_haystack(card: Dictionary) -> String:
	var iid := int(card.get("internal_id", -1))
	if iid >= 0 and _search_cache.has(iid):
		return str(_search_cache[iid])
	var parts: PackedStringArray = []
	var ar_name := text(card, "names", "ara")
	if ar_name != "":
		parts.append(ar_name)
	var cur_name := text(card, "names")
	if cur_name != "" and cur_name != ar_name:
		parts.append(cur_name)
	var en_name := text(card, "names", "eng")
	if en_name != "":
		parts.append(en_name)
	var es_name := text(card, "names", "spa")
	if es_name != "":
		parts.append(es_name)
	# The effect text is searchable too, not only the name: "blue" has to reach a Spell whose text
	# names Blue-Eyes White Dragon, and "1000" the cards whose text adds or takes 1000.
	var body := _card_text_haystack(card)
	if body != "":
		parts.append(body)
	if iid >= 0:
		parts.append(str(iid))
	var pwd := str(card.get("password", card.get("code", "")))
	if pwd != "":
		parts.append(pwd)
	var haystack := normalize_search_text(" ".join(parts))
	if iid >= 0:
		_search_cache[iid] = haystack
	return haystack


## The card's EFFECT TEXT only, folded, in the language on screen plus English and Arabic.
## Effect text, not names: the related-cards lookup asks which cards name this one in what they do,
## and a card whose NAME contains another's must not answer yes on its name alone.
func _card_text_haystack(card: Dictionary) -> String:
	var iid := int(card.get("internal_id", -1))
	if iid >= 0 and _text_cache.has(iid):
		return str(_text_cache[iid])
	var parts: PackedStringArray = []
	var shown := text(card, "descriptions")
	if shown != "":
		parts.append(shown)
	var eng := text(card, "descriptions", "eng")
	if eng != "" and eng != shown:
		parts.append(eng)
	var ara := text(card, "descriptions", "ara")
	if ara != "" and ara != shown and ara != eng:
		parts.append(ara)
	var haystack := normalize_search_text(" ".join(parts))
	if iid >= 0:
		_text_cache[iid] = haystack
	return haystack


## Cards that depend on this one the way Master Duel's "related cards" does: every other card whose
## effect text names it in full. The name is matched on the English printed name, the same key the
## engine's own name tests use (names_a_destiny_hero, lists_a_sacred_beast), so the answer does not move
## with the UI language. A card that only names the archetype ("a Red-Eyes card") does NOT answer yes:
## that would need the archetype list, and guessing it from the name would fold Dark Magician into Dark.
## Names shorter than four characters are refused rather than matched: they would hit half the pool.
func related_cards(card: Dictionary) -> Array[Dictionary]:
	# The pool can arrive empty after a patch rescripts this script (set_script does not re-run
	# _ready): ask for it here the same way by_id() does, so the answer never depends on which
	# screen asked first.
	ensure_loaded()
	var out: Array[Dictionary] = []
	if card.is_empty():
		return out
	var iid := int(card.get("internal_id", -1))
	if iid >= 0 and _related_cache.has(iid):
		var cached: Array[Dictionary] = []
		cached.assign(_related_cache[iid])
		return cached
	var name_eng := str((card.get("names", {}) as Dictionary).get("eng", ""))
	var key := normalize_search_text(name_eng)
	if key.length() >= 4:
		for other: Dictionary in cards:
			if int(other.get("internal_id", -1)) == iid:
				continue
			if _card_text_haystack(other).contains(key):
				out.append(other)
	if iid >= 0:
		_related_cache[iid] = out
	return out


## True when the two cards name each other's business at all: this card's text names `other` in full.
func names_card_in_text(card: Dictionary, other: Dictionary) -> bool:
	var key := normalize_search_text(str((other.get("names", {}) as Dictionary).get("eng", "")))
	if key.length() < 4:
		return false
	return _card_text_haystack(card).contains(key)


func matches_search(card: Dictionary, normalized_query: String) -> bool:
	if normalized_query.is_empty():
		return true
	var haystack := _card_search_haystack(card)
	for token in normalized_query.split(" ", false):
		if not haystack.contains(token):
			return false
	return true


static func card_attribute_key(card: Dictionary) -> String:
	if str(card.get("category", "")) != "monster":
		return ""
	if bool(card.get("divine", false)) or int(card.get("type_id", 0)) == 24:
		return "divine"
	var attr := str(card.get("attribute", "")).strip_edges().to_lower()
	if attr in ["light", "dark", "fire", "water", "earth", "wind", "divine"]:
		return attr
	var prop := int(card.get("prop", 0))
	match prop >> 29:
		1: return "light"
		2: return "dark"
		3: return "water"
		4: return "fire"
		5: return "earth"
		6: return "wind"
		7: return "divine"
	return ""


static func _filter_values(filter_value: Variant) -> Array[String]:
	var out: Array[String] = []
	if filter_value is Array or filter_value is PackedStringArray:
		for value: Variant in filter_value:
			var id := str(value)
			if id != "" and id != "all" and not out.has(id):
				out.append(id)
	elif filter_value != null:
		var id := str(filter_value)
		if id != "" and id != "all":
			out.append(id)
	return out


## Id plegado como lo guarda el motor de duelo (f563e50: 2000..2499 -> +0xf830).
static func fusion_norm(id: int) -> int:
	var i := id & 0xffff
	return ((i + 0xf830) & 0xffff) if (i >= 0x7d0 and i < 2500) else i


func _fusion_add(id: int) -> void:
	var n := fusion_norm(id)
	if n > 0 and n != 999:
		_fusion_materials[n] = true


## Tabla nativa de fusion leida del pack por el mismo lector que usa el duelo. {} si no se pudo.
func _read_engine_fusion_recipes() -> Dictionary:
	var dir: String = Paths.data_dir
	if dir.is_empty():
		_fusion_base_state = "no data dir"
		return {}
	var path := dir.path_join("common/duel/yugi_image.bin")
	if not FileAccess.file_exists(path):
		_fusion_base_state = "missing %s" % path
		return {}
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		_fusion_base_state = "empty %s" % path
		return {}
	var tables = load("res://duel/core/card_tables.gd").new()
	if not tables.load_from(dir):
		_fusion_base_state = "card tables did not load from %s" % dir
		return {}
	var port = load("res://duel/core/duel_port_e.gd").new(tables)
	if not port.m.load_image(bytes):
		_fusion_base_state = "image does not fit the memory model"
		return {}
	var recipes: Dictionary = port.fusion_recipes()
	if recipes.is_empty():
		_fusion_base_state = "no recipes in the image"
	return recipes


func _build_fusion_materials() -> void:
	_fusion_built = true
	_fusion_materials.clear()
	_fusion_generics.clear()
	var base: Dictionary = _read_engine_fusion_recipes()
	if not base.is_empty():
		_fusion_base_state = "ok"
		for fid: Variant in base:
			for mid: Variant in base[fid]:
				_fusion_add(int(mid))
	# Pack extra: recetas con nombre (2, 3 y 4+ materiales) y fusiones por contacto. Solo los ids
	# explicitos; los huecos con especificacion (9001-9047) no nombran una carta y no entran.
	var fx = load("res://duel/core/extra_card_effects.gd")
	for fid: Variant in fx.EXTRA_FUSION_RECIPES:
		for mid: Variant in fx.EXTRA_FUSION_RECIPES[fid]:
			if int(mid) < 9000:
				_fusion_add(int(mid))
	for fid: Variant in fx.EXTRA_FUSION_N:
		for mid: Variant in fx.EXTRA_FUSION_N[fid]:
			if int(mid) < 9000:
				_fusion_add(int(mid))
	var contact: Dictionary = load("res://duel/core/custom_effects_monsters_2.gd").CONTACT_FUSION_RECIPES
	for fid: Variant in contact:
		for slot: Variant in contact[fid]:
			for mid: Variant in slot:
				_fusion_add(int(mid))
	for id: int in FUSION_WILDCARDS:
		_fusion_generics[fusion_norm(id)] = true
	for id: int in FUSION_EXTRA_WILDCARDS:
		_fusion_generics[fusion_norm(id)] = true
	print("CARD FILTER fusion: base table %s, %d material ids, %d generic" % [
		_fusion_base_state, _fusion_materials.size(), _fusion_generics.size()])


func fusion_material_ids() -> Dictionary:
	if not _fusion_built:
		_build_fusion_materials()
	return _fusion_materials


func is_fusion_material(card: Dictionary) -> bool:
	var n := fusion_norm(int(card.get("internal_id", 0)))
	return n > 0 and fusion_material_ids().has(n)


func is_generic_fusion_material(card: Dictionary) -> bool:
	if not _fusion_built:
		_build_fusion_materials()
	return _fusion_generics.has(fusion_norm(int(card.get("internal_id", 0))))


func matches_filters(card: Dictionary, normalized_query: String, attr_filter: Variant = "all", type_filter: Variant = "all", sub_filter: Variant = "all", race_filter: Variant = "all") -> bool:
	if not matches_search(card, normalized_query):
		return false
	var race_filters := _filter_values(race_filter)
	if not race_filters.is_empty():
		if str(card.get("category", "")) != "monster":
			return false
		var race_id := int(card.get("type_id", 0))
		if bool(card.get("divine", false)):
			race_id = 24
		if not race_filters.has(str(race_id)):
			return false
	var attr_filters := _filter_values(attr_filter)
	if not attr_filters.is_empty() and not attr_filters.has(card_attribute_key(card)):
		return false
	var sub_filters := _filter_values(sub_filter)
	if not sub_filters.is_empty():
		var sub_matches := false
		for sub_id: String in sub_filters:
			var parts: PackedStringArray = sub_id.split(":")
			if parts.size() == 2 and str(card.get("category", "")) == parts[0] and card_subcategory(card) == parts[1]:
				sub_matches = true
				break
		if not sub_matches:
			return false
	var type_filters := _filter_values(type_filter)
	if not type_filters.is_empty():
		var type_matches := false
		for type_id: String in type_filters:
			match type_id:
				"monster":
					type_matches = str(card.get("category", "")) == "monster"
				"normal":
					type_matches = group_of(card) == Group.NORMAL
				"effect":
					type_matches = group_of(card) == Group.EFFECT
				"fusion":
					type_matches = group_of(card) == Group.FUSION
				"ritual":
					type_matches = group_of(card) == Group.RITUAL
				"flip":
					type_matches = is_flip_monster(card)
				"fusion_mat":
					type_matches = str(card.get("category", "")) == "monster" and is_fusion_material(card)
				"fusion_mat_generic":
					type_matches = is_generic_fusion_material(card)
				"spell":
					type_matches = group_of(card) == Group.SPELL
				"trap":
					type_matches = group_of(card) == Group.TRAP
			if type_matches:
				break
		if not type_matches:
			return false
	return true


static func attribute_filter_options(lang: String) -> Array[Dictionary]:
	if lang == "a":
		return [
			{"id": "all", "label": "كل السمات"},
			{"id": "light", "label": "النور (LIGHT)"},
			{"id": "dark", "label": "الظلام (DARK)"},
			{"id": "fire", "label": "النار (FIRE)"},
			{"id": "water", "label": "الماء (WATER)"},
			{"id": "earth", "label": "الأرض (EARTH)"},
			{"id": "wind", "label": "الرياح (WIND)"},
			{"id": "divine", "label": "الزعيم (DIVINE)"},
		]
	if lang == "s":
		return [
			{"id": "all", "label": "Todos los atributos"},
			{"id": "light", "label": "LUZ"},
			{"id": "dark", "label": "OSCURIDAD"},
			{"id": "fire", "label": "FUEGO"},
			{"id": "water", "label": "AGUA"},
			{"id": "earth", "label": "TIERRA"},
			{"id": "wind", "label": "VIENTO"},
			{"id": "divine", "label": "DIVINIDAD"},
		]
	return [
		{"id": "all", "label": "All Attributes"},
		{"id": "light", "label": "LIGHT"},
		{"id": "dark", "label": "DARK"},
		{"id": "fire", "label": "FIRE"},
		{"id": "water", "label": "WATER"},
		{"id": "earth", "label": "EARTH"},
		{"id": "wind", "label": "WIND"},
		{"id": "divine", "label": "BOSS"},
	]


static func subtype_filter_options(lang: String) -> Array[Dictionary]:
	if lang == "a":
		return [
			{"id": "all", "label": "كل أنواع السحر والفخ"},
			{"id": "spell:normal", "label": "سحر عادي"},
			{"id": "spell:continuous", "label": "سحر مستمر"},
			{"id": "spell:equip", "label": "سحر تجهيز"},
			{"id": "spell:ritual", "label": "سحر طقوس"},
			{"id": "spell:quickplay", "label": "سحر لعب سريع"},
			{"id": "spell:field", "label": "سحر ملعب"},
			{"id": "trap:normal", "label": "فخ عادي"},
			{"id": "trap:continuous", "label": "فخ مستمر"},
			{"id": "trap:counter", "label": "فخ مضاد (سهم)"},
		]
	if lang == "s":
		return [
			{"id": "all", "label": "Todas las Mágicas/Trampas"},
			{"id": "spell:normal", "label": "Mágica Normal"},
			{"id": "spell:continuous", "label": "Mágica Continua"},
			{"id": "spell:equip", "label": "Mágica de Equipo"},
			{"id": "spell:ritual", "label": "Mágica de Ritual"},
			{"id": "spell:quickplay", "label": "Mágica de Juego Rápido"},
			{"id": "spell:field", "label": "Mágica de Campo"},
			{"id": "trap:normal", "label": "Trampa Normal"},
			{"id": "trap:continuous", "label": "Trampa Continua"},
			{"id": "trap:counter", "label": "Trampa de Contraefecto"},
		]
	return [
		{"id": "all", "label": "All Spell / Trap Types"},
		{"id": "spell:normal", "label": "Normal Spell"},
		{"id": "spell:continuous", "label": "Continuous Spell"},
		{"id": "spell:equip", "label": "Equip Spell"},
		{"id": "spell:ritual", "label": "Ritual Spell"},
		{"id": "spell:quickplay", "label": "Quick-Play Spell"},
		{"id": "spell:field", "label": "Field Spell"},
		{"id": "trap:normal", "label": "Normal Trap"},
		{"id": "trap:continuous", "label": "Continuous Trap"},
		{"id": "trap:counter", "label": "Counter Trap"},
	]


static func type_filter_options(lang: String) -> Array[Dictionary]:
	if lang == "a":
		return [
			{"id": "all", "label": "كل الأنواع"},
			{"id": "monster", "label": "كل الوحوش"},
			{"id": "normal", "label": "وحش عادي"},
			{"id": "effect", "label": "وحش تأثير"},
			{"id": "fusion", "label": "وحش اندماج"},
			{"id": "ritual", "label": "وحش طقوس"},
			{"id": "flip", "label": "وحش قلب"},
			{"id": "fusion_mat", "label": "وحوش الدمج"},
			{"id": "fusion_mat_generic", "label": "وحوش الدمج العامة"},
			{"id": "spell", "label": "بطاقات السحر"},
			{"id": "trap", "label": "بطاقات الفخ"},
		]
	if lang == "s":
		return [
			{"id": "all", "label": "Todos los tipos"},
			{"id": "monster", "label": "Todos los monstruos"},
			{"id": "normal", "label": "Monstruo Normal"},
			{"id": "effect", "label": "Monstruo de Efecto"},
			{"id": "fusion", "label": "Monstruo de Fusión"},
			{"id": "ritual", "label": "Monstruo de Ritual"},
			{"id": "flip", "label": "Monstruo de Volteo"},
			{"id": "fusion_mat", "label": "Material de Fusión"},
			{"id": "fusion_mat_generic", "label": "Material de Fusión genérico"},
			{"id": "spell", "label": "Cartas Mágicas"},
			{"id": "trap", "label": "Cartas de Trampa"},
		]
	return [
		{"id": "all", "label": "All Card Types"},
		{"id": "monster", "label": "All Monsters"},
		{"id": "normal", "label": "Normal Monster"},
		{"id": "effect", "label": "Effect Monster"},
		{"id": "fusion", "label": "Fusion Monster"},
		{"id": "ritual", "label": "Ritual Monster"},
		{"id": "flip", "label": "Flip Monster"},
		{"id": "fusion_mat", "label": "Fusion Material Monsters"},
		{"id": "fusion_mat_generic", "label": "Generic Fusion Materials"},
		{"id": "spell", "label": "Spell Cards"},
		{"id": "trap", "label": "Trap Cards"},
	]


static func race_filter_options(lang: String) -> Array[Dictionary]:
	var all_label := "All Monster Types"
	var names: Dictionary = TYPE_NAMES_EN
	if lang == "a":
		all_label = "كل أنواع الوحوش"
		names = TYPE_NAMES_AR
	elif lang == "s":
		all_label = "Todos los tipos de monstruo"
		names = TYPE_NAMES
	var options: Array[Dictionary] = [{"id": "all", "label": all_label}]
	for type_id: int in RACE_FILTER_IDS:
		var label := str(names.get(type_id, ""))
		if label.is_empty():
			if lang == "s" and type_id == 24:
				label = "Bestia Divina"
			else:
				label = str(TYPE_NAMES_EN.get(type_id, "Type %d" % type_id))
		options.append({"id": str(type_id), "label": label})
	return options


func _build_name_sort_ranks(language: String) -> Dictionary:
	ensure_loaded()
	# One native PackedStringArray sort instead of sort_custom with a GDScript lambda
	# (59 ms for 3200 cards, enough to drop frames). Key = normalized name, a separator
	# below every printable character, then the zero-padded id: same order as name, then id.
	var keys := PackedStringArray()
	keys.resize(cards.size())
	for i in cards.size():
		var card: Dictionary = cards[i]
		var iid := int(card.get("internal_id", 0))
		keys[i] = normalize_search_text(text(card, "names", language)) + "\u0001" + ("%010d" % maxi(iid, 0))
	keys.sort()
	var ranks := {}
	for i in keys.size():
		var k := keys[i]
		ranks[int(k.substr(k.rfind("\u0001") + 1))] = i
	return ranks


func name_sort_rank(card: Dictionary, language := "") -> int:
	var target_lang := language if language != "" else Assets.text_language()
	if not _name_sort_ranks.has(target_lang):
		_name_sort_ranks[target_lang] = _build_name_sort_ranks(target_lang)
	var ranks: Dictionary = _name_sort_ranks[target_lang]
	var iid := int(card.get("internal_id", 0))
	return int(ranks.get(iid, 100000 + int(card.get("index", 0))))


static func make_magnifying_glass_icon(size_px: int = 16, col: Color = Color(1.0, 0.92, 0.62, 1.0)) -> ImageTexture:
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(size_px) * 0.40
	var cy := float(size_px) * 0.40
	var radius := float(size_px) * 0.28
	var thickness := maxf(1.6, float(size_px) * 0.11)
	for y in size_px:
		for x in size_px:
			var dx := float(x) + 0.5 - cx
			var dy := float(y) + 0.5 - cy
			var dist := sqrt(dx * dx + dy * dy)
			var ring_err := absf(dist - radius)
			var alpha := 0.0
			if ring_err <= thickness:
				alpha = clampf(1.0 - maxf(0.0, ring_err - (thickness - 0.85)) / 0.85, 0.0, 1.0)
			# Handle extending down-right from the lens rim
			var hx0 := cx + radius * 0.68
			var hy0 := cy + radius * 0.68
			var hx1 := float(size_px) * 0.88
			var hy1 := float(size_px) * 0.88
			var vx := hx1 - hx0
			var vy := hy1 - hy0
			var vlen2 := vx * vx + vy * vy
			if vlen2 > 0.001:
				var t := clampf(((float(x) + 0.5 - hx0) * vx + (float(y) + 0.5 - hy0) * vy) / vlen2, 0.0, 1.0)
				var px := hx0 + t * vx
				var py := hy0 + t * vy
				var hdist := sqrt((float(x) + 0.5 - px) * (float(x) + 0.5 - px) + (float(y) + 0.5 - py) * (float(y) + 0.5 - py))
				if hdist <= thickness * 0.95:
					var ha := clampf(1.0 - maxf(0.0, hdist - (thickness * 0.95 - 0.75)) / 0.75, 0.0, 1.0)
					alpha = maxf(alpha, ha)
			if alpha > 0.01:
				img.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * alpha))
	return ImageTexture.create_from_image(img)


