extends Node
## Arranque con parche: monta un .pck de parche encima del contenido que trae el APK, o lo rechaza.
##
## POR QUE EXISTE (2026-12-14): cada release se lleva 127 MB de descarga para un arreglo de una
## linea. Este nodo es la mitad del cliente del pipeline de parches: el APK sigue trayendo todo el
## contenido base, y una release que solo toca recursos viaja como un .pck pequeno que se monta
## encima al arrancar. La otra mitad (firma, manifiesto en CDN, descarga por trozos) llega despues;
## lo que hay aqui es el montaje, la puerta de version y el vigilante de arranque.
##
## ORDEN: es el PRIMER autoload de project.godot a proposito. Los demas autoloads compilan su
## script al instanciarse, y un `preload("res://core/x.gd")` se resuelve en ese momento: si el
## parche se monta despues, el juego corre el codigo viejo con el parche montado, que es la peor
## forma de fallar porque no se ve. No lo muevas detras de Paths.
##
## ARCHIVOS (todo bajo user://patch, o el directorio que diga --patch-dir=):
##   current.pck    el parche
##   current.json   su manifiesto: base_apk_version, patch_version, patch_sha256, files
##   boots.json     arranques seguidos sin confirmar, para el vigilante
##   state.json     que paso en el ultimo arranque
##   quarantine/    parches retirados por el vigilante
##
## SIN PARCHE NO HACE NADA: ni un archivo, ni un temporizador, ni una linea de log. El camino
## normal del APK tiene que quedar exactamente como estaba.

const PatchPublicKey := preload("res://core/patch_public_key.gd")
const SIGNING_DOMAIN := "patch-pipeline/v1"
const DEFAULT_PATCH_DIR := "user://patch"
const MAX_FAILED_BOOTS := 2
## 0 = esperar la senal real (el launcher termina su _ready). Un numero solo lo usan las pruebas.
## 8 s como red de seguridad: con 0 un arranque lento o cerrado a mano contaba como fallo, y dos de
## esos retiraban un parche sano (medido 18 Dec: un parche que se instala y no cambia nada).
const DEFAULT_GRACE_SECONDS := 8.0
## Pantallas que significan "el juego arranco": la biblioteca, o el importador de contenido
## cuando todavia no hay datos. Cualquiera de ellas con _ready cumplido es el hecho que buscamos.
const BOOT_SCREENS := ["launcher.gd", "launcher_android.gd", "content_setup.gd", "android_content_setup.gd"]

var mounted := false
## Versiones de las capas montadas debajo del parche nuevo, en orden de montaje. Un parche delta
## solo trae lo que cambia desde la version contra la que se construyo, asi que el arbol correcto
## es el APK mas las capas anteriores mas el parche nuevo.
var layers_mounted: Array = []
var reason := ""
var manifest: Dictionary = {}
var patch_dir := DEFAULT_PATCH_DIR
var grace_seconds := DEFAULT_GRACE_SECONDS
## Se apaga con --no-patch-update, y en las pruebas que no quieren red.
var update_enabled := true
var _dialog: Control
var _dialog_shown := false
## El aviso que hay en pantalla es el de un rechazo de montaje y no el de una descarga: si en la
## misma sesion llega un parche nuevo, su oferta lo sustituye.
var _refusal_shown := false
var _dialog_layer: CanvasLayer
## Por encima de cualquier capa del launcher: medido 2026-12-15, el aviso del parche vivia en el
## root y el launcher dibuja su pregunta de "juegas online?" en la capa 110, asi que el aviso estaba
## visible=true y tapado - el jugador veia una descarga que el codigo daba por mostrada.
const DIALOG_LAYER := 200


## EL MONTAJE VA EN _init, NO EN _ready. Medido 2026-12-14: con el montaje en _ready el parche
## quedaba montado (FileAccess veia el .gdc nuevo) y el juego corria el script VIEJO, porque los
## autoloads se instancian todos antes de que corra el primer _ready y el preload de game.gd ya
## habia cacheado core/mobile_pointer.gd. Un parche montado que no cambia el codigo es la peor
## forma de fallar: el log dice que si y el juego hace lo de antes.
func _init() -> void:
	patch_dir = _arg("--patch-dir=", DEFAULT_PATCH_DIR)
	_mount()


func _ready() -> void:
	# El montaje ya ocurrio en _init. El vigilante se arma dentro de _mount() porque necesita
	# get_tree(), que en _init todavia no existe.
	#
	# La comprobacion de actualizacion cuelga de aqui y NO de _confirm_boot: la confirmacion solo
	# existe cuando hay un parche montado (sin parche _mount() vuelve antes de armar el vigilante),
	# asi que colgarla de ahi dejaba el primer parche sin quien lo pidiera. Va en diferido para
	# que el primer frame del launcher no espere a la red.
	call_deferred("_begin_update")


## UNA LINEA EN DISCO, SIEMPRE (2026-12-18). En un build de Windows no hay consola, y una corrutina
## que muere en un null deja el jugador sin nada que leer: asi sobrevivio dos rondas el defecto que
## impedia instalar cualquier parche en una instalacion limpia. Todo lo que el cliente decide en el
## camino del parche deja una linea aqui, en user:// - legible sin adb y sin consola.
const LOG_PATH := "user://patch.log"
const LOG_MAX_BYTES := 64 * 1024


func log_line(text: String) -> void:
	var stamp := Time.get_datetime_string_from_system(false, true)
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f == null:
		return
	if f.get_length() > LOG_MAX_BYTES:
		f.close()
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
		if f == null:
			return
	f.seek_end()
	f.store_string("%s %s\n" % [stamp, text])
	f.close()


