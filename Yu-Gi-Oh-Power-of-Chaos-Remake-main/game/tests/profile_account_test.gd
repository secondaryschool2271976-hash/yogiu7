extends Node
## Headless check for the two things the profile menu must not get wrong:
##   1. the local save is swapped per account, so cards never cross between accounts and a
##      first sign-in does not push the device collection into the account;
##   2. the avatar choice and a picture from the device live on disk, so they survive a restart.
##
## Run: godot --headless --path game res://tests/profile_account_test.tscn -- --storage=/tmp/poc-test
## Exit code is 1 if any check fails.

const AccountSwitcher := preload("res://core/account_switcher.gd")
const ProfileStore := preload("res://core/profile_store.gd")

var _fails := 0
var _checks := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(Paths.save_dir)
	print("TEST storage=%s save_dir=%s" % [Paths.storage_dir, Paths.save_dir])

	# --- account A owns the live save ---------------------------------------------------------
	_write_save({"version": 2, "collection": {"100": 3, "200": 1}, "decks": {}, "stats": {}, "seen": {}})
	AccountSwitcher.set_last("A")
	_ok("snapshot A", AccountSwitcher.snapshot("A"))
	_ok("A snapshot holds its cards", _collection("A") == {"100": 3, "200": 1})

	# --- switch to B, which has never been on this machine ------------------------------------
	AccountSwitcher.on_player_changed("B")
	_ok("switching to B leaves no cards behind", not _live().has("100") and not _live().has("200"))
	_ok("A's cards are parked, not lost", _collection("A") == {"100": 3, "200": 1})
	_ok("last account is B", AccountSwitcher.last_id() == "B")

	# --- B earns a card, then A comes back ----------------------------------------------------
	_write_save({"version": 2, "collection": {"300": 2}, "decks": {}, "stats": {}, "seen": {}})
	AccountSwitcher.on_player_changed("A")
	var back: Dictionary = _live()
	_ok("switching back restores A", int(back.get("100", 0)) == 3 and int(back.get("200", 0)) == 1)
	_ok("B's card went to B's folder", _collection("B") == {"300": 2})
	_ok("A is not polluted by B", _collection("A") == {"100": 3, "200": 1})

	# --- first sign-in from a signed-out install keeps the device cards ------------------------
	AccountSwitcher.set_last("")
	_write_save({"version": 2, "collection": {"400": 7}, "decks": {}, "stats": {}, "seen": {}})
	AccountSwitcher.on_player_changed("C")
	_ok("first sign-in parks the device collection", int(_collection("").get("400", 0)) == 7)
	_ok("first sign-in starts the account empty", not _live().has("400"))

	# --- avatar choice survives a restart (it is read back from disk) -------------------------
	ProfileStore.set_preset("A", 5)
	_ok("preset is on disk", _cfg_int("A", "preset") == 5)
	var png := Paths.storage_dir.path_join("device_test.png")
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.2, 0.7, 0.9))
	_ok("test picture written", image.save_png(png) == OK)
	_ok("picture accepted", ProfileStore.save_custom("A", png) == "")
	_ok("picture is stored per account", FileAccess.file_exists(ProfileStore.image_path("A")))
	_ok("picture is masked and loads", ProfileStore.texture("A") != null)
	_ok("has_custom reads the flag", ProfileStore.has_custom("A"))
	ProfileStore.set_preset("A", 2)
	_ok("choosing an icon drops the picture", not ProfileStore.has_custom("A"))
	_ok("preset now 2", _cfg_int("A", "preset") == 2)
	_ok("bad picture is refused", ProfileStore.save_custom("A", Paths.storage_dir.path_join("nope.png")) == "unreadable")

	print("TEST done checks=%d fails=%d" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _write_save(data: Dictionary) -> void:
	var f := FileAccess.open(Paths.save_dir.path_join("system.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


func _live() -> Dictionary:
	return _read(Paths.save_dir.path_join("system.json"))


func _collection(id: String) -> Dictionary:
	var dir: String = Paths.storage_dir.path_join("accounts").path_join(id if id != "" else "local")
	return _read(dir.path_join("system.json"))


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return {}
	var col: Variant = (parsed as Dictionary).get("collection", {})
	if not (col is Dictionary):
		return {}
	var out := {}
	for key: Variant in (col as Dictionary).keys():
		out[str(key)] = int((col as Dictionary)[key])
	return out


func _cfg_int(id: String, field: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(ProfileStore.cfg_path()) != OK:
		return -1
	return int(cfg.get_value(ProfileStore.key_for(id), field, -1))


func _ok(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("TEST ok   %s" % label)
	else:
		_fails += 1
		print("TEST FAIL %s" % label)
