extends Node
## Descarga del parche desde el feed y entrega a PatchBoot. No monta nada: escribe
## user://patch/current.pck y current.json y deja que el proximo arranque lo monte.
##
## DE DONDE: el mismo sitio del que ya viene el aviso de version - la rama update-feed del repo,
## https://raw.githubusercontent.com/<owner>/<repo>/update-feed/patch_manifest.json. Es el host que
## el dueño ya comprobo alcanzable desde su red.
##
## LO QUE ESE HOST NO HACE: raw.githubusercontent sirve archivos, no es un CDN y no responde Range
## de forma fiable. Por eso la descarga esta escrita para que un Range que falla no sea un fallo:
##  - cada trozo se pide con Range y se compara su sha256 con el del manifiesto;
##  - si el servidor ignora el Range (200 en vez de 206), o contesta 416, o el trozo no mide lo que
##    dice el manifiesto, la descarga se reinicia desde cero en el mismo turno;
##  - al final manda el sha256 del archivo entero. Si no cuadra, se reintenta una vez desde cero y
##    despues se rinde con un motivo, sin instalar nada.
##
## Estados: idle, manifest, downloading, verifying, ready, error.

signal progress(done_bytes: int, total_bytes: int)
signal finished(ok: bool, reason: String)
## Se emite cuando el manifiesto nombra un parche que este build no tiene montado, ANTES de
## bajar un byte: es el momento en que el jugador tiene que ver que hay una actualizacion.
signal offered(total_bytes: int)

const DEFAULT_MANIFEST_URL := "https://raw.githubusercontent.com/secondaryschool2271976-hash/yogiu7/update-feed/patch_manifest.json"
## El mismo feed, otro conjunto de parches. Un .pck de Android no sirve en un PC y viceversa, y el
## cliente de PC no puede comparar su version con un base_apk_version de Android: son dos espacios de
## numeros distintos. Por eso hay dos manifiestos, y cada uno declara su plataforma.
const PC_MANIFEST_URL := "https://raw.githubusercontent.com/secondaryschool2271976-hash/yogiu7/update-feed/patch_manifest_pc.json"
const CHUNK := 256 * 1024
const TIMEOUT := 30.0
const MAX_RESTARTS := 1
const SIGNING_DOMAIN := "patch-pipeline/v1"

## Reintentos: SOLO fallos de conectividad, nunca una firma mala, un manifiesto roto ni una base que
## no es la de este build - esos son respuestas, no cortes, y reintentarlos seria taparlos.
## Un corte de red puede durar minutos: el margen es de tiempo, no de numero de intentos, y la
## espera crece hasta un techo. Se acaba cuando se acaba el margen, no cuando se acaba la paciencia.
const RETRY_WINDOW_SECONDS := 600.0
const RETRY_BASE_SECONDS := 5.0
const RETRY_MAX_WAIT := 60.0
var retry_attempts := 0
var _retry_pending := false
var _retry_deadline_ms := 0
const PatchPublicKey := preload("res://core/patch_public_key.gd")

var manifest_url := DEFAULT_MANIFEST_URL
## Ultimo codigo HTTP visto por _get_bytes. El fallback al nombre viejo SOLO se hace con un
## 404 confirmado: un 500, un timeout o un cuerpo que no es JSON no son "no hay manifiesto".
var last_status := 0
var patch_dir := "user://patch"
var state := "idle"
var detail := ""
var manifest: Dictionary = {}
var installed_version := 0
var _http: HTTPRequest
var _total := 0
var _done := 0
var _restarts := 0
var _cancelled := false
var _platform_override := ""
## El unico rechazo que merece palabras: el manifiesto pide una base MAS NUEVA que este build, o
## sea que a este jugador le falta la app, no el parche. Una base mas vieja es «ya estas por
## delante» y se queda en silencio, igual que already_current; decirlo seria avisar de algo que no
## existe para el. Lo lee patch_boot para decidir si el aviso tiene algo que contar.
var behind_build := false