func _mount() -> void:
	# PRIMERO DE TODO: si el arranque se cuelga o se cierra, esto es lo ultimo que quedo escrito.
	log_line("PATCHBOOT start base=%d patch_dir=%s" % [build_version_code(), patch_dir])
	grace_seconds = float(_arg("--patch-grace=", str(DEFAULT_GRACE_SECONDS)))
	update_enabled = not OS.get_cmdline_user_args().has("--no-patch-update")
	var pck_path := patch_dir.path_join("current.pck")
	var man_path := patch_dir.path_join("current.json")
	# EL REINTENTO VA ANTES DE MIRAR SI HAY PARCHE, y no despues: un parche retirado ya no tiene
	# current.json, asi que la salida temprana de abajo se lo comia y la segunda oportunidad no
	# llegaba a existir.
	_retry_quarantined_once()
	if not FileAccess.file_exists(man_path):
		return  # sin parche: camino base intacto
	var code := build_version_code()

	# 1. El vigilante va ANTES de montar: un parche que ya tumbo el arranque dos veces no se
	#    vuelve a montar. Si se mirara despues, el arranque que lo retira seria otro arranque roto.
	#    UN PARCHE RETIRADO TIENE UNA SEGUNDA OPORTUNIDAD: si lo retiro un arranque cerrado a mano o
	#    un telefono lento, el archivo estaba sano y el jugador no deberia perder la actualizacion por
	#    eso. Se restaura una vez, se marca que ya se reintento, y si vuelve a caer se queda retirado.
	var failed := _failed_boots()
	if failed >= MAX_FAILED_BOOTS:
		# `reason` no se escribia en esta rama: solo iba a state.json, asi que el resto del nodo
		# (y el aviso que ahora cuenta el retiro) lo veia vacio y el retiro era invisible incluso
		# para el codigo que lo acababa de hacer.
		reason = "quarantined_failed_boots"
		_quarantine("watchdog_failed_boots=%d" % failed)
		_write_state({"mounted": false, "reason": "quarantined_failed_boots", "failed_boots": failed})
		print("PATCHBOOT mounted=0 reason=quarantined failed_boots=%d" % failed)
		return

	# 2. El manifiesto tiene que hablar de ESTE APK. Un parche hecho para otro build se niega,
	#    no se intenta: los recursos de uno no son los del otro y el resultado es un juego que
	#    arranca con la mitad nueva.
	manifest = _read_json(man_path)
	if manifest.is_empty():
		_refuse("manifest_unreadable", "have=%d" % code)
		return
	var want := int(manifest.get("base_apk_version", -1))
	if want != code:
		_refuse("base_version_mismatch", "want=%d have=%d" % [want, code])
		return

	# 3. La firma: el manifiesto tiene que venir del que tiene la llave privada. Va antes del sha256
	#    a proposito, porque el sha256 y los bytes del manifiesto los puede escribir cualquiera; lo
	#    unico que no puede escribir cualquiera es la firma sobre ellos. La clave publica se lee del
	#    pack base ANTES de montar nada, asi que un parche no puede traer una clave nueva.
	if not _signature_ok():
		_refuse("signature_invalid", "patch_version=%s" % str(manifest.get("patch_version", "?")))
		return

	# 4. Los bytes tienen que ser los que el manifiesto nombra.
	if not FileAccess.file_exists(pck_path):
		_refuse("patch_missing", "path=%s" % pck_path)
		return
	var got := FileAccess.get_sha256(pck_path)
	var expected := str(manifest.get("patch_sha256", ""))
	if expected == "" or got != expected:
		_refuse("sha256_mismatch", "expected=%s got=%s" % [expected, got])
		return

	# 5. LA PILA, DEBAJO DEL PARCHE NUEVO. Cada capa se verifica contra su propio manifiesto y se
	# monta en orden de version; el parche nuevo se monta despues, asi que gana sobre ellas y ellas
	# ganan sobre el APK. Si una capa no verifica no se monta NADA: media pila es un juego que
	# arranca con la mitad nueva, que es peor que no actualizar.
	if not _mount_layers():
		return

	# 6. Montar. replace_files=true: el parche gana sobre el contenido del APK.
	if not ProjectSettings.load_resource_pack(pck_path, true):
		_refuse("load_resource_pack_false", "path=%s" % pck_path)
		return

	mounted = true
	reason = "ok"
	_bump_failed_boots()
	if is_inside_tree():
		_arm_watchdog()
	else:
		call_deferred("_arm_watchdog")
	_write_state({"mounted": true, "reason": "ok", "patch_version": int(manifest.get("patch_version", 0)),
		"base_apk_version": code, "patch_sha256": got, "files": int(manifest.get("files_count", 0))})
	log_line("PATCHBOOT mounted=1 base=%d patch_version=%d files=%d" % [code, int(manifest.get("patch_version", 0)), int(manifest.get("files_count", 0))])
	print("PATCHBOOT mounted=1 base=%d patch_version=%d files=%d sha256=%s" % [code,
		int(manifest.get("patch_version", 0)), int(manifest.get("files_count", 0)), got])

	# 6. LAS CLASES YA CARGADAS. El motor resolvio los scripts de este build antes del montaje, asi
	#    que el nombre .gd sigue sirviendo el cuerpo viejo aunque el .gdc del pack ya sea el nuevo:
	#    el montaje reemplaza el archivo, no el nombre. Se recarga el .gdc con CACHE_MODE_REPLACE y
	#    se le entrega el nombre con take_over_path. SOLO sobre la lista del parche: sin parche esta
	#    funcion no llega a ejecutarse ni una vez.
	_reload_patched_scripts()


