extends RefCounted
## The accounts that have signed in on this machine, and the local save that belongs to each one.
##
## Why this exists: the relay keeps every account's collection and decks, but the client keeps ONE
## save for the whole install (PoC Data/saves/system.json plus saves/decks/*.ydc). Online.
## sync_collection_now() merges the account's cloud copy into that save and then pushes the merged
## set back with replace=true. So signing in as B on a machine that holds A's save would merge A's
## cards into B and upload them to B's account.
##
## Order that makes it safe: Online._apply_auth_result() calls on_player_changed() the moment the
## player id changes and BEFORE the first sync_collection_now() of the new session, so the outgoing
## save is snapshotted and the incoming account's save is already in place when the merge runs.
##
## A profile is filed under the player id, or "local" for the device profile used while signed out.
## Signing in for the first time therefore parks the device collection under "local" instead of
## pushing it into the account; the profile panel offers to move it across explicitly.

const ProfileStore := preload("res://core/profile_store.gd")

const CFG_NAME := "accounts.cfg"
const DEVICE_KEY := "local"
const SAVE_FILE := "system.json"
const DECKS_DIR := "decks"
## Keeping the other accounts' tokens on disk is what makes one-tap switching possible: the file is
## the same plaintext ConfigFile, in the same folder, that already holds the current token. Set to
## false and switching asks for the password again instead.
const STORE_TOKENS := true


# --- accounts file ---------------------------------------------------------------------------

static func cfg_path() -> String:
	if not is_instance_valid(Paths) or Paths.storage_error or Paths.storage_dir == "":
		return ""
	return Paths.storage_dir.path_join(CFG_NAME)


static func _load_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	var path := cfg_path()
	if path != "":
		cfg.load(path)
	return cfg


static func _save_cfg(cfg: ConfigFile) -> void:
	var path := cfg_path()
	if path != "":
		cfg.save(path)


## Every account remembered here, newest first. Tokens are not included.
static func records() -> Array:
	var cfg := _load_cfg()
	var out: Array = []
	for section: String in cfg.get_sections():
		if not section.begins_with("acc:"):
			continue
		var id := section.trim_prefix("acc:")
		out.append({
			"id": id,
			"name": str(cfg.get_value(section, "name", "")),
			"username": str(cfg.get_value(section, "username", "")),
			"provider": str(cfg.get_value(section, "provider", "")),
			"has_token": str(cfg.get_value(section, "token", "")) != "",
			"updated": int(cfg.get_value(section, "updated", 0)),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["updated"]) > int(b["updated"]))
	return out


## One account with its token, or {} when it was never signed in here.
static func record(id: String) -> Dictionary:
	var clean := id.strip_edges()
	if clean == "":
		return {}
	var cfg := _load_cfg()
	var section := "acc:" + clean
	if not cfg.has_section(section):
		return {}
	return {
		"id": clean,
		"name": str(cfg.get_value(section, "name", "")),
		"username": str(cfg.get_value(section, "username", "")),
		"provider": str(cfg.get_value(section, "provider", "")),
		"token": str(cfg.get_value(section, "token", "")) if STORE_TOKENS else "",
	}


static func remember(id: String, display_name: String, username: String, provider: String, token: String) -> void:
	var clean := id.strip_edges()
	if clean == "":
		return
	var cfg := _load_cfg()
	var section := "acc:" + clean
	cfg.set_value(section, "name", display_name)
	cfg.set_value(section, "username", username)
	cfg.set_value(section, "provider", provider)
	cfg.set_value(section, "token", token if STORE_TOKENS else "")
	cfg.set_value(section, "updated", int(Time.get_unix_time_from_system()))
	_save_cfg(cfg)


static func forget(id: String) -> void:
	var clean := id.strip_edges()
	if clean == "":
		return
	var cfg := _load_cfg()
	cfg.erase_section("acc:" + clean)
	_save_cfg(cfg)
	ProfileStore.forget(clean)


static func last_id() -> String:
	return str(_load_cfg().get_value("meta", "last", "")).strip_edges()


static func set_last(id: String) -> void:
	var cfg := _load_cfg()
	cfg.set_value("meta", "last", id.strip_edges())
	_save_cfg(cfg)


# --- per-profile saves -----------------------------------------------------------------------

static func root() -> String:
	if not is_instance_valid(Paths) or Paths.storage_error or Paths.storage_dir == "":
		return ""
	return Paths.storage_dir.path_join("accounts")


static func _save_path() -> String:
	return "" if not is_instance_valid(Paths) else Paths.save_dir.path_join(SAVE_FILE)


static func _decks_path() -> String:
	return "" if not is_instance_valid(Paths) else Paths.save_dir.path_join(DECKS_DIR)


static func _profile_dir(id: String) -> String:
	var base := root()
	if base == "":
		return ""
	var dir := base.path_join(id.strip_edges() if id.strip_edges() != "" else DEVICE_KEY)
	return dir


static func has_snapshot(id: String) -> bool:
	var dir := _profile_dir(id)
	return dir != "" and FileAccess.file_exists(dir.path_join(SAVE_FILE))


## Copies the live save and the user's deck files into this profile's folder.
static func snapshot(id: String) -> bool:
	var dir := _profile_dir(id)
	var source := _save_path()
	if dir == "" or source == "" or not FileAccess.file_exists(source):
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	if not _copy_file(source, dir.path_join(SAVE_FILE)):
		return false
	var decks_dir := _decks_path()
	var deck_target := dir.path_join(DECKS_DIR)
	DirAccess.make_dir_recursive_absolute(deck_target)
	for f: String in _deck_files(decks_dir):
		_copy_file(decks_dir.path_join(f), deck_target.path_join(f))
	return true


