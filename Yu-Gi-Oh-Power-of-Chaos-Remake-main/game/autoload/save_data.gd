extends Node
## Partida guardada portable (PoC Data/saves/system.json junto al ejecutable).
## Igual que el system.dat de la carpeta "Common" del original: una sola coleccion de cartas
## compartida por los tres juegos, y un mazo activo por juego.

const FILE_NAME := "system.json"
const VERSION := 2
const GAMES := ["yugi", "kaiba", "joey"]
const Store = preload("res://core/save_store.gd")

## Cada guardado correcto; CloudSync lo usa para subir la partida.
signal saved

var data := {}
var persistence_error := ""
var _startup_checked: Dictionary = {}
var _broken_cards_repaired := false
## El unico dike que usan los duelos online, guardado aparte de los dikes activos por edicion
## (data["decks"][game]). Es una clave de primer nivel y no una cuarta entrada de "decks" porque
## todo lo que recorre "decks" da por hecho que las claves son GAMES (reparacion de cartas,
## ensure_game, _decks_snapshot en online_service.gd).
const ONLINE_DECK_KEY := "online_deck"
## El principal del dike online se juega entre estas dos cifras. El menu las ensena tal cual, asi que
## la regla y el texto salen de aqui y no de cuatro literales sueltos en la interfaz.
const ONLINE_DECK_MIN := 40
const ONLINE_DECK_MAX := 80
## Se escribe la primera vez que se abre el editor del dike online, haya copiado algo o no, para que
## la siembra ocurra una sola vez y no meses despues por sorpresa.
const ONLINE_DECK_SEEDED_KEY := "online_deck_seeded"
## Save keys of the one-time extra-card grant (d281ad0d) and of its reversal. The grant itself is gone; both keys stay
## because saves in the wild carry the first one, and the reversal has to run exactly once per save.
const EXTRA_GRANTED_KEY := "extra_cards_granted"
const EXTRA_REVERTED_KEY := "extra_cards_grant_reverted"


func _ready() -> void:
	if not Paths.has_data() or Paths.storage_error:
		return # No crear una partida vacia antes de importar las cartas y mazos.
	load_or_create()
	var imported := Paths.cmdline_value("import-system-dat")
	if imported != "":
		if import_system_dat(imported):
			_undo_last_duel()
		else:
			push_error("No se pudo importar %s" % imported)
	if "--unlock-all" in OS.get_cmdline_user_args():
		unlock_all()
	var exported := Paths.cmdline_value("export-system-dat")
	if exported != "":
		var key := Paths.cmdline_value("system-dat-key")
		var header_key := -1 if key == "" else (key.hex_to_int() if key.begins_with("0x") else key.to_int())
		if not export_system_dat(exported, Paths.cmdline_value("start"), header_key):
			push_error("No se pudo exportar %s (cabecera importada o --system-dat-key requerida)" % exported)


func path() -> String:
	return Paths.save_dir.path_join(FILE_NAME)


func load_or_create() -> void:
	_startup_checked.clear()
	_broken_cards_repaired = false
	var loaded := Store.load_save(path())
	persistence_error = loaded["error"]
	if persistence_error != "":
		push_error(persistence_error)
		data = _new_game()
		return # No sobrescribir una partida incompatible o que no se pudo preservar.
	var parsed: Variant = loaded["data"]
	if parsed is Dictionary:
		data = parsed
		data.get_or_add("seen", {})
		var migrated := int(data.get("version", 0)) == 1
		if migrated:
			_migrate_shared_stats()
			data["version"] = VERSION
		var col: Variant = data.get("collection")
		# Undo the one-time extra-card grant of d281ad0d for a save that carries it: exactly the 3 copies it wrote per
		# added card come back out. Copies above 3 stay, and a card a deck in this save is using keeps as many copies as
		# the decks use, so no deck is left holding a card the save does not own.
		var reverted_extra := false
		var revert_blocked := false
		if (col is Dictionary and bool(data.get(EXTRA_GRANTED_KEY, false))
				and not bool(data.get(EXTRA_REVERTED_KEY, false))):
			if _backup_before_migration():
				_revert_extra_cards(data)
				reverted_extra = true
			else:
				revert_blocked = true
				push_error("La retirada de la concesion no se aplica: no se pudo respaldar la partida, que queda intacta")
		if loaded["recovered"]:
			push_warning("Partida recuperada desde %s.bak; archivos danados conservados como .damaged" % path())
		if (migrated or loaded["recovered"] or reverted_extra) and not revert_blocked:
			if not save():
				push_error("La partida no se pudo guardar tras la migracion; se reintentara en el siguiente arranque")
		# One-time undo of the unlock-all path: the wheel handed out 3 copies of every card. It runs here,
		# at load, so the collection is already right before any screen reads it. A save that never carried
		# the snapshot is untouched, and UNLOCK_REVERT_DONE keeps a second launch from running it again.
		# The account copy is settled by the next sync (online_service.sync_collection_now).
		if has_pending_unlock_revert():
			if _backup_before_migration():
				apply_unlock_revert()
			else:
				push_error("La retirada del desbloqueo no se aplica: no se pudo respaldar la partida, que queda intacta")
		return
	if FileAccess.file_exists(path()) or FileAccess.file_exists(path() + ".bak"):
		push_warning("Sin partida valida; se crea una nueva tras conservar los archivos danados como .damaged: %s" % path())
	data = _new_game()
	save()


func save() -> bool:
	if persistence_error != "":
		return false
	var err := Store.write_save(path(), data)
	if err != OK:
		push_error("No se pudo guardar %s: %s" % [path(), error_string(err)])
		return false
	saved.emit()
	return true


## Coleccion compartida: id interno (como texto, por JSON) -> copias.
func card_count(internal_id: int) -> int:
	return int(data["collection"].get(str(internal_id), 0))


func add_card(internal_id: int, copies := 1) -> void:
	data.erase("starter_pending")
	var key := str(internal_id)
	data["collection"][key] = card_count(internal_id) + copies


## Copia la partida junto a ella con marca de tiempo antes de que una migracion escriba nada (system.json.bak-AAAA-MM-DDTHH-MM-SS).
## Devuelve true si no habia partida que conservar o si la copia quedo verificada; false si la copia fallo (no se migra).
func _backup_before_migration() -> bool:
	var source := path()
	if not FileAccess.file_exists(source):
		return true
	var stamp := Time.get_datetime_string_from_system(false).replace(":", "-")
	var destination := "%s.bak-%s" % [source, stamp]
	var digest := FileAccess.get_sha256(source)
	if digest == "":
		push_error("No se pudo leer %s para respaldarlo: %s" % [source, error_string(ERR_CANT_OPEN)])
		return false
	var err := DirAccess.copy_absolute(source, destination)
	if err == OK and FileAccess.get_sha256(destination) != digest:
		err = ERR_FILE_CORRUPT
	if err != OK:
		push_error("No se pudo respaldar %s en %s: %s" % [source, destination, error_string(err)])
		return false
	return true


## Copies of every card the decks stored in this save are using, summed over all of them: the three offline decks
## (data["decks"][game]) and the online deck. Sum and not max, because the three decks coexist in one collection.
func _deck_usage(target: Dictionary) -> Dictionary:
	var usage := {}
	var decks: Variant = target.get("decks", {})
	if decks is Dictionary:
		for key: Variant in (decks as Dictionary).keys():
			_count_deck_cards((decks as Dictionary)[key], usage)
	_count_deck_cards(target.get(ONLINE_DECK_KEY, null), usage)
	return usage


static func _count_deck_cards(deck: Variant, usage: Dictionary) -> void:
	if not (deck is Dictionary):
		return
	for zone in ["main", "fusion", "side"]:
		var ids: Variant = (deck as Dictionary).get(zone, [])
		if not (ids is Array):
			continue
		for raw: Variant in (ids as Array):
			var cid := int(raw)
			# Id 0 es una carta (Blue-Eyes): con `cid > 0` el dike contaba cero usos de ella y la
			# regla de "3 copias por carta anadida" podia quitarle una copia que el dike usa.
			if cid >= 0:
				usage[cid] = int(usage.get(cid, 0)) + 1


## Takes back exactly the 3 copies per added card that _grant_extra_cards (d281ad0d) wrote: a card with n copies keeps
## max(n - 3, the copies its decks use). A card at exactly 3 loses all 3, and that is where this rule is wrong on
## purpose: the grant wrote max(3, owned), so a player who owned 1 or 2 copies before it also sits at exactly 3, and
## those 1 or 2 earned copies go with the granted ones. The save keeps no record of what was owned before the grant,
## so no rule can tell them apart; the timestamped backup taken just before this runs is the only way back.
## Cards that are not in the added-card pool right now are left alone, and so is anything at 2 copies or less.
func _revert_extra_cards(target: Dictionary) -> int:
	var col: Variant = target.get("collection", null)
	if not (col is Dictionary):
		return 0
	var usage := _deck_usage(target)
	var removed := 0
	for card: Dictionary in CardDB.extra_cards:
		var iid := int(card.get("internal_id", 0))
		if not is_playable_card(iid):
			continue
		var key := str(iid)
		var owned := int((col as Dictionary).get(key, 0))
		if owned < 3:
			continue
		var keep: int = maxi(owned - 3, int(usage.get(iid, 0)))
		if keep >= owned:
			continue
		if keep <= 0:
			(col as Dictionary).erase(key)
		else:
			(col as Dictionary)[key] = keep
		removed += owned - keep
	target[EXTRA_REVERTED_KEY] = true
	return removed


