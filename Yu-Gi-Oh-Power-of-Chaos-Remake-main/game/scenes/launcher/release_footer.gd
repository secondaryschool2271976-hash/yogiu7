extends Control
## Small shared footer for the library and the import screen.
## The update line comes from UpdateFeed: a small JSON file on a server that can be edited
## without shipping a new build. There is no second updater.
var _version := Label.new()
var _status := Button.new()
var _github := LinkButton.new()
var _kofi := Button.new()
var _licenses := LinkButton.new()
var _row := Control.new()
var _dialog := ConfirmationDialog.new()
var _review := VBoxContainer.new()
var _update_message := Label.new()
var _noticed_version := ""
var _notices_dialog: AcceptDialog = null
## Las pantallas con la fila de botones de la esquina (selector) suben el pie lo justo para
## que la linea de licencias no quede debajo del boton de actualizaciones.
var bottom_offset := 0.0
## Banda que ocupa el pie desde el borde inferior: la fila de enlaces arriba y el hueco de los
## botones de la esquina debajo. El launcher apila su pila inferior contra este numero, asi que el
## alto se declara aqui una vez y la otra pantalla lo lee; no se copia la constante.
const BAND_HEIGHT := 50.0
const LINK_GAP := 26.0        # separacion horizontal entre enlaces
const LINK_ROW_H := 20.0      # alto de una fila de enlaces
const LINK_ROW_GAP := 4.0     # separacion entre las dos filas, cuando hay dos


## Alto de la banda del pie: una fila de enlaces, o dos cuando a lo ancho no caben. Se calcula
## desde el ancho actual en vez de guardarse, para que la pila que se apila contra esta banda no
## dependa del orden en que corran los dos _layout (el del pie y el del launcher).
func band_height(width: float = 0.0) -> float:
	# El ancho lo pasa quien esta apilando contra esta banda: el launcher lo tiene antes de que
	# este Control entre en el arbol, y preguntar por el viewport ahi imprime un ERROR del motor
	# (get_viewport_rect fuera del arbol) que el build de Android rechaza. Fuera del arbol y sin
	# ancho se reserva la banda alta, que es la decision segura para la pila.
	var ancho: float = width
	if ancho <= 0.0 and is_inside_tree():
		ancho = get_viewport_rect().size.x
	if ancho <= 0.0:
		ancho = size.x
	return BAND_HEIGHT + (LINK_ROW_H + LINK_ROW_GAP if _two_link_rows(ancho) else 0.0)


## Los enlaces que se ven ahora mismo, en el orden en que se leen.
func _link_controls() -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in [_version, _github, _licenses]:
		if c.visible:
			out.append(c)
	return out


## Si los enlaces no caben en UNA fila con ese ancho de pantalla. Los tres juntos miden unos
## 640 px: en un telefono de 360 el primero quedaba cortado por la izquierda y "Licencias" fuera
## por la derecha, o sea que la fila desbordaba en las dos direcciones a la vez.
func _two_link_rows(screen_w: float) -> bool:
	var links := _link_controls()
	if links.size() < 2:
		return false
	var total := LINK_GAP * float(links.size() - 1)
	for c: Control in links:
		total += c.get_combined_minimum_size().x
	return total > maxf(screen_w - 24.0, 120.0)
const Tips = preload("res://scenes/launcher/tooltip_texts.gd")
const DialogTheme = preload("res://scenes/launcher/dialog_theme.gd")