func _ready() -> void:
	# Costura de prueba: en un escritorio no hay forma de que OS.has_feature("android") sea cierto, asi
	# que las dos ramas de plataforma solo se pueden medir con este argumento. Un build real nunca lo pasa.
	_platform_override = _arg("--patch-platform=", "")
	manifest_url = _arg("--manifest-url=", PC_MANIFEST_URL if _platform() == "pc" else DEFAULT_MANIFEST_URL)
	patch_dir = _arg("--patch-dir=", "user://patch")
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT
	_http.body_size_limit = 64 * 1024 * 1024
	add_child(_http)


## El jugador pulso "skip": se deja de bajar y no se instala nada. El juego sigue con el build base.
func cancel() -> void:
	_cancelled = true


## Lo que hay instalado ahora mismo, leido del disco. Sin esto `installed_version` se quedaba en 0
## en cada arranque y el juego volvia a bajar el mismo parche que ya tenia.
func _read_installed_version() -> int:
	var man := patch_dir.path_join("current.json")
	if not FileAccess.file_exists(man):
		return 0
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(man))
	if not (parsed is Dictionary):
		return 0
	# El parche instalado es de ESTE build o no cuenta. Sin esto, un cliente que actualiza el APK de
	# la base A a la base B y trae el parche 7 de A rechazaria el parche 3 de B para siempre, porque
	# `want <= installed_version` compara numeros de dos series distintas.
	if int(parsed.get("base_apk_version", 0)) != _build_version_code():
		return 0
	return int(parsed.get("patch_version", 0))


## Cual de las dos URLs respondio: el nombre de este build o el viejo. Solo para el log y las
## pruebas; la decision la toma route_for_status().
var manifest_source := ""


static func _busted(url: String) -> String:
	var sep := "&" if "?" in url else "?"
	return url + sep + "t=" + str(int(Time.get_unix_time_from_system()))


## El nombre del manifiesto PARA ESTE BUILD, derivado del nombre viejo insertando el codigo antes de
## la extension: patch_manifest.json -> patch_manifest-<code>.json. La misma regla da
## patch_manifest_pc.json -> patch_manifest_pc-<code>.json sin ramas por plataforma, y no puede
## colisionar con el nombre viejo ni con el de otro build.
static func base_specific_url(url: String, code: int) -> String:
	if code <= 0 or not url.ends_with(".json"):
		return ""
	return url.substr(0, url.length() - 5) + "-" + str(code) + ".json"


## El nombre del manifiesto PARA LA VERSION QUE ESTE TELEFONO TIENE INSTALADA:
## patch_manifest-<code>-<installed>.json. Un parche delta solo es correcto montado sobre la version
## contra la que se construyo, asi que el servidor publica uno por version instalada y el cliente
## pregunta por el suyo. Un 404 aqui no es un fallo: se cae al nombre del build, que trae el parche
## completo, y una version que el servidor no precalculo no se queda sin actualizacion.
static func installed_specific_url(url: String, code: int, installed: int) -> String:
	if code <= 0 or installed <= 0 or not url.ends_with(".json"):
		return ""
	return url.substr(0, url.length() - 5) + "-" + str(code) + "-" + str(installed) + ".json"


## Si este manifiesto sirve para la version que el telefono tiene. Un parche delta solo es correcto
## montado sobre el arbol contra el que se construyo, asi que un manifiesto que declara otra version
## instalada no se usa: se cae al parche completo. Un manifiesto sin base_patch_version es un parche
## completo y sirve para cualquiera (v1).
static func delta_applies_to(man: Dictionary, installed: int) -> bool:
	if not man.has("base_patch_version"):
		return true
	return int(man.get("base_patch_version", -1)) == installed


## Que fuente se usa, dada la respuesta al nombre especifico. "specific" si existe, "legacy" SOLO
## con un 404 confirmado, "error" para cualquier otro fallo: un manifiesto malformado o una firma
## mala no se tapan leyendo el nombre viejo.
static func route_for_status(status: int) -> String:
	if status == 404:
		return "legacy"
	if status == 200 or status == 206:
		return "specific"
	return "error"


