extends Node
## Servicio Online global: cuentas (Google / Cuenta / Invitado), ID unico permanente,
## sincronizacion de coleccion de cartas y estadisticas, directorio de jugadores,
## solicitudes de amistad, presencia en vivo e invitaciones directas a duelo.

signal session_changed
signal friend_request_received(from_id: String, from_name: String)
signal friend_accepted_received(player_id: String, display_name: String)
signal duel_invite_received(from_id: String, from_name: String, room_code: String, game_id: String, pool: String)
signal invite_declined_received(by_id: String, by_name: String, room_code: String)
signal invite_status_received(target_id: String, room_code: String, delivered: bool)
signal invite_error_received(code: String, target_id: String)
signal matchmaking_queued(game_id: String, queue_size: int)
signal matchmaking_found(game_id: String, room_code: String, is_host: bool, opponent_id: String, opponent_name: String)

## Online offers Yugi and Kaiba only: Joey is never selected, defaulted to, or accepted from a peer (owner's order, .102).
const ONLINE_GAMES := ["yugi", "kaiba"]
signal matchmaking_left
signal matchmaking_error_received(code: String)
signal global_chat_received(message: Dictionary)
signal dm_received(message: Dictionary)
signal chat_error_received(code: String)
## The relay's answer to {"type":"watch_list"}: one entry per live match that both players allow watching.
signal watch_list_received(matches: Array)
## The report system's answers. A report goes over the socket the player is already signed in on; the
## panel's reads and actions are HTTP and need the reports token, which is not the player's token.
signal report_sent(ok: bool, code: String, verified: bool)
signal reports_login_changed(ok: bool, code: String)
## The ban the relay holds for this account: from presence_ok, or the live frame a ban lands on. It
## carries banned/until/permanent/reason so a screen can say how long instead of "you cannot".
signal ban_changed(info: Dictionary)

## Where the client dials for the relay, and the migration that carries an install still holding an
## old address over to it, live in core/relay_address.gd - one rule, one place, and a test that does
## not need a booted game (tests/relay_address_test.gd).
const RelayAddress := preload("res://core/relay_address.gd")
const DEFAULT_SERVER_URL := "https://poc-relay.abdulrahman-anime.workers.dev"
## Per-account local saves and the remembered account list. See core/account_switcher.gd.
const AccountSwitcher := preload("res://core/account_switcher.gd")
const SESSION_FILE := "online_account.cfg"
const HTTP_TIMEOUT_SEC := 40.0
const PRESENCE_PING_EVERY := 20.0
const PRESENCE_RECONNECT_EVERY := 10.0

var server_url := DEFAULT_SERVER_URL
var token := ""
var player_id := ""
var display_name := ""
var username := ""
var auth_provider := ""
var profile: Dictionary = {}
var incoming_request_count := 0
var friend_count := 0
## Ids of my friends, from the last /api/friends answer. Used to tell a friend challenge (no ranked
## points) from a challenge between non-friends (points). Empty until the list has been fetched.
var friend_ids := {}
var google_auth_enabled := false
## The report panel's session. Deliberately not `token`: that one is the player's, and the reports
## routes refuse it. Memory only - it is never written to disk.
var reports_token := ""
## Whether the relay has a reports passcode at all. False closes the panel instead of opening it.
var reports_configured := true
## The ban the relay holds for this account, as last reported. Empty until a session says so.
var ban: Dictionary = {}
var presence_connected := false
## The player's answer to the launch prompt. It is a setting, not a launch flag: it is read from
## LauncherSettings ("online" -> online_available) at boot and written back through
## set_online_available(), so it survives a restart and can be changed from the settings tab.
## LauncherSettings must stay registered BEFORE Online in project.godot: Online reads the value in
## its own _ready, and the disk value only exists once LauncherSettings has loaded its config in
## its own _ready. Reorder those autoloads and the setting silently stops loading.
var play_online_this_session := false
## Test-only opt-in for asserting the launch prompt in a headless run.
var force_launch_prompt := false
## Test-only opt-in, the same shape: a headless run has no duel screen to put inside an online match,
## so the refusal arm of the challenge branch is asserted by setting this instead of faking a scene.
var force_online_match_for_tests := false
## Whether he could actually see the screen when a challenge was declined. A backgrounded app or a
## locked screen means he never saw the prompt, and a decline then is not his answer.
var app_focused := true
var startup_prompt_dismissed := false
var matchmaking_active := false
var matchmaking_game := ""
## Numero de caso que manda el relay con "account_banned" (matchmaking e invitaciones); "" si no hay.
var last_gate_case := ""
var all_cards_unlocked := false
var online_pool := "competitive"
## The opponent of the current online match, as the relay named them in its ready message. This is
## identity, not a display fallback: a match row with no id behind it is never written and never shown.
var opponent_id := ""
var opponent_name := ""
var dm_unread: Dictionary = {}
var active_dm_friend_id := ""

var _ws: WebSocketPeer = null
var _ws_authed := false
var _ping_clock := 0.0
var _reconnect_clock := 0.0
var _sync_timer: Timer = null
var _syncing := false
## Cards won on this device reach the account on their own. The cloud copy is merged into the local
## one (most copies per card) before the first upload of a session, so a new install or a second
## device never replaces the cloud collection with its own. A local change that did not reach the
## relay (offline) is retried every CLOUD_RETRY_SECONDS until a sync works.
const CLOUD_RETRY_SECONDS := 60.0
var _cloud_merged := false
## A guest turning into a real account keeps the same save: the profile is renamed, not swapped.
var _upgrading_guest := false
var _cloud_hash := ""
var _retry_timer: Timer = null
var _pending_challenge_target := ""
var _pending_challenge_game := "yugi"
var _pending_challenge_pool := "competitive"
var _pending_invite_room_code := ""
var _global_invite_layer: CanvasLayer = null
var _global_invite_panel: PanelContainer = null
var _global_invite_token := 0
## How long the challenge popup stays up before it declines for him. 30 seconds by the owner's decision
## on 2026-12-15 (it was 10, and he had agreed 30 on 2026-12-14). A prompt that runs out this way now
## counts on the ladder, so this number is the player's answer window.
const INVITE_TOAST_SECONDS := 30
var _global_invite_title: Label = null
var _global_invite_body: Label = null
var _global_invite_accept_btn: Button = null
var _global_invite_decline_btn: Button = null
var _global_invite_data: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_server_url()
	_load_session()
	_sync_timer = Timer.new()
	_sync_timer.one_shot = true
	_sync_timer.wait_time = 3.0
	_sync_timer.timeout.connect(_on_sync_timer_timeout)
	add_child(_sync_timer)
	_retry_timer = Timer.new()
	_retry_timer.wait_time = CLOUD_RETRY_SECONDS
	_retry_timer.one_shot = false
	_retry_timer.autostart = true
	_retry_timer.timeout.connect(_on_retry_timer_timeout)
	add_child(_retry_timer)
	if is_instance_valid(SaveData) and not SaveData.saved.is_connected(_on_save_data_saved):
		SaveData.saved.connect(_on_save_data_saved)
	if not Lan.room_code_ready.is_connected(_on_lan_room_code_ready):
		Lan.room_code_ready.connect(_on_lan_room_code_ready)
	# THE QUESTION IS ASKED ON EVERY LAUNCH (user, 2026-12-11): "ask me every time I open the game".
	# So the latch is NOT adopted from disk here - it starts false on every boot and the answer holds
	# only for the session, which is what 51b fixed (a No that stuck within the run) without turning
	# the question into a once-per-install ritual. The setting itself is kept and still written on
	# save; nothing is deleted, and this line is the only place that decides the launch behaviour.
	# This runs after LauncherSettings has loaded, which is why the reset belongs here and not in a
	# static initialiser or an earlier autoload.
	if is_instance_valid(LauncherSettings):
		startup_prompt_dismissed = false
		# The online answer is a setting, not a launch flag: it comes from disk, so a player who
		# changed his mind in the settings tab keeps that answer on the next launch.
		play_online_this_session = LauncherSettings.online_available
	if DisplayServer.get_name() != "headless":
		_build_global_invite_toast()
		_bootstrap_async.call_deferred()


func _exit_tree() -> void:
	_close_presence()


func is_logged_in() -> bool:
	return token != "" and player_id != ""


func effective_pool() -> String:
	if all_cards_unlocked:
		return "sandbox"
	return "sandbox" if online_pool == "sandbox" else "competitive"


func set_online_pool(pool: String) -> void:
	var target: String = "sandbox" if (all_cards_unlocked or pool.strip_edges().to_lower() == "sandbox") else "competitive"
	if online_pool == target:
		return
	online_pool = target
	_save_session()
	session_changed.emit()


## Revierte la marca del codigo de desbloqueo y devuelve el pool a competitivo.
func clear_all_cards_unlocked() -> void:
	var changed: bool = all_cards_unlocked or online_pool != "competitive"
	all_cards_unlocked = false
	online_pool = "competitive"
	opponent_id = ""
	opponent_name = ""
	_save_session()
	if changed:
		session_changed.emit()


func mark_all_cards_unlocked() -> void:
	var changed: bool = (not all_cards_unlocked) or (online_pool != "sandbox")
	all_cards_unlocked = true
	online_pool = "sandbox"
	if is_instance_valid(SaveData) and not SaveData.data.is_empty():
		if not bool(SaveData.data.get("all_cards_unlocked", false)):
			SaveData.data["all_cards_unlocked"] = true
			SaveData.save()
	_save_session()
	if changed:
		session_changed.emit()


func pool_label(pool: String) -> String:
	var p: String = "sandbox" if pool.strip_edges().to_lower() == "sandbox" else "competitive"
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		return "وضع اختبار المجموعات" if p == "sandbox" else "وضع المنافسة"
	if lang == "s":
		return "Prueba de Mazos" if p == "sandbox" else "Modo Competitivo"
	return "Deck Testing" if p == "sandbox" else "Competitive Mode"


## Resolves the address from all three places it can be written - the build's own setting, SaveData
## lan.relay_url and the account session - in one rule (core/relay_address.gd). An install still
## holding the old default is migrated here, on every boot, without a reinstall and without typing
## anything; an address a player chose is kept.
func _load_server_url() -> void:
	server_url = RelayAddress.resolve(Lan.default_relay_url(), _saved_lan_relay_url(), _saved_session_relay_url())


## SaveData lan.relay_url: what the classic LAN screen's field writes. Empty when nothing was saved.
func _saved_lan_relay_url() -> String:
	if not is_instance_valid(SaveData) or SaveData.data.is_empty():
		return ""
	var lan_cfg: Variant = SaveData.data.get("lan", {})
	if lan_cfg is Dictionary:
		return str((lan_cfg as Dictionary).get("relay_url", ""))
	return ""


## The account session's own copy of server_url. Read here and NOT applied in _load_session: the
## session records what server_url was at the last save, so letting it win is exactly what silently
## reverted the address a new build ships with on the next launch. It is honoured only when it is a
## deliberate address (see core/relay_address.gd).
func _saved_session_relay_url() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(_session_path()) != OK:
		return ""
	return str(cfg.get_value("session", "server_url", ""))


static func _normalize_http_url(raw: String) -> String:
	var url: String = RelayAddress.normalize(raw)
	return DEFAULT_SERVER_URL if url == "" else url


