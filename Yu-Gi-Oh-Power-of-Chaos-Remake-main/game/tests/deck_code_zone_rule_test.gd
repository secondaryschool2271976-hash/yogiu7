extends SceneTree
## Cell de las zonas del codigo de dike: cada zona admite solo las clases de carta que el editor
## deja poner en ella (deck_editor.gd _rule_ok / CardDB.deck_zones_of).
##
##   A (defecto) un codigo con una Fusion en "main" debe rechazarse, y el rechazo debe NOMBRAR la
##               zona, la carta y la clase que de verdad tiene. Antes de este cambio se cargaba
##               tal cual: por ahi entraba un dike imposible al buscador del juego.
##   B (control) el mismo dike con esa carta en "fusion" debe cargar.
##   C (control) un dike legal debe cargar igual que se envio.
##   D (limites) un codigo justo en los topes de las tres zonas debe cargar; uno mas se rechaza.
##   E (control) la regla de zonas es la MISMA tabla que usa el editor, no una copia.
##   F (guardia) ningun dike que el juego regala puede llevar una clase de fusion en "main": si
##               alguno la llevara, el rechazo duro dejaria al jugador fuera de su propio dike.
##
##   godot --headless --path game --script res://tests/deck_code_zone_rule_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(title: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", title, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_fail += 1