## Releva los scripts que trae el parche: recarga el .gdc y le entrega el nombre .gd.
## Monta las capas guardadas en user://patch/layers, de la version mas vieja a la mas nueva. Un
## archivo que no se puede verificar no se salta: se rechaza el montaje entero, porque saltarse una
## capa deja un arbol mezclado que arranca y hace cosas raras.
func _mount_layers() -> bool:
	layers_mounted.clear()
	var dir_path := patch_dir.path_join("layers")
	if not DirAccess.dir_exists_absolute(dir_path):
		return true
	var dir := DirAccess.open(dir_path)
	if dir == null:
		_refuse("layers_unreadable", "path=%s" % dir_path)
		return false
	var names: Array = []
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.begins_with("layer-") and entry.ends_with(".pck"):
			names.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	names = sort_layer_names(names)
	for name in names:
		var layer_pck := dir_path.path_join(String(name))
		var layer_man := _read_json(layer_pck.trim_suffix(".pck") + ".json")
		if layer_man.is_empty():
			_refuse("layer_manifest_unreadable", "path=%s" % String(name))
			return false
		if int(layer_man.get("base_apk_version", -1)) != build_version_code():
			_refuse("layer_base_mismatch", "path=%s want=%s have=%d" % [String(name), str(layer_man.get("base_apk_version")), build_version_code()])
			return false
		if not _signature_ok_for(layer_man):
			_refuse("layer_signature_invalid", "path=%s" % String(name))
			return false
		var want := str(layer_man.get("patch_sha256", ""))
		if not layer_bytes_match(FileAccess.get_sha256(layer_pck), want):
			_refuse("layer_sha256_mismatch", "path=%s" % String(name))
			return false
		if not ProjectSettings.load_resource_pack(layer_pck, true):
			_refuse("layer_load_false", "path=%s" % String(name))
			return false
		layers_mounted.append(int(layer_man.get("patch_version", 0)))
		log_line("PATCHBOOT layer_mounted=%d path=%s" % [int(layer_man.get("patch_version", 0)), String(name)])
	if not layers_mounted.is_empty():
		print("PATCHBOOT layers_mounted=%d %s" % [layers_mounted.size(), str(layers_mounted)])
	return true


## El numero de version que el nombre de la capa declara: layer-54.pck -> 54.
func _layer_version(file_name: String) -> int:
	return int(String(file_name).trim_prefix("layer-").trim_suffix(".pck"))


## La comparacion de bytes de una capa, en un solo sitio para que la celda pueda afirmarla: un
## manifiesto sin sha256 no vale, y un archivo cuyo hash no es el que el manifiesto nombra tampoco.
static func layer_bytes_match(got: String, want: String) -> bool:
	return want != "" and got == want


## Las capas se montan de la mas vieja a la mas nueva: la ultima en montar gana sobre las demas, y
## la que tiene que ganar es la mas nueva. Una funcion y no un lambda suelto para que la celda pueda
## afirmar el orden sin montar nada.
static func sort_layer_names(names: Array) -> Array:
	var copy: Array = names.duplicate()
	copy.sort_custom(func(a, b):
		return int(String(a).trim_prefix("layer-").get_slice(".", 0)) < int(String(b).trim_prefix("layer-").get_slice(".", 0)))
	return copy


## LA CAPA DE ARRIBA SE PUEDE QUITAR. Con una pila, la vuelta atras es dejar de montar la capa mas
## nueva: se borra current.* y la capa anterior pasa a ser la que manda. Devuelve "" si se hizo, o
## "no_layers" cuando no hay pila y decide el camino de siempre (previous.*).
func drop_top_layer() -> String:
	var layers_dir := patch_dir.path_join("layers")
	var dir := DirAccess.open(layers_dir)
	if dir == null:
		return "no_layers"
	var names: Array = []
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.begins_with("layer-") and entry.ends_with(".pck"):
			names.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	if names.is_empty():
		return "no_layers"
	names = sort_layer_names(names)
	var top := String(names[names.size() - 1])
	var top_pck := layers_dir.path_join(top)
	var top_man := top_pck.trim_suffix(".pck") + ".json"
	if not FileAccess.file_exists(top_man):
		return "no_layers"
	DirAccess.remove_absolute(patch_dir.path_join("current.pck"))
	DirAccess.remove_absolute(patch_dir.path_join("current.json"))
	if DirAccess.rename_absolute(top_pck, patch_dir.path_join("current.pck")) != OK:
		return "layer_rename_failed"
	if DirAccess.rename_absolute(top_man, patch_dir.path_join("current.json")) != OK:
		return "layer_rename_failed"
	log_line("PATCHBOOT top_layer_dropped=%s" % top)
	return ""


## Los archivos que el parche trae, contando las capas: un script que cambio una capa anterior y no
## el parche nuevo sigue siendo el que corre, y su clase ya cargada tambien hay que relevarla.
func _patched_files() -> Array:
	var out: Array = []
	var dir_path := patch_dir.path_join("layers")
	if DirAccess.dir_exists_absolute(dir_path):
		var dir := DirAccess.open(dir_path)
		if dir != null:
			var names: Array = []
			dir.list_dir_begin()
			var entry := dir.get_next()
			while entry != "":
				if not dir.current_is_dir() and entry.begins_with("layer-") and entry.ends_with(".json"):
					names.append(entry)
				entry = dir.get_next()
			dir.list_dir_end()
			names.sort_custom(func(a, b): return _layer_version(String(a)) < _layer_version(String(b)))
			for name in names:
				var layer_man := _read_json(dir_path.path_join(String(name)))
				for f in layer_man.get("files", []):
					out.append(f)
	for f in manifest.get("files", []):
		out.append(f)
	return out