func set_server_url(raw: String) -> void:
	server_url = _normalize_http_url(raw)
	if is_instance_valid(SaveData) and not SaveData.data.is_empty():
		var lan_cfg: Dictionary = SaveData.data.get("lan", {}) if SaveData.data.get("lan") is Dictionary else {}
		lan_cfg["relay_url"] = server_url
		SaveData.data["lan"] = lan_cfg
		SaveData.save()


func _session_path() -> String:
	if is_instance_valid(Paths) and Paths.storage_dir != "" and not Paths.storage_error:
		return Paths.storage_dir.path_join(SESSION_FILE)
	return "user://" + SESSION_FILE


func _load_session() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_session_path()) == OK:
		token = str(cfg.get_value("session", "token", "")).strip_edges()
		player_id = str(cfg.get_value("session", "player_id", "")).strip_edges()
		display_name = PlayerName.cap(str(cfg.get_value("session", "display_name", "")))
		username = str(cfg.get_value("session", "username", "")).strip_edges()
		auth_provider = str(cfg.get_value("session", "auth_provider", "")).strip_edges()
		all_cards_unlocked = bool(cfg.get_value("session", "all_cards_unlocked", false))
		_cloud_hash = str(cfg.get_value("session", "cloud_hash", ""))
		var saved_pool: String = str(cfg.get_value("session", "online_pool", "competitive")).strip_edges().to_lower()
		online_pool = "sandbox" if saved_pool == "sandbox" else "competitive"
		# server_url is deliberately NOT read from here any more: _load_server_url already resolved it
		# from this file and from SaveData together, and re-applying the session's copy afterwards is
		# what reverted a newly set address on the next launch. See _saved_session_relay_url.
	# A session restored from disk means this install's live save belongs to that account.
	if player_id != "" and AccountSwitcher.last_id() != player_id:
		AccountSwitcher.set_last(player_id)
	if is_instance_valid(SaveData) and not SaveData.data.is_empty() and bool(SaveData.data.get("all_cards_unlocked", false)):
		all_cards_unlocked = true
	if all_cards_unlocked:
		online_pool = "sandbox"


func _save_session() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("session", "token", token)
	cfg.set_value("session", "player_id", player_id)
	cfg.set_value("session", "display_name", PlayerName.cap(display_name))
	cfg.set_value("session", "username", username)
	cfg.set_value("session", "auth_provider", auth_provider)
	cfg.set_value("session", "all_cards_unlocked", all_cards_unlocked)
	cfg.set_value("session", "cloud_hash", _cloud_hash)
	cfg.set_value("session", "online_pool", effective_pool())
	cfg.set_value("session", "server_url", server_url)
	cfg.save(_session_path())


func _apply_auth_result(res: Dictionary) -> void:
	var new_token: String = str(res.get("token", "")).strip_edges()
	if new_token != "":
		token = new_token
	var p_val: Variant = res.get("player", {})
	if p_val is Dictionary:
		var p: Dictionary = p_val
		var next_id := str(p.get("playerId", player_id)).strip_edges()
		if next_id != player_id:
			_cloud_merged = false
			_cloud_hash = ""
			# The local save belongs to one profile. Park the outgoing one and put the incoming
			# one in place here, BEFORE the first sync of the session merges and pushes: see
			# core/account_switcher.gd for why that order is the whole point.
			AccountSwitcher.on_player_changed(next_id, _upgrading_guest)
			_upgrading_guest = false
		profile = p
		player_id = next_id
		display_name = PlayerName.cap(str(p.get("displayName", display_name)))
		username = str(p.get("username", username))
		auth_provider = str(p.get("authProvider", auth_provider))
		if p.has("allCardsUnlocked"):
			all_cards_unlocked = bool(p.get("allCardsUnlocked", false))
	if is_instance_valid(SaveData) and not SaveData.data.is_empty() and bool(SaveData.data.get("all_cards_unlocked", false)):
		all_cards_unlocked = true
	if all_cards_unlocked:
		online_pool = "sandbox"
		if is_instance_valid(SaveData) and not SaveData.data.is_empty():
			SaveData.data["all_cards_unlocked"] = true
	if res.has("incomingRequestCount"):
		incoming_request_count = int(res.get("incomingRequestCount", 0))
	if res.has("friendCount"):
		friend_count = int(res.get("friendCount", 0))
	if display_name != "" and is_instance_valid(SaveData) and not SaveData.data.is_empty():
		var lan_cfg: Dictionary = SaveData.data.get("lan", {}) if SaveData.data.get("lan") is Dictionary else {}
		if str(lan_cfg.get("name", "")).strip_edges() == "":
			lan_cfg["name"] = display_name
			SaveData.data["lan"] = lan_cfg
	_save_session()
	if player_id != "":
		# Remembered so the profile menu can switch back without a password.
		AccountSwitcher.remember(player_id, display_name, username, auth_provider, token)
	_connect_presence()
	session_changed.emit()


func _bootstrap_async() -> void:
	await fetch_config()
	if is_logged_in():
		var res: Dictionary = await refresh_me()
		if bool(res.get("ok", false)):
			await sync_collection_now()
		elif int(res.get("http_status", 0)) == 401:
			logout()


func _on_save_data_saved() -> void:
	if is_logged_in() and _sync_timer != null:
		_sync_timer.start()


func _on_retry_timer_timeout() -> void:
	if is_logged_in() and not _syncing and cloud_sync_pending():
		sync_collection_now()


## True while the local collection differs from what the relay last accepted, or this session has
## not merged the cloud copy yet.
func cloud_sync_pending() -> bool:
	return not _cloud_merged or _collection_hash() != _cloud_hash


func _collection_hash() -> String:
	var col: Dictionary = _build_collection_payload().get("collection", {})
	return JSON.stringify([col, _decks_snapshot(false)], "", true)


const DECK_ZONES := ["main", "fusion", "side"]
const DECK_NAME_MAX := 40


func _deck_dir() -> String:
	return Paths.save_dir.path_join("decks") if is_instance_valid(Paths) and Paths.save_dir != "" else ""


static func _deck_ids(deck: Variant) -> Dictionary:
	var out := {}
	for z: String in DECK_ZONES:
		var ids: Array = []
		if deck is Dictionary:
			for v: Variant in (deck as Dictionary).get(z, []):
				var n: int = int(v)
				if n >= 1 and n <= 9999:
					ids.append(n)
		out[z] = ids
	return out


static func _deck_empty(deck: Dictionary) -> bool:
	return deck["main"].is_empty() and deck["fusion"].is_empty() and deck["side"].is_empty()


## The player's decks as the account stores them: named decks (files in saves/decks, the game's ready-made
## decks left out) and the active deck of each edition. with_stamps adds the "updated" time of each.
func _decks_snapshot(with_stamps: bool) -> Dictionary:
	var items := {}
	var active := {}
	var dir: String = _deck_dir()
	if dir != "" and DirAccess.dir_exists_absolute(dir) and is_instance_valid(SaveData) and not SaveData.data.is_empty():
		var files := PackedStringArray()
		for f: String in DirAccess.get_files_at(dir):
			if f.get_extension().to_lower() == "ydc":
				files.append(f.get_basename())
		for name: String in SaveData.user_imported_deck_names(files):
			if name.length() < 1 or name.length() > DECK_NAME_MAX:
				continue
			var path: String = dir.path_join(name + ".ydc")
			var d: Dictionary = _deck_ids(Ydc.load(path))
			if _deck_empty(d):
				continue
			if with_stamps:
				d["updated"] = int(FileAccess.get_modified_time(path))
			items[name] = d
	if is_instance_valid(SaveData) and SaveData.data.get("decks") is Dictionary:
		var marks: Dictionary = SaveData.data.get_or_add("deck_cloud", {})
		for g: String in ONLINE_GAMES:
			var d: Dictionary = _deck_ids((SaveData.data["decks"] as Dictionary).get(g, {}))
			if _deck_empty(d):
				continue
			if with_stamps:
				var h: String = JSON.stringify(d, "", true)
				var m: Dictionary = marks.get(g, {}) if marks.get(g) is Dictionary else {}
				if str(m.get("h", "")) != h:
					m = {"h": h, "t": int(Time.get_unix_time_from_system())}
					marks[g] = m
				d["updated"] = int(m["t"])
			active[g] = d
	# Los borrados viajan con la copia: sin ellos la cuenta guarda el dike para siempre y la fusion de la
	# sesion siguiente lo vuelve a escribir en el telefono.
	# The deck online duels are played with is one deck, not one per edition, and it is not in any of the
	# lists above: it travels here so the account holds the deck the player actually plays. A peer only
	# ever sees this one, and only while the copy switch is on.
	var online := {}
	if is_instance_valid(SaveData) and not SaveData.data.is_empty():
		var online_ids: Dictionary = _deck_ids(SaveData.online_deck())
		if not _deck_empty(online_ids):
			if with_stamps:
				var online_marks: Dictionary = SaveData.data.get_or_add("deck_cloud", {})
				var oh: String = JSON.stringify(online_ids, "", true)
				var om: Dictionary = online_marks.get("online", {}) if online_marks.get("online") is Dictionary else {}
				if str(om.get("h", "")) != oh:
					om = {"h": oh, "t": int(Time.get_unix_time_from_system())}
					online_marks["online"] = om
				online_ids["updated"] = int(om["t"])
			online = online_ids
	var deleted := {}
	if is_instance_valid(SaveData):
		deleted = SaveData.deleted_deck_marks()
	return {"items": items, "active": active, "online": online, "deleted": deleted}