const TELEGRAM_URL := "https://t.me/games2creator"
const KOFI_URL := "https://ko-fi.com/abdo_310"
const Notices = preload("res://scenes/launcher/third_party_notices.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 26)
	_version.hide()
	_row.add_child(_version)
	_row.add_child(_github)
	_row.add_child(_licenses)
	add_child(_row)
	add_child(_kofi)
	add_child(_status)
	add_child(_dialog)
	DialogTheme.apply(_dialog)
	for control in [_version, _status, _github, _kofi, _licenses]:
		control.add_theme_font_override("font", Assets.ui_font(700))
		control.add_theme_font_size_override("font_size", 13)
		control.add_theme_color_override("font_color", Color(0.76, 0.86, 0.96))
	_github.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_style_kofi()
	_style_status()
	_github.pressed.connect(_on_github_pressed)
	_kofi.pressed.connect(_on_kofi_pressed)
	_licenses.pressed.connect(_open_licenses)
	_status.pressed.connect(_on_status_pressed)
	_setup_review()
	_dialog.confirmed.connect(_open_download)
	_dialog.canceled.connect(refresh)
	UpdateFeed.changed.connect(refresh)
	UpdateFeed.download_changed.connect(_download_changed)
	# El parche manda sobre el aviso del APK: cuando el manifiesto ofrece uno, esta sesion ya no
	# ensena el aviso del APK, y cuando el chequeo del parche falla el aviso del APK vuelve a ser
	# lo unico que hay. Las dos cosas pasan por aqui.
	PatchFetch.offered.connect(_on_patch_offered)
	PatchFetch.finished.connect(_on_patch_finished)
	get_viewport().size_changed.connect(_layout)
	refresh()
	UpdateFeed.check_once()


## Un aviso por sesion: si el parche se ofrecio, el del APK no sale aunque el parche acabe de
## montarse y `patch_pending()` vuelva a false.
var _patch_seen := false


func _on_patch_offered(_total: int) -> void:
	# MEDIDO 2026-12-16: con un feed de APK que responde antes que el manifiesto del parche, el
	# aviso del APK ya estaba en pantalla cuando el parche se ofrecio, y se quedaba ENCIMA de la
	# barra - el jugador leia «Update now» para 130 MB mientras bajaba un parche de 6 MB. La
	# prioridad no es solo no abrirlo: es cerrarlo si ya esta abierto.
	_patch_seen = true
	if _dialog.visible:
		_dialog.hide()
	refresh()


func _on_patch_finished(_ok: bool, _why: String) -> void:
	refresh()
	_refresh_status_panel()


## El parche manda: si hay uno ofrecido, bajando o ya visto en esta sesion, el aviso del APK no
## aparece. Y si el chequeo del parche aun no ha dicho nada, tampoco se adelanta.
func _patch_takes_precedence() -> bool:
	if _patch_seen:
		return true
	# MIENTRAS EL PARCHE NO HA DECIDIDO, EL AVISO DEL APK NO SE ADELANTA. Antes solo cubria "idle",
	# y el fetch pasa por "manifest" mientras la peticion esta en vuelo: en esa ventana el feed del
	# APK (que es un archivo pequeno) llegaba primero y abria su aviso. Medido 2026-12-16.
	if PatchFetch.state in ["idle", "manifest"]:
		return PatchBoot.update_enabled
	if PatchFetch.state == "error":
		return false
	return PatchFetch.patch_pending()


func _style_status() -> void:
	# The update line: a flat button, so it reads as a line of text but can be tapped.
	_status.flat = true
	_status.focus_mode = Control.FOCUS_NONE
	_status.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_status.add_theme_font_size_override("font_size", 14)
	_status.custom_minimum_size = Vector2(0, 38)
	_status.clip_text = false
	_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_status.add_theme_color_override("font_hover_color", Color.WHITE)
	_status.add_theme_color_override("font_pressed_color", Color.WHITE)
	_status.hide()


func _style_kofi() -> void:
	# Main-screen support entry: one obvious button, always at the far left edge.
	_kofi.focus_mode = Control.FOCUS_NONE
	_kofi.clip_text = true
	_kofi.add_theme_font_override("font", Assets.ui_font(700))
	_kofi.add_theme_font_size_override("font_size", 14)
	_kofi.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_kofi.add_theme_color_override("font_hover_color", Color.WHITE)
	_kofi.add_theme_color_override("font_pressed_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = DialogTheme.SURFACE_HOVER if state in ["hover", "pressed"] else DialogTheme.SURFACE
		style.border_color = Color(DialogTheme.CYAN, 0.28) if state == "disabled" else (Color(DialogTheme.CYAN, 0.58) if state == "normal" else DialogTheme.GOLD)
		style.draw_center = state != "focus"
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		style.content_margin_left = 6
		style.content_margin_right = 6
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		_kofi.add_theme_stylebox_override(state, style)


func _on_github_pressed() -> void:
	OS.shell_open(TELEGRAM_URL)


func _on_kofi_pressed() -> void:
	OS.shell_open(KOFI_URL)


func _tr(ar: String, es: String, en: String) -> String:
	if Assets.lang == "a":
		return ar
	return es if Assets.lang == "s" else en


## UN CLIENTE MAS VIEJO QUE LA BASE DEL PARCHE NO ESTA AL DIA (2026-12-19). La linea de estado
## leia el feed del APK, no la base del parche: con android_update.json atrasado, un cliente 2.3.7
## leia «أنت على أحدث نسخة» arriba y «محتاج نسخة أحدث من اللعبة» un toque abajo, en el mismo panel.
## Una sola frase para los dos sitios, asi que no pueden contradecirse: no es texto nuevo, es la
## frase que el panel ya dice.
func behind_build_text() -> String:
	return _tr("فيه تحديث جديد، بس محتاج نسخة أحدث من اللعبة.", "Hay una actualización nueva, pero necesita una versión más reciente del juego.", "There is a newer update, but it needs a newer version of the game.")


## The line the player reads. Every state has text: an empty string was the old defect.
func hint() -> String:
	# Un parche pendiente ES una actualizacion, y la linea tiene que decirlo aunque el feed del APK
	# diga que estas al dia: si no, el jugador lee «أنت على أحدث نسخة» y no vuelve a mirar.
	if PatchFetch.patch_pending():
		return _tr("يتوفر تحديث جديد · انقر للتحديث", "Hay una actualización nueva · Pulsa para actualizar", "A new update is available · Press to update")
	# Y una base de parche mas nueva que este build tampoco es "al dia": es el mismo hecho que el
	# panel cuenta, con la misma frase, para que arriba y abajo no digan cosas distintas.
	if PatchFetch.behind_build:
		return behind_build_text()
	match UpdateFeed.state:
		"checking": return _tr("جارٍ التحقق من التحديثات…", "Buscando actualizaciones…", "Checking for updates…")
		"available": return _tr("يتوفر تحديث جديد · انقر للتحديث", "Hay una actualización nueva · Pulsa para actualizar", "A new update is available · Press to update")
		"current": return _tr("أنت على أحدث نسخة", "Estás en la última versión", "You are on the latest version")
		"error": return _tr("تعذر التحقق من التحديث · انقر للمحاولة", "No se pudo comprobar la actualización · Pulsa para reintentar", "Could not check for updates · Press to retry")
	return ""


func refresh() -> void:
	# El rotulo dice el APK base y NADA del parche: 2.1.6 con cualquier parche encima sigue
	# leyendose 2.1.6, asi que ninguna captura decia que codigo corria. El nivel de parche se lee
	# del mismo state.json que escribio el montaje (PatchBoot.mounted_patch_version).
	# UN PARCHE RETIRADO SE DICE AQUI: el vigilante mueve el archivo, y sin esta linea el jugador ve
	# un juego normal con codigo viejo y ninguna pista (medido 18 Dec).
	if PatchBoot.quarantine_active():
		_version.text = "%s · %s" % [BuildInfo.display(), _tr("التحديث اتشال — اللعبة على النسخة الأصلية",
			"la actualizacion se retiro - el juego va con la version original",
			"the update was removed - the game is running the original version")]
	else:
		_version.text = "%s · %s" % [BuildInfo.display(), PatchBoot.patch_level_text()]
	_version.show()
	_version.tooltip_text = _version.text
	_github.text = _tr("📢 قناة التليجرام · t.me/games2creator ↖", "📢 Canal de Telegram · t.me/games2creator ↗", "📢 Telegram Channel · t.me/games2creator ↗")
	_kofi.text = _tr("ادعم المطور", "Apoya al desarrollador", "Support the developer")
	_licenses.text = _tr("التراخيص", "Licencias", "Licenses")
	_github.tooltip_text = TELEGRAM_URL
	_kofi.tooltip_text = KOFI_URL
	_licenses.tooltip_text = Tips.text("licenses", Assets.lang)
	_status.text = hint()
	_status.visible = _status.text != ""
	_status.disabled = UpdateFeed.state == "checking"
	_status.tooltip_text = UpdateFeed.detail
	_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT if UpdateFeed.state == "available" else Color(0.76, 0.86, 0.96))
	# The notice shows once per launch, and only when the feed really reported a newer build.
	if UpdateFeed.state == "available" and not _patch_takes_precedence():
		var version := UpdateFeed.available_version()
		if _noticed_version != version:
			_noticed_version = version
			_show_notice.call_deferred()
	_layout.call_deferred()


func _layout() -> void:
	if not is_inside_tree():
		return
	var screen := get_viewport_rect().size
	var foot := screen.y - bottom_offset
	# Los enlaces, en una fila o en dos, centrados y sin salirse nunca de la pantalla. El mas ancho
	# se queda solo arriba y el resto va debajo, asi que ninguna fila pasa del ancho disponible.
	var links := _link_controls()
	var rows: Array[Array] = []
	if _two_link_rows(screen.x) and links.size() >= 2:
		var widest: Control = links[0]
		for c: Control in links:
			if c.get_combined_minimum_size().x > widest.get_combined_minimum_size().x:
				widest = c
		var rest: Array[Control] = []
		for c: Control in links:
			if c != widest:
				rest.append(c)
		rows.append([widest])
		if not rest.is_empty():
			rows.append(rest)
	elif not links.is_empty():
		rows.append(links)
	# Las filas se colocan DENTRO de _row (que ya esta en foot - banda): sumarle otra vez la banda
	# las mandaba al doble de su altura.
	var row_y := 0.0
	var rows_h := 0.0
	for row: Array in rows:
		var total_w := LINK_GAP * float(row.size() - 1)
		for c: Control in row:
			total_w += c.get_combined_minimum_size().x
		var lx: float = roundf((screen.x - total_w) * 0.5)
		for c: Control in row:
			var w: float = c.get_combined_minimum_size().x
			c.size = Vector2(w, LINK_ROW_H)
			c.position = Vector2(lx, roundf(row_y))
			lx += w + LINK_GAP
		row_y += LINK_ROW_H + LINK_ROW_GAP
		rows_h += LINK_ROW_H + LINK_ROW_GAP
	_row.position = Vector2(0.0, foot - band_height())
	_row.size = Vector2(screen.x, maxf(rows_h - LINK_ROW_GAP, LINK_ROW_H))
	# Far-left, vertically centered side tab. The rotated shape stays in the edge margin,
	# so it does not cover the game logos even on narrow phone screens.
	# La pestana se mide por su etiqueta: con una longitud fija el texto se cortaba a
	# media palabra ("Support the de" en ingles) y no cabia en los idiomas largos.
	var kofi_thin := 30.0
	var kofi_font := _kofi.get_theme_font("font")
	var kofi_fs := _kofi.get_theme_font_size("font_size")
	var kofi_need := 0.0
	# Si el tema no diera fuente o tamano, se queda la longitud de siempre.
	if kofi_font != null and kofi_fs > 0:
		kofi_need = kofi_font.get_string_size(_kofi.text, HORIZONTAL_ALIGNMENT_LEFT, -1, kofi_fs).x + 20.0
	var kofi_min := clampf(screen.x * 0.25, 112.0, 136.0)
	var kofi_long := clampf(maxf(kofi_need, kofi_min), kofi_min, maxf(kofi_min, screen.y - 24.0))
	_kofi.size = Vector2(kofi_long, kofi_thin)
	_kofi.pivot_offset = _kofi.size * 0.5
	_kofi.rotation = -PI * 0.5
	_kofi.position = Vector2(kofi_thin * 0.5, screen.y * 0.5) - _kofi.pivot_offset
	_status.size = _status.get_combined_minimum_size()
	if bottom_offset > 0.0:
		# Con la fila de botones de la esquina: la linea de estado pasa debajo de los enlaces
		# y a la izquierda, para no quedar bajo el boton grande ni bajo el de actualizaciones.
		_status.position = Vector2(140.0, _row.position.y + _row.size.y + 4.0)
	else:
		_status.position = Vector2((screen.x - _status.size.x) / 2.0, foot - 84)


func _on_status_pressed() -> void:
	# ESTA LINEA CONTESTA SIEMPRE. Antes solo abria un aviso si el feed decia "available"; con todo
	# al dia llamaba a check() y no dibujaba NADA (medido 2026-12-15), y una pulsacion durante la
	# comprobacion del arranque no hacia nada. El panel es la respuesta, no otro aviso.
	_show_status_panel()


## The corner medallion and the footer line both land here: una sola respuesta para las dos.
func open_update() -> void:
	_show_status_panel()


## EL PANEL DE ESTADO. Tres o cuatro lineas, una por hecho, y ninguna dice un codigo ni una ruta.
## Se abre con lo que el cliente ya sabe y pide una comprobacion fresca en el mismo gesto; si la
## comprobacion cambia algo, el panel se vuelve a rellenar solo.
func _show_status_panel() -> void:
	_build_status_panel()
	_fill_status_panel()
	var height := 150 + 34 * _status_rows.get_child_count()
	_status_panel.popup_centered(Vector2i(600, height))
	_status_panel.size = Vector2i(600, height)
	if UpdateFeed.state != "checking":
		UpdateFeed.check()


func _build_status_panel() -> void:
	if _status_panel != null:
		return
	_status_panel = AcceptDialog.new()
	_status_panel.title = _tr("حالة التحديث", "Estado de la actualización", "Update status")
	_status_panel.ok_button_text = _tr("تمام", "Vale", "OK")
	_status_panel.dialog_autowrap = true
	_status_rows = VBoxContainer.new()
	_status_rows.add_theme_constant_override("separation", 10)
	_status_rows.custom_minimum_size = Vector2(540, 0)
	_status_panel.add_child(_status_rows)
	DialogTheme.apply(_status_panel)
	_status_panel.confirmed.connect(_on_status_panel_confirmed)
	add_child(_status_panel)
	UpdateFeed.changed.connect(_refresh_status_panel)
	# El panel esta vivo mientras esta abierto: si la descarga avanza o termina mientras el jugador
	# lo mira, las lineas cambian sin que tenga que cerrarlo y volver a pulsar.
	PatchFetch.progress.connect(func(_done: int, _total: int) -> void: _refresh_status_panel())


## El boton del panel no es siempre «تمام»: cuando hay algo que hacer lleva al aviso que ya
## existe, en vez de duplicar aqui la descarga o el enlace.
func _on_status_panel_confirmed() -> void:
	# Con una descarga en marcha el boton solo cierra: el panel no invita a empezar lo que ya esta
	# corriendo, y la linea de arriba ya dice como va.
	if PatchFetch.state in ["downloading", "verifying"]:
		return
	if PatchFetch.patch_pending():
		PatchBoot.show_patch_dialog()
		return
	# Sin nada que descargar pero con un parche anterior guardado, el mismo boton abre la vista de
	# estado, que es donde vive «إلغاء تثبيت الباتش الأخير».
	if PatchBoot.previous_available():
		PatchBoot.show_patch_state_dialog()
		return
	if UpdateFeed.state == "available":
		_show_notice()


func _refresh_status_panel() -> void:
	if _status_panel != null and _status_panel.visible:
		_fill_status_panel()


## Una linea por hecho, en el idioma de la interfaz. El orden es el de la pregunta que hace el
## jugador: que tengo, que esta aplicado, y hay algo esperando.
func _status_facts() -> PackedStringArray:
	var facts := PackedStringArray()
	facts.append(_tr("نسختك الحالية: %s", "Tu versión actual: %s", "Your current version: %s") % BuildInfo.display())
	var mounted_patch := 0
	if PatchBoot.mounted:
		mounted_patch = int(PatchBoot.manifest.get("patch_version", 0))
	# Una linea por hecho, y nunca dos que se contradigan: «no hay nada aplicado» solo se dice
	# cuando no hay nada en marcha ni nada esperando. Medido 2026-12-16: con una descarga en curso
	# el panel afirmaba las dos cosas a la vez y se leia como una pantalla rota.
	var downloading := PatchFetch.state in ["downloading", "verifying"]
	var pending_restart := PatchFetch.state == "ready" and PatchFetch.installed_version > mounted_patch
	if mounted_patch > 0:
		facts.append(_tr("التحديث المنزّل: رقم %d، وشغال دلوقتي.", "Actualización aplicada: la número %d, en uso.",
			"Installed update: number %d, in use.") % mounted_patch)
	elif not downloading and not pending_restart and not PatchFetch.patch_pending():
		facts.append(_tr("مفيش تحديث منزّل زيادة على النسخة دي.", "No hay ninguna actualización aplicada encima de esta versión.",
			"No update is applied on top of this version."))
	if pending_restart:
		facts.append(_tr("التحديث رقم %d نزل خلاص، وهيتفعّل لما تقفل اللعبة وتفتحها تاني.",
			"La actualización %d ya se descargó y se aplicará al cerrar y volver a abrir el juego.",
			"Update %d has downloaded and will apply when you close and reopen the game.") % PatchFetch.installed_version)
	if downloading:
		# Con cero bytes descargados, «0.0 كيلو من 6.0 ميجا» se lee como una pantalla rota: cuando
		# todavia no ha llegado nada se dice solo el tamaño.
		if PatchFetch.downloaded_bytes() <= 0:
			facts.append(_tr("بينزّل التحديث دلوقتي — %s.", "Descargando la actualización — %s.",
				"Downloading the update — %s.") % UpdateFormat.size(PatchFetch.total_bytes()))
		else:
			facts.append(_tr("بينزّل التحديث دلوقتي — %s من %s.", "Descargando la actualización — %s de %s.",
				"Downloading the update — %s of %s.") % [UpdateFormat.size(PatchFetch.downloaded_bytes()), UpdateFormat.size(PatchFetch.total_bytes())])
	elif PatchFetch.patch_pending():
		facts.append(_tr("فيه تحديث جاهز للتنزيل — %s.", "Hay una actualización lista para descargar — %s.",
			"An update is ready to download — %s.") % UpdateFormat.size(PatchFetch.total_bytes()))
	elif PatchFetch.behind_build:
		facts.append(behind_build_text())
	elif PatchFetch.state == "manifest" or UpdateFeed.state == "checking":
		facts.append(_tr("بيدوّر على تحديث دلوقتي…", "Buscando actualizaciones ahora…", "Looking for updates now…"))
	elif PatchFetch.state == "error" and PatchFetch.detail == "manifest_unreachable":
		facts.append(_tr("مش قادر أوصل لسيرفر التحديثات دلوقتي.", "Ahora mismo no se puede llegar al servidor de actualizaciones.",
			"Cannot reach the update server right now."))
	elif UpdateFeed.state == "available":
		facts.append(_tr("فيه نسخة جديدة من التطبيق جاهزة للتنزيل.", "Hay una versión nueva de la aplicación lista para descargar.",
			"A new version of the app is ready to download."))
	else:
		facts.append(_tr("مفيش تحديث جديد مستني.", "No hay ninguna actualización pendiente.", "No update is waiting."))
	return facts


func _fill_status_panel() -> void:
	for child in _status_rows.get_children():
		_status_rows.remove_child(child)
		child.queue_free()
	for line in _status_facts():
		var label := Label.new()
		label.text = line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(540, 0)
		label.add_theme_font_override("font", Assets.ui_font(700))
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.98))
		if Assets.lang == "a":
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			label.layout_direction = Control.LAYOUT_DIRECTION_RTL
		_status_rows.add_child(label)
	var button := _status_panel.get_ok_button()
	if PatchFetch.state in ["downloading", "verifying"]:
		# «تنزيل التحديث» sobre una descarga en curso invita a empezar lo que ya empezo. Se usa la
		# misma palabra que cuando no hay nada que hacer: el estado lo lleva la linea, no el boton.
		button.text = _tr("تمام", "Vale", "OK")
	elif PatchFetch.patch_pending():
		button.text = _tr("تنزيل التحديث", "Descargar la actualización", "Download the update")
	elif UpdateFeed.state == "available":
		button.text = _tr("تحديث الآن", "Actualizar ahora", "Update now")
	else:
		button.text = _tr("تمام", "Vale", "OK")