## Puts this profile's save back in place and re-reads it. False when the profile has no snapshot.
static func restore(id: String) -> bool:
	var dir := _profile_dir(id)
	var target := _save_path()
	if dir == "" or target == "" or not FileAccess.file_exists(dir.path_join(SAVE_FILE)):
		return false
	if not _copy_file(dir.path_join(SAVE_FILE), target):
		return false
	var decks_dir := _decks_path()
	var from := dir.path_join(DECKS_DIR)
	for f: String in _deck_files(decks_dir):
		DirAccess.remove_absolute(decks_dir.path_join(f))
	if decks_dir != "" and DirAccess.dir_exists_absolute(from):
		DirAccess.make_dir_recursive_absolute(decks_dir)
		for f: String in _deck_files(from):
			_copy_file(from.path_join(f), decks_dir.path_join(f))
	SaveData.load_or_create()
	return true


## A profile that was never seen on this machine starts from an empty save: the account's own copy
## comes down from the relay and nothing of the previous profile rides along.
static func reset_local() -> void:
	if not is_instance_valid(SaveData):
		return
	var decks_dir := _decks_path()
	if decks_dir != "":
		for f: String in _deck_files(decks_dir):
			DirAccess.remove_absolute(decks_dir.path_join(f))
	SaveData.data = SaveData._new_game()
	SaveData.save()
	SaveData.load_or_create()


## Called by Online the moment the active player id changes. `same_profile` is true for a guest
## being upgraded to a real account: the cards stay put, only the profile's name changes.
static func on_player_changed(new_id: String, same_profile := false) -> bool:
	var clean := new_id.strip_edges()
	var previous := last_id()
	if previous == clean and not same_profile:
		return false
	if same_profile:
		if previous != "" and previous != clean:
			snapshot(previous)
			var from := _profile_dir(previous)
			var to := _profile_dir(clean)
			if from != "" and to != "" and DirAccess.dir_exists_absolute(from):
				DirAccess.make_dir_recursive_absolute(to)
				for f: String in _deck_files(from):
					_copy_file(from.path_join(f), to.path_join(f))
				_copy_file(from.path_join(SAVE_FILE), to.path_join(SAVE_FILE))
		set_last(clean)
		return true
	# "previous" is "" while signed out, and that still names a profile: the device one. It is
	# snapshotted like any account so a first sign-in parks those cards instead of pushing them.
	snapshot(previous)
	if not restore(clean):
		reset_local()
	set_last(clean)
	return true


## How many cards the signed-out device profile holds, 0 when there is none.
static func device_card_count() -> int:
	var dir := _profile_dir(DEVICE_KEY)
	if dir == "" or not FileAccess.file_exists(dir.path_join(SAVE_FILE)):
		return 0
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(SAVE_FILE)))
	if not (parsed is Dictionary):
		return 0
	var col: Variant = (parsed as Dictionary).get("collection", {})
	if not (col is Dictionary):
		return 0
	var total := 0
	for key: Variant in (col as Dictionary).keys():
		total += maxi(int((col as Dictionary)[key]), 0)
	return total


## Explicit move of the signed-out device collection into the account that is signed in now.
## Returns how many cards were added. The caller saves and syncs.
## Copies added by the last merge_device_into_current(). The row that offers the move counts copies,
## so the confirmation has to count copies too: a player watching 60 become 20 reads that as a loss.
static var last_adopt_copies := 0


## The parked device profile's online deck, empty when it has none. Read-only: the caller decides
## whether it may be carried across, and this function never writes anything.
static func device_online_deck() -> Dictionary:
	var dir := _profile_dir(DEVICE_KEY)
	if dir == "" or not FileAccess.file_exists(dir.path_join(SAVE_FILE)):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(SAVE_FILE)))
	if not (parsed is Dictionary):
		return {}
	var od: Variant = (parsed as Dictionary).get("online_deck", {})
	if not (od is Dictionary):
		return {}
	return od as Dictionary


static func merge_device_into_current() -> int:
	var dir := _profile_dir(DEVICE_KEY)
	if dir == "" or not is_instance_valid(SaveData) or SaveData.data.is_empty():
		return 0
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(SAVE_FILE)))
	if not (parsed is Dictionary):
		return 0
	var col: Variant = (parsed as Dictionary).get("collection", {})
	if not (col is Dictionary):
		return 0
	var added := 0
	last_adopt_copies = 0
	for key: Variant in (col as Dictionary).keys():
		var id := int(str(key))
		var copies := int((col as Dictionary)[key])
		if id < 1 or copies < 1:
			continue
		if SaveData.card_count(id) < copies:
			var gain: int = copies - SaveData.card_count(id)
			SaveData.add_card(id, gain)
			last_adopt_copies += gain
			added += 1
	return added


static func _deck_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		return out
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() == "ydc":
			out.append(f)
	return out


static func _copy_file(from: String, to: String) -> bool:
	if from == "" or to == "" or not FileAccess.file_exists(from):
		return false
	var src := FileAccess.open(from, FileAccess.READ)
	if src == null:
		return false
	var bytes := src.get_buffer(src.get_length())
	src.close()
	var dst := FileAccess.open(to, FileAccess.WRITE)
	if dst == null:
		return false
	dst.store_buffer(bytes)
	dst.close()
	return true
