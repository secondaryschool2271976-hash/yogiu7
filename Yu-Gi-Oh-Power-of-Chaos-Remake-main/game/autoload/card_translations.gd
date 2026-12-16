extends Node
## Optional, reviewed Spanish card text from community sources. Original data stays intact.
signal changed

const _EnglishBoss := preload("res://translations/english_boss.gd")
const CATALOG_PATH := "res://translations/spanish-card-catalog.json"
const ARABIC_PACK_PATH := "res://translations/arabic-cards.json"
const SOURCE := "https://www.db.yugioh-card.com/yugiohdb/card_search.action?ope=2&cid=%s&request_locale=%s"
const HEADERS := ["User-Agent: PowerOfChaos-CardTranslations/1.0", "Accept: text/html"]
var busy := false
var status := "idle"
var completed := 0
var total := 0
var description_count := 0
var _catalog: Dictionary = {}
var _bulk_source := ""
var _cards: Dictionary = {}
var _arabic_cards: Dictionary = {}
var _arabic_by_password: Dictionary = {}
var _arabic_by_name: Dictionary = {}
var _http := HTTPRequest.new()
var _last_request_msec := -500
var _network_blocked := false
var _network_failed := false
var _bulk_thread: Thread


func _ready() -> void:
	_http.timeout = 30
	_http.body_size_limit = 2 * 1024 * 1024
	_http.use_threads = true
	add_child(_http)
	load_cache(not OS.has_feature("mobile") or LauncherSettings.improved_card_texts)
	# Cached preferences apply immediately; only an explicit toggle starts requests.


func cache_path() -> String:
	return Paths.storage_dir.path_join("translations/cards-spa.json")


func load_cache(include_spanish := true) -> void:
	_cards.clear()
	_arabic_cards.clear()
	_arabic_by_password.clear()
	_arabic_by_name.clear()
	_catalog.clear()
	_bulk_source = ""
	_load_arabic_pack()
	if include_spanish:
		_load_spanish_catalog_and_cache()
	_recount()
	status = "ready" if _all_complete() else ("partial" if completed > 0 else "idle")
	changed.emit()


func _load_spanish_catalog_and_cache() -> void:
	var catalog: Variant = _read_json(CATALOG_PATH)
	if catalog is Dictionary and catalog.get("format") == 1 and catalog.get("locale") == "spa" and catalog.get("cards") is Dictionary:
		_catalog = catalog.cards
		_bulk_source = str(catalog.get("bulk_source", ""))
	elif catalog != null:
		# Present but the wrong shape: say which part failed, because a list-shaped "cards" drops the whole file.
		push_warning("card_translations: %s ignored - expected format=1 locale=spa cards=<Dictionary>, got format=%s locale=%s cards=%s" % [CATALOG_PATH, str(catalog.get("format", "<missing>")), str(catalog.get("locale", "<missing>")), type_string(typeof(catalog.get("cards", null)))])
	total = _catalog.size()
	if FileAccess.file_exists(cache_path()):
		var pack: Variant = _read_json(cache_path())
		if pack is Dictionary and pack.get("format") == 1 and pack.get("locale") == "spa" and pack.get("cards") is Dictionary:
			for id: String in pack.cards:
				var entry: Variant = pack.cards[id]
				if entry is Dictionary and _valid_entry(id, entry):
					_cards[id] = entry.duplicate(true)
		elif pack != null:
			push_warning("card_translations: Spanish cache %s ignored - expected format=1 locale=spa cards=<Dictionary>" % cache_path())


func _exit_tree() -> void:
	if _bulk_thread != null and _bulk_thread.is_started():
		_bulk_thread.wait_to_finish()


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		# A catalog that exists but does not parse used to be dropped in silence: the game then showed the
		# card's own wording and nothing said why. Name the file and the parser's line.
		push_warning("card_translations: %s exists but is not valid JSON (line %d: %s) - ignored" % [path, parser.get_error_line(), parser.get_error_message()])
		return null
	return parser.data