## Punto de entrada. Devuelve cuando termina, con `state` en ready o error.
func run() -> void:
	state = "manifest"
	_cancelled = false
	installed_version = _read_installed_version()
	PatchBoot.log_line("PATCHFETCH start url=%s installed=%d" % [manifest_url, installed_version])
	if not await _load_manifest():
		return
	var want := int(manifest.get("patch_version", 0))
	if want <= installed_version:
		_finish(true, "already_current installed=%d feed=%d" % [installed_version, want])
		return
	_total = int(manifest.get("patch_size_bytes", 0))
	_done = 0
	offered.emit(_total)
	state = "downloading"
	if not await _download():
		return
	state = "verifying"
	var got := FileAccess.get_sha256(_tmp_path())
	if got != str(manifest.get("patch_sha256", "")):
		if _restarts < MAX_RESTARTS:
			_restarts += 1
			detail = "whole-file sha256 mismatch, restarting from zero (%d)" % _restarts
			print("PATCHFETCH restart reason=sha256_mismatch got=%s" % got)
			_clear_tmp()
			_done = 0
			state = "downloading"
			if not await _download():
				return
			state = "verifying"
			got = FileAccess.get_sha256(_tmp_path())
		if got != str(manifest.get("patch_sha256", "")):
			_clear_tmp()
			_finish(false, "sha256_mismatch after restart")
			return
	_install()
	_finish(true, "installed patch_version=%d bytes=%d" % [want, _total])


## Que plataforma corre este cliente. El manifiesto lo declara con la misma palabra.
func _platform() -> String:
	if _platform_override != "":
		return _platform_override
	return "pc" if _is_pc() else "android"


func _is_pc() -> bool:
	return not OS.has_feature("android")


