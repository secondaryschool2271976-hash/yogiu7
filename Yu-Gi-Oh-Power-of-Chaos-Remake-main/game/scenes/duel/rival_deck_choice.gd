class_name RivalDeckChoice
extends RefCounted
## Tablas y ramas nativas: Kaiba 438210; Joey 44bbe0.
## `draw` es el MT de interfaz; separado para comprobar cada rama y sus tiradas.

const KAIBA := [
	["kaiba_j", "kaiba_jj", "kaiba_gensaku", "kaiba_equip", "kaiba_hand", "kaiba_fusion", "kaiba_deck", "kaiba_blueeyes", "kaiba_inifu", "kaiba_dragon", "kaiba_k", "kaiba_kk", "kaiba_kkk"],
	["kaiba_deck", "kaiba_inifu", "yk_bokori", "yk_kongo", "yk_counter", "kaiba_fusion", "kaiba_blueeyes", "kaiba_equip", "kaiba_kkk", "kaiba_kk", "yk_k", "yk_kk", "yk_kkk"],
]
const JOEY_CPU := [[0, 1, 2, 3, 4], [3, 4, 10, 11, 12], [10, 11, 12, 13, 14], [13, 14, 15, 20, 21], [20, 21, 22, 23, 24], [23, 24, 25, 26, 27], [25, 26, 27, 28, 29]]
const JOEY_FULL := [
	["0ge1", "0umi", "0val"],
	["1dec", "1red", "1too", "1ins", "1uij", "1umi", "1val"],
	["1fus", "1gam", "1ge1", "1ge2", "1hik", "1mix"],
	["2dec", "2val", "2too", "2ge1", "2hik", "2ins", "2uij"],
	["2fus", "2gam", "2ge2", "2mix", "2red", "2umi"],
	["3all", "3dec", "3yam", "3fus", "3too", "3hnd"],
	["3all", "3dec", "3exo", "3fus", "3grv", "3hnd"],
]


static func kaiba(pct: int, last: int, run: int, mixed: bool, draw: Callable) -> String:
	var pool: Array = KAIBA[int(mixed)]
	var index := -1
	if pct < 40:
		if last == 2 and run >= 2 and (int(draw.call()) & 1) == 0:
			index = 1
		if last == 1:
			if run > 5 and int(draw.call()) % 3 == 0:
				index = 10
			elif run > 3 and (int(draw.call()) & 3) == 0:
				index = 10
	elif pct < 65:
		if last == 2 and run >= 3 and int(draw.call()) % 3 == 0:
			index = int(draw.call()) & 1
		if last == 1:
			if run > 5 and (int(draw.call()) & 1) == 0:
				index = 11 + (int(draw.call()) & 1)
			elif run > 3 and int(draw.call()) % 3 == 0:
				index = 10 + (int(draw.call()) & 1)
	elif pct < 85:
		if last == 2 and run >= 3 and int(draw.call()) % 3 == 0:
			index = 1
		if last == 1:
			if run > 4 and (int(draw.call()) & 1) == 0:
				index = 11 + (int(draw.call()) & 1)
			elif run > 2 and int(draw.call()) % 3 == 0:
				index = 11 + (int(draw.call()) & 1)
	else:
		index = 2 + int(draw.call()) % (10 + int(mixed))
	if index < 0:
		index = 2 + (int(draw.call()) & 7)
	return "kaiba/file/%s.json" % pool[index]


static func joey(level: int, mixed: bool, draw: Callable) -> String:
	if not mixed:
		return "joey/file/cpu_%03d.json" % JOEY_CPU[clampi(level, 1, 7) - 1][int(draw.call()) % 5]
	var pool: Array = JOEY_FULL[clampi(level + 2, 3, 9) - 3]
	return "joey/file/ful_%s.json" % pool[int(draw.call()) % pool.size()]


## 446df0; tablas DWORD 5daf40 y 5daf64. El match solo cambia nivel al decidirse.
## FF inicial: 446f43 lee sin signo; tablas solapadas PE5db360/5db368.
const JOEY_INITIAL_LOSS_THRESHOLDS := {255: 4530096, 257: 4206720}

