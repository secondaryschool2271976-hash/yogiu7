extends Node
## Cell: the online deck is ONE deck, kept apart from every offline deck, and an online duel cannot
## start with a deck that cannot be played.
##
##   xvfb-run -a godot --path . res://tests/online_deck_cell.tscn
##
## NOT with --headless: platform_input needs a screen host, and on a tree without an import cache a
## headless run never compiles the script and the scene sits there.
##
## What it proves, cell by cell:
##   1. a save with no online deck reads as an empty deck (not as an edition's deck);
##   2. writing the online deck never touches data["decks"][edition], and writing an edition's active
##      deck never touches the online deck (both directions, because both are silent data loss);
##   3. the one-time seed copies the edition's main and fusion, drops the side (never sent online), and
##      happens once: a later seed attempt with a different edition deck changes nothing;
##   4. the seed refuses a deck that cannot be played and still records the attempt;
##   5. OnlineDeckGate refuses empty, out-of-range, over-fusion and unresolvable decks, and accepts a
##      good one (the control: if the gate always refused, 5d would fail).
##
## It touches nothing on disk: SaveData.persistence_error is set, so save() is a no-op.

var failures := 0
var _checks := 0
const StoreLib := preload("res://core/save_store.gd")
## La llamada que este archivo vigila, escrita UNA vez. Tres comprobaciones (6b, 6c, 6k) buscan esta
## linea en el codigo de produccion, y cuando 4168c9a le anadio el tercer argumento cada una se quedo
## buscando la vieja: 6b y 6k se pusieron rojas por una firma, y 6c se quedo VERDE con find() == -1
## comparado contra una posicion - verde por no encontrar nada, que es peor que rojo.
const GATE_CALL := "OnlineDeckGate.check(SaveData.online_deck(), _cards, CardDB.offline_only_ids())"


## Tabla de cartas de mentira: index_of() devuelve 0 para un id que no conoce, que es justo lo que
## DeckCode.unresolved_ids() lee como "esta version no tiene esa carta".
class FakeTables:
	var ids: Array = []

	func index_of(id: int) -> int:
		var at := ids.find(id)
		return at + 1 if at >= 0 else 0

	func id_of(index: int) -> int:
		return int(ids[index - 1]) if index >= 1 and index <= ids.size() else 0


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))
	if not ok:
		failures += 1


func _main_ids(size: int, first := 1000) -> Array:
	var out: Array = []
	for i in size:
		out.append(first + i)
	return out


func _deck(size: int, first := 1000, fusion: int = 0, side: int = 0) -> Dictionary:
	return {
		"main": _main_ids(size, first),
		"fusion": _main_ids(fusion, 8000),
		"side": _main_ids(side, 9000),
	}


func _fresh_save(edition_deck: Dictionary) -> void:
	SaveData.data = {"version": 2, "collection": {}, "decks": {"yugi": edition_deck.duplicate(true)}, "stats": {}, "seen": {}}
	SaveData.persistence_error = "cell: no escribe en disco"
	SaveData.data.erase(SaveData.ONLINE_DECK_KEY)
	SaveData.data.erase(SaveData.ONLINE_DECK_SEEDED_KEY)