## Un fallo no tumba el arranque: se cuenta y se sigue, porque el juego con el cuerpo viejo sigue
## siendo jugable y el vigilante ya vigila el montaje.
func _reload_patched_scripts() -> int:
	var done := 0
	var failed := 0
	var t0 := Time.get_ticks_msec()
	var pending: Array = []
	for f in _patched_files():
		var entry := ""
		if f is Dictionary:
			entry = String(f.get("path", ""))
		elif f is String:
			entry = String(f)
		if not entry.ends_with(".gdc"):
			continue
		var gdc := "res://" + entry.trim_prefix("res://")
		var gd := gdc.trim_suffix(".gdc") + ".gd"
		var fresh: Script = ResourceLoader.load(gdc, "", ResourceLoader.CACHE_MODE_REPLACE)
		if fresh == null:
			failed += 1
			continue
		fresh.take_over_path(gd)
		done += 1
		pending.append([gd, fresh])
	print("PATCHBOOT scripts_reloaded=%d failed=%d ms=%d" % [done, failed, Time.get_ticks_msec() - t0])
	# Los autoloads no existen todavia en _init: el motor los instancia despues de este nodo. El
	# cambio de script se hace en cuanto hay arbol, que es cuando ya estan.
	if not pending.is_empty():
		if is_inside_tree():
			_rescript_autoloads(pending)
		else:
			call_deferred("_rescript_autoloads", pending)
	return done


## Un autoload ya instanciado se quedo con el script viejo aunque el nombre ya apunte al nuevo.
## MEDIDO 2026-12-19 en 4.7.2: set_script NO vuelve a correr _ready, pero SI reinicializa el estado
## de instancia a los valores por defecto del script nuevo. Un nodo con `var x := 5` y
## `var arr: Array = []` cuyo _ready deja x=7 y arr=[1] queda en x=5 y arr=[] tras el cambio.
## Asi que solo los METODOS viajan: todo dato guardado en variables de instancia se pierde y no se
## vuelve a cargar solo.
## POR ESO un autoload que guarde estado tiene que recargarlo despues del cambio, o no guardarlo.
## CardDB guarda el pool entero en `cards`, lo llena load_db() desde _ready, y hoy lo repone el
## `if CardDB.cards.is_empty(): CardDB.load_db()` de las pantallas del launcher: eso es un accidente
## que funciona, no un diseno. Una pantalla que lea CardDB.cards antes de ese primer guard ve 0 -
## card_list.gd:158,229,263 itera el campo directamente y no tiene guard.
func _rescript_autoloads(pending: Array) -> void:
	if not is_inside_tree():
		return
	var changed := 0
	# En un pack exportado ProjectSettings("autoload") viene vacio, asi que se busca por el script
	# que el nodo ya tiene: es la misma pregunta y no depende de como se empaquete.
	for pair in pending:
		var gd_path := String(pair[0])
		var fresh: Script = pair[1]
		# Nunca re-scriptar el nodo que esta haciendo el cambio: si algun dia un parche trae
		# patch_boot.gdc, este bucle se cambiaria el script a si mismo a mitad de recorrido.
		if gd_path == String(get_script().resource_path):
			continue
		for child in get_tree().root.get_children():
			var current: Script = child.get_script()
			if current == null or String(current.resource_path) != gd_path:
				continue
			child.set_script(fresh)
			changed += 1
			print("PATCHBOOT autoload_rescripted=%s" % String(child.name))
	if changed > 0:
		print("PATCHBOOT autoloads_rescripted=%d" % changed)


## Confirma el arranque en la senal del propio juego, no en un reloj. Medido 2026-12-14: con un
## temporizador de 20 s un arranque lento en un telefono lento se leia como fallo, y uno que se
## colgaba a los 30 s se leia como bueno. Lo que se espera es que la pantalla de arranque termine
## su _ready; eso si es un hecho.
func _arm_watchdog() -> void:
	# EL PRIMER FOTOGRAMA TAMBIEN ES UNA SENAL: si el motor llega a correr un fotograma con el parche
	# montado, el parche no tumbo el arranque - que es la unica pregunta que este vigilante hace. Antes
	# solo valia un nodo cuyo script acabara en launcher.gd / launcher_android.gd / content_setup.gd /
	# android_content_setup.gd, asi que renombrar un archivo, o un arranque que no llegaba a ese nodo,
	# retiraba un parche sano. Se queda tambien el nodo y el temporizador: confirman antes.
	if get_tree() != null:
		get_tree().process_frame.connect(_confirm_first_frame, CONNECT_ONE_SHOT)
	if grace_seconds > 0.0:
		var timer := get_tree().create_timer(grace_seconds, true, false, true)
		timer.timeout.connect(func() -> void: _confirm_boot("timer(%ss)" % str(grace_seconds)))
	get_tree().node_added.connect(_on_node_added)


func _confirm_first_frame() -> void:
	_confirm_boot("first_frame")


func _on_node_added(node: Node) -> void:
	if not mounted:
		return
	var script: Script = node.get_script()
	if script == null:
		return
	var path := str(script.resource_path)
	for screen in BOOT_SCREENS:
		if path.ends_with(screen):
			_confirm_boot(path)
			return