func _valid_entry(id: String, entry: Dictionary) -> bool:
	if not _catalog.has(id) or not entry.get("name") is String:
		return false
	var expected: Dictionary = _catalog[id]
	for key: String in ["cid", "password", "english_name", "legacy_description_sha256"]:
		if str(entry.get(key, "")) != str(expected.get(key, "")):
			return false
	if str(entry.name).strip_edges().is_empty() or str(entry.name).length() > 200:
		return false
	if expected.has("approved_name_sha256") or expected.has("approved_description_sha256"):
		var approved_description: Variant = entry.get("description", "")
		return not _bulk_source.is_empty() and entry.get("source_url") == _bulk_source \
			and approved_description is String and not approved_description.is_empty() and approved_description.length() <= 10000 \
			and str(entry.name).sha256_text() == expected.get("approved_name_sha256", "") \
			and approved_description.sha256_text() == expected.get("approved_description_sha256", "") \
			and entry.get("description_verified") == true and entry.get("english_source_url", "") == ""
	if entry.get("source_url") != source_url(expected.cid, "es"):
		return false
	if not str(entry.get("english_source_url", "")).is_empty() and entry.english_source_url != source_url(expected.cid, "en"):
		return false
	var description: Variant = entry.get("description", "")
	if not description is String or description.length() > 10000:
		return false
	if not description.is_empty():
		if not expected.get("review_description", false) or entry.get("description_verified") != true:
			return false
		if entry.get("english_source_url") != source_url(expected.cid, "en"):
			return false
	return true


func _recount() -> void:
	completed = _cards.size()
	description_count = 0
	for entry: Dictionary in _cards.values():
		if not str(entry.get("description", "")).is_empty():
			description_count += 1


func _entry_complete(id: String) -> bool:
	if not _cards.has(id):
		return false
	if _catalog[id].has("approved_name_sha256") or _catalog[id].has("approved_description_sha256"):
		return _valid_entry(id, _cards[id])
	return not _catalog[id].get("review_description", false) or not str(_cards[id].get("english_source_url", "")).is_empty()


func _all_complete() -> bool:
	if _catalog.is_empty():
		return false
	for id: String in _catalog:
		if not _entry_complete(id):
			return false
	return true


func _uses_bulk_catalog() -> bool:
	if _bulk_source.is_empty():
		return false
	for expected: Dictionary in _catalog.values():
		if expected.has("approved_name_sha256") or expected.has("approved_description_sha256"):
			return true
	return false


func _arabic_cache_path() -> String:
	if Paths.storage_error or Paths.storage_dir.is_empty():
		return ""
	return Paths.storage_dir.path_join("content/arabic_cards.cache")


func _arabic_cache_key() -> String:
	# Keyed on the pack's CONTENT, not its size: a size key let any edit that happened to keep the byte count
	# invisible, and the cached copy kept answering with the old text after a restart.
	var digest := ""
	if FileAccess.file_exists(ARABIC_PACK_PATH):
		digest = FileAccess.get_md5(ARABIC_PACK_PATH)
	return "%s|%s" % [str(ProjectSettings.get_setting("application/config/version", "")), digest]


func _load_arabic_pack() -> void:
	var cache_file := _arabic_cache_path()
	var key := _arabic_cache_key()
	if cache_file != "" and key != "" and FileAccess.file_exists(cache_file):
		var cf := FileAccess.open(cache_file, FileAccess.READ)
		if cf != null:
			var cached: Variant = cf.get_var(false)
			cf.close()
			if cached is Dictionary and int(cached.get("v", 0)) == 1 and str(cached.get("key", "")) == key:
				var c_cards: Variant = cached.get("cards", null)
				var c_pwd: Variant = cached.get("by_pwd", null)
				var c_name: Variant = cached.get("by_name", null)
				if c_cards is Dictionary and not (c_cards as Dictionary).is_empty() and c_pwd is Dictionary and c_name is Dictionary:
					_arabic_cards = c_cards
					_arabic_by_password = c_pwd
					_arabic_by_name = c_name
					return
	var arabic_pack: Variant = _read_json(ARABIC_PACK_PATH)
	if not (arabic_pack is Dictionary):
		if arabic_pack != null:
			push_warning("card_translations: %s ignored - top level is %s, expected a Dictionary" % [ARABIC_PACK_PATH, type_string(typeof(arabic_pack))])
		return
	var raw_cards: Variant = arabic_pack.get("cards", null)
	if not (raw_cards is Dictionary):
		# A list-shaped "cards" drops every Arabic row at once. Say so instead of falling back in silence.
		push_warning("card_translations: %s ignored - cards is %s, expected a Dictionary keyed by internal id" % [ARABIC_PACK_PATH, type_string(typeof(raw_cards))])
		return
	_arabic_cards = raw_cards
	for key_item: Variant in _arabic_cards.keys():
		var entry: Variant = _arabic_cards[key_item]
		if not (entry is Dictionary):
			continue
		var pwd: String = str(entry.get("password", "")).strip_edges()
		if pwd != "":
			_arabic_by_password[pwd] = entry
			_arabic_by_password[pwd.lpad(8, "0")] = entry
		var eng: String = str(entry.get("english_name", "")).strip_edges().to_lower()
		if eng != "":
			_arabic_by_name[eng] = entry
	if cache_file != "" and key != "" and not _arabic_cards.is_empty():
		if DirAccess.make_dir_recursive_absolute(cache_file.get_base_dir()) == OK:
			var tmp := cache_file + ".tmp"
			var wf := FileAccess.open(tmp, FileAccess.WRITE)
			if wf != null:
				wf.store_var({
					"v": 1,
					"key": key,
					"cards": _arabic_cards,
					"by_pwd": _arabic_by_password,
					"by_name": _arabic_by_name,
				}, false)
				var err := wf.get_error()
				wf.close()
				if err == OK:
					DirAccess.rename_absolute(tmp, cache_file)
				else:
					DirAccess.remove_absolute(tmp)