func _ready() -> void:
	# 1. Sin dike online guardado, la lectura es un dike vacio y no el de ninguna edicion.
	_fresh_save(_deck(40, 1000))
	var empty := SaveData.online_deck()
	_check("1a online deck reads empty on a save that has none",
			(empty["main"] as Array).is_empty() and (empty["fusion"] as Array).is_empty() and (empty["side"] as Array).is_empty(),
			str(empty))
	_check("1b online_deck_empty agrees", SaveData.online_deck_empty(), "")

	# 2. Los dos sentidos de la separacion.
	SaveData.set_online_deck(_deck(40, 5000))
	var edition_after: Dictionary = SaveData.data["decks"]["yugi"]
	_check("2a writing the online deck leaves the edition active deck alone",
			int((edition_after["main"] as Array)[0]) == 1000 and (edition_after["main"] as Array).size() == 40,
			str((edition_after["main"] as Array)[0]))
	_check("2b the online deck kept what was written",
			int((SaveData.online_deck()["main"] as Array)[0]) == 5000, "")
	SaveData.set_deck("yugi", _deck(40, 3000))
	_check("2c writing the edition active deck leaves the online deck alone",
			int((SaveData.online_deck()["main"] as Array)[0]) == 5000, "")
	_check("2d the edition took its own write",
			int((SaveData.data["decks"]["yugi"]["main"] as Array)[0]) == 3000, "")

	# 3. La siembra: una vez, copia principal y fusion, nunca el side.
	_fresh_save(_deck(40, 1000, 5, 15))
	_check("3a the seed copies from a playable edition deck", SaveData.seed_online_deck_from("yugi"), "")
	var seeded := SaveData.online_deck()
	_check("3b seeded main and fusion match the edition deck",
			(seeded["main"] as Array) == (SaveData.data["decks"]["yugi"]["main"] as Array)
			and (seeded["fusion"] as Array) == (SaveData.data["decks"]["yugi"]["fusion"] as Array),
			"main=%d fusion=%d" % [(seeded["main"] as Array).size(), (seeded["fusion"] as Array).size()])
	_check("3c the seed carries no side deck", (seeded["side"] as Array).is_empty(), str(seeded["side"]))
	_check("3d the seed is recorded", SaveData.online_deck_seeded(), "")
	SaveData.set_deck("yugi", _deck(40, 7000))
	_check("3e a second seed attempt does nothing", not SaveData.seed_online_deck_from("yugi"), "")
	_check("3f the online deck still holds the first copy",
			int((SaveData.online_deck()["main"] as Array)[0]) == 1000, "")

	# 4. Un dike que no se puede jugar no se copia, pero el intento queda hecho.
	_fresh_save(_deck(39, 1000))
	_check("4a the seed refuses a 39-card edition deck", not SaveData.seed_online_deck_from("yugi"), "")
	_check("4b nothing was copied", SaveData.online_deck_empty(), "")
	_check("4c the attempt is still recorded", SaveData.online_deck_seeded(), "")

	# 5. La puerta del duelo online.
	var gate_empty := OnlineDeckGate.check(SaveData.online_deck(), null)
	_check("5a an empty online deck is refused", not bool(gate_empty["ok"]) and str(gate_empty["reason"]) == "empty",
			str(gate_empty))
	var gate_39 := OnlineDeckGate.check(_deck(39), null)
	_check("5b a 39-card online deck is refused as size", not bool(gate_39["ok"]) and str(gate_39["reason"]) == "size" and int(gate_39["main"]) == 39,
			str(gate_39))
	var gate_81 := OnlineDeckGate.check(_deck(81), null)
	_check("5c an 81-card online deck is refused as size", not bool(gate_81["ok"]) and str(gate_81["reason"]) == "size", str(gate_81))
	var gate_fusion := OnlineDeckGate.check(_deck(40, 1000, 16), null)
	_check("5d 16 fusion cards are refused", not bool(gate_fusion["ok"]) and str(gate_fusion["reason"]) == "fusion", str(gate_fusion))
	var tables := FakeTables.new()
	var good := _deck(40, 1000, 5)
	for zone: String in ["main", "fusion"]:
		for id: Variant in good[zone]:
			tables.ids.append(int(id))
	var gate_ok := OnlineDeckGate.check(good, tables)
	_check("5e a playable online deck passes (the control)", bool(gate_ok["ok"]) and str(gate_ok["reason"]) == "",
			str(gate_ok))
	var broken := _deck(40, 1000, 5)
	(broken["main"] as Array).append(4242)
	tables.ids.erase(4242)
	var gate_bad := OnlineDeckGate.check(broken, tables)
	_check("5f a card the tables cannot resolve is refused, and named",
			not bool(gate_bad["ok"]) and str(gate_bad["reason"]) == "unresolved" and (gate_bad["ids"] as Array).has(4242),
			str(gate_bad))
	# 5g. El primer duelo online de un jugador que nunca abrio el editor: siembra y luego la puerta, en
	# ese orden. Con un dike de edicion jugable no hay rechazo, y el dike online queda como copia.
	_fresh_save(_deck(40, 1000, 5))
	var first_duel_seeded := SaveData.seed_online_deck_from("yugi")
	var first_duel_gate := OnlineDeckGate.check(SaveData.online_deck(), tables)
	_check("5g a first online duel with a playable edition deck is not refused",
			first_duel_seeded and bool(first_duel_gate["ok"]), "seeded=%s gate=%s" % [str(first_duel_seeded), str(first_duel_gate)])

	# 6. Cableado: la puerta y el dike online estan en el camino real, no solo en este archivo.
	var lan_src := FileAccess.get_file_as_string("res://scenes/lan/lan_connect.gd")
	_check("6a the online duel reads SaveData.online_deck()", lan_src.contains("SaveData.online_deck()"), "")
	_check("6b the online deck is gated before the packet goes out", lan_src.contains(GATE_CALL), "")
	var send_at := lan_src.find("_local_deck = _deck_to_send()")
	_check("6c the gate runs before _deck_to_send in the same step",
			lan_src.find(GATE_CALL) >= 0 and send_at > 0 and lan_src.find(GATE_CALL) < send_at,
			"%d < %d" % [lan_src.find(GATE_CALL), send_at])
	var online_at := lan_src.find("var online: Dictionary = SaveData.online_deck()")
	var edition_at := lan_src.find("var active: Dictionary = SaveData.data.get(\"decks\", {}).get(game, {})")
	_check("6d the online branch returns before the edition deck is read",
			online_at > 0 and edition_at > 0 and online_at < edition_at, "%d < %d" % [online_at, edition_at])
	var seed_at := lan_src.find("SaveData.seed_online_deck_from(game)")
	var gate_at := lan_src.find(GATE_CALL)
	_check("6k the one-time seed runs at the duel gate, before the check",
			seed_at > 0 and gate_at > 0 and seed_at < gate_at, "%d < %d" % [seed_at, gate_at])
	var editor_src := FileAccess.get_file_as_string("res://scenes/deck_editor/deck_editor.gd")
	_check("6e the editor writes the online deck to its own key", editor_src.contains("SaveData.set_online_deck(_deck.duplicate(true))"), "")
	_check("6f the editor reads the online deck", editor_src.contains("SaveData.online_deck() if _online else SaveData.deck(game)"), "")
	_check("6g the editor's imports do not touch an edition's active deck", editor_src.contains("\"\" if _online else game, not _online"), "")
	var game_src := FileAccess.get_file_as_string("res://autoload/game.gd")
	_check("6h a background save of the online editor writes the online deck",
			game_src.contains("SaveData.set_online_deck((deck_val as Dictionary).duplicate(true))"), "")
	var hub_src := FileAccess.get_file_as_string("res://scenes/launcher/online_hub.gd")
	_check("6i the hub's deck button opens the online deck", hub_src.contains("open_online_deck_editor_requested.emit(g)"), "")
	_check("6j the hub counts the online deck next to that button",
			hub_src.contains("_t(\"online_deck_info\") % [_online_deck_card_count(), SaveData.online_deck_range_text()]"), "")
	# El dike solo viaja con la cuenta: sin sincronizacion vinculada la pantalla lo dice y lleva alli.
	_check("6l the hub warns when sync is not linked", hub_src.contains("not CloudSync.linked()"), "")
	_check("6m that warning opens the sync dialog", hub_src.contains("open_cloud_sync_requested.emit()"), "")
	var launcher_src := FileAccess.get_file_as_string("res://scenes/launcher/launcher.gd")
	var launcher_android_src := FileAccess.get_file_as_string("res://scenes/launcher/launcher_android.gd")
	_check("6n both launchers wire the warning to the sync dialog",
			launcher_src.contains("open_cloud_sync_requested.connect(_open_cloud_sync)")
			and launcher_android_src.contains("open_cloud_sync_requested.connect(_open_cloud_sync)"), "")

	# 7. El guardado real: la clave nueva sobrevive a Store.write_save/load_save y la partida sigue siendo
	# valida con ella dentro (si no, un dike online podria invalidar la partida entera de un jugador).
	var save_path := "/tmp/online_deck_cell_save.json"
	var payload := {"version": 2, "collection": {}, "decks": {"yugi": _deck(40, 1000)}, "stats": {}, "seen": {}}
	payload[SaveData.ONLINE_DECK_KEY] = _deck(40, 5000, 3)
	payload[SaveData.ONLINE_DECK_SEEDED_KEY] = true
	var wrote: Error = StoreLib.write_save(save_path, payload)
	var back: Dictionary = StoreLib.load_save(save_path)
	var back_data: Dictionary = back.get("data", {}) if back.get("data") is Dictionary else {}
	var back_online: Dictionary = back_data.get(SaveData.ONLINE_DECK_KEY, {}) if back_data.get(SaveData.ONLINE_DECK_KEY) is Dictionary else {}
	_check("7a the save store keeps the online deck", wrote == OK and (back_online.get("main", []) as Array).size() == 40,
			"err=%s" % error_string(wrote))
	_check("7b the save is still valid with the online key inside",
			str(back.get("error", "")) == "" and StoreLib.valid(back_data), str(back.get("error", "")))
	DirAccess.remove_absolute(save_path)

	# 8. La zona de side del editor: inerte en el dike online y viva en el editor de una edicion (control).
	var editor_script: Script = load("res://scenes/deck_editor/deck_editor.gd")
	var online_editor: Node = editor_script.new("yugi", "online")
	online_editor.set("_deck", _deck(40, 1000, 2, 0))
	var edition_editor: Node = editor_script.new("yugi", "edit")
	edition_editor.set("_deck", _deck(40, 1000, 2, 0))
	_check("8a online: the side band is not a zone", int(online_editor.call("_zone_at", Vector2(300, 450))) == -1,
			str(online_editor.call("_zone_at", Vector2(300, 450))))
	_check("8b online: the main band is still a zone", int(online_editor.call("_zone_at", Vector2(300, 300))) == 0, "")
	_check("8c online: the fusion band is still a zone", int(online_editor.call("_zone_at", Vector2(300, 560))) == 2, "")
	_check("8d control: the edition editor still has its side band", int(edition_editor.call("_zone_at", Vector2(300, 450))) == 1, "")
	_check("8e online: no room for a side card", not bool(online_editor.call("_capacity_ok", 1, 1)), "")
	_check("8f control: the edition editor has room for one", bool(edition_editor.call("_capacity_ok", 1, 1)), "")
	online_editor.free()
	edition_editor.free()

	# 9. Un dike que llego de otro dispositivo no se pisa nunca, aunque falte la marca de siembra:
	#    el jugador que lo recibio veria su dike cambiado sin tocar nada.
	_fresh_save(_deck(40, 1000))
	SaveData.data[SaveData.ONLINE_DECK_KEY] = _deck(40, 9000)
	SaveData.data.erase(SaveData.ONLINE_DECK_SEEDED_KEY)
	_check("9a a non-empty online deck is never seeded over",
			not SaveData.seed_online_deck_from("yugi"), "")
	_check("9b the deck that came from the other device survived",
			int((SaveData.online_deck()["main"] as Array)[0]) == 9000,
			str((SaveData.online_deck()["main"] as Array)[0]))
	_check("9c the attempt is recorded, so a later seed cannot run either",
			SaveData.online_deck_seeded(), "")
	_fresh_save(_deck(40, 1000))
	_check("9d control: the same save with an empty online deck does seed",
			SaveData.seed_online_deck_from("yugi")
			and int((SaveData.online_deck()["main"] as Array)[0]) == 1000, "")

	# 10. El dike viaja dentro de la partida: un conflicto de sincronizacion puede pisarlo, asi que
	#     el resumen dice cuantas cartas lleva cada lado y los dos lados se copian antes de resolver.
	var with_deck := {"version": 2, "collection": {"1": 3}, "decks": {"yugi": _deck(40, 1000)},
			"stats": {"yugi": {"wins": 2, "losses": 1}}}
	with_deck[SaveData.ONLINE_DECK_KEY] = _deck(42, 5000)
	var sum_with: Dictionary = CloudSync.summary(with_deck, "phone", 100)
	_check("10a the conflict summary carries the online deck count",
			int(sum_with.get("online_deck", -1)) == 42, str(sum_with))
	var without_deck := {"version": 2, "collection": {}, "decks": {}, "stats": {}}
	_check("10b control: a save with no online deck reports zero",
			int(CloudSync.summary(without_deck, "pc", 100).get("online_deck", -1)) == 0, "")
	var keep_dir := "/tmp/online_deck_cell_conflicts"
	DirAccess.remove_absolute(keep_dir.path_join("system-local-x.json"))
	var kept := CloudSync.write_conflict_copy(keep_dir, "local", "{\"online_deck\": 1}".to_utf8_buffer())
	_check("10c a conflict side is written to a real file",
			kept != "" and FileAccess.file_exists(kept)
			and FileAccess.get_file_as_string(kept).contains("online_deck"), kept)
	_check("10d an empty side writes nothing", CloudSync.write_conflict_copy(keep_dir, "remote", PackedByteArray()) == "", "")
	var dialog_script: Script = load("res://scenes/launcher/cloud_dialog.gd")
	var side_en: String = dialog_script._describe(sum_with, "phone", false, false)
	var side_ar: String = dialog_script._describe(sum_with, "phone", false, true)
	_check("10f the conflict dialog names the online deck in both languages",
			side_en.contains("Online deck: 42") and side_ar.contains("ديك الأونلاين: 42"), side_en)
	_check("10g control: a side without the field shows 0 instead of crashing",
			dialog_script._describe(CloudSync.summary(without_deck, "pc", 1), "pc", true, false).contains("Mazo online: 0"), "")
	var lines_a: PackedStringArray = side_en.split("\n")
	var lines_b: PackedStringArray = dialog_script._describe(CloudSync.summary(without_deck, "pc", 1), "pc", false, false).split("\n")
	var same_shape: bool = lines_a.size() == 6 and lines_a.size() == lines_b.size()
	if same_shape:
		for i in range(1, lines_a.size()):
			same_shape = same_shape and lines_a[i].split(":")[0] == lines_b[i].split(":")[0]
	_check("10h both sides show the same fields in the same order", same_shape, str(lines_a))
	var cloud_src := FileAccess.get_file_as_string("res://autoload/cloud_sync.gd")
	var resolve_at := cloud_src.find("func resolve_conflict(")
	var local_copy_at := cloud_src.find("write_conflict_copy(keep_dir, \"local\"")
	var remote_copy_at := cloud_src.find("write_conflict_copy(keep_dir, \"remote\"")
	_check("10e resolving a conflict copies both sides before it acts",
			resolve_at >= 0 and local_copy_at > resolve_at and remote_copy_at > resolve_at, "")

	print("== online deck cell: %d checks, %d failed" % [_checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
