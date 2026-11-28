class_name ReadyDecks
extends RefCounted
## Ready decks designed for this remake (not from the original game). Every deck is legal: 40-60
## main cards, at most 15 fusion cards, normal copy limits, no limited or forbidden card used more
## than once. Shown in the "Ready decks" section of the deck import dialog.

const PREFIX := "designed:"

const DECKS := {
	"aggressive": {
		"ar": "هجومي سريع", "es": "Agresivo", "en": "Fast Aggro",
		"main": [77, 77, 77, 25, 25, 25, 26, 26, 37, 37, 40, 40, 42, 42, 21, 21, 81, 81, 34, 292, 292, 51, 51, 73, 73, 2000, 300, 300, 301, 301, 303, 303, 1079, 1079, 1015, 1015, 1080, 1021, 1021, 1002, 1002, 1425, 1055, 1055],
		"fusion": [36, 14, 216],
	},
	"defensive": {
		"ar": "دفاعي", "es": "Defensivo", "en": "Wall Defense",
		"main": [235, 235, 73, 73, 73, 1049, 1049, 1201, 1201, 1201, 1123, 1123, 94, 94, 155, 155, 50, 50, 516, 516, 353, 353, 361, 361, 1043, 1043, 1016, 1016, 1055, 1055, 1055, 1002, 1002, 1002, 1425, 1425, 960, 960, 1131, 1131, 1323, 1323, 1136, 1136, 1094, 1094, 1021, 1021],
		"fusion": [],
	},
	"fusion": {
		"ar": "الدمج", "es": "Fusión", "en": "Fusion Power",
		"main": [1003, 1003, 1003, 37, 37, 37, 38, 38, 38, 15, 15, 3, 3, 3, 141, 141, 292, 292, 424, 424, 424, 21, 21, 21, 81, 81, 81, 2000, 2000, 2000, 1040, 1040, 1547, 1547, 1079, 1079, 1015, 1015, 1002, 1002, 1021, 1021, 1055, 1055, 1080, 1008],
		"fusion": [36, 68, 14, 612, 216, 379],
	},
	"control": {
		"ar": "سيطرة السحر والفخاخ", "es": "Control de Magia y Trampas", "en": "Spell & Trap Control",
		"main": [427, 427, 1053, 1053, 1123, 1123, 759, 759, 1079, 1079, 1079, 1080, 1080, 1080, 1094, 1094, 1094, 1009, 1009, 1009, 1004, 1004, 1001, 1001, 1029, 1029, 1029, 1030, 1030, 1031, 1031, 1028, 1002, 1002, 1002, 1425, 1425, 1321, 1321, 1180, 1033, 1323, 1157, 1157, 1021, 1021],
		"fusion": [],
	},
	"mixed": {
		"ar": "متوازن", "es": "Mixto", "en": "Balanced Mix",
		"main": [34, 34, 34, 759, 759, 2000, 2000, 2000, 21, 21, 81, 81, 37, 37, 40, 40, 427, 427, 1079, 1079, 1080, 1008, 1021, 1021, 1002, 1002, 1425, 1055, 1055, 1029, 1029, 1017, 1003, 1003, 73, 73, 77, 77, 25, 25, 26, 26, 42, 42, 1015, 1015, 1040],
		"fusion": [216, 36, 379],
	},
}


static func keys() -> Array:
	return DECKS.keys()


static func label(key: String) -> String:
	var d: Dictionary = DECKS.get(key, {})
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	return str(d.get("ar", "")) if lang == "a" else (str(d.get("es", "")) if lang == "s" else str(d.get("en", "")))


## {main, side, fusion} as plain Arrays, or {} for an unknown key.
static func deck(key: String) -> Dictionary:
	var d: Dictionary = DECKS.get(key, {})
	if d.is_empty():
		return {}
	return {"main": (d["main"] as Array).duplicate(), "side": [], "fusion": (d["fusion"] as Array).duplicate()}