func _find_arabic_entry(card: Dictionary, id: String) -> Dictionary:
	if _arabic_cards.is_empty():
		_load_arabic_pack()
	if _arabic_cards.has(id) and _arabic_cards[id] is Dictionary:
		return _arabic_cards[id]
	var pwd: String = str(card.get("password", "")).strip_edges()
	# ffffffff is the card table's "no password" sentinel, shared by 67 cards, so the password map holds only
	# one entry for that key and every card that missed its own entry read that one card's text (the God cards
	# showed Ojama Token's description). The sentinel is the absence of a password, so it never resolves by
	# password; those cards fall through to the English-name map and stay English when nothing names them.
	if pwd != "" and pwd != "ffffffff":
		if _arabic_by_password.has(pwd):
			return _arabic_by_password[pwd]
		var padded: String = pwd.lpad(8, "0")
		if _arabic_by_password.has(padded):
			return _arabic_by_password[padded]
	var names: Variant = card.get("names", {})
	if names is Dictionary:
		var eng: String = str(names.get("eng", "")).strip_edges().to_lower()
		if eng != "" and _arabic_by_name.has(eng):
			return _arabic_by_name[eng]
	return {}


## Passcode -> Arabic entry, with the pack's key space resolved HERE instead of at the call site.
## The pack is keyed by INTERNAL_ID (see the warning in _load_arabic_pack), so a search by passcode over
## _arabic_cards' keys answers a DIFFERENT card or nothing at all. reward_modals.gd searched it that way
## directly; the map that owns the passcode space is _arabic_by_password, so lookups come through here.
func by_passcode(passcode: String) -> Dictionary:
	if _arabic_cards.is_empty():
		_load_arabic_pack()
	var p := passcode.strip_edges()
	if p == "" or p == "ffffffff":
		return {}
	if _arabic_by_password.has(p):
		return _arabic_by_password[p]
	var padded := p.lpad(8, "0")
	if _arabic_by_password.has(padded):
		return _arabic_by_password[padded]
	return {}


## The Arabic entries, for callers that must scan names instead of resolving one key. Read-only by
## convention: this is the live pack dictionary.
func entries() -> Dictionary:
	if _arabic_cards.is_empty():
		_load_arabic_pack()
	return _arabic_cards


## LAS TRES CARTAS زعيم: manda la fila, no el pack.
##
## Su regla (11:54): lo que un jugador LEE lleva «زعيم» en arabe y «Boss» en ingles. El pack arabe esta
## indexado por passcode y por nombre ingles, y las tres filas comparten nombre ingles con los dioses
## originales, asi que el pack ganaba y el panel de 3992 leia «سلايفر تنين السماء» mientras la fila dice
## «زعيم السماء»: dos nombres para la misma carta, y el que veia el jugador no era el suyo.
## El arabe que lee lo escribe el, asi que para estas tres la fila es la UNICA fuente y no se rellena
## nada: 3990 y 3991 todavia no tienen arabe en la fila y caen a ingles hasta que lo escriba.
const ROW_NAME_WINS := [3990, 3991, 3992]