var _body_scroll: ScrollContainer = null
var _apk_bar: ProgressBar = null
## El panel de estado: la respuesta a una pulsacion. No es otro aviso - es el unico sitio donde el
## jugador puede preguntar «donde estoy» y recibir la verdad, aunque no haya nada que ofrecer.
var _status_panel: AcceptDialog = null
var _status_rows: VBoxContainer = null


func _setup_review() -> void:
	_dialog.wrap_controls = false
	_dialog.dialog_autowrap = true
	_dialog.dialog_hide_on_ok = true
	_dialog.add_child(_review)
	_review.add_theme_constant_override("separation", 10)
	# El cuerpo va dentro de un scroll: las notas pueden ser mas largas que cualquier alto que
	# quepa en pantalla, y sin scroll el texto se sale por debajo y la fila de botones lo tapa.
	_body_scroll = ScrollContainer.new()
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_body_scroll.custom_minimum_size = Vector2(500, 0)
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_review.add_child(_body_scroll)
	_body_scroll.add_child(_update_message)
	_update_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_message.custom_minimum_size = Vector2(492, 0)
	# La barra del aviso del APK. El porcentaje va EN la barra y el texto lleva los bytes: un 40%
	# pelado hacia que 130 MB y 25 KB se vieran iguales.
	_apk_bar = ProgressBar.new()
	_apk_bar.min_value = 0.0
	_apk_bar.max_value = 100.0
	_apk_bar.value = 0.0
	_apk_bar.show_percentage = true
	_apk_bar.custom_minimum_size = Vector2(492, 20)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.12, 0.14, 0.22, 1.0)
	track.set_corner_radius_all(9)
	_apk_bar.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = DialogTheme.GOLD
	fill.set_corner_radius_all(9)
	_apk_bar.add_theme_stylebox_override("fill", fill)
	_apk_bar.visible = false
	_review.add_child(_apk_bar)