func _load_manifest() -> bool:
	# CACHE-BUSTER Y NO-CACHE, los mismos que update_feed.check(): raw.githubusercontent sirve desde
	# un edge con cache. Sin esto, un arranque que cae en un edge con el manifiesto anterior lee
	# `want <= installed_version` y no ofrece el parche: el jugador no ve nada y cree que no salio.
	# Medido 2026-12-15: era la unica peticion del cliente que podia recibir una copia vieja,
	# porque update_feed ya mandaba los dos y esta no mandaba ninguno.
	# SOLO ANDROID. En PC la ruta no cambia ni una peticion: el cliente hace exactamente la misma
	# llamada que hacia antes, sin un nombre nuevo que nadie publica todavia.
	var code := _build_version_code()
	var specific := base_specific_url(manifest_url, code) if _platform() == "android" else ""
	var dict: Dictionary = {}
	# EL NOMBRE DE LO QUE ESTE TELEFONO TIENE, ANTES QUE EL DEL BUILD. Solo se acepta si el manifiesto
	# declara esta misma version instalada: un delta para otra version se ignora y se cae al parche
	# completo, que sirve siempre. Cualquier otro fallo de red en este nombre para el turno, igual
	# que en el nombre del build: un 500 no es "no hay delta".
	var installed_name := installed_specific_url(manifest_url, code, installed_version) if _platform() == "android" else ""
	if installed_name != "":
		var dbody := await _get_text(_busted(installed_name), true)
		match route_for_status(last_status):
			"specific":
				var dparsed: Variant = JSON.parse_string(dbody)
				if dparsed is Dictionary and delta_applies_to(dparsed, installed_version):
					dict = dparsed
					manifest_source = installed_name
			"legacy":
				pass
			_:
				_finish(false, "manifest_unreachable installed_specific=%s" % installed_name)
				return false
	if specific != "":
		var body := await _get_text(_busted(specific), true)
		match route_for_status(last_status):
			"specific":
				var parsed: Variant = JSON.parse_string(body)
				if not (parsed is Dictionary):
					_finish(false, "manifest_not_json specific=%s" % specific)
					return false
				dict = parsed
				manifest_source = specific
			"legacy":
				pass
			_:
				_finish(false, "manifest_unreachable specific=%s" % specific)
				return false
	if dict.is_empty():
		var body := await _get_text(_busted(manifest_url), true)
		if body == "":
			_finish(false, "manifest_unreachable")
			return false
		var parsed: Variant = JSON.parse_string(body)
		if not (parsed is Dictionary):
			_finish(false, "manifest_not_json")
			return false
		dict = parsed
		manifest_source = manifest_url
	# UN MANIFIESTO QUE NO SE PUEDE APLICAR NO ES UNA ACTUALIZACION PENDIENTE. Antes se asignaba
	# `manifest` antes de estas comprobaciones, y patch_pending() no mira `state`: un manifiesto de
	# otra plataforma, o de otro base, dejaba la linea del menu anunciando para siempre una
	# actualizacion que nunca iba a llegar. Medido 2026-12-15 en el build de PC: "A new update is
	# available" en un build que era el ultimo, con un APK de Android detras.
	var want_platform := str(dict.get("platform", "android"))
	if want_platform != _platform():
		_finish(false, "platform_mismatch want=%s have=%s" % [want_platform, _platform()])
		return false
	var want_base := int(dict.get("base_apk_version", -1))
	if want_base != _build_version_code():
		# La direccion del desajuste es la diferencia entre "actualiza la app" y "no hay nada que
		# hacer": un parche para un build anterior no le sirve a quien ya esta mas adelante.
		behind_build = want_base > _build_version_code()
		_finish(false, "base_version_mismatch want=%s have=%d" % [str(dict.get("base_apk_version")), _build_version_code()])
		return false
	if str(dict.get("patch_url", "")) == "":
		_finish(false, "manifest_has_no_patch_url")
		return false
	# LA FIRMA SE COMPRUEBA ANTES DE TOCAR NADA. Antes solo la miraba el montaje, asi que un
	# manifiesto con firma mala se descargaba y sustituia el parche bueno que ya estaba montado, y
	# el jugador se quedaba sin parche en el siguiente arranque. Medido 2026-12-18: parche 5 activo,
	# candidato 6 con firma de otra clave -> "installed patch_version=6", y el montaje siguiente
	# "signature_invalid" con el parche bueno ya perdido.
	if not _signature_ok(dict):
		_finish(false, "signature_invalid patch_version=%s" % str(dict.get("patch_version", "?")))
		return false
	manifest = dict
	return true


## La firma del manifiesto, con la misma carga firmada y la misma clave que usa el montaje.
func _signature_ok(dict: Dictionary) -> bool:
	var signature := str(dict.get("patch_signature", ""))
	if signature == "":
		return false
	var notes := str(dict.get("notes", ""))
	var notes_hash := HashingContext.new()
	if notes_hash.start(HashingContext.HASH_SHA256) != OK:
		return false
	notes_hash.update(notes.to_utf8_buffer())
	var text := "%s\n%d\n%d\n%d\n%d\n%s\n%s\n" % [
		SIGNING_DOMAIN,
		int(dict.get("patch_version", 0)),
		int(dict.get("base_apk_version", 0)),
		int(dict.get("target_apk_version", 0)),
		int(dict.get("patch_size_bytes", 0)),
		str(dict.get("patch_sha256", "")),
		notes_hash.finish().hex_encode(),
	]
	var digest := HashingContext.new()
	if digest.start(HashingContext.HASH_SHA256) != OK:
		return false
	digest.update(text.to_utf8_buffer())
	var key := CryptoKey.new()
	if key.load_from_string(PatchPublicKey.PEM, true) != OK:
		push_error("PATCHFETCH public key does not load")
		return false
	return Crypto.new().verify(HashingContext.HASH_SHA256, digest.finish(), Marshalls.base64_to_raw(signature), key)