func text(card: Dictionary, field: String, language: String) -> String:
	if field not in ["names", "descriptions"] or card.is_empty():
		return ""
	var id := str(int(card.get("internal_id", -1)))
	if language == "eng":
		return _EnglishBoss.card_name(int(id)) if field == "names" else ""
	if language == "ara":
		if field == "names" and ROW_NAME_WINS.has(int(id)):
			var row_name: Variant = card.get("names", {})
			if row_name is Dictionary:
				return str((row_name as Dictionary).get("ara", "")).strip_edges()
			return ""
		var ar_entry: Dictionary = _find_arabic_entry(card, id)
		if not ar_entry.is_empty():
			return str(ar_entry.get("name" if field == "names" else "description", ""))
		# The row's own Arabic is a real source, and it was the one source never consulted. 186 of the
		# 891 custom rows in assets/cards/extra_cards.json carry a non-empty names.ara and
		# descriptions.ara and have no entry in translations/arabic-cards.json, so they fell through to
		# English with their Arabic sitting in the row itself (measured on tmp-1.4.8-test 8c96dedc).
		# LAST in the chain, so the pack still wins wherever it has an entry.
		var own: Variant = card.get(field, {})
		if own is Dictionary:
			return str((own as Dictionary).get("ara", "")).strip_edges()
		return ""
	if not LauncherSettings.improved_card_texts or language != "spa":
		return ""
	if _catalog.is_empty():
		_load_spanish_catalog_and_cache()
		_recount()
	if not _cards.has(id):
		return ""
	var expected: Dictionary = _catalog.get(id, {})
	var names: Dictionary = card.get("names", {})
	var descriptions: Dictionary = card.get("descriptions", {})
	if str(card.get("password", "")) != str(expected.get("password", "")) or names.get("eng", "") != expected.get("english_name", ""):
		return ""
	if normalize_english(str(descriptions.get("eng", ""))).sha256_text() != expected.get("legacy_description_sha256", ""):
		return ""
	return str(_cards[id].get("name" if field == "names" else "description", ""))


func ensure_spanish_pack() -> void:
	if busy:
		return
	if _catalog.is_empty():
		load_cache()
	if _catalog.is_empty():
		_set_status("error")
		return
	if _all_complete():
		_set_status("ready")
		return
	busy = true
	_network_blocked = false
	_network_failed = false
	_set_status("downloading")
	if _uses_bulk_catalog():
		await _ensure_bulk_pack()
		return
	for id: String in _catalog:
		if _network_blocked or _network_failed:
			break
		if not LauncherSettings.improved_card_texts:
			busy = false
			_set_status("paused")
			return
		if _entry_complete(id):
			continue
		var expected: Dictionary = _catalog[id]
		var spanish := await _fetch(source_url(expected.cid, "es"))
		if not LauncherSettings.improved_card_texts:
			busy = false
			_set_status("paused")
			return
		if spanish.is_empty():
			continue
		var entry := expected.duplicate(true)
		entry.erase("review_description")
		entry["name"] = spanish.name
		entry["official_english_name"] = spanish.get("english_name", "")
		entry["description"] = ""
		entry["description_verified"] = false
		entry["source_url"] = source_url(expected.cid, "es")
		entry["english_source_url"] = ""
		if expected.get("review_description", false):
			var english := await _fetch(source_url(expected.cid, "en"))
			if not LauncherSettings.improved_card_texts:
				busy = false
				_set_status("paused")
				return
			if not english.is_empty():
				entry["english_source_url"] = source_url(expected.cid, "en")
				if normalize_english(str(english.get("description", ""))).sha256_text() == expected.legacy_description_sha256:
					entry["description"] = spanish.description
					entry["description_verified"] = true
		_cards[id] = entry
		_recount()
		if not _save_cache():
			_cards.erase(id)
			_recount()
			busy = false
			_set_status("storage_error")
			return
		changed.emit()
	busy = false
	_set_status("rate_limited" if _network_blocked else ("error" if _network_failed else ("ready" if _all_complete() else "partial")))


func _ensure_bulk_pack() -> void:
	if not LauncherSettings.improved_card_texts:
		busy = false
		_set_status("paused")
		return
	var download := await _download_bulk()
	if not LauncherSettings.improved_card_texts:
		busy = false
		_set_status("paused")
		return
	if not download.has("body"):
		busy = false
		_set_status(str(download.get("error", "error")))
		return
	_set_status("reviewing")
	_bulk_thread = Thread.new()
	var started := _bulk_thread.start(parse_bulk_payload.bind(download.body, _catalog.duplicate(true), _bulk_source))
	if started != OK:
		_bulk_thread = null
		busy = false
		_set_status("error")
		return
	while _bulk_thread.is_alive():
		await get_tree().process_frame
	var parsed: Variant = _bulk_thread.wait_to_finish()
	_bulk_thread = null
	if not LauncherSettings.improved_card_texts:
		busy = false
		_set_status("paused")
		return
	if not parsed is Dictionary or not parsed.get("ok", false):
		busy = false
		_set_status("error")
		return
	var previous := _cards
	var merged := _cards.duplicate(true)
	for id: String in parsed.cards:
		if _valid_entry(id, parsed.cards[id]):
			merged[id] = parsed.cards[id]
	_cards = merged
	_recount()
	if not _save_cache():
		_cards = previous
		_recount()
		busy = false
		_set_status("storage_error")
		return
	busy = false
	_set_status("ready" if _all_complete() else "partial")