## Brings the account's decks to this device. A named deck is written when it is missing here or the
## account's copy is newer than the local file; nothing local is deleted. An edition's active deck is
## taken only while this device still has no deck for it or the untouched starter deck. A deck the player
## deleted stays deleted: a delete stamp newer than the copy wins, here and in the account.
func merge_cloud_decks(cloud: Variant) -> int:
	if not (cloud is Dictionary) or not is_instance_valid(SaveData) or SaveData.data.is_empty():
		return 0
	var changed := 0
	# The account's online deck is taken only while this device has none: it is the deck a player builds
	# here, and a copy of it arriving from the account must never replace the one he is playing.
	var cloud_online: Variant = (cloud as Dictionary).get("online", {})
	if cloud_online is Dictionary and not (cloud_online as Dictionary).is_empty():
		var here: Dictionary = _deck_ids(SaveData.online_deck())
		if _deck_empty(here):
			var incoming: Dictionary = _deck_ids(cloud_online)
			if not _deck_empty(incoming):
				SaveData.set_online_deck(incoming)
				changed += 1
	var dir: String = _deck_dir()
	var items: Variant = (cloud as Dictionary).get("items", {})
	var remote_deleted := {}
	var cloud_deleted: Variant = (cloud as Dictionary).get("deleted", {})
	if cloud_deleted is Dictionary:
		for k: Variant in (cloud_deleted as Dictionary).keys():
			var t := int((cloud_deleted as Dictionary)[k])
			if t > 0:
				remote_deleted[str(k)] = t
	var mine_marks: Dictionary = SaveData.deleted_deck_marks()
	if dir != "" and items is Dictionary:
		for name_v: Variant in (items as Dictionary).keys():
			var name: String = str(name_v)
			if name == SaveData.ACTIVE_DECK_MIRROR:
				continue
			var d: Dictionary = _deck_ids((items as Dictionary)[name_v])
			if _deck_empty(d) or name.length() < 1 or name.length() > DECK_NAME_MAX or name.contains("/") or name.contains("\\") or name.contains(".."):
				continue
			var path: String = dir.path_join(name + ".ydc")
			var remote_t: int = int(((items as Dictionary)[name_v] as Dictionary).get("updated", 0))
			# Borrado despues de esa copia (aqui o en otro telefono): no se devuelve.
			var gone_at: int = maxi(int(remote_deleted.get(name, 0)), int(mine_marks.get(name, 0)))
			if gone_at > 0 and gone_at >= remote_t:
				continue
			if FileAccess.file_exists(path) and int(FileAccess.get_modified_time(path)) >= remote_t:
				continue
			if Ydc.save(path, d, SaveData.deck_file_header()):
				var mine: Dictionary = SaveData.data.get_or_add("user_imported_decks", {})
				mine[name] = true
				changed += 1
	# Un borrado hecho en otra sesion se aplica aqui tambien: el dike ya no esta en la cuenta.
	if dir != "":
		for name_v: Variant in remote_deleted.keys():
			var gone: String = str(name_v)
			var when: int = int(remote_deleted[name_v])
			if gone == "" or gone == SaveData.ACTIVE_DECK_MIRROR or gone.contains("/") or gone.contains("\\") or gone.contains(".."):
				continue
			var gone_path: String = dir.path_join(gone + ".ydc")
			var still_there := FileAccess.file_exists(gone_path)
			if still_there and int(FileAccess.get_modified_time(gone_path)) <= when:
				if DirAccess.remove_absolute(gone_path) == OK:
					still_there = false
					changed += 1
			if not still_there:
				var mine2: Dictionary = SaveData.data.get_or_add("user_imported_decks", {})
				if mine2.has(gone):
					mine2.erase(gone)
					changed += 1
			if SaveData.deleted_deck_mark(gone) < when:
				SaveData.mark_deck_deleted(gone, when)
	var active: Variant = (cloud as Dictionary).get("active", {})
	if active is Dictionary:
		for g: String in ONLINE_GAMES:
			var d2: Dictionary = _deck_ids((active as Dictionary).get(g, {}))
			if _deck_empty(d2):
				continue
			var local: Dictionary = _deck_ids((SaveData.data.get("decks", {}) as Dictionary).get(g, {}))
			if not _deck_empty(local) and not _is_starter_deck(g, local):
				continue
			SaveData.set_deck(g, d2)
			changed += 1
	return changed


func _is_starter_deck(game: String, deck: Dictionary) -> bool:
	if not is_instance_valid(Assets):
		return false
	var starter: Variant = Assets.read_json("%s/file/starter_deck.json" % game)
	return starter != null and JSON.stringify(_deck_ids(starter), "", true) == JSON.stringify(deck, "", true)


## Adds to the local collection every card the account has, keeping the larger copy count.
## Not while an unlock-all code is active (its 3 copies of every card are not won cards).
## Returns how many cards changed.
func merge_cloud_collection(cloud: Variant) -> int:
	if not (cloud is Dictionary) or not is_instance_valid(SaveData) or SaveData.data.is_empty():
		return 0
	if SaveData.has_unlock_snapshot() or bool(SaveData.data.get("all_cards_unlocked", false)):
		return 0
	var changed := 0
	for key: Variant in (cloud as Dictionary).keys():
		var id: int = int(str(key))
		var copies: int = mini(int((cloud as Dictionary)[key]), 99)
		if id < 1 or id > 9999 or copies < 1:
			continue
		if SaveData.card_count(id) < copies:
			SaveData.add_card(id, copies - SaveData.card_count(id))
			changed += 1
	return changed


func _on_sync_timer_timeout() -> void:
	if is_logged_in():
		sync_collection_now()


func _request(method: int, path: String, body: Variant = null, auth := false) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = HTTP_TIMEOUT_SEC
	add_child(req)
	var headers := PackedStringArray(["Accept: application/json"])
	var payload_str := ""
	if body != null:
		headers.append("Content-Type: application/json")
		payload_str = JSON.stringify(body)
	if auth and token != "":
		headers.append("Authorization: Bearer " + token)
	var url: String = server_url + path
	var err: int = req.request(url, headers, method, payload_str)
	if err != OK:
		req.queue_free()
		return {"ok": false, "http_status": 0, "error": "network_error"}
	var completed: Array = await req.request_completed
	req.queue_free()
	var result_code: int = int(completed[0])
	var http_status: int = int(completed[1])
	var raw_body: PackedByteArray = completed[3]
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "http_status": 0, "error": "network_error"}
	var text: String = raw_body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		var out: Dictionary = parsed
		out["http_status"] = http_status
		return out
	return {"ok": http_status >= 200 and http_status < 300, "http_status": http_status, "error": "invalid_response"}


## Codigos de dike: el mismo transporte y el mismo servidor que el resto de /api.
func publish_deck_code(code: String, deck_name: String, deck: Dictionary) -> Dictionary:
	return await _request(HTTPClient.METHOD_POST, "/api/deck-codes/publish", {
		"code": code,
		"name": deck_name,
		"deck": deck
	})


func fetch_deck_code(code: String) -> Dictionary:
	return await _request(HTTPClient.METHOD_GET, "/api/deck-codes/get?code=" + code.uri_encode())


func fetch_config() -> Dictionary:
	var res: Dictionary = await _request(HTTPClient.METHOD_GET, "/api/config")
	if bool(res.get("ok", false)):
		google_auth_enabled = bool(res.get("googleAuthEnabled", false))
		session_changed.emit()
	return res


func login_guest(wanted_name: String) -> Dictionary:
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/api/auth/guest", {"displayName": PlayerName.cap(wanted_name)})
	if bool(res.get("ok", false)):
		_apply_auth_result(res)
		sync_collection_now()
	return res


func register_account(user: String, passw: String, wanted_name: String, upgrade_guest := false) -> Dictionary:
	var body: Dictionary = {
		"username": user.strip_edges(),
		"password": passw,
		"displayName": PlayerName.cap(wanted_name)
	}
	if upgrade_guest and auth_provider == "guest" and token != "":
		body["upgradeGuestToken"] = token
		_upgrading_guest = true
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/api/auth/register", body)
	if bool(res.get("ok", false)):
		_apply_auth_result(res)
		sync_collection_now()
	else:
		_upgrading_guest = false
	return res


func login_account(user: String, passw: String) -> Dictionary:
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/api/auth/login", {
		"username": user.strip_edges(),
		"password": passw
	})
	if bool(res.get("ok", false)):
		_apply_auth_result(res)
		sync_collection_now()
	return res


func start_google_login(upgrade_guest := false) -> Dictionary:
	var body: Dictionary = {}
	if upgrade_guest and auth_provider == "guest" and token != "":
		body["upgradeGuestToken"] = token
		_upgrading_guest = true
	return await _request(HTTPClient.METHOD_POST, "/api/auth/google/start", body)


func poll_google_login(state: String) -> Dictionary:
	var res: Dictionary = await _request(HTTPClient.METHOD_GET, "/api/auth/google/poll?state=" + state.uri_encode())
	if bool(res.get("ok", false)) and str(res.get("status", "")) == "done":
		_apply_auth_result(res)
		sync_collection_now()
	return res


func refresh_me() -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "error": "not_logged_in"}
	var res: Dictionary = await _request(HTTPClient.METHOD_GET, "/api/me", null, true)
	if bool(res.get("ok", false)):
		_apply_auth_result(res)
	return res


## El interruptor "pueden copiar mi coleccion" vive en la cuenta, no en este telefono: el relevo es
## el unico que puede negar la coleccion a otro jugador, y la casilla de copiar del otro lado lee el
## valor de aqui. Sin esta llamada el interruptor solo cambia un archivo local y no cierra nada.
func set_allow_copy(on: bool) -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "error": "not_logged_in"}
	var res: Dictionary = await _request(HTTPClient.METHOD_PATCH, "/api/me/privacy", {"allowCopy": on}, true)
	if bool(res.get("ok", false)):
		_apply_auth_result(res)
	return res


func update_display_name(new_name: String) -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "error": "not_logged_in"}
	var clean := PlayerName.cap(new_name)
	if clean.length() < 2:
		return {"ok": false, "error": "name_too_short"}
	var res: Dictionary = await _request(HTTPClient.METHOD_PATCH, "/api/me/profile", {"displayName": clean}, true)
	if bool(res.get("ok", false)):
		_apply_auth_result(res)
	return res


func _build_collection_payload() -> Dictionary:
	var col: Dictionary = {}
	var monsters := 0
	var spells := 0
	var traps := 0
	if is_instance_valid(SaveData) and SaveData.data.get("collection") is Dictionary:
		var raw_col: Dictionary = SaveData.data["collection"]
		for key: Variant in raw_col.keys():
			var id: int = int(str(key))
			var copies: int = int(raw_col[key])
			# NO CARD is a negative id; card id 0 is Blue-Eyes White Dragon in this pack, and `id <= 0` dropped it
			# from the payload so it never appeared in the player's online collection. This is a LOCAL filter, not a
			# wire rule: the payload is a JSON dict keyed by id strings and the receiving side (save_data's merge)
			# copies whatever keys it gets, so an unupdated client stores "0" and shows Blue-Eyes like any other id.
			if id < 0 or copies <= 0:
				continue
			col[str(id)] = mini(copies, 99)
			if is_instance_valid(CardDB):
				var card: Dictionary = CardDB.by_id(id)
				if not card.is_empty():
					var cat: String = str(card.get("category", "monster"))
					if cat == "spell":
						spells += 1
					elif cat == "trap":
						traps += 1
					else:
						monsters += 1
	# One shared slot for the three titles: read once, never summed over the rows.
	var rec := {"wins": 0, "losses": 0, "draws": 0}
	if is_instance_valid(SaveData) and SaveData.data.get("stats") is Dictionary:
		rec = SaveData.shared_record()
	var wins: int = int(rec["wins"])
	var losses: int = int(rec["losses"])
	var draws: int = int(rec["draws"])
	var ranked: Dictionary = RankedStore.record(RankedPoints.POOL_COMPETITIVE)
	var sandbox: Dictionary = RankedStore.record(RankedPoints.POOL_SANDBOX)
	return {
		"collection": col,
		"stats": {
			"wins": wins,
			"losses": losses,
			"draws": draws,
			"monsters": monsters,
			"spells": spells,
			"traps": traps,
			"last_game": Game.current_game if is_instance_valid(Game) and Game.current_game in ONLINE_GAMES else "yugi",
			# Ranked (التصنيف): points and the ranked record, the fields the leaderboard lists.
			# An older relay just drops the keys it does not know.
			"points": ranked["points"],
			"r_wins": ranked["wins"],
			"r_losses": ranked["losses"],
			"r_draws": ranked["draws"],
			"streak": ranked["streak"],
			"best_streak": ranked["best_streak"],
			# The sandbox board (card-test pool), kept apart from the competitive one.
			"points_sandbox": sandbox["points"],
			"s_wins": sandbox["wins"],
			"s_losses": sandbox["losses"],
			"s_draws": sandbox["draws"],
			"streak_sandbox": sandbox["streak"],
			"best_streak_sandbox": sandbox["best_streak"]
		}
	}


## The one place the answer is written: the launcher's question and the settings switch both land
## here, so the two can never disagree, and the change is live because every reader looks at
## play_online_this_session rather than at what was chosen at startup.
func set_online_available(value: bool) -> void:
	play_online_this_session = value
	if is_instance_valid(LauncherSettings):
		LauncherSettings.online_available = value
		LauncherSettings.save_preferences()
	_push_availability()
	session_changed.emit()