## El flujo de actualizacion se lanza en diferido desde _ready: el arranque no espera a la red ni
## un frame, y el jugador puede saltarlo o seguir jugando mientras baja.
func _begin_update() -> void:
	if not update_enabled:
		return
	if not is_instance_valid(PatchFetch):
		return
	_dialog = load("res://scenes/launcher/update_dialog.gd").new()
	# Un Control nace visible: sin esto el jugador ve un dialogo vacio antes de que haya nada
	# que contar.
	_dialog.visible = false
	_dialog_layer = CanvasLayer.new()
	_dialog_layer.layer = DIALOG_LAYER
	get_tree().root.add_child(_dialog_layer)
	_dialog_layer.add_child.call_deferred(_dialog)
	_dialog.skip_pressed.connect(_on_skip)
	_dialog.revert_requested.connect(_on_revert_requested)
	# ANTES DE BAJAR UN BYTE: el aviso sale con el titular y el tamano en cuanto el manifiesto dice
	# que hay un parche para este build. Antes salia en el primer evento de progreso y solo si el
	# manifiesto traia nota, asi que una descarga rapida o sin nota no se veia nunca.
	PatchFetch.offered.connect(_on_offered)
	PatchFetch.progress.connect(_on_progress)
	PatchFetch.finished.connect(_on_finished)
	# EL RECHAZO DE MONTAJE OCURRE EN _init, cuando no hay arbol, ni viewport, ni pantalla donde
	# escribir: por eso se cuenta aqui, en cuanto existe el aviso. Antes solo quedaba en
	# state.json, que vive en el almacenamiento privado de la app y no se puede leer sin adb.
	_report_mount_refusal()
	# Un parche retirado por el vigilante no se vuelve a bajar en el mismo arranque: el archivo
	# acaba de salir de user://patch, asi que el fetch lo veria como «no instalado» y ofreceria
	# otra vez el mismo parche que tumbo el arranque - y el aviso del retiro se sustituiria por
	# una oferta en el mismo segundo. El ciclo entre arranques sigue abierto y es de la feed:
	# mientras el manifiesto publique ese parche, cada arranque lo baja y el siguiente lo retira.
	if reason == "quarantined_failed_boots":
		return
	PatchFetch.run()


## El jugador pulso la linea de actualizaciones: si hay un parche pendiente se le ensena EL MISMO
## aviso que ya conoce, no uno nuevo que se parezca. Devuelve false cuando no hay parche que ofrecer
## y el aviso del APK es lo que toca.
func show_patch_dialog() -> bool:
	if not is_instance_valid(_dialog) or not PatchFetch.patch_pending():
		return false
	_present_patch(PatchFetch.total_bytes(), PatchFetch.downloaded_bytes())
	return true


## Hay un aviso de parche en pantalla. Lo lee el pie para no apilar la respuesta del APK encima
## de lo que el jugador ya esta leyendo (medido 2026-12-16: una pulsacion durante el manifiesto
## acababa en «estas en la ultima version» dibujado sobre el aviso del parche terminado).
func patch_notice_visible() -> bool:
	return is_instance_valid(_dialog) and _dialog.visible


## El aviso de estado: se abre desde el pie cuando no hay nada que descargar pero si algo que
## deshacer. Devuelve false si no hay ni parche montado ni parche anterior.
func show_patch_state_dialog() -> bool:
	if not is_instance_valid(_dialog):
		return false
	if PatchFetch.patch_pending():
		return show_patch_dialog()
	if not mounted and not previous_available():
		return false
	var current := int(manifest.get("patch_version", 0)) if mounted else 0
	var revert_to := _previous_patch_version()
	var headline := "التحديث رقم %d شغال" % current if current > 0 else "مفيش تحديث منزّل"
	var line := "تقدر ترجع للباتش %d." % revert_to if revert_to > 0 else "مفيش باتش سابق ترجع له."
	_dialog.present_state(headline, line, revert_to)
	_dialog.visible = true
	_dialog_shown = true
	return true


## La version del parche anterior, 0 si no hay o no se puede leer.
func _previous_patch_version() -> int:
	if not previous_available():
		return 0
	var old := _read_json(patch_dir.path_join("previous.json"))
	return int(old.get("patch_version", 0))


func _on_revert_requested() -> void:
	# Con una pila, quitar la capa de arriba es la vuelta atras: deja de montarse la ultima y manda
	# la anterior. Sin capas se queda el camino de siempre (previous.*), que es un paso atras.
	var why := drop_top_layer()
	if why == "no_layers":
		why = revert_last_patch()
	if why == "":
		_dialog.show_revert_result("", "تمام. الباتش %d هيرجع لما اللعبة تقفل وتفتح." % int(_read_json(patch_dir.path_join("current.json")).get("patch_version", 0)))
		_restart_after_revert()
		return
	# Un rechazo nunca se traga: el jugador ve por que no se pudo y el parche que tiene sigue igual.
	_dialog.show_revert_result(why, _revert_reason_line(why))


func _revert_reason_line(why: String) -> String:
	match why:
		"no_previous":
			return "مفيش باتش سابق محفوظ، فمفيش حاجة تتشال."
		"previous_signature_invalid", "previous_sha256_mismatch", "previous_unreadable":
			return "الباتش السابق مش سليم، فسيبته زي ما هو. الباتش الحالي شغال عادي."
		"previous_base_mismatch":
			return "الباتش السابق اتعمل لنسخة تانية من اللعبة، فمينفعش يترجع."
		_:
			return "مقدرتش أشيل الباتش. الباتش الحالي زي ما هو."


