extends Node
## Cargador fino de SaveData. Lo unico que el motor resuelve antes del montaje; el cuerpo real vive
## en res://impl/save_impl.gd y se carga despues, que es lo que permite que un parche lo sustituya.
## Todo lo que este cargador no expone no puede viajar nunca en un parche: ver docs/patch-code-mount.md.

signal saved

var _impl = null   # sin tipo: los reenvios llaman metodos que solo existen en el script cargado
var load_error := ""

func _ready() -> void:
	var path := "res://impl/save_impl.gd"
	if not ResourceLoader.exists(path):
		load_error = "impl_missing"
		push_error("SaveData: falta " + path)
		return
	var script: Script = load(path)
	if script == null:
		load_error = "impl_unloadable"
		push_error("SaveData: no se pudo cargar " + path)
		return
	_impl = Node.new()
	_impl.name = "SaveImpl"
	_impl.set_script(script)
	add_child(_impl)
	if _impl.has_signal("saved"):
		_impl.saved.connect(func() -> void: saved.emit())

## Lo que no se declara aqui (data, persistence_error, constantes) se pide al impl en tiempo de
## ejecucion, para no repetir 250 accesos a SaveData.data por todo el juego.
func _get(property: StringName) -> Variant:
	if _impl != null and property in _impl:
		return _impl.get(property)
	return null

func _set(property: StringName, value: Variant) -> bool:
	if _impl != null and property in _impl:
		_impl.set(property, value)
		return true
	return false

## Lo que el parche puede cambiar: todo lo que este bloque reenvia.
func path() -> String:
	return _impl.path()

func load_or_create() -> void:
	return _impl.load_or_create()

func save() -> bool:
	return _impl.save()

func card_count(internal_id: int) -> int:
	return _impl.card_count(internal_id)

func add_card(internal_id: int, copies := 1) -> void:
	return _impl.add_card(internal_id, copies)

func is_seen(internal_id: int) -> bool:
	return _impl.is_seen(internal_id)

func deck_file_header(persist := false) -> PackedByteArray:
	return _impl.deck_file_header(persist)

func mark_seen(internal_id: int) -> void:
	return _impl.mark_seen(internal_id)

func favorites(kind: String, scope := "") -> Dictionary:
	return _impl.favorites(kind, scope)

func is_favorite(kind: String, scope: String, key: Variant) -> bool:
	return _impl.is_favorite(kind, scope, key)

func favorite_count(kind: String, scope := "") -> int:
	return _impl.favorite_count(kind, scope)

func set_favorite(kind: String, scope: String, key: Variant, on: bool) -> bool:
	return _impl.set_favorite(kind, scope, key, on)

func toggle_favorite(kind: String, scope: String, key: Variant) -> bool:
	return _impl.toggle_favorite(kind, scope, key)

func favorites_first(kind: String, scope: String, keys: Array) -> Array:
	return _impl.favorites_first(kind, scope, keys)

func is_playable_card(cid: int) -> bool:
	return _impl.is_playable_card(cid)

func unlock_all() -> void:
	return _impl.unlock_all()

func has_unlock_snapshot() -> bool:
	return _impl.has_unlock_snapshot()

func deck_card_copies() -> Dictionary:
	return _impl.deck_card_copies()

func revert_unlock_all() -> bool:
	return _impl.revert_unlock_all()

func import_system_dat(system_dat: String, keep_deck_header := false) -> bool:
	return _impl.import_system_dat(system_dat, keep_deck_header)

func import_portable_save(source: String) -> bool:
	return _impl.import_portable_save(source)

func apply_deck_prune(game: String, pruned: Dictionary) -> bool:
	return _impl.apply_deck_prune(game, pruned)

func deck_copy_overruns(game: String, deck_data: Dictionary) -> Array:
	return _impl.deck_copy_overruns(game, deck_data)

func deck(game: String) -> Dictionary:
	return _impl.deck(game)

func set_deck(game: String, deck_data: Dictionary) -> void:
	return _impl.set_deck(game, deck_data)

func online_deck() -> Dictionary:
	return _impl.online_deck()

func online_deck_main_count() -> int:
	return _impl.online_deck_main_count()

func online_deck_range_text() -> String:
	return _impl.online_deck_range_text()

func set_online_deck(deck_data: Dictionary) -> void:
	return _impl.set_online_deck(deck_data)

func online_deck_empty() -> bool:
	return _impl.online_deck_empty()

func online_deck_seeded() -> bool:
	return _impl.online_deck_seeded()

func seed_online_deck_from(game: String) -> bool:
	return _impl.seed_online_deck_from(game)

func reset_game() -> Dictionary:
	return _impl.reset_game()

func ensure_game(game: String, validate_startup := true) -> void:
	return _impl.ensure_game(game, validate_startup)

func shared_record() -> Dictionary:
	return _impl.shared_record()

func record_result(game: String, result: int) -> Dictionary:
	return _impl.record_result(game, result)

func native_option_byte(offset: int) -> int:
	return _impl.native_option_byte(offset)

func set_native_option_byte(offset: int, value: int) -> void:
	return _impl.set_native_option_byte(offset, value)

func export_system_dat(destination: String, game := "", header_key := -1) -> bool:
	return _impl.export_system_dat(destination, game, header_key)

func base_name_for_unique(name: String) -> String:
	return _impl.base_name_for_unique(name)

func import_ydc_to_all_games(path: String, custom_name: String = "", defer_save := false, ready_made := false, only_game := "", apply_active := true) -> Dictionary:
	return _impl.import_ydc_to_all_games(path, custom_name, defer_save, ready_made, only_game, apply_active)

func export_ydc_deck(dest_path: String, preferred_game: String = "", deck_override: Dictionary = {}) -> Dictionary:
	return _impl.export_ydc_deck(dest_path, preferred_game, deck_override)

func user_imported_deck_names(all_names: PackedStringArray) -> PackedStringArray:
	return _impl.user_imported_deck_names(all_names)

func delete_imported_deck(deck_name: String, defer_save := false) -> bool:
	return _impl.delete_imported_deck(deck_name, defer_save)

func deleted_deck_marks() -> Dictionary:
	return _impl.deleted_deck_marks()

func deleted_deck_mark(deck_name: String) -> int:
	return _impl.deleted_deck_mark(deck_name)

func mark_deck_deleted(deck_name: String, when := 0) -> void:
	return _impl.mark_deck_deleted(deck_name, when)

func apply_ready_made_deck(deck_dict: Dictionary, deck_name: String, unlock_all_cards := true) -> Dictionary:
	return _impl.apply_ready_made_deck(deck_dict, deck_name, unlock_all_cards)

func export_all_ready_made_decks_to_ydc(decks_list: Array) -> int:
	return _impl.export_all_ready_made_decks_to_ydc(decks_list)

func is_ready_made_deck_file(deck_name: String) -> bool:
	return _impl.is_ready_made_deck_file(deck_name)

func mark_ready_made_decks(names: PackedStringArray) -> bool:
	return _impl.mark_ready_made_decks(names)

func imported_deck_file_names(files: PackedStringArray) -> PackedStringArray:
	return _impl.imported_deck_file_names(files)
