class_name DuelLevel
extends RefCounted
## Nivel del duelista, compartido por las tres pantallas de duelo.
##
## El nivel empieza en 1 (no existe el nivel 0) y sube al ganar. Joey conserva su nivel
## nativo (SaveData stats.joey.level, con su tabla de subida/bajada en
## RivalDeckChoice.joey_after_result y las bandas de mazos joey/file/cpu_%03d.json y
## ful_*.json); Yugi y Kaiba empiezan en 1 y suben una victoria por nivel. Este archivo no
## cambia ningun nivel existente: solo lo lee y, en Yugi/Kaiba, lo incrementa al ganar.

const MAX_LEVEL := 8
## Bandas de dificultad por nivel para Yugi y Kaiba: cada banda tiene varios mazos rival y
## las bandas van de mas facil a mas dificil desde el nivel 1.
const BANDS := [
	{"tier": "easy", "from": 1},
	{"tier": "normal", "from": 3},
	{"tier": "hard", "from": 5},
	{"tier": "expert", "from": 7},
]


static func current(game: String) -> int:
	if game == "" or not SaveData.data.has("stats"):
		return 1
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	return clampi(int(stats.get("level", 1)), 1, MAX_LEVEL)


## Un resultado 1 (victoria) sube un nivel; derrota y empate lo dejan como esta.
## Joey no pasa por aqui: su nivel lo mueve la tabla nativa en duel_result.gd.
static func after_result(game: String, result: int) -> int:
	var level := current(game)
	if game == "joey" or result != 1:
		return level
	return mini(MAX_LEVEL, level + 1)


static func band_for(level: int) -> String:
	var tier := "easy"
	for band: Dictionary in BANDS:
		if level >= int(band["from"]):
			tier = str(band["tier"])
	return tier