## Alto del aviso: se medía 220 fijo y el cuerpo arabe envuelve a cinco lineas, asi que la fila de
## botones se dibujaba encima del texto. Se mide el texto envuelto al ancho real y el alto sale de
## ahi; el suelo es el de antes y el techo el de la pantalla.
func _notice_height(width: int, floor_h: int) -> int:
	var font := _update_message.get_theme_font("font")
	var fs := _update_message.get_theme_font_size("font_size")
	var body := 0.0
	if font != null:
		var align := HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
		body = font.get_multiline_string_size(_update_message.text, align, float(width - 60), fs).y
	var h := int(ceil(body)) + 150
	return clampi(maxi(floor_h, h), floor_h, 560)


func _show_notice() -> void:
	if UpdateFeed.state != "available":
		return
	# La ultima puerta: ningun camino (el chequeo, una pulsacion, el aviso diferido) puede dibujar
	# el APK encima de un parche que este cliente tiene pendiente. El aviso automatico de una sola
	# vez por sesion lo decide refresh() con _patch_takes_precedence(); esta puerta es para las
	# llamadas directas.
	if _patch_takes_precedence() and PatchFetch.patch_pending():
		return
	var version := UpdateFeed.available_version()
	_dialog.title = _tr("يتوفر تحديث جديد", "Hay una actualización nueva", "A new update is available")
	_dialog.dialog_text = ""
	_dialog.get_ok_button().text = _tr("تحديث الآن", "Actualizar ahora", "Update now")
	_dialog.get_cancel_button().text = _tr("لاحقاً", "Más tarde", "Later")
	_dialog.get_cancel_button().show()
	_update_message.text = _tr("سيُفتح رابط تنزيل الإصدار \u200e%s\u200e في المتصفح.", "Se abrirá el enlace de descarga de la versión %s en el navegador.", "The download link for version %s will open in your browser.") % version
	var notes := UpdateFeed.notes().replace("# ", "").replace("- ", "• ")
	if notes.is_empty():
		notes = _tr("الإصدار \u200e%s\u200e جاهز للتنزيل.", "La versión %s está lista para descargar.", "Version %s is ready to download.") % version
	_update_message.text = "%s\n\n%s" % [_tr("الإصدار \u200e%s\u200e جاهز للتنزيل.", "La versión %s está lista para descargar.", "Version %s is ready to download.") % version, notes]
	var notice_h := _notice_height(560, 220)
	_dialog.popup_centered(Vector2i(560, notice_h))
	_dialog.size = Vector2i(560, notice_h)