## Despues de desinstalar hay que arrancar de nuevo: lo montado no se puede desmontar en caliente.
func _restart_after_revert() -> void:
	if OS.has_feature("android"):
		# Android no deja relanzarse a si mismo; se cierra y el jugador lo abre.
		get_tree().quit()
		return
	var pid := OS.create_process(OS.get_executable_path(), OS.get_cmdline_args())
	if pid > 0:
		get_tree().quit()
	else:
		_dialog.show_revert_result("", "تمام. اقفل اللعبة وافتحها عشان يترجع الباتش.")


func _present_patch(total: int, done: int) -> void:
	var notes := str(PatchFetch.manifest.get("notes", "")).strip_edges()
	var headline := "تحديث جاهز للتنزيل — %s" % UpdateFormat.size(total)
	_dialog.present(headline, notes, total, done)
	_dialog.visible = true
	_dialog_shown = true
	print("PATCHBOOT dialog_shown total=%d done=%d notes=%s" % [total, done, notes])


## Las dos unicas frases que se pueden decir de un rechazo de montaje, y por que solo dos: el
## jugador no puede hacer nada distinto segun el motivo (base de otro build, firma que no cuadra,
## archivo a medias, pck que no carga), y una pantalla de diagnostico no es lo que se le debe.
## «No se ha usado y sigues con lo que tenias» es lo unico cierto en todos ellos.
const MOUNT_REFUSAL_TITLE := "تحديث مش هيتركّب"
const MOUNT_REFUSAL_LINE := "التحديث اللي نزل مش هيشتغل على النسخة دي، واللعبة شغالة على اللي عندها."
const QUARANTINE_TITLE := "تحديث اتشال"
const QUARANTINE_LINE := "التحديث اللي نزل اتشال لأن اللعبة ما فتحتش بيه، وهي شغالة على اللي عندها."


## Una vez por parche y motivo, no en cada arranque: el parche malo se queda en disco hasta que
## llegue otro, asi que repetirlo cada vez seria una queja perpetua por algo que el jugador ya leyo.
func _report_mount_refusal() -> void:
	if reason == "" or reason == "ok":
		return
	var key := "%s:%d" % [reason, int(manifest.get("patch_version", 0))]
	# En su PROPIO archivo y no en state.json: _refuse() reescribe state.json en cada arranque, asi
	# que una marca guardada ahi no sobrevivia a la siguiente negativa y el aviso salia cada vez.
	var mark := patch_dir.path_join("refusal_reported.txt")
	if FileAccess.file_exists(mark) and FileAccess.get_file_as_string(mark).strip_edges() == key:
		return
	var removed := reason == "quarantined_failed_boots"
	_dialog.refuse(QUARANTINE_LINE if removed else MOUNT_REFUSAL_LINE,
		QUARANTINE_TITLE if removed else MOUNT_REFUSAL_TITLE)
	_dialog.visible = true
	_dialog_shown = true
	_refusal_shown = true
	DirAccess.make_dir_recursive_absolute(patch_dir)
	var file := FileAccess.open(mark, FileAccess.WRITE)
	if file != null:
		file.store_string(key)
		file.close()
	print("PATCHBOOT dialog_shown mount_refusal reason=%s key=%s" % [reason, key])


func _on_offered(total: int) -> void:
	# Un parche nuevo sustituye la cara del rechazo: el aviso es uno, y lo que el jugador tiene que
	# decidir ahora es si baja lo que si le sirve.
	if not is_instance_valid(_dialog) or (_dialog_shown and not _refusal_shown):
		return
	_refusal_shown = false
	_present_patch(total, 0)


func _on_progress(done: int, total: int) -> void:
	if not is_instance_valid(_dialog) or not _dialog_shown:
		return
	_dialog.set_progress(done, "جارٍ تنزيل التحديث الموقّع والتحقق منه...")


func _on_skip() -> void:
	# Con la descarga en marcha, "saltar" la cancela. Con la descarga terminada, el mismo boton
	# solo cierra el aviso - el parche ya esta en disco y se monta en el proximo arranque.
	if PatchFetch.state in ["manifest", "downloading", "verifying"]:
		PatchFetch.cancel()
	if is_instance_valid(_dialog):
		_dialog.visible = false


## LA LINEA DEL RECHAZO, y por que solo esta: el jugador no puede hacer nada con
## «base_version_mismatch», y una pantalla de diagnostico no es lo que se le debe. Lo unico cierto
## y accionable es que el parche necesita una app mas nueva que la que tiene.
const REFUSAL_LINE := "فيه تحديث جديد، بس محتاج نسخة أحدث من اللعبة. نزّل النسخة الجديدة من التطبيق."


func _on_finished(ok: bool, reason: String) -> void:
	# NO SE CIERRA SOLO. Un parche de 3 MB puede bajar en dos segundos, y un aviso que aparece y
	# desaparece es un aviso que el jugador no vio: el aviso se queda hasta que lo cierre el.
	var refused := false
	if is_instance_valid(_dialog):
		# UN RECHAZO QUE NO SE DICE ES UN BOTON QUE NO HACE NADA. Si el cliente decidio no ofrecer
		# el parche antes de bajar un byte, el aviso nunca se abrio y finish(false) escribia en un
		# dialogo oculto: el jugador veia exactamente lo mismo que si no hubiera nada. Se abre con
		# una linea, y solo cuando el motivo le importa al jugador (ver PatchFetch.behind_build).
		# ...y solo si el aviso del APK no va a decir lo mismo con un boton: cuando el feed ofrece
		# una version nueva, esa es la accion y una segunda frase detras sobra.
		if not ok and not _dialog_shown and PatchFetch.behind_build and UpdateFeed.state != "available":
			_dialog.refuse(REFUSAL_LINE)
			_dialog.visible = true
			_dialog_shown = true
			refused = true
			print("PATCHBOOT dialog_shown refusal reason=%s" % reason)
		# ...y si lo que hay en pantalla es el rechazo de MONTAJE, finish() no lo pisa en NINGUN
		# sentido: con ok=false diria «التنزيل ما كملش» de una descarga que no empezo, y con
		# ok=true (already_current, que es lo que pasa cuando el parche malo ya esta en disco)
		# diria «خلص التنزيل. هيتفعّل لما تقفل اللعبة وتفتحها تاني» de un parche que no se monta.
		# Medido 2026-12-16 en los dos sentidos.
		if not refused and not _refusal_shown:
			_dialog.finish(ok)
	print("PATCHBOOT update_finished ok=%s reason=%s refused=%s" % [str(ok), reason, str(refused)])