## Descarga por trozos con Range, reanudando lo que ya hay. Cualquier senal de que el servidor no
## respeta Range cae a descarga completa desde cero.
func _download() -> bool:
	# LA CARPETA PRIMERO (2026-12-18). Esto escribia su archivo de marca (<tmp>.sha) antes de que
	# existiera user://patch, que solo se creaba despues, en _append (:512) y en _install (:348).
	# En una instalacion limpia FileAccess.open devolvia null, store_string moria en null, y la
	# descarga no empezaba NUNCA: el manifiesto se leia, el aviso salia, y ni una peticion del .pck
	# salia del cliente. Medido 18 Dec con un user dir vacio: "Cannot call method 'store_string' on
	# a null value", un solo GET en el servidor (el manifiesto) y ninguna carpeta creada. Ningun
	# parche ha podido instalarse nunca en una instalacion limpia, en ninguna plataforma; las
	# pruebas de montaje no lo vieron porque todas creaban la carpeta antes.
	DirAccess.make_dir_recursive_absolute(patch_dir)
	var chunks: Array = manifest.get("chunks", [])
	if chunks.is_empty():
		return await _download_whole("manifest_has_no_chunks")
	# El trozo a medias solo vale para el MISMO parche: si el manifiesto cambio de sha256, se tira.
	var tag := _tmp_path() + ".sha"
	var want_sha := str(manifest.get("patch_sha256", ""))
	var tag_have := FileAccess.get_file_as_string(tag).strip_edges() if FileAccess.file_exists(tag) else ""
	if tag_have != want_sha:
		if FileAccess.file_exists(_tmp_path()):
			DirAccess.remove_absolute(_tmp_path())
		var tf := FileAccess.open(tag, FileAccess.WRITE)
		tf.store_string(want_sha)
		tf.close()
	var have := _file_size(_tmp_path())
	# Un archivo parcial que no cae en un borde de trozo no se puede verificar: se recorta.
	if have % CHUNK != 0:
		_truncate(_tmp_path(), have - (have % CHUNK))
		have -= have % CHUNK
	var index := int(have / CHUNK)
	if index > 0:
		print("PATCHFETCH resume from=%d chunk=%d" % [have, index])
	while index < chunks.size():
		if _cancelled:
			_clear_tmp()
			_finish(false, "cancelled_by_player")
			return false
		var chunk: Dictionary = chunks[index]
		var start := int(chunk.get("offset", index * CHUNK))
		var size := int(chunk.get("size", CHUNK))
		var body := await _get_bytes(str(manifest.get("patch_url", "")), start, start + size - 1)
		if body.size() != size:
			return await _download_whole("chunk_short got=%d want=%d at=%d" % [body.size(), size, start])
		var digest := _sha256_bytes(body)
		if digest != str(chunk.get("sha256", "")):
			return await _download_whole("chunk_sha256_mismatch at=%d" % start)
		if not _append(_tmp_path(), body):
			_finish(false, "cannot_write_tmp")
			return false
		_done = start + size
		progress.emit(_done, _total)
		index += 1
	return true


## El camino que no depende de Range: una peticion, el archivo entero, y el sha256 al final.
func _download_whole(reason: String) -> bool:
	print("PATCHFETCH full_download reason=%s" % reason)
	_clear_tmp()
	var body := await _get_bytes(str(manifest.get("patch_url", "")), -1, -1)
	if body.size() == 0:
		_finish(false, "download_empty")
		return false
	if not _append(_tmp_path(), body):
		_finish(false, "cannot_write_tmp")
		return false
	_done = body.size()
	progress.emit(_done, _total)
	return true