## Cartas ya vistas en la lista: las que se tienen y no se han visto llevan el "NEW".
func is_seen(internal_id: int) -> bool:
	return data["seen"].has(str(internal_id))

## 442900: flcrc se conserva por coleccion; al crearlo usa time32, no una clave RNG.
## 436ce0(0) exporta esta cabecera, y436bf0/442750 la comprueban al importar.
func deck_file_header(persist := false) -> PackedByteArray:
	var head := _stored_deck_file_header(data)
	var needs_save := head.size() != 8
	if needs_save:
		head.resize(8)
		head.encode_u32(0, 1)
		head.encode_u32(4, int(Time.get_unix_time_from_system()) & 0xffffffff)
		data["deck_header"] = Marshalls.raw_to_base64(head)
	elif persist:
		var stored: Variant = Store.read(path())
		needs_save = not Store.valid(stored) or _stored_deck_file_header(stored) != head
	if needs_save and not save() and persist:
		return PackedByteArray()
	return head


static func _stored_deck_file_header(profile: Dictionary) -> PackedByteArray:
	var head = Marshalls.base64_to_raw(str(profile.get("deck_header", "")))
	if head.size() == 8:
		return head
	var native: Variant = profile.get("native_system")
	return Marshalls.base64_to_raw(str(native.get("header", ""))) if native is Dictionary else PackedByteArray()


func mark_seen(internal_id: int) -> void:
	data["seen"][str(internal_id)] = true


static func is_playable_card(cid: int) -> bool:
	# NO CARD is a negative id. Card id 0 is Blue-Eyes White Dragon in this pack, so `cid <= 0` reported the classic
	# Blue-Eyes as unplayable and the deck editor, the .ydc import and the ready-made decks all skipped it. The two
	# lines below are the engine's own emptiness test: CardDB.by_id decides, and it answers empty for -1.
	if cid < 0:
		return false
	var card := CardDB.by_id(cid)
	if card.is_empty():
		return false
	return int(card.get("pack", 0)) != 0 and CardDB.has_card_art(card)


## Equivalente al parche "Desbloquear todas las cartas": 3 copias de cada carta con arte.
## Guarda la coleccion real en pre_unlock (solo la primera vez) para poder revertir.
func unlock_all() -> void:
	if not has_unlock_snapshot() and data.get("collection", null) is Dictionary:
		data["pre_unlock"] = data["collection"].duplicate(true)
	data.erase("starter_pending")
	for card in CardDB.cards:
		if CardDB.has_card_art(card) and int(card.get("pack", 0)) != 0:
			var key := str(int(card["internal_id"]))
			data["collection"][key] = maxi(3, card_count(int(card["internal_id"])))
	save()


## The one-time undo of the unlock-all path (the special-sets wheel and the code both end in
## unlock_all). The subtraction is local and runs at load; the account copy is settled by the next
## sync, in online_service.sync_collection_now, which merges the account's own list reverted and then
## pushes. Three keys keep it straight: UNLOCK_REVERT_DONE stops the subtraction from running twice,
## UNLOCK_REVERT_ACCOUNT stops a pull from putting the granted list back before the push, and
## pre_unlock stays until the account has been rewritten, because the account merge needs it.
const UNLOCK_REVERT_DONE := "unlock_revert_done"
const UNLOCK_REVERT_ACCOUNT := "unlock_revert_account_pending"


## A save that was unlocked and has not been undone yet. pre_unlock is the record: unlock_all is the
## only writer, so a save without it was never unlocked and is left alone, whatever its flag says. The
## flag is not required, because the ready-made deck editor and the card-pack import both unlock
## without setting it. A save that already ran the revert answers false.
func has_pending_unlock_revert() -> bool:
	if data.has(UNLOCK_REVERT_DONE):
		return false
	return data.get("pre_unlock", null) is Dictionary


## How many copies unlock_all put on a card: it raised every covered card to max(3, owned).
func _unlock_granted(pre: Dictionary, key: String) -> int:
	return maxi(0, 3 - int(pre.get(key, 0)))


## Takes back exactly what unlock_all wrote. The copies it added are max(0, 3 - pre) and everything
## the player already had stays. Copies earned above that floor survive too: a card at 5 whose pre was
## 1 keeps 5 - 2 = 3. A card sitting exactly at the floor that the player owned 1 or 2 of before loses
## those copies, the same known edge _revert_extra_cards documents: the snapshot says what was owned,
## not what was earned.
## Returns how many copies came out.
func apply_unlock_revert() -> int:
	if not has_pending_unlock_revert():
		return 0
	var pre: Dictionary = data["pre_unlock"]
	var col: Dictionary = data["collection"]
	var removed := 0
	for raw_k: Variant in col.keys():
		var key := str(raw_k)
		var before := int(pre.get(key, 0))
		var granted := _unlock_granted(pre, key)
		if granted <= 0:
			continue
		var owned := int(col[key])
		var keep: int = maxi(before, owned - granted)
		if keep >= owned:
			continue
		if keep <= 0:
			col.erase(key)
		else:
			col[key] = keep
		removed += owned - keep
	data["all_cards_unlocked"] = false
	data[UNLOCK_REVERT_DONE] = int(Time.get_unix_time_from_system())
	data[UNLOCK_REVERT_ACCOUNT] = true
	_clear_unlock_options()
	save()
	return removed


## The wheel also turned Joey's full set on. Same rule as the cards: what appeared by itself goes.
func _clear_unlock_options() -> void:
	var opts_root: Variant = data.get("options", null)
	if not (opts_root is Dictionary):
		return
	for g in GAMES:
		var g_opts: Variant = (opts_root as Dictionary).get(g, null)
		if g_opts is Dictionary and bool((g_opts as Dictionary).get("card_set_full", false)):
			(g_opts as Dictionary)["card_set_full"] = false
			set_native_option_byte(0x10f4, 0)


## A save that took the unlocked list from the account (it has no snapshot of its own, so there is
## nothing to subtract on its side) follows the account once the account says it was reverted: on every
## card the unlock covers, the copies the account no longer has are the ones it handed out. Cards the
## unlock never covered are not touched, and the rule runs once, guarded by the done marker.
func adopt_reverted_account(cloud: Variant) -> int:
	if not (cloud is Dictionary) or data.has(UNLOCK_REVERT_DONE) or has_unlock_snapshot():
		return 0
	var col: Dictionary = data["collection"]
	var changed := 0
	for card: Dictionary in CardDB.cards:
		if not CardDB.has_card_art(card) or int(card.get("pack", 0)) == 0:
			continue
		var key := str(int(card["internal_id"]))
		var have := int(col.get(key, 0))
		var theirs := int((cloud as Dictionary).get(key, 0))
		if have <= theirs:
			continue
		if theirs <= 0:
			col.erase(key)
		else:
			col[key] = theirs
		changed += have - theirs
	data["all_cards_unlocked"] = false
	data[UNLOCK_REVERT_DONE] = int(Time.get_unix_time_from_system())
	_clear_unlock_options()
	save()
	return changed


## The local save is reverted and the account copy has not been rewritten yet.
func account_revert_pending() -> bool:
	return data.get("pre_unlock", null) is Dictionary and bool(data.get(UNLOCK_REVERT_ACCOUNT, false))


## Brings in what the account copy still holds, with the unlock already taken out of it: the value
## that goes into the save is max(pre, account - granted), never the raw account list. Two reverted
## lists combine by taking the larger one, so a card only the account has lands exactly where it would
## have landed had it been merged before the subtraction, and nothing is subtracted twice.
## Returns how many cards changed.
func merge_reverted_account(cloud: Variant) -> int:
	if not (cloud is Dictionary) or not account_revert_pending():
		return 0
	var pre: Dictionary = data["pre_unlock"]
	var col: Dictionary = data["collection"]
	var changed := 0
	for raw_k: Variant in (cloud as Dictionary).keys():
		var key := str(raw_k)
		var copies: int = mini(int((cloud as Dictionary)[raw_k]), 99)
		var keep: int = maxi(int(pre.get(key, 0)), copies - _unlock_granted(pre, key))
		if keep > int(col.get(key, 0)):
			col[key] = keep
			changed += 1
	if changed > 0:
		save()
	return changed


## The account copy now holds the reverted list: the snapshot has done its job.
func mark_account_revert_synced() -> void:
	if not data.has(UNLOCK_REVERT_ACCOUNT) and not data.has("pre_unlock"):
		return
	data.erase(UNLOCK_REVERT_ACCOUNT)
	data.erase("pre_unlock")
	save()