func _confirm_boot(by: String) -> void:
	if not mounted:
		return
	if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	_write_failed_boots(0)
	var state := _read_json(patch_dir.path_join("state.json"))
	state["boot_confirmed"] = true
	state["confirmed_by"] = by
	_write_json(patch_dir.path_join("state.json"), state)
	print("PATCHBOOT boot_confirmed by=%s at_ms=%d" % [by, Time.get_ticks_msec()])
	log_line("PATCHBOOT boot_confirmed by=%s at_ms=%d" % [by, Time.get_ticks_msec()])


## Los mismos bytes que firma tools/patch/make_patch.py: una linea por campo, en este orden. No es
## el JSON: el orden de claves y el formato de los numeros no pueden depender del parser.
func _signing_payload() -> PackedByteArray:
	return _signing_payload_for(manifest)


## El mismo payload para otro manifiesto: la vuelta atras verifica el anterior con esta funcion,
## no con el que esta montado.
func _signing_payload_for(man: Dictionary) -> PackedByteArray:
	var notes := str(man.get("notes", ""))
	var notes_hash := HashingContext.new()
	if notes_hash.start(HashingContext.HASH_SHA256) != OK:
		return PackedByteArray()
	notes_hash.update(notes.to_utf8_buffer())
	var text := "%s\n%d\n%d\n%d\n%d\n%s\n%s\n" % [
		SIGNING_DOMAIN,
		int(man.get("patch_version", 0)),
		int(man.get("base_apk_version", 0)),
		int(man.get("target_apk_version", 0)),
		int(man.get("patch_size_bytes", 0)),
		str(man.get("patch_sha256", "")),
		notes_hash.finish().hex_encode(),
	]
	# v2: un parche delta solo es correcto sobre la version contra la que se construyo, asi que la
	# version instalada y la lista de capas van DENTRO de la firma. Sin ellas, cambiar el destino de
	# un delta no cambia ni un byte firmado. Un manifiesto v1 no lleva base_patch_version y se
	# verifica exactamente como antes: los dos formatos conviven, cada uno con su payload.
	if man.has("base_patch_version"):
		text += "%d\n%d\n" % [int(man.get("base_patch_version", 0)), (man.get("layers", []) as Array).size()]
		for layer in (man.get("layers", []) as Array):
			if not (layer is Dictionary):
				continue
			text += "%d\n%s\n" % [int(layer.get("patch_version", 0)), str(layer.get("patch_sha256", ""))]
	return text.to_utf8_buffer()


func _signature_ok() -> bool:
	return _signature_ok_for(manifest)


## La misma comprobacion para otro manifiesto: la usa la vuelta atras, que tiene que verificar el
## parche anterior con el mismo rigor que el que monta.
func _signature_ok_for(man: Dictionary) -> bool:
	var signature := str(man.get("patch_signature", ""))
	if signature == "":
		return false
	var digest := HashingContext.new()
	if digest.start(HashingContext.HASH_SHA256) != OK:
		return false
	digest.update(_signing_payload_for(man))
	var key := CryptoKey.new()
	if key.load_from_string(PatchPublicKey.PEM, true) != OK:
		push_error("PATCHBOOT public key does not load")
		return false
	var crypto := Crypto.new()
	return crypto.verify(HashingContext.HASH_SHA256, digest.finish(), Marshalls.base64_to_raw(signature), key)


func _refuse(why: String, detail: String) -> void:
	reason = why
	_write_state({"mounted": false, "reason": why, "detail": detail})
	print("PATCHBOOT mounted=0 reason=%s %s" % [why, detail])
	log_line("PATCHBOOT refuse reason=%s %s" % [why, detail])


func _quarantine(why: String) -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var target := patch_dir.path_join("quarantine").path_join(stamp)
	DirAccess.make_dir_recursive_absolute(target)
	for name in ["current.pck", "current.json"]:
		var from := patch_dir.path_join(name)
		if FileAccess.file_exists(from):
			DirAccess.rename_absolute(from, target.path_join(name))
	_write_failed_boots(0)
	_write_json(patch_dir.path_join("quarantine").path_join(stamp + ".json"), {"reason": why, "at": stamp})
	# Lo ultimo retirado, para que el pie lo pueda decir sin leer el historico entero.
	_write_json(patch_dir.path_join("quarantine").path_join("last.json"), {"reason": why, "at": stamp})
	# Y la marca del reintento: el proximo arranque lo vuelve a intentar UNA vez.
	_write_json(patch_dir.path_join("quarantine").path_join("retry.json"), {"dir": stamp, "reason": why})