func _run() -> void:
	var code = load("res://core/deck_code.gd")
	# El texto de este flujo (deck_editor._recover_failure_text) es arabe, asi que la celda mira
	# el mensaje tal como lo lee el jugador en arabe: nombre de la carta y linea de tipo incluidos.
	var assets = root.get_node_or_null("/root/Assets")
	if assets != null:
		assets.lang = "a"
	var db = root.get_node_or_null("/root/CardDB")
	if db == null or db.cards.is_empty():
		print("FAIL no card database: CardDB is empty")
		quit(1)
		return

	var fusion_id := 0
	var main_id := 0
	var main_id2 := 0
	for card: Dictionary in db.cards:
		var cid := int(card.get("internal_id", 0))
		if cid <= 0:
			continue
		var zones: Array = db.deck_zones_of(card)
		if fusion_id == 0 and zones == ["fusion"]:
			fusion_id = cid
		elif zones.has("main"):
			if main_id == 0:
				main_id = cid
			elif cid != main_id and main_id2 == 0:
				main_id2 = cid
	print("fusion id %d, main ids %d %d" % [fusion_id, main_id, main_id2])
	if fusion_id == 0 or main_id == 0:
		print("FAIL the database has no fusion card or no main-deck card to test with")
		quit(1)
		return

	# --- E: una sola tabla de zonas, la del editor ---
	var fusion_card: Dictionary = db.by_id(fusion_id)
	var main_card: Dictionary = db.by_id(main_id)
	_check("E: a fusion card is only legal in the fusion zone",
			db.deck_zones_of(fusion_card) == ["fusion"], "zones=" + str(db.deck_zones_of(fusion_card)))
	_check("E: a main-deck card is legal in main and side",
			db.deck_zones_of(main_card) == ["main", "side"], "zones=" + str(db.deck_zones_of(main_card)))

	# --- A (defecto): una Fusion en "main" ---
	var misplaced := {"main": [main_id, fusion_id], "fusion": [], "side": []}
	var report: Dictionary = code.deck_from_json_report(misplaced)
	var why := str(report.get("error", ""))
	print("A refusal: " + why)
	_check("A: a fusion in main is refused", not bool(report.get("ok", true)), "ok=" + str(report.get("ok", true)))
	_check("A: nothing is loaded from it", (report.get("deck", {}) as Dictionary).is_empty())
	_check("A: deck_from_json refuses it too", code.deck_from_json(misplaced).is_empty())
	_check("A: the reason names the zone", why.contains(code.ZONE_NAMES_AR["main"]), "reason=" + why)
	_check("A: the reason names the card", why.contains(str(fusion_id)), "reason=" + why)
	_check("A: the reason names the kind it really is", why.contains(db.type_text(fusion_card)), "reason=" + why)
	_check("A: the reason names where it belongs", why.contains(code.ZONE_NAMES_AR["fusion"]), "reason=" + why)
	_check("A: no card is moved for him", code.deck_from_json({"main": [main_id], "fusion": [fusion_id], "side": []}).get("main", []) == [main_id])

	# --- A2: una carta de main en la zona de fusion ---
	var swapped := {"main": [], "fusion": [main_id], "side": []}
	var swapped_why := str(code.deck_from_json_report(swapped).get("error", ""))
	print("A2 refusal: " + swapped_why)
	_check("A2: a main-deck card in the fusion zone is refused", code.deck_from_json(swapped).is_empty())
	_check("A2: the reason names the fusion zone", swapped_why.contains(code.ZONE_NAMES_AR["fusion"]), "reason=" + swapped_why)

	# --- B (control): la misma carta en la zona de fusion ---
	var placed := {"main": [main_id], "fusion": [fusion_id], "side": []}
	var loaded: Dictionary = code.deck_from_json(placed)
	_check("B control: the same deck loads with that card in the fusion zone",
			loaded == placed, "loaded=" + str(loaded))

	# --- C (control): un dike legal carga igual que se envio ---
	var legal := {"main": [main_id, main_id2, main_id], "fusion": [fusion_id], "side": [main_id2]}
	_check("C control: a legal deck loads unchanged", code.deck_from_json(code.payload(legal)) == legal)
	_check("C control: empty deck refused", code.deck_from_json({"main": [], "fusion": [], "side": []}).is_empty())
	_check("C control: non-numeric id refused", code.deck_from_json({"main": ["x"], "fusion": [], "side": []}).is_empty())

	# --- D (limites): justo en los topes ---
	var at_limits := {"main": [], "fusion": [], "side": []}
	for i in int(code.ZONE_LIMITS["main"]):
		(at_limits["main"] as Array).append(main_id)
	for i in int(code.ZONE_LIMITS["fusion"]):
		(at_limits["fusion"] as Array).append(fusion_id)
	for i in int(code.ZONE_LIMITS["side"]):
		(at_limits["side"] as Array).append(main_id2)
	var limits_report: Dictionary = code.deck_from_json_report(at_limits)
	_check("D: a code at the zone limits still loads", bool(limits_report.get("ok", false)),
			"error=" + str(limits_report.get("error", "")))
	_check("D: the limited deck keeps every card",
			(limits_report.get("deck", {}) as Dictionary) == at_limits)
	var over := at_limits.duplicate(true)
	(over["main"] as Array).append(main_id)
	var over_why := str(code.deck_from_json_report(over).get("error", ""))
	print("D refusal: " + over_why)
	_check("D: one card over the main limit is refused", code.deck_from_json(over).is_empty())
	_check("D: the limit refusal names the zone", over_why.contains(code.ZONE_NAMES_AR["main"]), "reason=" + over_why)

	# --- F (guardia): los dikes que el juego regala ---
	var ready = load("res://scenes/deck_editor/ready_decks.gd")
	var offenders: Array = []
	for key: Variant in ready.keys() + ready.locked_keys():
		var deck: Dictionary = ready.deck(str(key))
		for raw: Variant in deck.get("main", []):
			var cid := int(raw)
			if db.by_id(cid).is_empty():
				continue
			if not db.deck_zones_of(db.by_id(cid)).has("main"):
				offenders.append("%s: %d" % [str(key), cid])
	_check("F: no shipped deck carries a fusion in main", offenders.is_empty(),
			"offenders=" + ", ".join(offenders))

	# --- G (guardia): y ninguna lleva una clase de main en la zona de fusion, porque un codigo
	# compartido desde ese dike se rechazaria igual. Si falla, el que hay que corregir es
	# ready_decks.gd, no esta celda.
	var in_fusion: Array = []
	for key: Variant in ready.keys() + ready.locked_keys():
		var deck: Dictionary = ready.deck(str(key))
		for raw: Variant in deck.get("fusion", []):
			var cid := int(raw)
			if db.by_id(cid).is_empty():
				continue
			if not db.deck_zones_of(db.by_id(cid)).has("fusion"):
				in_fusion.append("%s: %d" % [str(key), cid])
	_check("G: no shipped deck carries a main-deck kind in the fusion zone", in_fusion.is_empty(),
			"offenders=" + ", ".join(in_fusion))

	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fail == 0 else "FAIL", _fail])
	quit(1 if _fail > 0 else 0)
