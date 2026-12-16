class_name OnlineDeckGate
extends RefCounted
## Las reglas que un dike tiene que cumplir antes de que un duelo online lo use.
##
## El duelo online manda el dike como indices de la tabla de cartas (lan_connect.gd:_deck_packet) y
## index_of() nunca devuelve -1: un id que las tablas no resuelven viaja como OTRA carta, sin error y
## sin que nadie lo vea. Por eso el dike se comprueba aqui, antes del paquete, en vez de repararlo o
## de sustituirlo por el inicial en la salida.
##
## Devuelve {"ok", "reason", "main", "ids"}:
##   reason ""            el dike vale
##   reason "empty"       no hay nada guardado
##   reason "size"        el principal no esta entre 40 y 80 ("main" dice cuantas)
##   reason "fusion"      la fusion pasa de 15
##   reason "unresolved"  ids que la tabla de cartas no resuelve ("ids" los dice)
##   reason "offline_only"  ids que existen para el juego offline y el versus local y NO pueden entrar
##                          en un duelo online ("ids" los dice)
## Los textos no viven aqui: el que llama los escribe en el idioma del jugador.

const MAIN_MIN := 40
const MAIN_MAX := 80
const FUSION_MAX := 15


## Una zona del dike, como Array, venga como venga. El dike guardado llega como Array (SaveData
## _deck_zones) y el del RIVAL llega como PackedInt32Array (lan_connect _deck_from_packet), asi que
## exigir `is Array` leia el dike del rival como vacio y la sala se cerraba sola con el aviso de
## "no tienes dike online". El tipo del que llega no es una regla del juego.
static func _zone(deck: Dictionary, zone: String) -> Array:
	var raw: Variant = deck.get(zone)
	if raw is Array:
		return raw
	if raw is PackedInt32Array:
		return Array(raw)
	if raw is PackedInt64Array:
		return Array(raw)
	if raw is PackedByteArray:
		return Array(raw)
	return []


## `offline_only` son los ids marcados como solo-offline. Se pasan desde fuera a proposito: la marca
## vive en la fila de la carta (CardDB.offline_only_ids()), y una lista escrita aqui se olvidaria al
## anadir la carta siguiente. El receptor del paquete llama a esta misma funcion con el dike del rival.
static func check(deck: Dictionary, tables = null, offline_only: Array = []) -> Dictionary:
	var main: Array = _zone(deck, "main")
	var fusion: Array = _zone(deck, "fusion")
	var side: Array = _zone(deck, "side")
	if main.is_empty() and fusion.is_empty() and side.is_empty():
		return {"ok": false, "reason": "empty", "main": 0, "ids": []}
	if main.size() < MAIN_MIN or main.size() > MAIN_MAX:
		return {"ok": false, "reason": "size", "main": main.size(), "ids": []}
	if fusion.size() > FUSION_MAX:
		return {"ok": false, "reason": "fusion", "main": main.size(), "ids": []}
	if tables != null:
		var bad: Array = DeckCode.unresolved_ids(deck, tables)
		if not bad.is_empty():
			return {"ok": false, "reason": "unresolved", "main": main.size(), "ids": bad}
	if not offline_only.is_empty():
		var flagged: Array = []
		for zone in ["main", "fusion", "side"]:
			for id: Variant in _zone(deck, zone):
				if offline_only.has(int(id)) and not flagged.has(int(id)):
					flagged.append(int(id))
		if not flagged.is_empty():
			return {"ok": false, "reason": "offline_only", "main": main.size(), "ids": flagged}
	return {"ok": true, "reason": "", "main": main.size(), "ids": []}