## The relay holds the same answer this session does: it decides whether a challenge may be delivered
## and what the lamp beside the player's name in the players list says. So a change made from the
## settings switch is pushed at once instead of waiting for the next reconnect.
func _push_availability() -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		return
	_ws.send_text(JSON.stringify(_availability_frame()))


## The frame that opens a session, and the one that changes its answer. They are built in one place
## each so the relay can never be told one thing at connect and another on a switch flip.
func _presence_frame() -> Dictionary:
	return {"type": "presence", "token": token, "available": play_online_this_session}


func _availability_frame() -> Dictionary:
	return {"type": "availability", "available": play_online_this_session}


## One frame, sent by the penalty backend when the gate counted a decline and the relay keeps the
## record. It is the only frame the client adds for the ladder, and it says nothing about why the
## decline counted: the relay counts only what it actually delivered, so a client-supplied reason
## would be worth nothing.
func send_challenge_decline(room_code: String) -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		return
	_ws.send_text(JSON.stringify({"type": "challenge_decline", "roomCode": room_code.strip_edges()}))


## Sends the built-in icon index this profile picked, so other players see a picture beside the
## name. A choice kept only on this device would show its owner an icon and nobody else's.
func push_avatar_icon(index: int) -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "error": "logged_out"}
	return await _request(HTTPClient.METHOD_POST, "/api/me/avatar", {"icon": clampi(index, 0, 7)}, true)


func sync_collection_now() -> Dictionary:
	if not is_logged_in() or _syncing:
		return {"ok": false, "error": "busy_or_logged_out"}
	_syncing = true
	if not _cloud_merged:
		# First sync of this session: take the account's cards before sending ours.
		var me: Dictionary = await _request(HTTPClient.METHOD_GET, "/api/me", null, true)
		if not bool(me.get("ok", false)):
			_syncing = false
			if int(me.get("http_status", 0)) == 401:
				logout()
			return me
		var pl: Variant = me.get("player", {})
		if pl is Dictionary:
			var got: int = merge_cloud_collection((pl as Dictionary).get("collection", {}))
			got += merge_cloud_decks((pl as Dictionary).get("decks", {}))
			if got > 0:
				SaveData.save()
		_cloud_merged = true
	var payload: Dictionary = _build_collection_payload()
	# This list already contains the account's cards (merged above), so it may replace the stored one.
	# Relays that do not know the flag ignore it; newer relays otherwise merge by most copies.
	payload["replace"] = true
	# Decks always merge on the relay (per deck, newest wins; a missing deck is never removed).
	payload["decks"] = _decks_snapshot(true)
	var sent_hash: String = JSON.stringify([payload.get("collection", {}), _decks_snapshot(false)], "", true)
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/api/me/sync", payload, true)
	_syncing = false
	if bool(res.get("ok", false)):
		_cloud_hash = sent_hash
		_save_session()
		_apply_auth_result(res)
	return res


## Push the local collection as the account's WHOLE collection, without merging the account's cards
## in first. A revert needs this: the normal first sync of a session merges the account's cards into
## the save keeping the larger count, which hands back the very cards the player just gave up.
## The relay replaces the stored list only when the body says replace: true (relay-server
## server.js /api/me/sync); without it the revert could never stick.
func push_collection_replace_now() -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "error": "logged_out"}
	if _syncing:
		return {"ok": false, "error": "busy"}
	_syncing = true
	var payload: Dictionary = _build_collection_payload()
	payload["replace"] = true
	payload["decks"] = _decks_snapshot(true)
	# The revert is the one sync that lowers a collection, and the relay only lets a lower list through when the
	# body says so: `reverted: true` arms the ceiling (collectionCeilingFromRevert) that every later write is checked
	# against. Without it the replace goes through the ordinary path and the ceiling is never written.
	payload["reverted"] = true
	# The account's unlock marker goes down with the reverted list: the relay keeps all_cards_unlocked and
	# unlock_reverted_at as monotonic or absent-safe writes, so a device that pulled the unlocked list reads the
	# account and follows it instead of pushing the list back. Only this path sends them; an ordinary sync never does.
	payload["allCardsUnlocked"] = false
	# MILLISECONDS, not seconds. The relay writes this field with max(stored, body) (relay-server/db.js:236-237)
	# and server.js stamps its own Date.now() on the reverted path, so a seconds value is a floor far in the
	# past that changes nothing. Time.get_unix_time_from_system() returns float SECONDS; the * 1000.0 is load-bearing.
	payload["unlockRevertedAt"] = int(Time.get_unix_time_from_system() * 1000.0)
	var sent_hash: String = JSON.stringify([payload.get("collection", {}), _decks_snapshot(false)], "", true)
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/api/me/sync", payload, true)
	_syncing = false
	if bool(res.get("ok", false)):
		_cloud_hash = sent_hash
		# The account now holds exactly what this device holds, so a later merge changes nothing.
		_cloud_merged = true
		_save_session()
		_apply_auth_result(res)
	return res


var _admin_token: String = ""


func is_admin_logged_in() -> bool:
	return _admin_token != ""


func admin_logout() -> void:
	_admin_token = ""


func _admin_request(method: int, path: String, body: Variant = null) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = HTTP_TIMEOUT_SEC
	add_child(req)
	var headers := PackedStringArray(["Accept: application/json"])
	var payload_str := ""
	if body != null:
		headers.append("Content-Type: application/json")
		payload_str = JSON.stringify(body)
	if _admin_token != "":
		headers.append("Authorization: Bearer " + _admin_token)
	var url: String = server_url + path
	var err: int = req.request(url, headers, method, payload_str)
	if err != OK:
		req.queue_free()
		return {"ok": false, "http_status": 0, "error": "network_error"}
	var completed: Array = await req.request_completed
	req.queue_free()
	var result_code: int = int(completed[0])
	var http_status: int = int(completed[1])
	var raw_body: PackedByteArray = completed[3]
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "http_status": 0, "error": "network_error"}
	var text: String = raw_body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if http_status == 401 and path != "/api/admin/login":
		_admin_token = ""
	if parsed is Dictionary:
		var out: Dictionary = parsed
		out["http_status"] = http_status
		return out
	return {"ok": http_status >= 200 and http_status < 300, "http_status": http_status, "error": "invalid_response"}


func admin_login(passcode: String) -> Dictionary:
	var res: Dictionary = await _admin_request(HTTPClient.METHOD_POST, "/api/admin/login", {"passcode": passcode})
	if bool(res.get("ok", false)) and str(res.get("token", "")) != "":
		_admin_token = str(res["token"])
	return res


func admin_list_gift_codes() -> Dictionary:
	if _admin_token == "":
		return {"ok": false, "http_status": 401, "error": "unauthorized"}
	return await _admin_request(HTTPClient.METHOD_GET, "/api/admin/gift-codes")


func admin_create_gift_code(code: String, card_code: String, card_label: String, max_uses: int, copies: int = 1, reward_type: String = "card", cards: Array = []) -> Dictionary:
	if _admin_token == "":
		return {"ok": false, "http_status": 401, "error": "unauthorized"}
	var payload := {
		"code": code.strip_edges(),
		"rewardType": reward_type,
		"cardCode": card_code.strip_edges(),
		"cardLabel": card_label.strip_edges(),
		"maxUses": max_uses,
		"copies": copies
	}
	if reward_type == "deck" and not cards.is_empty():
		payload["cards"] = cards
	return await _admin_request(HTTPClient.METHOD_POST, "/api/admin/gift-codes", payload)


func admin_toggle_gift_code(code: String, active: bool) -> Dictionary:
	if _admin_token == "":
		return {"ok": false, "http_status": 401, "error": "unauthorized"}
	return await _admin_request(HTTPClient.METHOD_PATCH, "/api/admin/gift-codes/" + code.strip_edges().uri_encode(), {"active": active})


func admin_delete_gift_code(code: String) -> Dictionary:
	if _admin_token == "":
		return {"ok": false, "http_status": 401, "error": "unauthorized"}
	return await _admin_request(HTTPClient.METHOD_DELETE, "/api/admin/gift-codes/" + code.strip_edges().uri_encode())


func redeem_gift_code(raw_code: String) -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "http_status": 0, "error": "not_logged_in"}
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/api/gift-codes/redeem", {"code": raw_code.strip_edges()}, true)
	if bool(res.get("ok", false)) and (bool(res.get("allCardsUnlocked", false)) or str(res.get("rewardType", "")).to_lower() == "unlock_all"):
		mark_all_cards_unlocked()
	return res


func fetch_players(query := "", online_only := false) -> Dictionary:
	var path: String = "/api/players?q=" + query.strip_edges().uri_encode()
	if online_only:
		path += "&onlineOnly=1"
	return await _request(HTTPClient.METHOD_GET, path, null, true)


## Ranked leaderboard (التصنيف): the top players by points on one board, in the relay's
## leaderboard shape. An older relay answers 404, and the tab falls back to the players list.
func fetch_ranked_leaderboard(limit := 100, pool := RankedPoints.POOL_COMPETITIVE) -> Dictionary:
	var path: String = "/api/ranked/leaderboard?limit=%d&pool=%s" % [
			clampi(limit, 1, 100), RankedPoints.pool_of(pool)]
	return await _request(HTTPClient.METHOD_GET, path, null, true)


func fetch_player_profile(target_id: String) -> Dictionary:
	var clean_id: String = target_id.strip_edges().trim_prefix("#")
	return await _request(HTTPClient.METHOD_GET, "/api/players/" + clean_id.uri_encode(), null, true)


## The online match log: one row per finished online match, on disk next to the save so it survives a
## restart. A row carries the opponent's id, so it can be routed to their profile; a row without an id
## is dropped on read as well as on write, because a match attributed to nobody is not a match.
const MATCH_LOG_FILE := "online_matches.json"
const MATCH_LOG_MAX := 50


func _match_log_path() -> String:
	var dir: String = Paths.save_dir if is_instance_valid(Paths) else ""
	if dir == "":
		return "user://" + MATCH_LOG_FILE
	return dir.path_join(MATCH_LOG_FILE)


func match_log() -> Array:
	var out: Array = []
	if not FileAccess.file_exists(_match_log_path()):
		return out
	var f := FileAccess.open(_match_log_path(), FileAccess.READ)
	if f == null:
		return out
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Array):
		return out
	for row: Variant in (parsed as Array):
		if not (row is Dictionary):
			continue
		var d: Dictionary = row as Dictionary
		if str(d.get("opp", "")) == "" or int(d.get("endedAt", 0)) <= 0:
			continue
		out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("endedAt", 0)) > int(b.get("endedAt", 0)))
	return out


## Called once per online duel, from the result screen, when the opponent id is in hand.
func record_online_match(result: int, game_id: String, pool: String) -> void:
	if opponent_id == "":
		return
	var rows: Array = match_log()
	var ended: int = int(Time.get_unix_time_from_system())
	if not rows.is_empty():
		var last: Dictionary = rows[0]
		if str(last.get("opp", "")) == opponent_id and ended - int(last.get("endedAt", 0)) < 5:
			return
	rows.push_front({
		"opp": opponent_id,
		"name": opponent_name,
		"result": clampi(result, 1, 3),
		"game": game_id,
		"pool": pool,
		"endedAt": ended,
	})
	while rows.size() > MATCH_LOG_MAX:
		rows.pop_back()
	var f := FileAccess.open(_match_log_path(), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(rows))
	f.close()