static func joey_after_result(level: int, mixed: bool, last: int, run: int, decided: bool) -> Vector2i:
	if not decided:
		return Vector2i(level, run)
	var offset := int(mixed) * 2
	var effective := maxi(1, (level & 255) + offset)
	if last == 1:
		if effective < (9 if mixed else 7) and run >= [0, 3, 4, 5, 5, 5, 6, 6, 7][effective]:
			return Vector2i(effective - offset + 1, 0)
	elif effective > offset + 1:
		var thresholds := [0, 0, 3, 4, 4, 4, 4, 3, 2, 2]
		var threshold: int = thresholds[effective] if effective < thresholds.size() else JOEY_INITIAL_LOSS_THRESHOLDS[effective]
		if run >= threshold: return Vector2i((effective - offset - 1) & 255, 0)
	return Vector2i(level, run)


## Ready-made preset decks per character.
##
## Each rival entry names the deck it plays. The starter decks are still the data pack's own files; every
## RIVAL entry now names a deck of the new progression ("preset:newladder:<game>:<level>:<index>", see
## PRESET_PREFIX below) instead of the original PCK file it used to play. The owner's report on 2026-12-20
## was that every one of these was far too easy, and the original files are the weakest lists the game
## ships. The old path of each entry, in order, is recorded in the commit that made the swap; the label
## and the tier of every entry are unchanged.
const PRESET_DECKS := {
	"yugi": [
		{"path": "yugi/file/starter_deck.json", "tier": "easy", "rival": false, "ar": "مجموعة البداية (يوغي)", "es": "Mazo Inicial (Yugi)", "en": "Yugi Starter Deck"},
		{"path": "preset:newladder:yugi:1:3", "tier": "easy", "rival": true, "ar": "يوغي المبتدئ 1 (سهل)", "es": "Yugi Principiante 1 (Fácil)", "en": "Beginner Yugi 1 (Easy)"},
		{"path": "preset:newladder:yugi:3:3", "tier": "easy", "rival": true, "ar": "يوغي المبتدئ 2 (سهل)", "es": "Yugi Principiante 2 (Fácil)", "en": "Beginner Yugi 2 (Easy)"},
		{"path": "preset:newladder:yugi:5:0", "tier": "normal", "rival": true, "ar": "يوغي الكلاسيكي 1 (متوسط)", "es": "Yugi Clásico 1 (Normal)", "en": "Classic Yugi 1 (Normal)"},
		{"path": "preset:newladder:yugi:5:2", "tier": "normal", "rival": true, "ar": "يوغي الكلاسيكي 2 (متوسط)", "es": "Yugi Clásico 2 (Normal)", "en": "Classic Yugi 2 (Normal)"},
		{"path": "preset:newladder:yugi:6:2", "tier": "normal", "rival": true, "ar": "يوغي الكلاسيكي 3 (متوسط)", "es": "Yugi Clásico 3 (Normal)", "en": "Classic Yugi 3 (Normal)"},
		{"path": "preset:newladder:yugi:4:2", "tier": "normal", "rival": true, "ar": "يوغي الكلاسيكي 4 (متوسط)", "es": "Yugi Clásico 4 (Normal)", "en": "Classic Yugi 4 (Normal)"},
		{"path": "preset:newladder:yugi:5:3", "tier": "hard", "rival": true, "ar": "يوغي المحترف · ساحر الظلام (صعب)", "es": "Yugi Pro · Mago Oscuro (Difícil)", "en": "Pro Yugi · Dark Magician (Hard)"},
		{"path": "preset:newladder:yugi:8:1", "tier": "expert", "rival": true, "ar": "يوغي الأسطوري · أقصى قوة (أسطوري)", "es": "Yugi Maestro · Poder Máximo (Experto)", "en": "Master Yugi · Max Power (Expert)"},
		{"path": "preset:newladder:yugi:4:1", "tier": "easy", "rival": true, "ar": "أبطال العناصر · المبتدئ (سهل)", "es": "Héroes Elementales · Principiante (Fácil)", "en": "Elemental HERO Rookie (Easy)"},
		{"path": "preset:newladder:yugi:4:3", "tier": "normal", "rival": true, "ar": "أبطال العناصر · مدينة الأبطال (متوسط)", "es": "Héroes Elementales · Ciudad (Normal)", "en": "Elemental HERO City (Normal)"},
		{"path": "preset:newladder:yugi:6:3", "tier": "hard", "rival": true, "ar": "أبطال العناصر · الأسطورة (صعب)", "es": "Héroes Elementales · Leyenda (Difícil)", "en": "Elemental HERO Legend (Hard)"},
		{"path": "preset:newladder:yugi:8:2", "tier": "hard", "rival": true, "ar": "الآلهة المصرية · الدينونة (صعب)", "es": "Dioses Egipcios · Juicio (Difícil)", "en": "Egyptian Gods Judgment (Hard)"},
	],
	"kaiba": [
		{"path": "kaiba/file/starter_deck.json", "tier": "easy", "rival": false, "ar": "مجموعة البداية (كايبا)", "es": "Mazo Inicial (Kaiba)", "en": "Kaiba Starter Deck"},
		{"path": "preset:newladder:kaiba:2:0", "tier": "easy", "rival": true, "ar": "كايبا المبتدئ 1 (سهل)", "es": "Kaiba Principiante 1 (Fácil)", "en": "Beginner Kaiba 1 (Easy)"},
		{"path": "preset:newladder:kaiba:2:1", "tier": "easy", "rival": true, "ar": "كايبا المبتدئ 2 (سهل)", "es": "Kaiba Principiante 2 (Fácil)", "en": "Beginner Kaiba 2 (Easy)"},
		{"path": "preset:newladder:kaiba:5:1", "tier": "normal", "rival": true, "ar": "كايبا الأنمي الأصلي (متوسط)", "es": "Kaiba Anime Original (Normal)", "en": "Anime Kaiba Deck (Normal)"},
		{"path": "preset:newladder:kaiba:8:3", "tier": "normal", "rival": true, "ar": "التنين الأبيض أزرق العينين (متوسط)", "es": "Dragón Blanco de Ojos Azules (Normal)", "en": "Blue-Eyes White Dragon (Normal)"},
		{"path": "preset:newladder:kaiba:6:2", "tier": "normal", "rival": true, "ar": "مجموعة التنانين (متوسط)", "es": "Mazo de Dragones (Normal)", "en": "Dragon Power Deck (Normal)"},
		{"path": "preset:newladder:kaiba:6:0", "tier": "normal", "rival": true, "ar": "مجموعة الانصهار (متوسط)", "es": "Mazo de Fusión (Normal)", "en": "Kaiba Fusion Deck (Normal)"},
		{"path": "preset:newladder:kaiba:6:3", "tier": "normal", "rival": true, "ar": "مجموعة التجهيز والهجوم (متوسط)", "es": "Mazo de Equipo (Normal)", "en": "Equip Beatdown Deck (Normal)"},
		{"path": "preset:newladder:kaiba:7:3", "tier": "hard", "rival": true, "ar": "تدمير البطاقات (صعب)", "es": "Destrucción de Mano (Difícil)", "en": "Hand Destruction (Hard)"},
		{"path": "preset:newladder:kaiba:7:0", "tier": "hard", "rival": true, "ar": "كايبا المحترف 1 (صعب)", "es": "Kaiba Pro 1 (Difícil)", "en": "Pro Kaiba 1 (Hard)"},
		{"path": "preset:newladder:kaiba:7:1", "tier": "hard", "rival": true, "ar": "كايبا المحترف 2 (صعب)", "es": "Kaiba Pro 2 (Difícil)", "en": "Pro Kaiba 2 (Hard)"},
		{"path": "preset:newladder:kaiba:8:2", "tier": "expert", "rival": true, "ar": "كايبا الأسطوري (أسطوري)", "es": "Kaiba Maestro (Experto)", "en": "Master Kaiba (Expert)"},
		{"path": "preset:newladder:kaiba:8:1", "tier": "expert", "rival": true, "ar": "كايبا النهائي · يوغي+كايبا (أسطوري)", "es": "Kaiba Definitivo · Y+K (Experto)", "en": "Ultimate Kaiba · Y+K (Expert)"},
		{"path": "preset:newladder:kaiba:4:3", "tier": "easy", "rival": true, "ar": "التنين المسلح · المبتدئ (سهل)", "es": "Dragón Armado · Principiante (Fácil)", "en": "Armed Dragon Rookie (Easy)"},
		{"path": "preset:newladder:kaiba:2:3", "tier": "normal", "rival": true, "ar": "التنين السيبراني · الأساس (متوسط)", "es": "Ciber Dragón · Base (Normal)", "en": "Cyber Dragon Core (Normal)"},
		{"path": "preset:newladder:kaiba:8:0", "tier": "hard", "rival": true, "ar": "الفوضى · القمة (صعب)", "es": "Caos · Cúspide (Difícil)", "en": "Chaos Apex (Hard)"},
	],
	"joey": [
		{"path": "joey/file/starter_deck.json", "tier": "easy", "rival": false, "ar": "مجموعة البداية (جوي)", "es": "Mazo Inicial (Joey)", "en": "Joey Starter Deck"},
		{"path": "preset:newladder:joey:1:3", "tier": "easy", "rival": true, "ar": "جوي المبتدئ · مستوى 1 (سهل)", "es": "Joey Principiante · Nv.1 (Fácil)", "en": "Beginner Joey · Lv.1 (Easy)"},
		{"path": "preset:newladder:joey:2:3", "tier": "easy", "rival": true, "ar": "جوي الأساسي (سهل)", "es": "Joey Básico (Fácil)", "en": "Basic Joey Deck (Easy)"},
		{"path": "preset:newladder:joey:6:1", "tier": "normal", "rival": true, "ar": "التنين الأحمر أسود العينين 1 (متوسط)", "es": "Ojos Rojos 1 (Normal)", "en": "Red-Eyes Deck 1 (Normal)"},
		{"path": "preset:newladder:joey:6:2", "tier": "normal", "rival": true, "ar": "التنين الأحمر المتطور (متوسط)", "es": "Ojos Rojos Avanzado (Normal)", "en": "Red-Eyes Advanced (Normal)"},
		{"path": "preset:newladder:joey:4:3", "tier": "normal", "rival": true, "ar": "عالم الكرتون · Toon World (متوسط)", "es": "Mundo Toon (Normal)", "en": "Toon World Deck (Normal)"},
		{"path": "preset:newladder:joey:4:2", "tier": "normal", "rival": true, "ar": "مجموعة الانصهار (متوسط)", "es": "Mazo de Fusión (Normal)", "en": "Fusion Deck (Normal)"},
		{"path": "preset:newladder:joey:5:2", "tier": "normal", "rival": true, "ar": "الحظ والنرد (متوسط)", "es": "Suerte y Dados (Normal)", "en": "Gamble & Luck Deck (Normal)"},
		{"path": "preset:newladder:joey:7:1", "tier": "hard", "rival": true, "ar": "انصهار المحترفين (صعب)", "es": "Fusión Maestra (Difícil)", "en": "Master Fusion (Hard)"},
		{"path": "preset:newladder:joey:7:2", "tier": "hard", "rival": true, "ar": "الظلام والشياطين (صعب)", "es": "Oscuridad y Demonios (Difícil)", "en": "Dark & Fiend (Hard)"},
		{"path": "preset:newladder:joey:8:0", "tier": "hard", "rival": true, "ar": "تدمير المجموعة (صعب)", "es": "Destrucción de Mazo (Difícil)", "en": "Deck Destruction (Hard)"},
		{"path": "preset:newladder:joey:7:3", "tier": "expert", "rival": true, "ar": "السيطرة على اليد (أسطوري)", "es": "Control de Mano (Experto)", "en": "Hand Control (Expert)"},
		{"path": "preset:newladder:joey:8:1", "tier": "expert", "rival": true, "ar": "استدعاء المقبرة (أسطوري)", "es": "Resurrección del Cementerio (Experto)", "en": "Graveyard Revival (Expert)"},
		{"path": "preset:newladder:joey:8:2", "tier": "expert", "rival": true, "ar": "إكسوديا المحظور (أسطوري)", "es": "Exodia el Prohibido (Experto)", "en": "Exodia the Forbidden (Expert)"},
		{"path": "preset:newladder:joey:8:3", "tier": "expert", "rival": true, "ar": "جوي الأسطوري · أقصى قوة (أسطوري)", "es": "Joey Maestro · Todas las Cartas (Experto)", "en": "All-Star Master Joey (Expert)"},
		{"path": "preset:newladder:joey:6:0", "tier": "easy", "rival": true, "ar": "العيون الحمراء · المبتدئ (سهل)", "es": "Ojos Rojos · Principiante (Fácil)", "en": "Red-Eyes Rookie (Easy)"},
		{"path": "preset:newladder:joey:6:3", "tier": "normal", "rival": true, "ar": "العيون الحمراء · الأساس (متوسط)", "es": "Ojos Rojos · Base (Normal)", "en": "Red-Eyes Core (Normal)"},
		{"path": "preset:newladder:joey:7:0", "tier": "hard", "rival": true, "ar": "العيون الحمراء · القمة (صعب)", "es": "Ojos Rojos · Cúspide (Difícil)", "en": "Red-Eyes Apex (Hard)"},
	],
}


