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
## Los textos no viven aqui: el que llama los escribe en el idioma del jugador.

const MAIN_MIN := 40
const MAIN_MAX := 80
const FUSION_MAX := 15


static func _zone(deck: Dictionary, zone: String) -> Array:
	var raw: Variant = deck.get(zone)
	return raw if raw is Array else []


static func check(deck: Dictionary, tables = null) -> Dictionary:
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
	return {"ok": true, "reason": "", "main": main.size(), "ids": []}