## One row per socket end that produced no result (Lan.report_drop). Fire and forget: a dropped
## player has no screen left to report on, so a failed post is dropped silently, and a relay that
## predates the route answers 404, which is ignored. Nothing in the duel waits on this.
func report_online_drop(fields: Dictionary) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var base: String = server_url.strip_edges().trim_suffix("/")
	if base == "":
		return
	var http := HTTPRequest.new()
	http.timeout = 10.0
	http.use_threads = false
	add_child(http)
	http.request_completed.connect(func(_result: int, _code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		if is_instance_valid(http):
			http.queue_free())
	var err: int = http.request(base + "/api/online/drop", PackedStringArray(["Content-Type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify(fields))
	if err != OK and is_instance_valid(http):
		http.queue_free()


func fetch_friends() -> Dictionary:
	var res: Dictionary = await _request(HTTPClient.METHOD_GET, "/api/friends", null, true)
	if bool(res.get("ok", false)):
		var inc: Variant = res.get("incoming", [])
		var fr: Variant = res.get("friends", [])
		if inc is Array:
			incoming_request_count = (inc as Array).size()
		if fr is Array:
			friend_count = (fr as Array).size()
			friend_ids.clear()
			for p: Variant in fr:
				if p is Dictionary:
					var fid: String = str((p as Dictionary).get("playerId", ""))
					if fid != "":
						friend_ids[fid] = true
		session_changed.emit()
	return res


func send_friend_request(target_id: String) -> Dictionary:
	return await _request(HTTPClient.METHOD_POST, "/api/friends/request", {"targetId": target_id.strip_edges().trim_prefix("#")}, true)


func respond_friend_request(from_id: String, accept: bool) -> Dictionary:
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/api/friends/respond", {"fromId": from_id.strip_edges(), "accept": accept}, true)
	if bool(res.get("ok", false)):
		refresh_me()
	return res


func remove_friend(target_id: String) -> Dictionary:
	var res: Dictionary = await _request(HTTPClient.METHOD_DELETE, "/api/friends/" + target_id.strip_edges().uri_encode(), null, true)
	if bool(res.get("ok", false)):
		refresh_me()
	return res


func logout() -> void:
	var leaving := player_id
	_close_presence()
	_cloud_merged = false
	_cloud_hash = ""
	token = ""
	player_id = ""
	display_name = ""
	username = ""
	auth_provider = ""
	profile = {}
	incoming_request_count = 0
	friend_count = 0
	all_cards_unlocked = false
	online_pool = "competitive"
	_pending_challenge_target = ""
	_pending_challenge_pool = "competitive"
	dm_unread.clear()
	active_dm_friend_id = ""
	_save_session()
	# Signing out hands the machine back to the profile it had before any account: the account's
	# save stays in its own folder and comes back when it is signed in again.
	if leaving != "":
		AccountSwitcher.snapshot(leaving)
		if not AccountSwitcher.restore(""):
			AccountSwitcher.reset_local()
		AccountSwitcher.set_last("")
	session_changed.emit()


## Switches to an account that has signed in on this machine before, reusing its stored token.
## Returns {ok:true} or {ok:false, error:"no_session"|"session_expired"|"network"}.
## The local save is swapped before anything is merged or pushed (account_switcher.gd).
func switch_account(id: String) -> Dictionary:
	var clean := id.strip_edges()
	if clean == "" or clean == player_id:
		return {"ok": true}
	var rec: Dictionary = AccountSwitcher.record(clean)
	if rec.is_empty() or str(rec.get("token", "")) == "":
		return {"ok": false, "error": "no_session"}
	_close_presence()
	_cloud_merged = false
	_cloud_hash = ""
	AccountSwitcher.on_player_changed(clean)
	token = str(rec.get("token", ""))
	player_id = clean
	display_name = str(rec.get("name", ""))
	username = str(rec.get("username", ""))
	auth_provider = str(rec.get("provider", ""))
	profile = {}
	incoming_request_count = 0
	friend_count = 0
	_save_session()
	session_changed.emit()
	var res: Dictionary = await refresh_me()
	if bool(res.get("ok", false)):
		await sync_collection_now()
		return {"ok": true}
	if int(res.get("http_status", 0)) == 401:
		# The stored token is no longer good: drop it, keep the account in the list, and fall
		# back to the device profile so the menu cannot sit on a session the relay refused.
		AccountSwitcher.remember(clean, display_name, username, auth_provider, "")
		logout()
		return {"ok": false, "error": "session_expired"}
	return {"ok": false, "error": "network"}


# --- Presencia en vivo e invitaciones directas a duelo ---

func _connect_presence() -> void:
	if not is_logged_in() or DisplayServer.get_name() == "headless":
		return
	_close_presence()
	var ws_url: String = Lan.normalize_relay_url(server_url)
	if ws_url == "":
		return
	_ws = WebSocketPeer.new()
	_ws.outbound_buffer_size = 32768
	_ws.inbound_buffer_size = 32768
	if _ws.connect_to_url(ws_url) != OK:
		_ws = null
		return
	_ws_authed = false
	_ping_clock = 0.0
	_reconnect_clock = 0.0


func _close_presence() -> void:
	if _ws != null:
		if _ws.get_ready_state() in [WebSocketPeer.STATE_CONNECTING, WebSocketPeer.STATE_OPEN]:
			_ws.close(1000, "logout")
		_ws = null
	_ws_authed = false
	matchmaking_active = false
	matchmaking_game = ""
	if presence_connected:
		presence_connected = false
		session_changed.emit()


## True when `target_id` is in my friend list. An unknown or not-yet-fetched list answers false, so
## the duel scores: a wrong "friend" would silently cost points, a wrong "not a friend" only scores
## a friendly duel.
func is_friend(target_id: String) -> bool:
	return friend_ids.has(target_id.strip_edges().trim_prefix("#"))


## True while the player is inside an ONLINE match. A challenge is refused there because he is
## already duelling another person. An OFFLINE duel is not that: the challenge is shown over the
## board, the duel is paused behind it, and he goes back to it when the online match ends
## (owner, 2026-12-14).
func in_online_match() -> bool:
	if force_online_match_for_tests:
		return true
	return is_instance_valid(Game) and Game.is_in_match() and is_instance_valid(Lan) and Lan.is_online()


## Idle in the online lobby: the online section is on screen with nothing in the way, which is where he
## has to be for a decline to be his own answer. A duel, another screen, or a dialog all fail it. The
## screen answers for itself, the same way it answers for its duel save and its chat panel.
func in_online_lobby() -> bool:
	if not is_instance_valid(Game) or not is_instance_valid(Game._screen):
		return false
	if Game.is_in_match() or Game.has_active_root_dialog(true):
		return false
	if not Game._screen.has_method("is_online_lobby_open"):
		return false
	return bool(Game._screen.call("is_online_lobby_open"))


## The ban question, answered by the backend in core/challenge_penalty.gd. Nothing here decides it.
func challenge_verdict() -> Dictionary:
	return ChallengePenalty.backend().verdict(int(Time.get_unix_time_from_system()))


func send_duel_invite(target_id: String, room_code: String, game_id := "yugi", pool := "") -> void:
	if is_instance_valid(Game) and Game.is_in_match():
		cancel_challenge()
		return
	# A ban blocks sending as well as receiving, and it says so with the same text the ladder used.
	var ban: Dictionary = challenge_verdict()
	if bool(ban.get("banned", false)):
		show_top_notice(ChallengePenalty.text_for_step(int(ban.get("step", 1))), 12.0)
		cancel_challenge()
		return
	if is_instance_valid(Lan):
		Lan.friend_duel = is_friend(target_id)
	var eff_pool: String = "sandbox" if (all_cards_unlocked or pool == "sandbox" or (pool == "" and effective_pool() == "sandbox")) else "competitive"
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed or not presence_connected:
		_pending_challenge_target = target_id.strip_edges()
		_pending_challenge_game = game_id
		_pending_challenge_pool = eff_pool
		_pending_invite_room_code = room_code.strip_edges()
		if _ws == null:
			_connect_presence()
		return
	_pending_invite_room_code = ""
	_ws.send_text(JSON.stringify({
		"type": "invite_duel",
		"targetId": target_id.strip_edges(),
		"roomCode": room_code.strip_edges(),
		"game": game_id,
		"pool": eff_pool,
		"fromName": display_name
	}))


func decline_duel_invite(from_id: String, room_code: String) -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		return
	_ws.send_text(JSON.stringify({
		"type": "invite_decline",
		"fromId": from_id.strip_edges(),
		"roomCode": room_code.strip_edges()
	}))


func challenge_player(target_id: String, game_id := "yugi", pool := "") -> int:
	if is_instance_valid(Game) and Game.is_in_match():
		return ERR_BUSY
	var ban: Dictionary = challenge_verdict()
	if bool(ban.get("banned", false)):
		show_top_notice(ChallengePenalty.text_for_step(int(ban.get("step", 1))), 12.0)
		return ERR_BUSY
	if not is_logged_in():
		return ERR_UNAUTHORIZED
	if _ws == null:
		_connect_presence()
	var eff_pool: String = "sandbox" if (all_cards_unlocked or pool == "sandbox" or (pool == "" and effective_pool() == "sandbox")) else "competitive"
	_pending_challenge_target = target_id.strip_edges()
	_pending_challenge_game = game_id
	_pending_challenge_pool = eff_pool
	_pending_invite_room_code = ""
	var pname: String = display_name if display_name != "" else "Duelist"
	return Lan.host_online(server_url, pname, game_id, eff_pool)


func cancel_challenge() -> void:
	_pending_challenge_target = ""
	_pending_invite_room_code = ""
	if Lan.is_online() and Lan.players() < 2:
		Lan.close()


func accept_duel_invite(room_code: String, game_id := "yugi", pool := "", from_id := "") -> int:
	hide_global_invite_toast()
	var eff_pool: String = "sandbox" if (all_cards_unlocked or pool == "sandbox") else ("competitive" if pool == "competitive" else effective_pool())
	var pname: String = display_name if display_name != "" else "Duelist"
	var err: int = Lan.join_online(server_url, room_code, pname, game_id, eff_pool)
	if err == OK and is_instance_valid(Lan):
		# A challenge from a friend is a friendly duel: no ranked points. join_online() resets the
		# flag, so it is set after the session exists.
		Lan.friend_duel = is_friend(from_id)
	return err


func _on_lan_room_code_ready(code: String) -> void:
	if _pending_challenge_target != "" and code != "":
		send_duel_invite(_pending_challenge_target, code, _pending_challenge_game, _pending_challenge_pool)


# --- Matchmaking aleatorio y Chat Global / Privado ---

func start_matchmaking(game_id: String, pool := "") -> bool:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		if is_logged_in() and _ws == null:
			_connect_presence()
		return false
	var eff_pool: String = "sandbox" if (all_cards_unlocked or pool == "sandbox" or (pool == "" and effective_pool() == "sandbox")) else "competitive"
	matchmaking_game = game_id
	_ws.send_text(JSON.stringify({
		"type": "matchmaking_join",
		"game": game_id,
		"pool": eff_pool,
		# Ranked matchmaking: the relay pairs players with close points on the board of the pool
		# they are joining (ignored by older relays).
		"points": RankedStore.points(eff_pool)
	}))
	return true


func cancel_matchmaking() -> void:
	matchmaking_active = false
	matchmaking_game = ""
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN and _ws_authed:
		_ws.send_text('{"type":"matchmaking_leave"}')


func join_matchmaking_room(room_code: String, as_host: bool, game_id: String, pool := "") -> int:
	var eff_pool: String = "sandbox" if (all_cards_unlocked or pool == "sandbox" or (pool == "" and effective_pool() == "sandbox")) else "competitive"
	var pname: String = display_name if display_name != "" else "Duelist"
	return Lan.claim_online_match(server_url, room_code, as_host, pname, game_id, eff_pool)


func fetch_global_chat() -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "error": "not_logged_in"}
	return await _request(HTTPClient.METHOD_GET, "/api/chat/global", null, true)


## Asks the relay for the live matches. Returns false when there is no open session, so a caller can
## say "offline" instead of leaving rows on screen that were true a minute ago.
## The player id as a screen should print it. An empty id must not become a bare "#": that is what a
## player with no session sees, and it reads as a bug rather than as "not signed in".
func id_text() -> String:
	var clean: String = player_id.strip_edges()
	return "#" + clean if clean != "" else "—"


func request_watch_list() -> bool:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		return false
	_ws.send_text('{"type":"watch_list"}')
	return true


func send_global_chat(text: String) -> bool:
	var cleaned: String = text.strip_edges()
	if cleaned == "" or _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		return false
	_ws.send_text(JSON.stringify({
		"type": "chat_global_send",
		"text": cleaned
	}))
	return true


func fetch_dm_history(friend_id: String) -> Dictionary:
	if not is_logged_in():
		return {"ok": false, "error": "not_logged_in"}
	return await _request(HTTPClient.METHOD_GET, "/api/chat/dm/" + friend_id.strip_edges().uri_encode(), null, true)


func send_dm(to_id: String, text: String) -> bool:
	var cleaned: String = text.strip_edges()
	if cleaned == "" or to_id.strip_edges() == "" or _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		return false
	_ws.send_text(JSON.stringify({
		"type": "chat_dm_send",
		"toId": to_id.strip_edges(),
		"text": cleaned
	}))
	return true


## --- Reports -----------------------------------------------------------------------------------
## A report goes over the socket the player is already signed in on: the relay takes the reporter's
## id from the session, never from this frame. `message_id` is 0 when the surface has no stored row
## (duel chat never does), and the relay stores such a report unverified rather than refusing it.
func send_report(surface: String, reported_id: String, message_id: int, body: String) -> bool:
	var clean_body: String = body.strip_edges()
	var clean_id: String = reported_id.strip_edges()
	if clean_body == "" or clean_id == "" or clean_id == player_id:
		return false
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or not _ws_authed:
		return false
	_ws.send_text(JSON.stringify({
		"type": "report_send",
		"surface": surface,
		"reportedId": clean_id,
		"messageId": maxi(0, message_id),
		"body": clean_body
	}))
	return true


## The panel's own session: a separate passcode, and a token scoped to reports and bans. The passcode
## is typed here and checked by the relay; nothing about it is stored in the client.
func reports_login(passcode: String) -> Dictionary:
	var res: Dictionary = await _request_bearer(HTTPClient.METHOD_POST, "/api/reports/login", {"passcode": passcode}, "")
	if bool(res.get("ok", false)) and str(res.get("token", "")) != "":
		reports_token = str(res.get("token", ""))
		reports_login_changed.emit(true, "")
		return {"ok": true}
	var code: String = str(res.get("error", "network_error"))
	var http_status: int = int(res.get("http_status", 0))
	if http_status == 401:
		code = "invalid_passcode"
	elif http_status == 503:
		code = "not_configured"
	reports_login_changed.emit(false, code)
	return {"ok": false, "error": code}


func reports_logged_in() -> bool:
	return reports_token != ""


func reports_logout() -> void:
	reports_token = ""


func fetch_reports(status := "open") -> Dictionary:
	if reports_token == "":
		return {"ok": false, "error": "not_logged_in"}
	return await _request_bearer(HTTPClient.METHOD_GET, "/api/reports/list?status=" + status.uri_encode(), null, reports_token)


func report_action(report_id: int, action: String, target := "", duration := "") -> Dictionary:
	if reports_token == "":
		return {"ok": false, "error": "not_logged_in"}
	var body: Dictionary = {"action": action}
	if target != "":
		body["target"] = target
	if duration != "":
		body["duration"] = duration
	return await _request_bearer(HTTPClient.METHOD_POST, "/api/reports/%d/action" % report_id, body, reports_token)


func lift_ban(player_id_to_lift: String) -> Dictionary:
	if reports_token == "":
		return {"ok": false, "error": "not_logged_in"}
	return await _request_bearer(
		HTTPClient.METHOD_POST,
		"/api/reports/players/%s/ban" % player_id_to_lift.strip_edges().uri_encode(),
		{"clear": true},
		reports_token
	)


## The same request the rest of this service makes, with the caller's token instead of the player's:
## the reports routes refuse a player token, which is the point of having two.
func _request_bearer(method: int, path: String, body: Variant, bearer: String) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = HTTP_TIMEOUT_SEC
	add_child(req)
	var headers := PackedStringArray(["Accept: application/json"])
	var payload_str := ""
	if body != null:
		headers.append("Content-Type: application/json")
		payload_str = JSON.stringify(body)
	if bearer != "":
		headers.append("Authorization: Bearer " + bearer)
	var err: int = req.request(server_url + path, headers, method, payload_str)
	if err != OK:
		req.queue_free()
		return {"ok": false, "http_status": 0, "error": "network_error"}
	var completed: Array = await req.request_completed
	req.queue_free()
	var result_code: int = int(completed[0])
	var http_status: int = int(completed[1])
	var raw_body: PackedByteArray = completed[3]
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "http_status": 0, "error": "network_error"}
	var text: String = raw_body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		var out: Dictionary = parsed
		out["http_status"] = http_status
		return out
	return {"ok": http_status >= 200 and http_status < 300, "http_status": http_status, "error": "invalid_response"}


func mark_dm_read(friend_id: String) -> void:
	if dm_unread.erase(friend_id):
		session_changed.emit()


func total_dm_unread() -> int:
	var total := 0
	for v: Variant in dm_unread.values():
		total += int(v)
	return total


func _process(delta: float) -> void:
	if is_instance_valid(_global_invite_panel) and _global_invite_panel.visible:
		var vp: Rect2 = get_viewport().get_visible_rect()
		_global_invite_panel.position = Vector2(
			vp.get_center().x - _global_invite_panel.size.x * 0.5,
			maxf(14.0, vp.position.y + 18.0)
		)
	if not is_logged_in() or DisplayServer.get_name() == "headless":
		return
	if _ws == null:
		_reconnect_clock += delta
		if _reconnect_clock >= PRESENCE_RECONNECT_EVERY:
			_reconnect_clock = 0.0
			_connect_presence()
		return
	_ws.poll()
	var st: int = _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _ws_authed:
			_ws_authed = true
			_ws.send_text(JSON.stringify(_presence_frame()))
		_ping_clock += delta
		if _ping_clock >= PRESENCE_PING_EVERY:
			_ping_clock = 0.0
			_ws.send_text('{"type":"ping"}')
		while _ws != null and _ws.get_available_packet_count() > 0:
			var raw: PackedByteArray = _ws.get_packet()
			if _ws.was_string_packet():
				_on_ws_message(raw.get_string_from_utf8())
	elif st == WebSocketPeer.STATE_CLOSED:
		_close_presence()
		_reconnect_clock = 0.0


func _on_ws_message(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed
	match str(msg.get("type", "")):
		"presence_ok":
			if msg.has("allCardsUnlocked") and bool(msg.get("allCardsUnlocked", false)):
				mark_all_cards_unlocked()
			# The ban the relay holds for this account, learned at the same moment as the session, so a
			# screen can say it before the player tries to talk or play.
			ban = {
				"banned": bool(msg.get("banned", false)),
				"until": int(msg.get("banUntil", 0)),
				"permanent": bool(msg.get("banPermanent", false)),
				"reason": str(msg.get("banReason", ""))
			}
			if bool(ban.get("banned", false)):
				ban_changed.emit(ban)
			if not presence_connected:
				presence_connected = true
				session_changed.emit()
			# The answer is sent again once the relay has the session open, so a switch flipped while
			# the socket was still connecting is not left behind on the relay's copy of it.
			_push_availability()
			if _pending_challenge_target != "" and _pending_invite_room_code != "":
				send_duel_invite(_pending_challenge_target, _pending_invite_room_code, _pending_challenge_game, _pending_challenge_pool)
		"watch_list":
			var rows: Variant = msg.get("matches", [])
			watch_list_received.emit(rows if rows is Array else [])
		"friend_request":
			incoming_request_count += 1
			session_changed.emit()
			friend_request_received.emit(str(msg.get("fromId", "")), str(msg.get("fromName", "")))
		"friend_accepted":
			friend_count += 1
			session_changed.emit()
			friend_accepted_received.emit(str(msg.get("playerId", "")), str(msg.get("displayName", "")))
		"duel_invite":
			var f_id: String = str(msg.get("fromId", ""))
			var f_name: String = str(msg.get("fromName", "")).strip_edges()
			if f_name == "":
				f_name = "Duelist"
			var r_code: String = str(msg.get("roomCode", ""))
			var g_id: String = str(msg.get("game", "yugi"))
			var inv_pool: String = str(msg.get("pool", "competitive"))
			# Joey is not offered online: an invite naming it is declined, never shown.
			if g_id not in ONLINE_GAMES:
				decline_duel_invite(f_id, r_code)
				return
			if inv_pool not in ["competitive", "sandbox"]:
				inv_pool = "competitive"
			# When the player opted out for this session, refuse incoming challenges immediately.
			if not play_online_this_session:
				decline_duel_invite(f_id, r_code)
				return
			# While a ban is running he cannot receive challenges either. Both refusals above and this
			# one are made before the toast exists, so they never reach the counter at all: a refusal
			# made for him cannot move the ladder.
			if bool(challenge_verdict().get("banned", false)):
				decline_duel_invite(f_id, r_code)
				return
			# A challenge is refused only while he is in an ONLINE match: he cannot be in two at once.
			# In an offline duel it is shown over the board instead of being declined for him.
			if in_online_match():
				decline_duel_invite(f_id, r_code)
				return
			_show_global_invite_toast(f_id, f_name, r_code, g_id, inv_pool)
			duel_invite_received.emit(f_id, f_name, r_code, g_id, inv_pool)
		"invite_declined":
			var code: String = str(msg.get("roomCode", ""))
			if _pending_challenge_target != "" and Lan.room_code == code:
				_pending_challenge_target = ""
				_pending_invite_room_code = ""
				Lan.close()
			invite_declined_received.emit(str(msg.get("byId", "")), str(msg.get("byName", "")), code)
		"invite_status":
			invite_status_received.emit(str(msg.get("targetId", "")), str(msg.get("roomCode", "")), bool(msg.get("delivered", false)))
		"invite_error":
			var err_c: String = str(msg.get("code", "error"))
			var tgt_id: String = str(msg.get("targetId", ""))
			last_gate_case = str(msg.get("caseId", ""))
			if err_c == "unlocked_account_sandbox_only":
				mark_all_cards_unlocked()
			cancel_challenge()
			invite_error_received.emit(err_c, tgt_id)
		"challenge_penalty":
			# The relay's answer about the ladder, or the state it reports. The backend decides what to do
			# with it; this branch only hands it over.
			ChallengePenalty.backend().on_relay_state(msg)
		"matchmaking_queued":
			matchmaking_active = true
			matchmaking_game = str(msg.get("game", matchmaking_game))
			matchmaking_queued.emit(matchmaking_game, int(msg.get("queueSize", 1)))
		"match_found":
			matchmaking_active = false
			var mg: String = str(msg.get("game", "yugi"))
			var mp: String = str(msg.get("pool", ""))
			# A match naming an edition online does not offer is dropped: no session is started for it.
			if mg not in ONLINE_GAMES:
				return
			if mp in ["competitive", "sandbox"] and not all_cards_unlocked:
				online_pool = mp
			opponent_id = str(msg.get("opponentId", ""))
			opponent_name = str(msg.get("opponentName", ""))
			matchmaking_found.emit(
				mg,
				str(msg.get("roomCode", "")),
				bool(msg.get("isHost", false)),
				opponent_id,
				opponent_name if opponent_name != "" else "Duelist"
			)
		"matchmaking_left":
			matchmaking_active = false
			matchmaking_game = ""
			matchmaking_left.emit()
		"matchmaking_error":
			matchmaking_active = false
			matchmaking_game = ""
			var m_err: String = str(msg.get("code", "error"))
			last_gate_case = str(msg.get("caseId", ""))
			if m_err == "unlocked_account_sandbox_only":
				mark_all_cards_unlocked()
			matchmaking_error_received.emit(m_err)
		"chat_global":
			var gm_val: Variant = msg.get("message", {})
			if gm_val is Dictionary:
				global_chat_received.emit(gm_val as Dictionary)
		"chat_dm":
			var dm_val: Variant = msg.get("message", {})
			if dm_val is Dictionary:
				var dm: Dictionary = dm_val as Dictionary
				var from_id: String = str(dm.get("fromId", ""))
				if from_id != "" and from_id != player_id and from_id != active_dm_friend_id:
					dm_unread[from_id] = int(dm_unread.get(from_id, 0)) + 1
					session_changed.emit()
				dm_received.emit(dm)
		"chat_error":
			chat_error_received.emit(str(msg.get("code", "error")))
		"report_ok":
			report_sent.emit(true, "", bool(msg.get("verified", false)))
		"report_error":
			report_sent.emit(false, str(msg.get("code", "error")), false)
		"banned":
			# A ban that lands while the player is connected. The same shape presence_ok gives, so one
			# screen can read both.
			ban = {
				"banned": true,
				"until": int(msg.get("banUntil", 0)),
				"permanent": bool(msg.get("banPermanent", false)),
				"reason": str(msg.get("reason", ""))
			}
			ban_changed.emit(ban)
		"pong":
			pass


func _build_global_invite_toast() -> void:
	_global_invite_layer = CanvasLayer.new()
	_global_invite_layer.layer = 115
	add_child(_global_invite_layer)

	_global_invite_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.07, 0.16, 0.98)
	box.border_color = Color(0.96, 0.78, 0.30, 1.0)
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(14)
	box.shadow_color = Color(0, 0, 0, 0.65)
	box.shadow_size = 14
	_global_invite_panel.add_theme_stylebox_override("panel", box)
	_global_invite_panel.custom_minimum_size = Vector2(460, 168)
	_global_invite_panel.hide()
	_global_invite_layer.add_child(_global_invite_panel)

	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(430, 0)
	v.add_theme_constant_override("separation", 8)
	_global_invite_panel.add_child(v)

	_global_invite_title = Label.new()
	_global_invite_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if is_instance_valid(Assets):
		_global_invite_title.add_theme_font_override("font", Assets.ui_font(700))
	_global_invite_title.add_theme_font_size_override("font_size", 18)
	_global_invite_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	v.add_child(_global_invite_title)

	_global_invite_body = Label.new()
	_global_invite_body.custom_minimum_size = Vector2(420, 48)
	_global_invite_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_global_invite_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_global_invite_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_instance_valid(Assets):
		_global_invite_body.add_theme_font_override("font", Assets.ui_font(600))
	_global_invite_body.add_theme_font_size_override("font_size", 15)
	_global_invite_body.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90))
	v.add_child(_global_invite_body)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	v.add_child(btns)

	_global_invite_accept_btn = Button.new()
	_global_invite_accept_btn.custom_minimum_size = Vector2(175, 38)
	var acc_box := StyleBoxFlat.new()
	acc_box.bg_color = Color(0.11, 0.44, 0.26, 0.98)
	acc_box.border_color = Color(0.96, 0.78, 0.30, 1.0)
	acc_box.set_border_width_all(2)
	acc_box.set_corner_radius_all(8)
	acc_box.set_content_margin_all(8)
	_global_invite_accept_btn.add_theme_stylebox_override("normal", acc_box)
	_global_invite_accept_btn.add_theme_stylebox_override("hover", acc_box)
	_global_invite_accept_btn.add_theme_stylebox_override("pressed", acc_box)
	_global_invite_accept_btn.add_theme_color_override("font_color", Color.WHITE)
	if is_instance_valid(Assets):
		_global_invite_accept_btn.add_theme_font_override("font", Assets.ui_font(700))
	_global_invite_accept_btn.pressed.connect(_on_global_invite_accept)
	btns.add_child(_global_invite_accept_btn)

	_global_invite_decline_btn = Button.new()
	_global_invite_decline_btn.custom_minimum_size = Vector2(115, 38)
	var dec_box := StyleBoxFlat.new()
	dec_box.bg_color = Color(0.36, 0.12, 0.14, 0.98)
	dec_box.border_color = Color(0.85, 0.42, 0.42, 0.9)
	dec_box.set_border_width_all(2)
	dec_box.set_corner_radius_all(8)
	dec_box.set_content_margin_all(8)
	_global_invite_decline_btn.add_theme_stylebox_override("normal", dec_box)
	_global_invite_decline_btn.add_theme_stylebox_override("hover", dec_box)
	_global_invite_decline_btn.add_theme_stylebox_override("pressed", dec_box)
	_global_invite_decline_btn.add_theme_color_override("font_color", Color.WHITE)
	if is_instance_valid(Assets):
		_global_invite_decline_btn.add_theme_font_override("font", Assets.ui_font(700))
	_global_invite_decline_btn.pressed.connect(_on_global_invite_decline)
	btns.add_child(_global_invite_decline_btn)