## A READY-MADE DECK CAN NAME A LADDER DECK INSTEAD OF A FILE IN THE DATA PACK.
##
## The ready-made presets used to be the original PCK deck files (`yugi/file/cpu01.json` and the rest).
## Those lists top out around the original game's ceiling, and the owner's report on 2026-12-20 was that
## every one of them is "very weak". The strongest lists this game ships are the new progression's, in
## `assets/decks/new_ladder.json`, built to step up on boss ATK and on removal count (level 1 averages
## 940 ATK, level 8 is a 4000-ATK god deck with 12 removal cards).
##
## So a preset path may be `"preset:"` + a `"newladder:<game>:<level>:<index>"` path. The registry stays
## the one source of those lists, so a preset cannot drift from the deck it names, and a preset duel
## credits no ladder stage: the credit in `duel_result.gd` is keyed on a bare `newladder:` path, which a
## preset path is not. The old data-pack path stays in the entry's note for the record.
const PRESET_PREFIX := "preset:"


static func is_preset_path(path: String) -> bool:
	return path.begins_with(PRESET_PREFIX)


## The deck path inside a preset path: "preset:newladder:yugi:8:1" -> "newladder:yugi:8:1".
static func preset_inner(path: String) -> String:
	return path.trim_prefix(PRESET_PREFIX) if is_preset_path(path) else path