func _open_download() -> void:
	# Solo el aviso de "hay actualizacion" descarga; los otros avisos solo informan.
	if UpdateFeed.state != "available":
		refresh()
		return
	if UpdateFeed.can_verify():
		# The app downloads and verifies the APK itself, so an interrupted transfer can
		# resume and nothing unverified ever reaches the installer.
		_dialog.get_ok_button().disabled = true
		UpdateFeed.start_download()
		return
	# A feed with no sha256/size cannot be verified: the browser download is the honest
	# fallback, and _download_changed() says so on screen.
	UpdateFeed.open_download()
	refresh()


## Progress and failure lines for the in-app download, on the notice that is already up.
func _download_changed() -> void:
	var ok := _dialog.get_ok_button()
	match UpdateFeed.download_state:
		"downloading":
			ok.disabled = true
			_update_message.text = _tr("جارٍ تنزيل التحديث… %s من %s", "Descargando la actualización… %s de %s", "Downloading the update… %s of %s") % [UpdateFormat.size(UpdateFeed.downloaded), UpdateFormat.size(UpdateFeed.size)]
			if _apk_bar != null:
				_apk_bar.visible = true
				_apk_bar.value = UpdateFeed.download_progress() * 100.0
		"verifying":
			ok.disabled = true
			if _apk_bar != null:
				_apk_bar.visible = false
			_update_message.text = _tr("جارٍ التحقق من الملف…", "Comprobando el archivo…", "Checking the file…")
		"ready":
			ok.disabled = false
			if _apk_bar != null:
				_apk_bar.visible = false
			_update_message.text = _tr("تم التحقق من الملف، وجارٍ فتح المثبّت.", "Archivo comprobado; abriendo el instalador.", "The file is verified; opening the installer.")
		"failed":
			ok.disabled = false
			if _apk_bar != null:
				_apk_bar.visible = false
			_update_message.text = _tr("انقطع التنزيل أو لم يكتمل الملف. اضغط «تحديث الآن» ليُكمل من حيث توقف.", "La descarga se interrumpió o el archivo no está completo. Pulsa «Actualizar ahora» para continuar donde se quedó.", "The download stopped or the file is incomplete. Press \"Update now\" to continue where it stopped.")
		"unverifiable":
			ok.disabled = false
			if _apk_bar != null:
				_apk_bar.visible = false
			_update_message.text = _tr("هذه النسخة لا تحمل بصمة تحقق، فسيُفتح رابط التنزيل في المتصفح.", "Esta versión no trae huella de verificación; se abrirá el enlace en el navegador.", "This release carries no verification fingerprint, so the download link opens in the browser.")


func _open_licenses() -> void:
	_show_notices()


## Las licencias viajan dentro del paquete y se leen aqui: sin navegador, sin red y sin una
## direccion del repositorio que pueda cambiar bajo los pies del jugador.
func _show_notices() -> void:
	if _notices_dialog == null:
		_notices_dialog = AcceptDialog.new()
		_notices_dialog.title = _tr("التراخيص", "Licencias", "Licenses")
		_notices_dialog.ok_button_text = _tr("حسناً", "Vale", "OK")
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(560, 340)
		var body := Label.new()
		body.text = _notices_text()
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override("font_size", 13)
		body.custom_minimum_size = Vector2(534, 0)
		scroll.add_child(body)
		_notices_dialog.add_child(scroll)
		DialogTheme.apply(_notices_dialog)
		add_child(_notices_dialog)
	_notices_dialog.popup_centered(Vector2i(600, 430))


func _notices_text() -> String:
	var text: String = Notices.TEXT.strip_edges()
	if text != "":
		return text
	return _tr("تعذر فتح ملف التراخيص.", "No se pudo abrir el archivo de licencias.", "The notices file could not be opened.")