func _download_bulk() -> Dictionary:
	_http.timeout = 180
	_http.body_size_limit = 160 * 1024 * 1024
	var replies: Array = []
	var completion := func(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
		replies.append([result, response_code, headers, body])
	_http.request_completed.connect(completion, CONNECT_ONE_SHOT)
	var requested := _http.request(_bulk_source, ["User-Agent: PowerOfChaos-CardTranslations/1.0", "Accept: application/json"])
	if requested != OK:
		_http.request_completed.disconnect(completion)
		_http.timeout = 30
		_http.body_size_limit = 2 * 1024 * 1024
		return {"error": "error"}
	while replies.is_empty():
		if not LauncherSettings.improved_card_texts:
			_http.cancel_request()
			if _http.request_completed.is_connected(completion):
				_http.request_completed.disconnect(completion)
			_http.timeout = 30
			_http.body_size_limit = 2 * 1024 * 1024
			return {"error": "paused"}
		await get_tree().process_frame
	var response: Array = replies[0]
	_http.timeout = 30
	_http.body_size_limit = 2 * 1024 * 1024
	if response[1] in [403, 429]:
		return {"error": "rate_limited"}
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		return {"error": "error"}
	return {"body": response[3]}


static func parse_bulk_payload(body: PackedByteArray, catalog: Dictionary, bulk_source: String) -> Dictionary:
	# Runs in a worker: no scene access, signal emission or shared mutable state.
	var parser := JSON.new()
	if parser.parse(body.get_string_from_utf8()) != OK or not parser.data is Array:
		return {"ok": false, "cards": {}}
	var by_cid: Dictionary = {}
	for id: String in catalog:
		var cid := int(catalog[id].get("cid", -1))
		if not by_cid.has(cid):
			by_cid[cid] = []
		by_cid[cid].append(id)
	var cards: Dictionary = {}
	for candidate: Variant in parser.data:
		if not candidate is Dictionary:
			continue
		var raw_cid: Variant = candidate.get("konami_id")
		if not raw_cid is int and not raw_cid is float:
			continue
		var cid := int(raw_cid)
		if not by_cid.has(cid):
			continue
		var names: Dictionary = candidate.get("name", {}) if candidate.get("name") is Dictionary else {}
		var descriptions: Dictionary = candidate.get("text", {}) if candidate.get("text") is Dictionary else {}
		for id: String in by_cid[cid]:
			var expected: Dictionary = catalog[id]
			var name: Variant = expected.get("name_override", names.get("es", ""))
			var description: Variant = expected.get("description_override", descriptions.get("es", ""))
			if not name is String or not description is String or name.is_empty() or description.is_empty():
				continue
			if name.length() > 200 or description.length() > 10000:
				continue
			if name.sha256_text() != expected.get("approved_name_sha256", "") or description.sha256_text() != expected.get("approved_description_sha256", ""):
				continue
			var entry := expected.duplicate(true)
			entry.erase("name_override")
			entry.erase("description_override")
			entry["name"] = name
			entry["description"] = description
			entry["source_url"] = bulk_source
			entry["english_source_url"] = ""
			entry["description_verified"] = true
			cards[id] = entry
	return {"ok": true, "cards": cards}


func _fetch(url: String) -> Dictionary:
	var remaining := 500 - (Time.get_ticks_msec() - _last_request_msec)
	if remaining > 0:
		await get_tree().create_timer(float(remaining) / 1000.0, true, false, true).timeout
	if not LauncherSettings.improved_card_texts:
		return {}
	_last_request_msec = Time.get_ticks_msec()
	if _http.request(url, HEADERS) != OK:
		_network_failed = true
		return {}
	var response: Array = await _http.request_completed
	if response[1] in [403, 429]:
		_network_blocked = true
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		if not _network_blocked and response[1] != 404:
			_network_failed = true
		return {}
	return parse_official_html((response[3] as PackedByteArray).get_string_from_utf8())


func _save_cache() -> bool:
	var path := cache_path()
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"format": 1, "locale": "spa", "cards": _cards}))
	var result := file.get_error()
	file.close()
	if result != OK:
		return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func _set_status(value: String) -> void:
	status = value
	changed.emit()