## {main, side, fusion} for any preset path, or {} when this build cannot load it.
static func preset_deck(path: String) -> Dictionary:
	if is_preset_path(path):
		return NewLadder.deck_dict(preset_inner(path))
	return Assets.read_json(path) if Assets.exists(path) else {}


## True when the preset can be played here: a data-pack file that exists, or a ladder deck the
## registry knows. Every caller that used to ask `Assets.exists(preset_path)` asks this instead.
static func is_available(path: String) -> bool:
	if path == "":
		return false
	if is_preset_path(path):
		return not NewLadder.deck_dict(preset_inner(path)).is_empty()
	return Assets.exists(path)


static func available_presets(game: String, rival_only := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Array = PRESET_DECKS.get(game, [])
	for raw_entry: Variant in list:
		if not (raw_entry is Dictionary):
			continue
		var entry: Dictionary = raw_entry
		if rival_only and not bool(entry.get("rival", true)):
			continue
		var path := str(entry.get("path", ""))
		if is_available(path):
			out.append(entry)
	return out


## Cuarta opcion del setup offline: mazo nuevo al azar, sorteando banda (facil/normal/dificil) antes
## que mazo, para que el azar siga la progresion y no tire al jugador contra el mazo mas duro.
const NEW_DECK_RANDOM := "newdeck:random"


static func is_new_deck_random(path: String) -> bool:
	return path == NEW_DECK_RANDOM


## The user's own decks as rival choices. Paths use the "mydeck:" scheme: "mydeck:active" is the
## active deck of the game, "mydeck:<file>.ydc" a deck saved by the deck editor (save/decks).
const MY_DECK_PREFIX := "mydeck:"


static func my_decks() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"path": MY_DECK_PREFIX + "active", "kind": "active", "label": ""}]
	var dir: String = Paths.save_dir.path_join("decks")
	if DirAccess.dir_exists_absolute(dir):
		var files := Array(DirAccess.get_files_at(dir))
		files.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		for f: String in files:
			if f.get_extension().to_lower() == "ydc":
				out.append({"path": MY_DECK_PREFIX + f, "kind": "ydc", "label": f.get_basename()})
	return out