## Hay copia de la coleccion anterior al codigo de desbloqueo.
func has_unlock_snapshot() -> bool:
	return data.get("pre_unlock", null) is Dictionary


## Every copy the saved decks actually use, by card id, over the three games and the three zones.
## A revert keeps these: a deck must not end up holding cards its owner no longer has, and the deck
## he built must not be edited either.
func deck_card_copies() -> Dictionary:
	var out := {}
	var decks_var: Variant = data.get("decks")
	if not (decks_var is Dictionary):
		return out
	for g: Variant in (decks_var as Dictionary).keys():
		var d_var: Variant = (decks_var as Dictionary)[g]
		if not (d_var is Dictionary):
			continue
		for zone: String in ["main", "fusion", "side"]:
			var list_var: Variant = (d_var as Dictionary).get(zone)
			if not (list_var is Array):
				continue
			for raw_id: Variant in (list_var as Array):
				var cid := int(raw_id)
				if cid <= 0:
					continue
				var key := str(cid)
				out[key] = int(out.get(key, 0)) + 1
	return out


## Restaura la coleccion anterior al codigo y limpia la marca de desbloqueo.
## No devuelve starter_pending: el mazo inicial ya se entrego.
## Restores the collection as it was before the unlock, plus every card a saved deck still uses.
func revert_unlock_all() -> bool:
	var snap: Variant = data.get("pre_unlock", null)
	if not (snap is Dictionary):
		return false
	var restored: Dictionary = (snap as Dictionary).duplicate(true)
	var used: Dictionary = deck_card_copies()
	for key: Variant in used.keys():
		var have := int(restored.get(key, 0))
		if have < int(used[key]):
			restored[key] = int(used[key])
	data["collection"] = restored
	data.erase("pre_unlock")
	data["all_cards_unlocked"] = false
	save()
	return true


## Sustituye la partida por la del original: system.dat (coleccion, vistas, estadisticas,
## progreso de Joey y opciones) y el Deck.ydc de cada juego instalado junto a la carpeta
## Common; si falta uno, el mazo inicial. Yugi y Kaiba lo validan como al arrancar
## (_startup_decks). Conserva las preferencias propias del port (launcher, settings).
## Solo lee los archivos del original.
func import_system_dat(system_dat: String, keep_deck_header := false) -> bool:
	var raw := FileAccess.get_file_as_bytes(system_dat)
	var block := SystemDat.decode(raw)
	if block.is_empty():
		return false
	var by_index := {}
	for card in CardDB.cards:
		by_index[int(card["index"])] = int(card["internal_id"])
	var head := SystemDat.header(raw)
	var startup := _startup_decks(block, head, SystemDat.find_decks(system_dat))
	block = startup["block"]
	var fresh := _new_game()
	fresh.merge(SystemDat.to_save(block, by_index), true)
	fresh.erase("starter_pending")
	fresh["native_system"]["header"] = Marshalls.raw_to_base64(head)
	for game in startup["decks"]:
		fresh["decks"][game] = startup["decks"][game]
	for key in ["launcher", "settings"]:
		if data.has(key):
			fresh[key] = data[key]
	return _commit_import(fresh, keep_deck_header)


func import_portable_save(source: String) -> bool:
	var fresh: Variant = Store.read(source)
	if not Store.valid(fresh):
		return false
	for key in ["native_system", "launcher", "settings", "options"]:
		if fresh.has(key) and not fresh[key] is Dictionary:
			return false
	for options in fresh.get("options", {}).values():
		if not options is Dictionary:
			return false
	fresh.get_or_add("seen", {})
	for key in ["launcher", "settings"]:
		if data.has(key):
			fresh[key] = data[key]
	return _commit_import(fresh, true)


func _commit_import(fresh: Dictionary, keep_deck_header: bool) -> bool:
	if keep_deck_header:
		var current_header := _stored_deck_file_header(data)
		if current_header.size() == 8:
			fresh["deck_header"] = Marshalls.raw_to_base64(current_header)
	var previous := data
	data = fresh
	if int(data["version"]) == 1:
		_migrate_shared_stats()
		data["version"] = VERSION
	if not save():
		data = previous
		return false
	_startup_checked.clear()
	_broken_cards_repaired = false
	return true


## Carga de Deck.ydc al arrancar (Yugi 436e80 -> 436db0 -> 436bf0; Kaiba 437430, mismas
## rutinas desplazadas). Si el archivo no se lee, su cabecera no es la del system.dat
## (442750 -> 10), 540450 quita alguna carta (fuera de la mascara del juego, ilegal o sin
## copias; -> 0xb) o el principal no esta en 40..80, o fusion o side pasan de 15, se usa el
## mazo inicial: 53f8b0 (que sube las copias de la coleccion y las marca vistas) y 540450.
## Se ejecutan las rutinas portadas sobre la memoria modelada con el bloque importado; la
## coleccion resultante vuelve al bloque. 436ce0 reescribiria Deck.ydc: el port guarda el
## mazo en su partida y no toca los archivos del original.
## Joey (44aa00) no se valida aqui: ante 0xb o tamanos fuera de rango conserva el mazo ya
## podado por su 5bea80, que usa su propia lista de limites (5be190), y el Deck.ydc de Joey
## instalado no lleva la cabecera del system.dat (la compara 45cd20 con su propio objeto);
## f540450 no lo reproduce.
## Devuelve {block, decks}: el bloque (actualizado si cambio) y el mazo de cada juego.
## El motor de Yugi se carga al validar mazos: tiparlo aquí lo compilaba entero (cientos de
## milisegundos en PC, varios segundos en Android) antes de mostrar el launcher.
static func _duel_script() -> Script:
	return load("res://duel/core/duel.gd")


func _startup_decks(block: PackedByteArray, head: PackedByteArray, paths: Dictionary) -> Dictionary:
	var decks := {}
	var duel: Object = null
	if paths.has("yugi") or paths.has("kaiba"):
		duel = _duel_script().create(Paths.data_dir)
		if duel == null:
			push_warning("Sin imagen del motor de duelo: Deck.ydc se importa sin validar")
		else:
			for i in block.size():
				duel.m.set_u8(0xa10120 + i, block[i])
	for game in GAMES:
		if not paths.has(game):
			continue
		var loaded := Ydc.load(paths[game])
		if game == "joey" or duel == null:
			if not loaded.is_empty():
				decks[game] = loaded
			continue
		var deck_head := Ydc.header(paths[game])
		var header_matches := deck_head.size() == 8 and head.size() == 8 \
				and deck_head[0] == head[0] and deck_head.decode_u32(4) == head.decode_u32(4)
		decks[game] = _resolve_startup_deck(duel, game, loaded, header_matches)
	if duel != null:
		var updated := block.duplicate()
		for index in range(1, SystemDat.CARD_SLOTS):
			var at := 0xc + index * 2
			# bits 8-13 (copias en el mazo) se quedan como se importaron
			updated.encode_u16(at, (duel.m.u16(0xa10120 + at) & 0xc0ff) | (block.decode_u16(at) & 0x3f00))
		updated.encode_u16(0xa, duel.m.u16(0xa1012a))
		if updated != block:
			SystemDat.seal(updated)
			block = updated
	return {"block": block, "decks": decks}


## El mismo arranque de 436e80/437430 para importaciones y partidas del port.
func _resolve_startup_deck(duel: Object, game: String, loaded: Dictionary, header_matches := true) -> Dictionary:
	var game_index := GAMES.find(game)
	var ok: bool = header_matches and not loaded.is_empty() and loaded.get("main", []).size() >= 40 \
		and loaded.get("main", []).size() <= 80 and loaded.get("fusion", []).size() <= 15 \
		and loaded.get("side", []).size() <= 15
	if ok:
		_write_startup_deck(duel, loaded)
		ok = duel.f540450(game_index) == 0
	if ok:
		return loaded
	if game == "yugi":
		duel.f53f8b0()
	else:
		_kaiba_starter(duel, Assets.read_json("kaiba/file/starter_deck.json"))
	duel.f540450(game_index)
	return _read_startup_deck(duel)