func _install() -> void:
	var pck := patch_dir.path_join("current.pck")
	var man := patch_dir.path_join("current.json")
	DirAccess.make_dir_recursive_absolute(patch_dir)
	# EL ANTERIOR NO SE TIRA. Sin el no hay vuelta atras: el jugador puede desinstalar el ultimo
	# parche y volver al que tenia, sin descargar nada. Cuesta un archivo mas en disco, y solo uno:
	# al guardar el nuevo anterior se borra el viejo.
	var prev_pck := patch_dir.path_join("previous.pck")
	var prev_man := patch_dir.path_join("previous.json")
	# LA CAPA QUE ESTE TELEFONO YA TENIA SE QUEDA. Un parche delta trae solo lo que cambia desde la
	# version instalada, asi que el arbol correcto es la pila entera: APK + capas + parche nuevo.
	# previous.pck sigue siendo la vuelta atras de un paso; layers/ es lo que patch_boot monta debajo
	# y lo que se verifica capa por capa en cada arranque.
	if FileAccess.file_exists(pck) and FileAccess.file_exists(man):
		var old_version := _read_installed_version()
		if old_version > 0:
			var layers_dir := patch_dir.path_join("layers")
			DirAccess.make_dir_recursive_absolute(layers_dir)
			DirAccess.copy_absolute(pck, layers_dir.path_join("layer-%d.pck" % old_version))
			DirAccess.copy_absolute(man, layers_dir.path_join("layer-%d.json" % old_version))
	if FileAccess.file_exists(pck):
		DirAccess.remove_absolute(prev_pck)
		DirAccess.remove_absolute(prev_man)
		DirAccess.rename_absolute(pck, prev_pck)
	if FileAccess.file_exists(man):
		DirAccess.rename_absolute(man, prev_man)
	# Renombrar es atomico en el mismo sistema de archivos: el proximo arranque ve el parche
	# entero o el anterior, nunca medio archivo.
	DirAccess.rename_absolute(_tmp_path(), pck)
	var file := FileAccess.open(man, FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "  "))
	file.close()
	installed_version = int(manifest.get("patch_version", 0))


func _finish(ok: bool, reason: String) -> void:
	state = "ready" if ok else "error"
	detail = reason
	if ok:
		retry_attempts = 0
	print("PATCHFETCH state=%s reason=%s bytes=%d/%d" % [state, reason, _done, _total])
	PatchBoot.log_line("PATCHFETCH finish ok=%s reason=%s bytes=%d/%d" % [str(ok), reason, _done, _total])
	finished.emit(ok, reason)
	if not ok and is_retryable(reason):
		_schedule_retry()


## Que fallos merecen otro intento. Una respuesta del servidor, un manifiesto que no parsea, una
## firma mala o una base distinta NO: reintentarlos solo retrasa el aviso al jugador.
static func is_retryable(reason: String) -> bool:
	var head := reason.split(" ")[0]
	return head in ["manifest_unreachable", "download_empty"]


## Reintento con espera creciente dentro de un margen de tiempo, y solo fuera de un duelo.
func _schedule_retry() -> void:
	if _retry_pending or not is_inside_tree():
		return
	var now := Time.get_ticks_msec()
	if _retry_deadline_ms == 0:
		_retry_deadline_ms = now + int(_retry_window() * 1000.0)
	if now >= _retry_deadline_ms:
		print("PATCHFETCH retry_give_up attempts=%d window=%ds" % [retry_attempts, int(_retry_window())])
		return
	_retry_pending = true
	retry_attempts += 1
	var wait := retry_wait(retry_attempts, _retry_base())
	print("PATCHFETCH retry_in=%ds attempt=%d window_left=%ds" % [int(wait), retry_attempts, int((_retry_deadline_ms - now) / 1000)])
	var timer := get_tree().create_timer(wait)
	timer.timeout.connect(func() -> void:
		_retry_pending = false
		if state != "error":
			return
		if not in_safe_scene():
			_schedule_retry()
			return
		print("PATCHFETCH retry_now attempt=%d" % retry_attempts)
		run())


## Espera del intento n: 5, 10, 20, 40, 60, 60... con la base por defecto.
static func retry_wait(attempt: int, base: float) -> float:
	return minf(base * pow(2.0, float(maxi(attempt, 1) - 1)), RETRY_MAX_WAIT)


## Al volver la app al primer plano se pregunta otra vez en el acto: es la senal de sesion que el
## motor expone en todas las plataformas, y es la que cubre "vuelvo con la conexion ya puesta" sin
## esperar al temporizador.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_resume_retry()