var _top_notice: PanelContainer = null
var _top_notice_label: Label = null
var _top_notice_token := 0


## Why a handoff to an online duel ended without a duel, in the player's language. ONE table: the
## funnel in Game.open_lan_online() and the hub's room errors both read it, so the two cannot drift.
## A code it does not know falls back to "could not reach the server" - never to silence, because a
## silent return to the main menu is indistinguishable from a crash to the player.
##
## `setup_failed` is the duel's own setup failing - the deck/seed sync closing the session with nothing
## written to status_error - and it is a different thing from `peer_left`, which is a handoff that ended
## silently with nothing on our side broken (owner, 2026-12-15: the generic line was never the right
## answer for a setup failure, and neither was the opponent's).
func lan_failure_text(code: String, detail := "", game_label := "") -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	var c: String = code.strip_edges()
	var label: String = game_label if game_label != "" else _edition_label(str(detail))
	if lang == "a":
		match c:
			"timeout": return "انتهى وقت الاتصال بالغرفة، حاول مجدداً."
			"not_found", "not_your_room": return "كود الغرفة غير موجود أو انتهت صلاحيته."
			"room_full": return "الغرفة ممتلئة بالفعل."
			"game_mismatch": return "هذه الغرفة مخصصة لإصدار \u200e%s\u200e — بدّل الإصدار وحاول مجدداً." % label
			"expired": return "انتهت مهلة الغرفة أو أغلقها المضيف."
			"version_mismatch": return "إصدار اللعبة عندك أو عند خصمك قديم أو مختلف. حدّث اللعبة لآخر إصدار عند الطرفين حتى تقدروا تلعبوا أونلاين."
			"peer_left": return "انقطع الاتصال بالخصم قبل ما المباراة تبدأ."
			"setup_failed": return "تجهيز المبارزة فشل. اعمل غرفة جديدة وجرّب تاني."
			"sender_banned": return "مش هتقدر تبعت تحديات لحد ما الحظر يخلص."
			"target_banned": return "اللاعب ده مش بيستقبل تحديات دلوقتي."
			_: return "تعذر الاتصال بالسيرفر. تأكد من الإنترنت وحاول مرة أخرى."
	if lang == "s":
		match c:
			"timeout": return "Tiempo de conexión agotado."
			"not_found", "not_your_room": return "Sala no encontrada o expirada."
			"room_full": return "La sala está llena."
			"game_mismatch": return "Esta sala es de %s — cambia de edición e inténtalo de nuevo." % label
			"expired": return "La sala expiró o fue cerrada."
			"version_mismatch": return "La versión del juego tuya o de la de tu rival es distinta. Actualicen el juego a la última versión para jugar en línea."
			"peer_left": return "Se perdió la conexión con el rival antes de empezar."
			"setup_failed": return "No se pudo preparar el duelo. Crea una sala nueva e inténtalo otra vez."
			"sender_banned": return "No puedes enviar retos hasta que termine el bloqueo."
			"target_banned": return "Ese jugador no acepta retos ahora."
			_: return "No se pudo conectar al servidor."
	match c:
		"timeout": return "Connection timed out. Please try again."
		"not_found", "not_your_room": return "Room code not found or expired."
		"room_full": return "That room is already full."
		"game_mismatch": return "This room is for %s — switch edition and try again." % label
		"expired": return "Room expired or closed by host."
		"version_mismatch": return "Your game version and your opponent's do not match. Both players must update to the latest version to play online."
		"peer_left": return "The connection with the opponent dropped before the match started."
		"setup_failed": return "Duel setup failed. Create a new room and try again."
		"sender_banned": return "You cannot send challenges until the ban ends."
		"target_banned": return "That player is not accepting challenges right now."
		_: return "Could not reach server. Check your internet connection."