static func is_my_deck(path: String) -> bool:
	return path.begins_with(MY_DECK_PREFIX)


## {main, side, fusion} of a "mydeck:" path, or {} when it is missing or too small to duel with.
static func load_my_deck(path: String, game: String) -> Dictionary:
	var name := path.trim_prefix(MY_DECK_PREFIX)
	var raw: Variant = null
	if name == "active":
		raw = SaveData.data.get("decks", {}).get(game, {})
	elif name != "" and not name.contains("/") and not name.contains(".."):
		var file: String = Paths.save_dir.path_join("decks").path_join(name)
		if FileAccess.file_exists(file):
			raw = Ydc.load(file)
	if not (raw is Dictionary):
		return {}
	var d: Dictionary = raw
	var main: Array = d.get("main", [])
	if main.size() < 40 or main.size() > 80:
		return {}
	return {"main": main, "side": d.get("side", []), "fusion": d.get("fusion", [])}


static func pick_by_difficulty(game: String, difficulty: String, draw: Callable) -> String:
	var pool: Array[String] = []
	for entry: Dictionary in available_presets(game, true):
		if str(entry.get("tier", "")) == difficulty:
			pool.append(str(entry["path"]))
	if pool.is_empty():
		for entry: Dictionary in available_presets(game, true):
			pool.append(str(entry["path"]))
	if pool.is_empty():
		return ""
	return pool[posmod(int(draw.call()), pool.size())]