func _resume_retry() -> void:
	if state != "error" or not is_retryable(detail) or not is_inside_tree():
		return
	if not in_safe_scene():
		return
	_retry_deadline_ms = 0
	_retry_pending = false
	retry_attempts += 1
	print("PATCHFETCH retry_resume attempt=%d" % retry_attempts)
	run()


## La espera base, con el mismo tipo de gancho que --manifest-url: solo para las pruebas.
func _retry_base() -> float:
	return float(_arg("--patch-retry-seconds=", str(RETRY_BASE_SECONDS)))


func _retry_window() -> float:
	return float(_arg("--patch-retry-window=", str(RETRY_WINDOW_SECONDS)))


## El reintento solo actua fuera de un duelo. La escena de arranque es boot.tscn, no el launcher,
## asi que la guarda no puede ser "estoy en el launcher": es "no estoy en un duelo", que es lo unico
## que hay que proteger - un dialogo de actualizacion encima de una partida.
func in_safe_scene() -> bool:
	if not is_inside_tree():
		return false
	var scene := get_tree().current_scene
	if scene == null:
		# Sin escena actual no hay duelo que interrumpir: es el arranque, no una partida.
		return true
	return not String(scene.scene_file_path).contains("duel")


func _get_text(url: String, no_cache := false) -> String:
	var body := await _get_bytes(url, -1, -1, no_cache)
	return body.get_string_from_utf8()


## Range `from`..`to` inclusive; -1 means no Range header at all.
func _get_bytes(url: String, from: int, to: int, no_cache := false) -> PackedByteArray:
	var headers := PackedStringArray()
	if no_cache:
		headers.append("Cache-Control: no-cache")
	if from >= 0:
		headers.append("Range: bytes=%d-%d" % [from, to])
	last_status = 0
	var err := _http.request(url, headers)
	if err != OK:
		return PackedByteArray()
	var result: Array = await _http.request_completed
	var code := int(result[1])
	last_status = code
	var body: PackedByteArray = result[3]
	if code == 206:
		return body
	if code == 200:
		# El servidor ignoro el Range y mando el archivo entero. Si pediamos un trozo, esto es una
		# senal de "no hay reanudacion posible": el que llama decide (normalmente, bajar todo).
		if from >= 0:
			return PackedByteArray()
		return body
	if code == 416:
		return PackedByteArray()
	return PackedByteArray()


## Lo que el manifiesto dice que pesa el parche y lo que ya esta en disco. El aviso los lee de
## aqui: un numero de una constante no es el tamano de nada.
func total_bytes() -> int:
	return _total


func downloaded_bytes() -> int:
	return _done


## Hay un parche en el feed que este build no tiene montado. Falso antes de que el manifiesto
## llegue, y falso cuando lo montado ya es lo ultimo - que es la guarda que impide ofrecerle a cada
## arranque el parche que ya tiene.
func patch_pending() -> bool:
	if manifest.is_empty():
		return false
	return int(manifest.get("patch_version", 0)) > installed_version


func _tmp_path() -> String:
	return patch_dir.path_join("download.pck.part")


func _file_size(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	return FileAccess.get_file_as_bytes(path).size()


func _append(path: String, body: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(patch_dir)
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.seek_end()
	file.store_buffer(body)
	file.close()
	return true


func _truncate(path: String, size: int) -> void:
	var body := FileAccess.get_file_as_bytes(path)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(body.slice(0, size))
	file.close()


func _clear_tmp() -> void:
	if FileAccess.file_exists(_tmp_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp_path()))


func _sha256_bytes(body: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(body)
	return ctx.finish().hex_encode()


func _build_version_code() -> int:
	# El mismo lector que usa patch_boot: dos espacios de numeros distintos, una sola funcion que
	# elige el de la plataforma. `--patch-platform=` sigue mandando aqui para las pruebas.
	return BuildInfo.version_code(_platform())


func _arg(prefix: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.substr(prefix.length())
	return fallback