func version_mismatch_text() -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		return "الإصدارات غير متوافقة، يرجى التحديث لآخر إصدار"
	if lang == "s":
		return "Las versiones son incompatibles, actualiza a la última versión"
	return "Versions are incompatible, please update to the latest version"


## Aviso corto en la parte superior de la pantalla. No captura el raton y se retira solo.
func show_top_notice(text: String, seconds := 7.0) -> void:
	if not is_instance_valid(_global_invite_layer):
		return
	if _top_notice == null or not is_instance_valid(_top_notice):
		_top_notice = PanelContainer.new()
		_top_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.25, 0.07, 0.07, 0.97)
		box.border_color = Color(0.95, 0.45, 0.4, 1.0)
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		box.set_content_margin_all(12)
		_top_notice.add_theme_stylebox_override("panel", box)
		_top_notice_label = Label.new()
		_top_notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_top_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_top_notice_label.add_theme_font_size_override("font_size", 16)
		_top_notice_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.85))
		if is_instance_valid(Assets):
			_top_notice_label.add_theme_font_override("font", Assets.ui_font(700))
		_top_notice.add_child(_top_notice_label)
		_global_invite_layer.add_child(_top_notice)
	var vp: Rect2 = get_viewport().get_visible_rect()
	var w: float = minf(560.0, vp.size.x - 24.0)
	_top_notice_label.text = text
	_top_notice_label.custom_minimum_size = Vector2(w - 24.0, 0.0)
	_top_notice.show()
	# The label has no width on the first pass, so an autowrapped one-line notice measures as a tall
	# column: measured 560x471 for a one-line notice whose label is 536x22, and that panel covered the
	# post-duel banner it was supposed to leave alone (duel_result.gd:591). Give the panel its width
	# first, then re-measure once the label has been laid out.
	_top_notice.size.x = w
	_top_notice.reset_size()
	_top_notice.position = Vector2(maxf(12.0, vp.get_center().x - _top_notice.size.x * 0.5), 14.0).floor()
	_fit_top_notice.call_deferred()
	_top_notice_token += 1
	var token := _top_notice_token
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if token == _top_notice_token and is_instance_valid(_top_notice):
			_top_notice.hide())