func status_text(spanish: bool, arabic := false) -> String:
	if arabic:
		var count := _arabic_cards.size()
		return "العربية · جميع البطاقات مترجمة (%d بطاقة)." % count if count > 0 else "العربية · ملف ترجمة البطاقات غير موجود."
	match status:
		"downloading":
			return ("ES: %d/%d cartas · %d descripciones · descargando…" if spanish else "ES: %d/%d cards · %d descriptions · downloading…") % [completed, total, description_count]
		"reviewing":
			return "Preparando el paquete de cartas revisadas…" if spanish else "Preparing reviewed card text pack…"
		"error":
			return ("ES: %d/%d · interrupción. Desactiva y activa para reintentar." if spanish else "ES: %d/%d · interrupted. Toggle off and on to retry.") % [completed, total]
		"partial":
			return ("ES: %d/%d nombres · %d descripciones · parcial." if spanish else "ES: %d/%d names · %d descriptions · partial.") % [completed, total, description_count]
		"rate_limited":
			return "Servidor limita la descarga. Reintenta más tarde; caché conservada." if spanish else "Server limits downloads. Retry later; cache preserved."
		"storage_error":
			return "No se pudo guardar el paquete de cartas." if spanish else "Could not save the card text pack."
		"ready":
			return ("ES: %d nombres · %d descripciones revisadas." if spanish else "ES: %d names · %d reviewed descriptions.") % [completed, description_count]
		_:
			return ("Español · fuentes comunitarias (%d/%d)." if spanish else "Spanish · community sources (%d/%d).") % [completed, total]


static func source_url(cid: Variant, locale: String) -> String:
	return SOURCE % [str(int(cid)), locale]


static func normalize_english(value: String) -> String:
	var regex := RegEx.new()
	regex.compile("[a-z0-9]+")
	var words := PackedStringArray()
	for found: RegExMatch in regex.search_all(value.to_lower()):
		words.append(found.get_string())
	return " ".join(words)


static func parse_official_html(html: String) -> Dictionary:
	# Restrict extraction to the primary card header and primary description.
	var header := _capture(html, "(?is)<[^>]+id=[\"']cardname[\"'][^>]*>(.*?)</h1>")
	if header.is_empty():
		return {}
	var spanish := _clean_html(header.split("<span", true, 1)[0])
	var english := _clean_html(_capture(header, "(?is)<span[^>]*>(.*?)</span>"))
	var description := _clean_html(_capture(html, "(?is)<div[^>]+class=[\"'][^\"']*item_box_text[^\"']*[\"'][^>]*>.*?<div[^>]+class=[\"'][^\"']*text_linebreak[^\"']*[\"'][^>]*>(.*?)</div>"))
	if spanish.is_empty() or description.is_empty():
		return {}
	return {"name": spanish, "english_name": english, "description": description}


static func _capture(value: String, pattern: String) -> String:
	var regex := RegEx.new()
	if regex.compile(pattern) != OK:
		return ""
	var found := regex.search(value)
	return found.get_string(1) if found != null else ""


static func _clean_html(value: String) -> String:
	var breaks := RegEx.new()
	breaks.compile("(?i)<br\\s*/?>")
	var tags := RegEx.new()
	tags.compile("<[^>]*>")
	var result := tags.sub(breaks.sub(value, "\n", true), "", true).xml_unescape()
	var entities := {
		"nbsp": " ", "aacute": "á", "eacute": "é", "iacute": "í", "oacute": "ó", "uacute": "ú",
		"Aacute": "Á", "Eacute": "É", "Iacute": "Í", "Oacute": "Ó", "Uacute": "Ú", "ntilde": "ñ", "Ntilde": "Ñ",
		"uuml": "ü", "Uuml": "Ü", "iexcl": "¡", "iquest": "¿", "ldquo": "“", "rdquo": "”", "lsquo": "‘", "rsquo": "’",
		"ndash": "–", "mdash": "—", "hellip": "…", "times": "×", "deg": "°", "middot": "·", "bull": "•",
	}
	for entity: String in entities:
		result = result.replace("&" + entity + ";", entities[entity])
	var spaces := RegEx.new()
	spaces.compile("[ \\t\\r\\f]+")
	return spaces.sub(result, " ", true).strip_edges()