## Se conserva el mazo personalizado antes de que el arranque nativo lo sustituya.
func _preserve_startup_deck(game: String, deck_data: Dictionary, reason := "native_startup_fallback") -> bool:
	var payload := JSON.stringify({"game": game, "reason": reason, "deck": deck_data}, "\t")
	var directory := Paths.save_dir.path_join("recovered-decks")
	var destination := directory.path_join("%s-%s.json" % [game, payload.sha256_text()])
	if FileAccess.file_exists(destination):
		return FileAccess.get_file_as_string(destination) == payload
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return false
	var file := FileAccess.open(destination + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(payload)
	var result := file.get_error()
	file.close()
	if result != OK or FileAccess.get_file_as_string(destination + ".tmp") != payload:
		return false
	return DirAccess.rename_absolute(destination + ".tmp", destination) == OK


## Joey 44aa00 ->5bea80 al pulsar Duelo/Match: la poda queda escrita aunque devuelva 0xb.
## Sin guardarla, activar LIMITED con prohibidas en el mazo daba el aviso en cada intento.
func apply_deck_prune(game: String, pruned: Dictionary) -> bool:
	var previous: Dictionary = deck(game)
	if pruned == previous:
		return true
	if not _preserve_startup_deck(game, previous, "native_startup_prune"):
		push_error("No se pudo preservar el mazo anterior de " + game)
		return false
	data["decks"][game] = pruned
	save()
	return true


## Validar una vez por juego y sesion; abrir otra pantalla no vuelve a regalar cartas.
func _ensure_startup_deck(game: String) -> bool:
	if _startup_checked.has(game) or game not in GAMES or persistence_error != "":
		return false
	if bool(data.get("ydc_imported_decks", {}).get(game, false)):
		var cur_deck: Dictionary = data.get("decks", {}).get(game, {})
		if cur_deck.get("main", []).size() >= ONLINE_DECK_MIN and cur_deck.get("main", []).size() <= ONLINE_DECK_MAX \
				and cur_deck.get("fusion", []).size() <= 15 and cur_deck.get("side", []).size() <= 15:
			# An imported deck that fits the zones still goes through the ownership prune every other
			# deck gets, so a deck cannot keep a card the save no longer owns (the unlock revert takes
			# cards back). Only the size checks are skipped here, not the prune.
			var native_ext: Dictionary = data.get("native_system", {})
			var limit_fn := func(id: int) -> int: return NativeCardLimits.copy_limit(game, id, native_ext)
			var filtered: Dictionary = preload("res://core/native_deck_import.gd").filter(
				cur_deck, game, data.collection, limit_fn, NativeCardLimits.COPY_VARIANTS, CardDB.by_id)
			var cleaned_import: Dictionary = filtered.get("deck", {})
			if not cleaned_import.is_empty() and cleaned_import != cur_deck:
				_preserve_startup_deck(game, cur_deck, "deck_startup_prune")
				data["decks"][game] = cleaned_import
				_startup_checked[game] = true
				return true
			_startup_checked[game] = true
			return false
	var by_index := {}
	for card: Dictionary in CardDB.cards:
		by_index[int(card["index"])] = int(card["internal_id"])
	# El mazo se valida aparte: sus contadores pueden ser precisamente los invalidos.
	var source := data.duplicate()
	source["decks"] = {}
	var clamped_col := {}
	var orig_col: Variant = data.get("collection", {})
	if orig_col is Dictionary:
		for k: Variant in (orig_col as Dictionary).keys():
			clamped_col[k] = clampi(int((orig_col as Dictionary)[k]), 0, 255)
	source["collection"] = clamped_col
	var block := SystemDat.from_save(source, by_index, game)
	if block.is_empty():
		push_warning("No se pudo proyectar la coleccion para validar el mazo de " + game)
		return false
	if game == "joey":
		# 44aa00: ante 0xb se conserva la poda; no se concede el mazo inicial.
		var native: Dictionary = data.get("native_system", {}).duplicate()
		native["block"] = Marshalls.raw_to_base64(block)
		var previous: Dictionary = data.decks[game]
		var result: Dictionary = preload("res://core/native_deck_startup.gd").resolve_joey(previous, data.collection, native)
		if result.deck == previous:
			_startup_checked[game] = true
			return false
		if not _preserve_startup_deck(game, previous, "native_startup_prune"):
			persistence_error = "No se pudo preservar el mazo anterior de " + game
			push_error(persistence_error)
			return false
		data["decks"][game] = result.deck
		_startup_checked[game] = true
		return true
	var previous: Dictionary = data.decks[game]
	var prev_main: Array = previous.get("main", [])
	var prev_fusion: Array = previous.get("fusion", [])
	var prev_side: Array = previous.get("side", [])
	if not prev_main.is_empty() or not prev_fusion.is_empty() or not prev_side.is_empty():
		var native_ext: Dictionary = data.get("native_system", {})
		var limit_fn := func(id: int) -> int: return NativeCardLimits.copy_limit(game, id, native_ext)
		var ext_result: Dictionary = preload("res://core/native_deck_import.gd").filter(
			previous, game, data.collection, limit_fn, NativeCardLimits.COPY_VARIANTS, CardDB.by_id)
		var cleaned: Dictionary = ext_result.get("deck", {})
		if not cleaned.is_empty():
			if cleaned != previous:
				_preserve_startup_deck(game, previous, "deck_startup_prune")
				data["decks"][game] = cleaned
				_startup_checked[game] = true
				return true
			_startup_checked[game] = true
			return false
	var duel: Object = _duel_script().create(Paths.data_dir)
	if duel == null:
		push_warning("Sin imagen nativa para validar el mazo de " + game)
		return false
	for i in block.size():
		duel.m.set_u8(0xa10120 + i, block[i])
	var resolved := _resolve_startup_deck(duel, game, previous)
	for i in block.size():
		block[i] = duel.m.u8(0xa10120 + i)
	SystemDat.seal(block)
	var projected := SystemDat.to_save(block, by_index)
	var merged_collection: Dictionary = projected.collection.duplicate()
	var existing_col: Variant = data.get("collection", {})
	if existing_col is Dictionary:
		for raw_k: Variant in (existing_col as Dictionary).keys():
			var cid_k := int(str(raw_k))
			var c_info := CardDB.by_id(cid_k)
			if cid_k >= 2500 or int(c_info.get("index", 0)) >= SystemDat.CARD_SLOTS:
				merged_collection[str(raw_k)] = (existing_col as Dictionary)[raw_k]
	var merged_seen: Dictionary = projected.seen.duplicate()
	var existing_seen: Variant = data.get("seen", {})
	if existing_seen is Dictionary:
		for raw_k: Variant in (existing_seen as Dictionary).keys():
			var cid_k := int(str(raw_k))
			var c_info := CardDB.by_id(cid_k)
			if cid_k >= 2500 or int(c_info.get("index", 0)) >= SystemDat.CARD_SLOTS:
				merged_seen[str(raw_k)] = (existing_seen as Dictionary)[raw_k]
	if resolved == previous and merged_collection == data.collection and merged_seen == data.get("seen", {}):
		_startup_checked[game] = true
		return false
	if resolved != previous and not _preserve_startup_deck(game, previous):
		persistence_error = "No se pudo preservar el mazo anterior de " + game
		push_error(persistence_error)
		return false
	data["collection"] = merged_collection
	data["seen"] = merged_seen
	data["decks"][game] = resolved
	var native: Dictionary = data.get_or_add("native_system", {})
	native.merge(projected.native_system, true)
	_startup_checked[game] = true
	return true


## 436900: lee las tres listas en 0xa112c0 (principal +0x00, side +0xa0, fusion +0xbe;
## contadores +0xdc, +0xde, +0xe0) como indices de carta (401ad0) y rellena con ceros.
func _write_startup_deck(duel: Object, deck_data: Dictionary) -> void:
	for zone in [["main", 0x00, 0xdc, 80], ["side", 0xa0, 0xde, 15], ["fusion", 0xbe, 0xe0, 15]]:
		var ids: Array = deck_data[zone[0]]
		duel.m.set_u16(0xa112c0 + int(zone[2]), ids.size())
		for i in int(zone[3]):
			duel.m.set_u16(0xa112c0 + int(zone[1]) + i * 2, duel.f401ad0(int(ids[i])) if i < ids.size() else 0)


func _read_startup_deck(duel: Object) -> Dictionary:
	var result := {}
	for zone in [["main", 0x00, 0xdc], ["side", 0xa0, 0xde], ["fusion", 0xbe, 0xe0]]:
		var ids: Array = []
		for i in duel.m.u16(0xa112c0 + int(zone[2])):
			ids.append(duel.f401a70(duel.m.u16(0xa112c0 + int(zone[1]) + i * 2)))
		result[zone[0]] = ids
	return result


## Kaiba 541f80: el mismo bucle que 53f8b0 sobre su tabla 0x5a1030, que no esta en la imagen
## modelada (la de Yugi); el mazo inicial del port ocupa su lugar.
func _kaiba_starter(duel: Object, starter: Dictionary) -> void:
	for count_addr in [0xa1139e, 0xa113a0, 0xa1139c]:
		duel.m.set_u16(count_addr, 0)
	for zone in [["main", 0xa112c0, 0xa1139c], ["fusion", 0xa1137e, 0xa113a0]]:
		for id in starter.get(zone[0], []):
			var index: int = duel.f401ad0(int(id))
			var count: int = duel.m.u16(int(zone[2]))
			duel.m.set_u16(int(zone[1]) + count * 2, index)
			duel.m.set_u16(int(zone[2]), count + 1)
			duel.f540270(index, duel.f53f860(index))
			var at := 0xa1012c + index * 2
			duel.m.set_u16(at, duel.m.u16(at) | 0x4000)


## system.dat solo guarda el estado posterior a la ultima partida. Para reproducir una traza
## del original hace falta el de antes: --import-minus-card=id[,id...] quita esos premios
## (ids internos) y --import-minus-win resta la victoria (SystemDat.undo_duel).
func _undo_last_duel() -> void:
	var ids: Array[int] = []
	for part in Paths.cmdline_value("import-minus-card").split(",", false):
		ids.append(part.to_int())
	var wins := int("--import-minus-win" in OS.get_cmdline_user_args())
	if ids.is_empty() and wins == 0:
		return
	for warning in SystemDat.undo_duel(data, ids, wins):
		push_warning(warning)
	save()


func deck(game: String) -> Dictionary:
	ensure_game(game)
	return data["decks"][game]


func set_deck(game: String, deck_data: Dictionary) -> void:
	data["decks"][game] = deck_data
	# El mazo ha cambiado: la validacion de arranque (_ensure_startup_deck) tiene que volver a
	# pasar por el, o el mazo se queda sin podar copias por encima del limite nativo.
	_startup_checked.erase(game)
	save()


## El unico dike que usan los duelos online (ONLINE_DECK_KEY), con la misma forma que el activo de una
## edicion.

## {"main": [...], "fusion": [...], "side": [...]} con ids enteros; zonas vacias si no hay nada.
func online_deck() -> Dictionary:
	return _deck_zones(data.get(ONLINE_DECK_KEY))


## Cartas del dike online. Es lo que enseña el menu online ("N/40..80"); el menu no debe leer
## la forma guardada por su cuenta.
func online_deck_main_count() -> int:
	return (online_deck().get("main", []) as Array).size()


## "40..80", el rango del principal, desde la regla y no desde un literal.
static func online_deck_range_text() -> String:
	return "%d..%d" % [ONLINE_DECK_MIN, ONLINE_DECK_MAX]


func set_online_deck(deck_data: Dictionary) -> void:
	data[ONLINE_DECK_KEY] = _deck_zones(deck_data)
	save()


## Copia normalizada de un dike guardado. Nunca devuelve las listas del llamador: el editor muta
## _deck en sitio y el guardado tiene que ser una copia.
static func _deck_zones(raw: Variant) -> Dictionary:
	var out := {"main": [], "fusion": [], "side": []}
	if not (raw is Dictionary):
		return out
	for zone: String in ["main", "fusion", "side"]:
		var list: Variant = (raw as Dictionary).get(zone)
		if not (list is Array):
			continue
		var ids: Array = []
		for v: Variant in list:
			ids.append(int(v))
		out[zone] = ids
	return out


func online_deck_empty() -> bool:
	var d := online_deck()
	return (d["main"] as Array).is_empty() and (d["fusion"] as Array).is_empty() \
			and (d["side"] as Array).is_empty()


func online_deck_seeded() -> bool:
	return bool(data.get(ONLINE_DECK_SEEDED_KEY, false))


## Llena el dike online UNA vez desde el dike activo de una edicion, y solo si ese dike se puede
## jugar (40..80 en el principal). Devuelve true si copio.
##
## Copia principal y fusion, nunca el side: el duelo online no manda side (lan_connect.gd:_deck_packet
## lleva principal y fusion), asi que arrastrarlo seria un control que no hace nada.
## La marca se escribe aunque no haya copiado: la siembra es un intento, no una espera.
func seed_online_deck_from(game: String) -> bool:
	if online_deck_seeded():
		return false
	if not online_deck_empty():
		# Ya hay un dike online guardado: no se pisa nunca, aunque falte la marca.
		data[ONLINE_DECK_SEEDED_KEY] = true
		save()
		return false
	data[ONLINE_DECK_SEEDED_KEY] = true
	var copied := false
	if game in GAMES:
		var decks_var: Variant = data.get("decks")
		if decks_var is Dictionary:
			var source := _deck_zones((decks_var as Dictionary).get(game, {}))
			var size: int = (source["main"] as Array).size()
			if size >= 40 and size <= 80:
				data[ONLINE_DECK_KEY] = {
					"main": (source["main"] as Array).duplicate(),
					"fusion": (source["fusion"] as Array).duplicate(),
					"side": [],
				}
				copied = true
	save()
	return copied


func _new_game(initial_game := "") -> Dictionary:
	var fresh := {"version": VERSION, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
	for game in GAMES:
		fresh["stats"][game] = {"wins": 0, "losses": 0, "draws": 0}
	# Como el system.dat de Common: la coleccion empieza vacia y cada titulo recibe su mazo
	# inicial al abrirse por primera vez (ensure_game). Conceder los tres de golpe hacia que
	# Kaiba (45fc70) y Joey (5bedd0) vieran "cartas anteriores" sin haber jugado los otros.
	for game in GAMES:
		if game != initial_game:
			continue
		var starter: Variant = Assets.read_json("%s/file/starter_deck.json" % game)
		if starter == null:
			continue
		fresh["decks"][game] = starter
		for part in ["main", "fusion", "side"]:
			for id in starter[part]:
				var key := str(int(id))
				fresh["collection"][key] = maxi(int(fresh["collection"].get(key, 0)),
						_copies_in(starter, int(id)))
	# las cartas iniciales no cuentan como nuevas
	for key in fresh["collection"]:
		fresh["seen"][key] = true
	return fresh


## Reinicio explicito desde el launcher; el estado anterior queda fuera de saves/.
func reset_game() -> Dictionary:
	if Paths.storage_error or not Paths.has_data():
		return {"error": "No hay recursos o almacenamiento disponible.", "backup": ""}
	var result: Dictionary = preload("res://core/game_reset.gd").reset(Paths.save_dir, Paths.settings_path(), _new_game())
	if result.error == "":
		data = result.data
		persistence_error = ""
		_startup_checked.clear()
		_broken_cards_repaired = false
	return result


func _repair_broken_cards() -> bool:
	if _broken_cards_repaired:
		return false
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if CardDB.cards.is_empty():
		return false
	_broken_cards_repaired = true
	var changed := false
	var col_var: Variant = data.get("collection")
	if col_var is Dictionary:
		var col: Dictionary = col_var
		for raw_k: Variant in col.keys().duplicate():
			var cid := int(str(raw_k))
			if not is_playable_card(cid):
				col.erase(raw_k)
				changed = true
	var decks_var: Variant = data.get("decks")
	if decks_var is Dictionary:
		var decks_dict: Dictionary = decks_var
		var coll: Dictionary = data.get_or_add("collection", {})
		var seen_map: Dictionary = data.get_or_add("seen", {})
		var native: Dictionary = data.get("native_system", {})
		var fallback_staples: Array[int] = [
			1008, 335, 1061, 1079, 1056, 1002, 1214, 939, 1095, 968,
			1160, 1068, 347, 1010, 47, 573, 751, 590, 500, 427,
			1055, 1028, 1029, 1030, 1094, 1001, 1023, 1902, 303, 1449,
			1450, 740, 1016, 310, 348, 1162, 1096, 331, 15, 73
		]
		for g: String in GAMES:
			var d_var: Variant = decks_dict.get(g)
			if not (d_var is Dictionary):
				continue
			var d: Dictionary = d_var
			var main_removed := 0
			for zone: String in ["main", "fusion", "side"]:
				var raw_list: Variant = d.get(zone)
				if not (raw_list is Array):
					continue
				var kept: Array = []
				var removed_here := 0
				for raw_id: Variant in (raw_list as Array):
					var cid := int(raw_id)
					if is_playable_card(cid):
						kept.append(cid)
					else:
						removed_here += 1
				if removed_here > 0:
					d[zone] = kept
					changed = true
					if zone == "main":
						main_removed += removed_here
			if main_removed > 0:
				var main_arr: Array = d.get("main", [])
				var counts := {}
				for raw_id: Variant in main_arr:
					var cid := int(raw_id)
					counts[cid] = int(counts.get(cid, 0)) + 1
				for st_id: int in fallback_staples:
					if main_arr.size() >= 40:
						break
					if not is_playable_card(st_id):
						continue
					var st_card := CardDB.by_id(st_id)
					if CardDB.group_of(st_card) == CardDB.Group.FUSION:
						continue
					var lim: int = NativeCardLimits.copy_limit(g, st_id, native)
					if lim <= 0:
						continue
					var target_max := mini(2, lim)
					while main_arr.size() < 40 and int(counts.get(st_id, 0)) < target_max:
						main_arr.append(st_id)
						counts[st_id] = int(counts.get(st_id, 0)) + 1
						var key := str(st_id)
						coll[key] = maxi(int(coll.get(key, 0)), int(counts[st_id]))
						seen_map[key] = true
						changed = true
				d["main"] = main_arr
	return changed


func ensure_game(game: String, validate_startup := true) -> void:
	if game not in GAMES or not Paths.has_game(game):
		return
	var changed := _repair_broken_cards()
	var decks: Dictionary = data.get_or_add("decks", {})
	var stats: Dictionary = data.get_or_add("stats", {})
	if not decks.has(game):
		var starter: Variant = Assets.read_json("%s/file/starter_deck.json" % game)
		if starter == null:
			return
		decks[game] = starter
		changed = true
		# Primera vez en este titulo: su inicial y sus copias minimas. Joey 44aa00 ->5bdc50
		# (archivo ausente, distinto de un mazo existente podado); Yugi/Kaiba llegan a lo mismo
		# por la sustitucion nativa del mazo invalido, que tambien se hace sin imagen nativa.
		var initial := _new_game(game)
		for key: String in initial.collection:
			data.collection[key] = maxi(int(data.collection.get(key, 0)), int(initial.collection[key]))
			data.get_or_add("seen", {})[key] = true
	for key in GAMES:
		stats.get_or_add(key, {"wins": 0, "losses": 0, "draws": 0})
	if data.get("starter_pending", false):
		var fresh := _new_game(game)
		data["collection"] = fresh["collection"]
		data["seen"] = fresh["seen"]
		data.erase("starter_pending")
		changed = true
	var joey: Dictionary = stats.get_or_add("joey", {})
	if game == "joey" and not joey.get("started", joey.has("level")):
		var previous := false
		for key in data["collection"]:
			var card := CardDB.by_id(int(key))
			if int(data["collection"][key]) > 0 and (int(card.get("pack", 0)) & 3) != 0 \
					and (int(card.get("pack", 0)) & 4) == 0:
				previous = true
				break
		var options: Dictionary = data.get_or_add("options", {})
		var own: Dictionary = options.get_or_add("joey", {})
		# 5bee30 calcula db2/db3 con db4 (cartas anteriores) ANTES de recalcularlo con 5bedd0:
		# en una partida nueva aún vale 0 y el nivel empieza en 1. Escribe un byte; los
		# consumidores 489784/44bc15 lo extienden sin signo.
		joey["level"] = (1 - 2 * int(bool(own.get("card_set_full", false)))) & 0xff
		joey["shown_level"] = joey["level"]
		joey["started"] = true
		own["card_set_full"] = previous
		own["limited"] = false
		changed = true
	if game == "joey" and int(joey.get("level", 1)) == 0xff and not joey.get("level_start_checked", false):
		# Hasta alpha.22 el port calculaba el nivel inicial con db4 ya recalculado: quien tenía
		# cartas de Yugi/Kaiba empezaba en 0xff, nivel que ni sube ni baja. Se lleva una vez
		# al nivel 1 con el que empieza el original.
		joey["level"] = 1
		joey["shown_level"] = 1
		joey["level_start_checked"] = true
		changed = true
	if validate_startup:
		changed = _ensure_startup_deck(game) or changed
	if changed:
		save()


## Conserva la ranura comun del original. Version 1 separaba totales por juego:
## se suman partidas propias; si hubo importacion, la base duplicada se cuenta una vez.
func _migrate_shared_stats() -> void:
	var stats: Dictionary = data.get_or_add("stats", {})
	var native: Dictionary = data.get("native_system", {})
	var block = Marshalls.base64_to_raw(str(native.get("block", "")))
	var imported := block.decode_u32(0x10f8) if block.size() == SystemDat.BLOCK_SIZE else 0
	for pair in [["wins", 0x7ff, imported & 0x7ff], ["losses", 0x7ff, (imported >> 11) & 0x7ff], ["draws", 0x3ff, imported >> 22]]:
		var total := int(pair[2])
		for game in GAMES:
			var row: Dictionary = stats.get_or_add(game, {})
			total += maxi(0, int(row.get(pair[0], 0)) - int(pair[2]))
		for game in GAMES:
			stats[game][pair[0]] = mini(int(pair[1]), total)


## The win/loss/draw record is ONE slot shared by the three titles: record_result writes the same
## total into all three rows. Read it once. Summing the rows triples it (30 real wins reached the
## relay as 90).
func shared_record() -> Dictionary:
	var stats: Dictionary = data.get("stats", {})
	var out := {"wins": 0, "losses": 0, "draws": 0}
	for key: String in out:
		var best := 0
		for game in GAMES:
			var row: Variant = stats.get(game, {})
			if row is Dictionary:
				best = maxi(best, int((row as Dictionary).get(key, 0)))
		out[key] = best
	return out


## 5406f0/540720/540760: todos los juegos actualizan la misma ranura +10f8.
func record_result(game: String, result: int) -> Dictionary:
	ensure_game(game)
	var stats: Dictionary = data["stats"][game]
	var key = {1: "wins", 2: "losses", 3: "draws"}.get(result, "") as String
	if key != "":
		var count = mini(0x3ff if result == 3 else 0x7ff, int(stats.get(key, 0)) + 1)
		for id in GAMES:
			data["stats"][id][key] = count
	return stats


func native_option_byte(offset: int) -> int:
	var block = Marshalls.base64_to_raw(str(data.get("native_system", {}).get("block", "")))
	return block[offset] if offset >= 0 and offset < block.size() else 0

func set_native_option_byte(offset: int, value: int) -> void:
	if offset < 0 or offset >= SystemDat.BLOCK_SIZE:
		return
	var native: Dictionary = data.get_or_add("native_system", {})
	var block = Marshalls.base64_to_raw(str(native.get("block", "")))
	if block.size() != SystemDat.BLOCK_SIZE:
		block.resize(SystemDat.BLOCK_SIZE)
		for i in 8:
			block[0x117a + i] = "YUGIOH01".unicode_at(i)
	block[offset] = value & 0xff
	SystemDat.seal(block)
	native["block"] = Marshalls.raw_to_base64(block)


## Exporta en ruta explicita. La cabecera requiere el flcrc de la instalacion original;
## se conserva al importar o se aporta como --system-dat-key, nunca se inventa.
func export_system_dat(destination: String, game := "", header_key := -1) -> bool:
	if game not in GAMES:
		game = "yugi"
	# Exportar es serializar, no arrancar el juego ni sustituir el mazo del usuario.
	ensure_game(game, false)
	var head = Marshalls.base64_to_raw(str(data.get("native_system", {}).get("header", "")))
	if header_key >= 0:
		head.resize(8)
		head[0] = 1
		head.encode_u32(4, header_key & 0xffffffff)
	if head.size() != 8:
		return false
	var by_index := {}
	for card in CardDB.cards:
		by_index[int(card["index"])] = int(card["internal_id"])
	var block := SystemDat.from_save(data, by_index, game)
	var raw := SystemDat.encode(block, head)
	if raw.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
	var file := FileAccess.open(destination + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(raw)
	file.close()
	return DirAccess.rename_absolute(destination + ".tmp", destination) == OK


static func _copies_in(deck_data: Dictionary, id: int) -> int:
	var n := 0
	for part in ["main", "fusion", "side"]:
		for x in deck_data[part]:
			if int(x) == id:
				n += 1
	return n


func base_name_for_unique(name: String) -> String:
	var parts := name.rsplit(" ", true, 1)
	if parts.size() == 2 and parts[1].is_valid_int():
		return parts[0]
	return name


## Imports an external .ydc deck file (from PC or mobile) into all 3 games (Yugi, Kaiba, Joey),
## unlocks/ensures the required card copies in the player's collection, and saves a normalized
## .ydc copy in saves/decks/ with the current installation's header so it works in every Deck Editor.
## defer_save: skip the profile write at the end so a bulk import can call save() once.
## apply_active: false guarda el archivo y la coleccion pero NO lo convierte en el dike activo de
## ninguna edicion. Lo usa el editor del dike online, donde el archivo es una copia del dike online y
## escribir el activo de la edicion seria pisar el dike offline del jugador.
func import_ydc_to_all_games(path: String, custom_name: String = "", defer_save := false, ready_made := false, only_game := "", apply_active := true) -> Dictionary:
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if data.is_empty():
		load_or_create()
	var loaded := Ydc.load(path)
	if loaded.is_empty():
		return {"ok": false, "error": "invalid_ydc"}
	var clean_deck := {"main": [], "fusion": [], "side": []}
	var needed_counts := {}
	# Una carta que no resuelve o que no se puede jugar no se tira en silencio: se rechaza el dike
	# entero y se dicen los ids, porque un dike al que le faltan cartas no se nota al jugarlo.
	var unknown_ids: Array[int] = []
	var unplayable_ids: Array[int] = []
	var overflow := {}
	for zone: String in ["main", "fusion", "side"]:
		var raw_list: Array = loaded.get(zone, [])
		for raw_id in raw_list:
			var cid := int(raw_id)
			if cid <= 0:
				continue
			var card := CardDB.by_id(cid)
			if card.is_empty():
				if not unknown_ids.has(cid):
					unknown_ids.append(cid)
				continue
			if not is_playable_card(cid):
				if not unplayable_ids.has(cid):
					unplayable_ids.append(cid)
				continue
			var is_fusion: bool = str(card.get("monster_kind", "")) == "fusion" or str(card.get("kind", "")) == "fusion" or "Fusion" in card.get("types", [])
			var target_zone := "fusion" if is_fusion else ("side" if zone == "side" else "main")
			var max_len := 15 if target_zone in ["fusion", "side"] else 80
			if clean_deck[target_zone].size() >= max_len:
				# Tampoco se tira en silencio: el dike no cabe en su zona y el jugador lo sabra.
				overflow[target_zone] = int(overflow.get(target_zone, 0)) + 1
				continue
			clean_deck[target_zone].append(cid)
			needed_counts[cid] = int(needed_counts.get(cid, 0)) + 1
	if not unknown_ids.is_empty() or not unplayable_ids.is_empty() or not overflow.is_empty():
		var refused: Array[int] = []
		refused.append_array(unknown_ids)
		refused.append_array(unplayable_ids)
		var over := {}
		for zone: String in overflow.keys():
			over[zone] = {"cards": int(clean_deck[zone].size()) + int(overflow[zone]), "cap": 15 if zone in ["fusion", "side"] else 80}
		return {
			"ok": false,
			"error": "deck_refused",
			"unknown": unknown_ids,
			"unplayable": unplayable_ids,
			"overflow": over,
			"ids": refused,
		}
	var total_cards: int = clean_deck["main"].size() + clean_deck["fusion"].size() + clean_deck["side"].size()
	if total_cards == 0:
		return {"ok": false, "error": "empty_ydc"}
	data.erase("starter_pending")
	var coll: Dictionary = data.get_or_add("collection", {})
	var seen_map: Dictionary = data.get_or_add("seen", {})
	for cid: int in needed_counts.keys():
		var key := str(cid)
		var req := clampi(int(needed_counts[cid]), 1, 99)
		coll[key] = maxi(int(coll.get(key, 0)), req)
		seen_map[key] = true
	var base_name := custom_name.strip_edges()
	if base_name == "":
		# Android puede dar una URI (content://.../primary%3ADownload%2FMi%20mazo.ydc): se decodifica y se
		# toma solo el ultimo tramo, para que el nombre guardado sea el del archivo y no un prefijo comun.
		var decoded := path.uri_decode().replace("\\", "/")
		var tail := decoded.get_slice("/", decoded.get_slice_count("/") - 1)
		tail = tail.get_slice(":", tail.get_slice_count(":") - 1)
		base_name = tail.get_basename().strip_edges()
		if base_name == "":
			base_name = path.get_file().get_basename().strip_edges()
	var safe_name := ""
	for ch in base_name:
		if ch.is_valid_identifier() or ch.is_valid_int() or ch in " -_()." or ch.unicode_at(0) > 127:
			safe_name += ch
	safe_name = safe_name.strip_edges().substr(0, 40)
	if safe_name == "":
		safe_name = "imported_deck"
	var decks_dir := Paths.save_dir.path_join("decks")
	DirAccess.make_dir_recursive_absolute(decks_dir)
	var dest_path := decks_dir.path_join(safe_name + ".ydc")
	if custom_name == "":
		# Archivo externo: si ya hay otro mazo distinto con ese nombre no se pisa, se guarda con numero.
		var n := 2
		while FileAccess.file_exists(dest_path):
			var prev := Ydc.load(dest_path)
			if prev.get("main", []) == clean_deck["main"] and prev.get("fusion", []) == clean_deck["fusion"] and prev.get("side", []) == clean_deck["side"]:
				break
			safe_name = "%s %d" % [base_name_for_unique(safe_name), n]
			dest_path = decks_dir.path_join(safe_name + ".ydc")
			n += 1
	if not Ydc.save(dest_path, clean_deck, deck_file_header(true)) or not FileAccess.file_exists(dest_path):
		return {"ok": false, "error": "write_failed"}
	if ready_made:
		# Copia de un conjunto listo: su sitio es la pestana de conjuntos listos, no la de importados.
		mark_ready_made_decks(PackedStringArray([safe_name]))
	elif custom_name == "":
		# An external file the player brought in: this is what the "imported decks" list shows.
		var user_imported: Dictionary = data.get_or_add("user_imported_decks", {})
		user_imported[safe_name] = true
	var active_applied := false
	if total_cards > 0 and apply_active:
		# only_game: el dike se importa desde el editor de un duelista concreto y solo ese duelista lo
		# recibe como dike activo. Sin duelista (importar desde el menu) se aplica a las tres ediciones.
		var targets: Array[String] = []
		if only_game != "" and only_game in GAMES:
			targets.append(only_game)
		else:
			for g: String in GAMES:
				targets.append(g)
		var decks_dict: Dictionary = data.get_or_add("decks", {})
		var imported_flags: Dictionary = data.get_or_add("ydc_imported_decks", {})
		for g: String in targets:
			decks_dict[g] = clean_deck.duplicate(true)
			imported_flags[g] = true
			_startup_checked[g] = true
		active_applied = true
	if not defer_save:
		save()
	return {
		"ok": true,
		"name": safe_name,
		"deck": clean_deck,
		"main_count": clean_deck["main"].size(),
		"fusion_count": clean_deck["fusion"].size(),
		"side_count": clean_deck["side"].size(),
		"active_applied": active_applied,
	}


## Exports the active deck (or a specific deck) to an external .ydc file and also keeps a copy in saves/decks/.
func export_ydc_deck(dest_path: String, preferred_game: String = "", deck_override: Dictionary = {}) -> Dictionary:
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if data.is_empty():
		load_or_create()
	var source_deck: Dictionary = {}
	if not deck_override.is_empty():
		source_deck = deck_override
	else:
		var decks_dict: Dictionary = data.get("decks", {})
		var order: Array[String] = []
		if preferred_game != "" and preferred_game in GAMES:
			order.append(preferred_game)
		for g: String in ["joey", "kaiba", "yugi"]:
			if not (g in order):
				order.append(g)
		for g: String in order:
			var candidate: Variant = decks_dict.get(g, {})
			if candidate is Dictionary and not (candidate as Dictionary).get("main", []).is_empty():
				source_deck = candidate
				break
		if source_deck.is_empty() and not order.is_empty():
			source_deck = deck(order[0])
	var clean_deck := {
		"main": source_deck.get("main", []).duplicate(),
		"fusion": source_deck.get("fusion", []).duplicate(),
		"side": source_deck.get("side", []).duplicate(),
	}
	var final_path := dest_path.strip_edges()
	if final_path == "":
		return {"ok": false, "error": "empty_path"}
	if final_path.get_extension().to_lower() != "ydc":
		final_path += ".ydc"
	var head := deck_file_header(true)
	if not Ydc.save(final_path, clean_deck, head):
		return {"ok": false, "error": "write_failed"}
	var base_name := final_path.get_file().get_basename().strip_edges()
	var safe_name := ""
	for ch in base_name:
		if ch.is_valid_identifier() or ch.is_valid_int() or ch in " -_":
			safe_name += ch
	safe_name = safe_name.strip_edges().substr(0, 24)
	if safe_name == "":
		safe_name = "Deck"
	var decks_dir := Paths.save_dir.path_join("decks")
	DirAccess.make_dir_recursive_absolute(decks_dir)
	var internal_copy := decks_dir.path_join(safe_name + ".ydc")
	if internal_copy != final_path:
		Ydc.save(internal_copy, clean_deck, head)
	return {
		"ok": true,
		"name": safe_name,
		"path": final_path,
		"main_count": clean_deck["main"].size(),
		"fusion_count": clean_deck["fusion"].size(),
		"side_count": clean_deck["side"].size(),
	}


func _sanitize_id_list(raw_list: Variant, max_len: int) -> Array[int]:
	var out: Array[int] = []
	if not (raw_list is Array):
		return out
	for raw_id: Variant in (raw_list as Array):
		var cid := int(raw_id)
		if not is_playable_card(cid):
			continue
		out.append(cid)
		if out.size() >= max_len:
			break
	return out


## File names the game itself writes into saves/decks/ (Ready decks screen: Ready_*, Set_*, Yugi_*, Kaiba_*, Joey_*).
const READY_MADE_PREFIXES := ["Ready_", "Set_", "Yugi_", "Kaiba_", "Joey_"]


## The deck editor writes the active deck into saves/decks/Deck.ydc every time it opens, so that file is
## not something the player imported: it cannot be deleted (the next open writes it again) and it does not
## belong in the imported list. A player who imports a deck with this very name keeps it (it is marked).
const ACTIVE_DECK_MIRROR := "Deck"

## Imported decks the player deleted, with when: {name: unix time}. The sync sends them to the account so
## the cloud copy does not put a deleted deck back on the next session, and the merge honours them.
const DELETED_DECKS_KEY := "deleted_decks"
const DELETED_DECKS_MAX := 120
const DELETED_DECKS_TTL := 180 * 24 * 60 * 60


## The decks the player imported himself, out of every .ydc in saves/decks/. The game's own ready-made decks
## (written by the Ready decks screen) are left out; a file the player imported under such a name stays.
func user_imported_deck_names(all_names: PackedStringArray) -> PackedStringArray:
	var mine: Dictionary = data.get("user_imported_decks", {})
	var ready_copies: Dictionary = data.get("ready_made_decks", {})
	var out := PackedStringArray()
	for n: String in all_names:
		if n == ACTIVE_DECK_MIRROR and not mine.has(n):
			continue
		if ready_copies.has(n) and not mine.has(n):
			continue
		var ready_made := false
		for pre: String in READY_MADE_PREFIXES:
			if n.begins_with(pre):
				ready_made = true
		if mine.has(n) or not ready_made:
			out.append(n)
	return out


## Borra un dike importado: su archivo .ydc y sus datos (la lista de importados y el codigo que
## tuviera). No toca el dike activo de ningun juego, ni las colecciones, ni nada fuera de
## saves/decks/: el jugador puede borrar un dike que ya no quiere sin perder lo que esta jugando.
func delete_imported_deck(deck_name: String, defer_save := false) -> bool:
	var name := deck_name.strip_edges()
	if name == "" or name.contains("/") or name.contains("\\") or name.contains(".."):
		return false
	var removed := false
	var path := Paths.save_dir.path_join("decks").path_join(name + ".ydc")
	# La marca tiene que ser mas nueva que la copia que hay en la cuenta, o la cuenta no la borra
	# (borra solo lo que es mas nuevo que el dike): un dike importado y borrado en el mismo segundo
	# quedaria vivo en la cuenta para siempre.
	var stamp := int(Time.get_unix_time_from_system())
	if FileAccess.file_exists(path):
		stamp = maxi(stamp, int(FileAccess.get_modified_time(path)) + 1)
		removed = DirAccess.remove_absolute(path) == OK
	var mine: Dictionary = data.get("user_imported_decks", {})
	if mine.has(name):
		mine.erase(name)
		removed = true
	var codes: Dictionary = data.get("deck_codes", {})
	if codes.has(name):
		codes.erase(name)
		removed = true
	if removed:
		# La marca es lo que impide que la copia de la cuenta lo devuelva en la sesion siguiente.
		mark_deck_deleted(name, stamp)
		if not defer_save:
			save()
	return removed


## Marcas de borrado vivas: {nombre: unix}. Se podan por edad y por numero para que no crezcan sin fin.
func deleted_deck_marks() -> Dictionary:
	var raw: Variant = data.get(DELETED_DECKS_KEY, {})
	var out := {}
	if raw is Dictionary:
		for k: Variant in (raw as Dictionary).keys():
			var t := int((raw as Dictionary)[k])
			if t > 0:
				out[str(k)] = t
	return out


func deleted_deck_mark(deck_name: String) -> int:
	return int(deleted_deck_marks().get(deck_name.strip_edges(), 0))


func mark_deck_deleted(deck_name: String, when := 0) -> void:
	var name := deck_name.strip_edges()
	if name == "":
		return
	var marks := deleted_deck_marks()
	marks[name] = when if when > 0 else int(Time.get_unix_time_from_system())
	var oldest := int(Time.get_unix_time_from_system()) - DELETED_DECKS_TTL
	var kept := {}
	for k: String in marks.keys():
		if int(marks[k]) >= oldest:
			kept[k] = int(marks[k])
	if kept.size() > DELETED_DECKS_MAX:
		var names: Array = kept.keys()
		names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(kept[a]) > int(kept[b]))
		var cut := {}
		for i: int in DELETED_DECKS_MAX:
			cut[names[i]] = kept[names[i]]
		kept = cut
	data[DELETED_DECKS_KEY] = kept


func apply_ready_made_deck(deck_dict: Dictionary, deck_name: String, unlock_all_cards := true) -> Dictionary:
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if data.is_empty():
		load_or_create()
	if unlock_all_cards:
		unlock_all()
		data["all_cards_unlocked"] = true
		var opts_root: Dictionary = data.get_or_add("options", {})
		for g in GAMES:
			var g_opts: Dictionary = opts_root.get_or_add(g, {})
			if g == "joey":
				g_opts["card_set_full"] = true
	var clean_deck := {
		"main": _sanitize_id_list(deck_dict.get("main", []), 80),
		"fusion": _sanitize_id_list(deck_dict.get("fusion", []), 15),
		"side": _sanitize_id_list(deck_dict.get("side", []), 15),
	}
	var coll: Dictionary = data.get_or_add("collection", {})
	var seen_map: Dictionary = data.get_or_add("seen", {})
	for zone: String in ["main", "fusion", "side"]:
		var arr: Array = clean_deck.get(zone, [])
		for raw_id in arr:
			var cid := int(raw_id)
			if cid <= 0:
				continue
			var key := str(cid)
			if int(coll.get(key, 0)) < 3:
				coll[key] = 3
			seen_map[key] = true
	var decks_dir := Paths.save_dir.path_join("decks")
	DirAccess.make_dir_recursive_absolute(decks_dir)
	var safe_name := deck_name.strip_edges()
	for bad in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
		safe_name = safe_name.replace(bad, "_")
	if safe_name.is_empty():
		safe_name = "Ready_Deck"
	var dest_path := decks_dir.path_join("%s.ydc" % safe_name)
	var saved_ydc := Ydc.save(dest_path, clean_deck, deck_file_header(true))
	if saved_ydc:
		# Copia de un conjunto listo: se marca donde se escribe, no se adivina luego por el nombre.
		mark_ready_made_decks(PackedStringArray([safe_name]))
	var decks_map: Dictionary = data.get_or_add("decks", {})
	var imported_flags: Dictionary = data.get_or_add("ydc_imported_decks", {})
	for g in GAMES:
		decks_map[g] = {
			"main": clean_deck["main"].duplicate(),
			"fusion": clean_deck["fusion"].duplicate(),
			"side": clean_deck["side"].duplicate(),
		}
		imported_flags[g] = true
		_startup_checked[g] = true
	save()
	return {
		"ok": saved_ydc,
		"name": safe_name,
		"path": dest_path,
		"main_count": (clean_deck["main"] as Array).size(),
		"fusion_count": (clean_deck["fusion"] as Array).size(),
		"side_count": (clean_deck["side"] as Array).size(),
	}


func export_all_ready_made_decks_to_ydc(decks_list: Array) -> int:
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if data.is_empty():
		load_or_create()
	var decks_dir := Paths.save_dir.path_join("decks")
	DirAccess.make_dir_recursive_absolute(decks_dir)
	var count := 0
	for entry_var in decks_list:
		if not (entry_var is Dictionary):
			continue
		var entry: Dictionary = entry_var
		var raw_name := str(entry.get("export_name", entry.get("name", ""))).strip_edges()
		var deck_dict: Dictionary = entry.get("deck", {})
		if raw_name.is_empty() or deck_dict.is_empty():
			continue
		var clean_deck := {
			"main": _sanitize_id_list(deck_dict.get("main", []), 80),
			"fusion": _sanitize_id_list(deck_dict.get("fusion", []), 15),
			"side": _sanitize_id_list(deck_dict.get("side", []), 15),
		}
		if (clean_deck["main"] as Array).is_empty():
			continue
		var safe_name := raw_name
		for bad in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
			safe_name = safe_name.replace(bad, "_")
		var dest_path := decks_dir.path_join("%s.ydc" % safe_name)
		if Ydc.save(dest_path, clean_deck, deck_file_header(true)):
			mark_ready_made_decks(PackedStringArray([safe_name]))
			count += 1
	return count


## Prefijos con los que el launcher guarda los mazos preparados en saves/decks/: "Set_" y "Ready_"
## (ruleta de conjuntos) y "Yugi_"/"Kaiba_"/"Joey_" (mazos predefinidos de cada personaje).
## Esos archivos son copias de mazos preparados, no mazos que el jugador haya importado.
const READY_MADE_DECK_PREFIXES := ["Set_", "Ready_", "Yugi_", "Kaiba_", "Joey_"]


static func is_ready_made_deck_file(deck_name: String) -> bool:
	var n := deck_name.strip_edges()
	for prefix: String in READY_MADE_DECK_PREFIXES:
		if n.begins_with(prefix):
			return true
	return false


## Copias de mazos preparados que el propio juego escribe en saves/decks/ al cargar un conjunto
## listo. No son mazos que el jugador haya importado, asi que no salen en la pestana de importados.
## Se marcan por nombre porque el archivo se llama como la etiqueta del conjunto.
func mark_ready_made_decks(names: PackedStringArray) -> bool:
	var marks: Dictionary = data.get_or_add("ready_made_decks", {})
	var mine: Dictionary = data.get("user_imported_decks", {})
	var changed := false
	for raw: String in names:
		var n := raw.strip_edges()
		if n == "" or marks.has(n):
			continue
		marks[n] = true
		changed = true
		if mine.has(n):
			mine.erase(n)
	return changed


## Nombres que el dialogo de Importar muestra en la seccion de mazos importados: solo los mazos del
## jugador (los que importo o guardo el mismo). Las copias de mazos preparados que el launcher deja
## en saves/decks/ se quedan fuera: esos mazos viven en la pestana de mazos preparados.
static func imported_deck_file_names(files: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in files:
		if f.get_extension().to_lower() != "ydc":
			continue
		if is_ready_made_deck_file(f.get_basename()):
			continue
		out.append(f.get_basename())
	return out
