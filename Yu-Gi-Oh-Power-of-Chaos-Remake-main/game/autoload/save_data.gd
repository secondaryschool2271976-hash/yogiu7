extends Node
## Cargador fino de SaveData. Lo unico que el motor resuelve antes del montaje; el cuerpo real vive
## en res://impl/save_impl.gd y se carga despues, que es lo que permite que un parche lo sustituya.
## Todo lo que este cargador no expone no puede viajar nunca en un parche: ver docs/patch-code-mount.md.

signal saved

var _impl = null   # sin tipo: los reenvios llaman metodos que solo existen en el script cargado
var load_error := ""

func _ready() -> void:
	_ensure_impl()

## Crea el impl la primera vez que hace falta. Si falta el archivo, el juego sigue sin capa de
## guardado en vez de caerse: load_error dice por que.
func _ensure_impl() -> bool:
	if _impl != null:
		return true
	var path := "res://impl/save_impl.gd"
	if not ResourceLoader.exists(path):
		load_error = "impl_missing"
		push_error("SaveData: falta " + path)
		return false
	var script: Script = load(path)
	if script == null:
		load_error = "impl_unloadable"
		push_error("SaveData: no se pudo cargar " + path)
		return false
	_impl = Node.new()
	_impl.name = "SaveImpl"
	_impl.set_script(script)
	add_child(_impl)
	if _impl.has_signal("saved"):
		_impl.saved.connect(func() -> void: saved.emit())
	return true

## Lo que no se declara aqui (data, persistence_error, constantes) se pide al impl en tiempo de
## ejecucion, para no repetir 250 accesos a SaveData.data por todo el juego.
func _get(property: StringName) -> Variant:
	if _ensure_impl() and property in _impl:
		return _impl.get(property)
	# Sin impl el juego sigue en pie: data vacio y los errores como texto, no un null que revienta
	# a los ~250 sitios que leen SaveData.data.
	if property == &"data":
		return {}
	if property == &"persistence_error":
		return load_error
	return null

func _set(property: StringName, value: Variant) -> bool:
	if _ensure_impl() and property in _impl:
		_impl.set(property, value)
		return true
	return false

## Lo que el parche puede cambiar: todo lo que este bloque reenvia.
func path() -> String:
	return _impl.path() if _ensure_impl() else ""

func load_or_create() -> void:
	if _ensure_impl():
		_impl.load_or_create()

func save() -> bool:
	return _impl.save() if _ensure_impl() else false

func card_count(internal_id: int) -> int:
	return _impl.card_count(internal_id) if _ensure_impl() else 0

func add_card(internal_id: int, copies := 1) -> void:
	if _ensure_impl():
		_impl.add_card(internal_id, copies)

func is_seen(internal_id: int) -> bool:
	return _impl.is_seen(internal_id) if _ensure_impl() else false

func deck_file_header(persist := false) -> PackedByteArray:
	return _impl.deck_file_header(persist) if _ensure_impl() else PackedByteArray()

func mark_seen(internal_id: int) -> void:
	if _ensure_impl():
		_impl.mark_seen(internal_id)

func favorites(kind: String, scope := "") -> Dictionary:
	return _impl.favorites(kind, scope) if _ensure_impl() else {}

func is_favorite(kind: String, scope: String, key: Variant) -> bool:
	return _impl.is_favorite(kind, scope, key) if _ensure_impl() else false

func favorite_count(kind: String, scope := "") -> int:
	return _impl.favorite_count(kind, scope) if _ensure_impl() else 0

func set_favorite(kind: String, scope: String, key: Variant, on: bool) -> bool:
	return _impl.set_favorite(kind, scope, key, on) if _ensure_impl() else false

func toggle_favorite(kind: String, scope: String, key: Variant) -> bool:
	return _impl.toggle_favorite(kind, scope, key) if _ensure_impl() else false

func favorites_first(kind: String, scope: String, keys: Array) -> Array:
	return _impl.favorites_first(kind, scope, keys) if _ensure_impl() else []

func is_playable_card(cid: int) -> bool:
	return _impl.is_playable_card(cid) if _ensure_impl() else false

func unlock_all() -> void:
	if _ensure_impl():
		_impl.unlock_all()

func has_unlock_snapshot() -> bool:
	return _impl.has_unlock_snapshot() if _ensure_impl() else false

func deck_card_copies() -> Dictionary:
	return _impl.deck_card_copies() if _ensure_impl() else {}

func revert_unlock_all() -> bool:
	return _impl.revert_unlock_all() if _ensure_impl() else false

func import_system_dat(system_dat: String, keep_deck_header := false) -> bool:
	return _impl.import_system_dat(system_dat, keep_deck_header) if _ensure_impl() else false