## Restaura lo ultimo retirado, una sola vez. Si ya hay un reintento escrito, no hace nada: un
## parche que vuelve a caer se queda fuera.
func _retry_quarantined_once() -> void:
	var marker := patch_dir.path_join("quarantine").path_join("retry.json")
	if not FileAccess.file_exists(marker):
		return
	if FileAccess.file_exists(patch_dir.path_join("current.json")):
		return
	var info := _read_json(marker)
	var dir := patch_dir.path_join("quarantine").path_join(str(info.get("dir", "")))
	var restored := 0
	for name in ["current.pck", "current.json"]:
		var src := dir.path_join(name)
		if FileAccess.file_exists(src):
			DirAccess.rename_absolute(src, patch_dir.path_join(name))
			restored += 1
	DirAccess.remove_absolute(marker)
	if restored > 0:
		_write_json(patch_dir.path_join("quarantine").path_join("retried.json"),
			{"dir": str(info.get("dir", "")), "restored": restored})
		print("PATCHBOOT quarantine_retry restored=%d dir=%s" % [restored, str(info.get("dir", ""))])


## Codigo de version del APK que corre. Sale del artefacto (build_info.json, que escribe el build
## dentro del paquete), no de una constante de este archivo: un parche tiene que casar con el
## binario que lo va a montar.
func build_version_code() -> int:
	# UN SOLO LECTOR DEL CAMPO: BuildInfo.version_code() elige el codigo de la plataforma que corre.
	# Antes esto leia `android_version_code` a mano y en un build de PC devolvia 0, asi que el
	# descargador aceptaba el parche y el montador lo rechazaba (medido 2026-12-16).
	return BuildInfo.version_code()


func _failed_boots() -> int:
	var boots := _read_json(patch_dir.path_join("boots.json"))
	return int(boots.get("consecutive_failures", 0))


func _bump_failed_boots() -> void:
	_write_failed_boots(_failed_boots() + 1)


func _write_failed_boots(n: int) -> void:
	_write_json(patch_dir.path_join("boots.json"), {"consecutive_failures": n})


## LO QUE ESTE ARRANQUE MONTO, para que una pantalla lo pueda ensenar. Lee el MISMO state.json
## que escribe _mount(): no es una copia del dato, es el registro del cliente. Un parche montado
## es el unico que cambia el codigo que corre, asi que esto es lo que hay que leer para decir
## que codigo esta en la mano del jugador (el rotulo de BuildInfo solo dice el APK base).
func mounted_patch_version() -> int:
	if not mounted:
		return 0
	var state := _read_json(patch_dir.path_join("state.json"))
	if not bool(state.get("mounted", false)):
		return 0
	return int(state.get("patch_version", 0))


## Linea corta para el pie: "patch 11" cuando hay parche montado, "no patch" cuando no.
## Un parche retirado por el vigilante lo dice aqui: mover el archivo en silencio dejaba al jugador
## con un juego normal y codigo viejo, sin una palabra (medido 18 Dec).
## Hay un parche anterior guardado, asi que se puede desinstalar el ultimo.
func previous_available() -> bool:
	return FileAccess.file_exists(patch_dir.path_join("previous.pck")) and FileAccess.file_exists(patch_dir.path_join("previous.json"))


## Desinstala el ultimo parche: deja el anterior como current.* y el proximo arranque monta ese.
## El anterior se verifica igual que uno nuevo (base, firma, sha256) antes de tocar nada: si no
## pasa, se queda lo que hay. Devuelve "" si fue bien, o el motivo del rechazo.
func revert_last_patch() -> String:
	var prev_pck := patch_dir.path_join("previous.pck")
	var prev_man := patch_dir.path_join("previous.json")
	var cur_pck := patch_dir.path_join("current.pck")
	var cur_man := patch_dir.path_join("current.json")
	if not previous_available():
		return "no_previous"
	var old := _read_json(prev_man)
	if old.is_empty():
		return "previous_unreadable"
	if int(old.get("base_apk_version", -1)) != build_version_code():
		return "previous_base_mismatch"
	if not _signature_ok_for(old):
		return "previous_signature_invalid"
	var want := str(old.get("patch_sha256", ""))
	if want == "" or FileAccess.get_sha256(prev_pck) != want:
		return "previous_sha256_mismatch"
	# Ya esta verificado: se cambian los nombres y el proximo arranque monta el anterior. Lo que
	# esta montado ahora mismo no se puede desmontar en caliente.
	DirAccess.remove_absolute(cur_pck)
	DirAccess.remove_absolute(cur_man)
	if DirAccess.rename_absolute(prev_pck, cur_pck) != OK:
		return "rename_failed"
	if DirAccess.rename_absolute(prev_man, cur_man) != OK:
		return "rename_failed"
	_write_state({"reverted": true, "to_patch_version": int(old.get("patch_version", 0))})
	print("PATCHBOOT reverted to patch_version=%d" % int(old.get("patch_version", 0)))
	return ""


func patch_level_text() -> String:
	var v := mounted_patch_version()
	if v > 0:
		return "patch %d" % v
	if quarantine_active():
		return "no patch (removed)"
	return "no patch"


## Hubo un parche y el vigilante lo retiro: el jugador tiene que poder verlo.
func quarantine_active() -> bool:
	return not _read_json(patch_dir.path_join("quarantine").path_join("last.json")).is_empty()


func quarantine_detail() -> Dictionary:
	return _read_json(patch_dir.path_join("quarantine").path_join("last.json"))


func _write_state(state: Dictionary) -> void:
	state["grace_seconds"] = grace_seconds
	_write_json(patch_dir.path_join("state.json"), state)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_json(path: String, value: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("PATCHBOOT cannot write " + path)
		return
	file.store_string(JSON.stringify(value, "  "))
	file.close()


func _arg(prefix: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.substr(prefix.length())
	return fallback