## Segunda medida del aviso, ya con el ancho del rotulo asignado: sin ella el panel se queda con la
## altura de un texto sin ancho (560x471 medido) y tapa media pantalla durante su ventana.
func _fit_top_notice() -> void:
	if _top_notice == null or not is_instance_valid(_top_notice) or not _top_notice.visible:
		return
	_top_notice.reset_size()
	var vp: Rect2 = get_viewport().get_visible_rect()
	_top_notice.position = Vector2(maxf(12.0, vp.get_center().x - _top_notice.size.x * 0.5), 14.0).floor()


## El cartel de fin de partida se coloca DEBAJO de este aviso: el aviso de puntos vive en una
## CanvasLayer por encima de la escena y tapaba el motivo del final durante sus 5 s.
func top_notice_rect() -> Rect2:
	if _top_notice == null or not is_instance_valid(_top_notice) or not _top_notice.visible:
		return Rect2()
	return Rect2(_top_notice.position, _top_notice.size)


func _edition_label(g: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		match g:
			"yugi": return "يوغي"
			"kaiba": return "كايبا"
			"joey": return "جوي"
	match g:
		"yugi": return "Yugi the Destiny"
		"kaiba": return "Kaiba the Revenge"
		"joey": return "Joey the Passion"
	return g


func _show_global_invite_toast(from_id: String, from_name: String, room_code: String, game_id: String, pool := "competitive") -> void:
	if not is_instance_valid(_global_invite_panel):
		return
	var g: String = game_id if game_id in ONLINE_GAMES else ""
	var p: String = "sandbox" if pool == "sandbox" else "competitive"
	_global_invite_data = {"from_id": from_id, "from_name": from_name, "room_code": room_code, "game_id": g, "pool": p}
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	var plbl: String = pool_label(p)
	if lang == "a":
		_global_invite_title.text = "⚔️ إشعار تحدي مبارزة أونلاين!"
		_global_invite_body.text = "\u200e%s\u200e أرسل لك تحدي مبارزة أونلاين!\n(الحساب: \u200e%s\u200e #\u200e%s\u200e  ·  \u200e%s\u200e  ·  \u200e%s\u200e)" % [from_name, from_name, from_id, _edition_label(g), plbl]
		_global_invite_accept_btn.text = "قبول التحدي"
		_global_invite_decline_btn.text = "رفض"
	elif lang == "s":
		_global_invite_title.text = "⚔️ ¡Notificación de desafío online!"
		_global_invite_body.text = "¡%s te envió un desafío de duelo!\n(Cuenta: %s #%s  ·  %s  ·  %s)" % [from_name, from_name, from_id, _edition_label(g), plbl]
		_global_invite_accept_btn.text = "Aceptar desafío"
		_global_invite_decline_btn.text = "Rechazar"
	else:
		_global_invite_title.text = "⚔️ Online Duel Challenge!"
		_global_invite_body.text = "%s sent you a duel challenge!\n(Account: %s #%s  ·  %s  ·  %s)" % [from_name, from_name, from_id, _edition_label(g), plbl]
		_global_invite_accept_btn.text = "Accept Challenge"
		_global_invite_decline_btn.text = "Decline"
	var vp: Rect2 = get_viewport().get_visible_rect()
	var w: float = minf(460.0, vp.size.x - 24.0)
	_global_invite_body.custom_minimum_size = Vector2(maxf(240.0, w - 40.0), 48.0)
	_global_invite_panel.custom_minimum_size = Vector2(w, 168.0)
	_global_invite_panel.show()
	_position_global_invite_toast()
	_position_global_invite_toast.call_deferred()
	_global_invite_token += 1
	_run_invite_countdown(_global_invite_token, INVITE_TOAST_SECONDS, _global_invite_decline_btn.text)


## The challenge popup closes itself after INVITE_TOAST_SECONDS and declines for the player, so the
## challenger is not left waiting and nothing stays on screen. The Decline button shows the seconds left.
## The clock does NOT run while a panel or modal holds the screen. Every scene's _input calls
## set_input_as_handled() while its panel is open and _input runs before GUI dispatch, so the toast is visible but
## its buttons cannot be clicked then (measured 2026-12-08, settings panel open: a click at the Accept button's own
## centre did nothing). Letting the clock run there declined the challenge for a player who could not have answered
## it. The toast stays on top and counts down again as soon as nothing else holds the screen.
func _run_invite_countdown(token: int, seconds: int, base_text: String) -> void:
	var left := seconds
	while left > 0:
		if token != _global_invite_token or not is_instance_valid(_global_invite_panel) or not _global_invite_panel.visible:
			return
		if is_instance_valid(Game) and Game.has_active_root_dialog(true):
			_global_invite_decline_btn.text = "%s (%d)" % [base_text, left]
			await get_tree().create_timer(0.5).timeout
			continue
		_global_invite_decline_btn.text = "%s (%d)" % [base_text, left]
		await get_tree().create_timer(1.0).timeout
		left -= 1
	if token != _global_invite_token or not is_instance_valid(_global_invite_panel) or not _global_invite_panel.visible:
		return
	_global_invite_decline_btn.text = base_text
	_on_global_invite_decline(ChallengePenalty.REASON_EXPIRED)


func _position_global_invite_toast() -> void:
	if not is_instance_valid(_global_invite_panel) or not _global_invite_panel.visible:
		return
	var vp: Rect2 = get_viewport().get_visible_rect()
	_global_invite_panel.reset_size()
	var sz: Vector2 = _global_invite_panel.get_combined_minimum_size()
	sz.x = clampf(sz.x, 300.0, vp.size.x - 24.0)
	sz.y = clampf(sz.y, 150.0, vp.size.y - 28.0)
	_global_invite_panel.size = sz
	_global_invite_panel.position = Vector2(
		maxf(12.0, vp.get_center().x - sz.x * 0.5),
		maxf(14.0, vp.position.y + 18.0)
	).floor()


func hide_global_invite_toast() -> void:
	_global_invite_token += 1
	_global_invite_data = {}
	if is_instance_valid(_global_invite_panel):
		_global_invite_panel.hide()


## The challenge toast is drawn above every scene, and a challenge reaches a player who is inside an
## offline duel. The duel's mobile pointer takes every touch before the interface sees one, so the
## toast is asked first, exactly as the duel chat panel is. `point` is a viewport coordinate - the
## space the toast lays itself out in.
func invite_toast_covers(point: Vector2) -> bool:
	if not is_instance_valid(_global_invite_panel) or not _global_invite_panel.visible:
		return false
	return _global_invite_panel.get_global_rect().has_point(point)


## Resolves a touch that landed on the toast. The buttons are hit here rather than by the GUI because
## the pointer above the duel marks the touch handled before the GUI would see it. Returns true when
## the touch belonged to the toast, so the caller stops.
func invite_toast_touch(point: Vector2, pressed: bool) -> bool:
	if not invite_toast_covers(point):
		return false
	if pressed:
		if is_instance_valid(_global_invite_accept_btn) and _global_invite_accept_btn.get_global_rect().has_point(point):
			_on_global_invite_accept()
		elif is_instance_valid(_global_invite_decline_btn) and _global_invite_decline_btn.get_global_rect().has_point(point):
			_on_global_invite_decline()
	return true


## Saves the offline duel he is in and marks it paused, so an online match can take the screen and
## give it back afterwards. False when there was no offline duel to pause.
func pause_offline_duel_for_online() -> bool:
	if not is_instance_valid(Game) or not Game.is_in_match() or in_online_match():
		return false
	var screen: Node = Game._screen
	if is_instance_valid(screen) and screen.has_method("save_resume_state"):
		screen.call("save_resume_state", true)
	return DuelResume.mark_paused()


func _on_global_invite_accept() -> void:
	if _global_invite_data.is_empty():
		hide_global_invite_toast()
		return
	var inv: Dictionary = _global_invite_data
	hide_global_invite_toast()
	var g: String = str(inv.get("game_id", "yugi"))
	if g not in ONLINE_GAMES:
		decline_duel_invite(str(inv.get("from_id", "")), str(inv.get("room_code", "")))
		return
	var code: String = str(inv.get("room_code", ""))
	var inv_pool: String = str(inv.get("pool", "competitive"))
	if not is_instance_valid(Paths) or not Paths.has_game(g):
		return
	# Joey online: entering the room asks for the password. Refused: no join, the inviter gets a decline.
	OnlineRoomGate.ask(self, g, func(ok: bool, message: String) -> void:
		if not ok:
			decline_duel_invite(str(inv.get("from_id", "")), code)
			OnlineRoomGate.show_notice(self, message)
			return
		# The offline duel is saved and marked paused BEFORE the online match takes the screen, so the
		# match's own end-of-duel clear cannot delete it (DuelResume.clear guards on the marker). If
		# the join fails nothing was gained, so he goes straight back into his duel.
		var paused: bool = pause_offline_duel_for_online()
		if accept_duel_invite(code, g, inv_pool, str(inv.get("from_id", ""))) == OK and is_instance_valid(Game):
			if is_instance_valid(Audio):
				Audio.stop_music()
			Game.open_lan_online(g)
		elif paused and is_instance_valid(Game):
			Game.resume_saved_duel(), true)


func _on_global_invite_decline(reason := ChallengePenalty.REASON_EXPLICIT) -> void:
	_decline_challenge(reason)


## The one place a decline is sent and, when it is his own, counted. `shown` is captured before the
## toast is hidden, because hiding it clears the data this reads.
func _decline_challenge(reason: String) -> void:
	var shown: bool = not _global_invite_data.is_empty()
	var from_id: String = str(_global_invite_data.get("from_id", ""))
	var code: String = str(_global_invite_data.get("room_code", ""))
	if from_id != "" or code != "":
		decline_duel_invite(from_id, code)
	hide_global_invite_toast()
	note_challenge_decline(reason, shown, code)


## Counts a decline only when the gate in ChallengePenalty says it was his own, then shows the step's
## text. Returns {} when the decline did not count, which is the case for every automatic refusal.
## `room_code` is passed on to the backend: a relay that keeps the record needs to know which invite
## was declined, and it is the only argument this seam carries.
func note_challenge_decline(reason: String, shown: bool, room_code := "") -> Dictionary:
	var in_match: bool = is_instance_valid(Game) and Game.is_in_match()
	if not ChallengePenalty.counts_as_decline(reason, app_focused, in_match, play_online_this_session, shown):
		return {}
	var out: Dictionary = ChallengePenalty.backend().note_decline(int(Time.get_unix_time_from_system()), room_code)
	var text: String = str(out.get("text", ""))
	if text != "":
		show_top_notice(text, 12.0)
	session_changed.emit()
	return out


func _notification(what: int) -> void:
	# The same notifications Game._notification already acts on: a backgrounded app or a locked screen
	# is not a player looking at a challenge.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		app_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		app_focused = true