func import_portable_save(source: String) -> bool:
	return _impl.import_portable_save(source) if _ensure_impl() else false

func apply_deck_prune(game: String, pruned: Dictionary) -> bool:
	return _impl.apply_deck_prune(game, pruned) if _ensure_impl() else false

func deck_copy_overruns(game: String, deck_data: Dictionary) -> Array:
	return _impl.deck_copy_overruns(game, deck_data) if _ensure_impl() else []

func deck(game: String) -> Dictionary:
	return _impl.deck(game) if _ensure_impl() else {}

func set_deck(game: String, deck_data: Dictionary) -> void:
	if _ensure_impl():
		_impl.set_deck(game, deck_data)

func online_deck() -> Dictionary:
	return _impl.online_deck() if _ensure_impl() else {}

func online_deck_main_count() -> int:
	return _impl.online_deck_main_count() if _ensure_impl() else 0

func online_deck_range_text() -> String:
	return _impl.online_deck_range_text() if _ensure_impl() else ""

func set_online_deck(deck_data: Dictionary) -> void:
	if _ensure_impl():
		_impl.set_online_deck(deck_data)

func online_deck_empty() -> bool:
	return _impl.online_deck_empty() if _ensure_impl() else false

func online_deck_seeded() -> bool:
	return _impl.online_deck_seeded() if _ensure_impl() else false

func seed_online_deck_from(game: String) -> bool:
	return _impl.seed_online_deck_from(game) if _ensure_impl() else false

func reset_game() -> Dictionary:
	return _impl.reset_game() if _ensure_impl() else {}

func ensure_game(game: String, validate_startup := true) -> void:
	if _ensure_impl():
		_impl.ensure_game(game, validate_startup)

func shared_record() -> Dictionary:
	return _impl.shared_record() if _ensure_impl() else {}

func record_result(game: String, result: int) -> Dictionary:
	return _impl.record_result(game, result) if _ensure_impl() else {}

func native_option_byte(offset: int) -> int:
	return _impl.native_option_byte(offset) if _ensure_impl() else 0

func set_native_option_byte(offset: int, value: int) -> void:
	if _ensure_impl():
		_impl.set_native_option_byte(offset, value)

func export_system_dat(destination: String, game := "", header_key := -1) -> bool:
	return _impl.export_system_dat(destination, game, header_key) if _ensure_impl() else false

func base_name_for_unique(name: String) -> String:
	return _impl.base_name_for_unique(name) if _ensure_impl() else ""

func import_ydc_to_all_games(path: String, custom_name: String = "", defer_save := false, ready_made := false, only_game := "", apply_active := true) -> Dictionary:
	return _impl.import_ydc_to_all_games(path, custom_name, defer_save, ready_made, only_game, apply_active) if _ensure_impl() else {}

func export_ydc_deck(dest_path: String, preferred_game: String = "", deck_override: Dictionary = {}) -> Dictionary:
	return _impl.export_ydc_deck(dest_path, preferred_game, deck_override) if _ensure_impl() else {}

func user_imported_deck_names(all_names: PackedStringArray) -> PackedStringArray:
	return _impl.user_imported_deck_names(all_names) if _ensure_impl() else null

func delete_imported_deck(deck_name: String, defer_save := false) -> bool:
	return _impl.delete_imported_deck(deck_name, defer_save) if _ensure_impl() else false

func deleted_deck_marks() -> Dictionary:
	return _impl.deleted_deck_marks() if _ensure_impl() else {}

func deleted_deck_mark(deck_name: String) -> int:
	return _impl.deleted_deck_mark(deck_name) if _ensure_impl() else 0

func mark_deck_deleted(deck_name: String, when := 0) -> void:
	if _ensure_impl():
		_impl.mark_deck_deleted(deck_name, when)

func apply_ready_made_deck(deck_dict: Dictionary, deck_name: String, unlock_all_cards := true) -> Dictionary:
	return _impl.apply_ready_made_deck(deck_dict, deck_name, unlock_all_cards) if _ensure_impl() else {}

func export_all_ready_made_decks_to_ydc(decks_list: Array) -> int:
	return _impl.export_all_ready_made_decks_to_ydc(decks_list) if _ensure_impl() else 0

func is_ready_made_deck_file(deck_name: String) -> bool:
	return _impl.is_ready_made_deck_file(deck_name) if _ensure_impl() else false

func mark_ready_made_decks(names: PackedStringArray) -> bool:
	return _impl.mark_ready_made_decks(names) if _ensure_impl() else false

func imported_deck_file_names(files: PackedStringArray) -> PackedStringArray:
	return _impl.imported_deck_file_names(files) if _ensure_impl() else null
