extends AcceptDialog
## Ventana de sincronización en la nube (GitHub Gist privado y Google Drive):
## conectar, configurar credenciales, sincronizar partidas/duelos y resolver conflictos.

const DialogTheme = preload("res://scenes/launcher/dialog_theme.gd")
const GITHUB_TOKEN_URL := "https://github.com/settings/tokens/new?scopes=gist&description=PowerOfChaosSaveSync"

var _buttons: Array[Button] = []
var _copied_code := ""
var _tab := "github"
var _editing_google := false

## El cuerpo vive dentro de un area con scroll: la ventana puede ser mas corta que el contenido.
## En una ventana de 1280x591 la vista de conflicto mide 665 de alto y sus dos botones quedaban
## por debajo del borde inferior, donde no llega ni el toque ni el clic (reportado 2026-12-31).
var _scroll := ScrollContainer.new()
var _body := VBoxContainer.new()
var _body_label := Label.new()
## Margen que la ventana deja libre contra el borde de la pantalla, para que quepan el titulo
## y el borde. El alto util del cuerpo es el alto del lienzo menos dos veces esto.
const EDGE := 10
var _box := VBoxContainer.new()
## Ultimo lienzo medido, para recentrar cuando cambia de tamano.
var _canvas := Vector2.ZERO
var _banner := PanelContainer.new()
var _banner_title := Label.new()
var _banner_sub := Label.new()
var _tabs_row := HBoxContainer.new()
var _tab_github := Button.new()
var _tab_google := Button.new()
var _info_card := PanelContainer.new()
var _info_label := Label.new()
var _github_row := HBoxContainer.new()
var _token_edit := LineEdit.new()
var _paste_btn := Button.new()
var _open_token_btn := Button.new()
var _google_box := VBoxContainer.new()
var _gd_id_edit := LineEdit.new()
var _gd_sec_edit := LineEdit.new()
var _status_label := Label.new()


func _ready() -> void:
	title = "Cloud Sync"
	min_size = Vector2i(540, 0)
	dialog_autowrap = true
	_build_controls()
	CloudSync.changed.connect(_refresh)
	custom_action.connect(_action)
	about_to_popup.connect(_on_about_to_popup)
	get_tree().root.size_changed.connect(_on_canvas_resized)


func _build_controls() -> void:
	_box.add_theme_constant_override("separation", 12)

	var banner_style := StyleBoxFlat.new()
	banner_style.bg_color = Color(0.06, 0.10, 0.24, 0.96)
	banner_style.border_color = DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.5)
	banner_style.set_border_width_all(1)
	banner_style.set_corner_radius_all(10)
	banner_style.set_content_margin_all(12)
	_banner.add_theme_stylebox_override("panel", banner_style)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_banner.add_child(bv)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_override("font", Assets.ui_font(700))
	_banner_title.add_theme_font_size_override("font_size", 17)
	_banner_title.add_theme_color_override("font_color", DialogTheme.GOLD)
	bv.add_child(_banner_title)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_sub.add_theme_font_size_override("font_size", 12)
	_banner_sub.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	bv.add_child(_banner_sub)
	_box.add_child(_banner)

	_tabs_row.add_theme_constant_override("separation", 10)
	_tab_github.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_google.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_github.custom_minimum_size = Vector2(0, 38)
	_tab_google.custom_minimum_size = Vector2(0, 38)
	_tab_github.pressed.connect(func() -> void:
		_tab = "github"
		_editing_google = false
		_refresh())
	_tab_google.pressed.connect(func() -> void:
		_tab = "google"
		_refresh())
	_tabs_row.add_child(_tab_github)
	_tabs_row.add_child(_tab_google)
	_box.add_child(_tabs_row)

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.04, 0.055, 0.13, 0.94)
	card_style.border_color = Color(DialogTheme.CYAN, 0.35)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(8)
	card_style.set_content_margin_all(12)
	_info_card.add_theme_stylebox_override("panel", card_style)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_info_card.add_child(_info_label)
	_box.add_child(_info_card)

	_github_row.add_theme_constant_override("separation", 8)
	_token_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_token_edit.secret = true
	_token_edit.placeholder_text = "ghp_... / github_pat_..."
	_token_edit.custom_minimum_size = Vector2(220, 38)
	_style_line_edit(_token_edit)
	_paste_btn.pressed.connect(func() -> void:
		var clip := DisplayServer.clipboard_get().strip_edges()
		if clip != "":
			_token_edit.text = clip)
	_open_token_btn.pressed.connect(func() -> void:
		OS.shell_open(GITHUB_TOKEN_URL))
	_github_row.add_child(_token_edit)
	_github_row.add_child(_paste_btn)
	_github_row.add_child(_open_token_btn)
	_box.add_child(_github_row)

	_google_box.add_theme_constant_override("separation", 8)
	_gd_id_edit.custom_minimum_size = Vector2(0, 36)
	_gd_sec_edit.custom_minimum_size = Vector2(0, 36)
	_gd_sec_edit.secret = true
	_style_line_edit(_gd_id_edit)
	_style_line_edit(_gd_sec_edit)
	_google_box.add_child(_gd_id_edit)
	_google_box.add_child(_gd_sec_edit)
	_box.add_child(_google_box)

	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	_box.add_child(_status_label)

	# El texto de las vistas de estado y la vista de configuracion son excluyentes: comparten el
	# cuerpo, asi que la ventana tiene un solo sitio que encoger y un solo scroll.
	_body.add_theme_constant_override("separation", 0)
	# Un hijo del ScrollContainer solo ocupa el ancho visible si pide expandirse: sin esto el cuerpo
	# se queda con su ancho minimo (1 px de texto ajustado) y la etiqueta envuelve cada palabra.
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Mismo ajuste de linea que usaba la etiqueta propia del AcceptDialog (dialog_autowrap).
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_label.visible = false
	_body.add_child(_body_label)
	_body.add_child(_box)
	# El alto minimo de la etiqueta y de la vista de configuracion depende del ancho (el texto se
	# ajusta), y ninguno de los dos avisa a su contenedor cuando eso cambia: sin este aviso el
	# cuerpo se queda con el alto de un ancho que ya no tiene y la ventana miente.
	_body_label.resized.connect(_on_body_child_resized)
	_box.resized.connect(_on_body_child_resized)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_body)
	# AcceptDialog coloca y dimensiona solo a sus hijos Control directos (_update_child_rects):
	# el area con scroll recibe asi el hueco entre el borde del panel y la fila de botones, y la
	# fila de botones sigue anclada abajo, siempre visible.
	add_child(_scroll)


func _style_line_edit(edit: LineEdit) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.028, 0.036, 0.092, 0.98)
	box.border_color = Color(DialogTheme.CYAN, 0.52)
	box.set_border_width_all(1)
	box.set_corner_radius_all(7)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	edit.add_theme_stylebox_override("normal", box)
	var focus := box.duplicate() as StyleBoxFlat
	focus.border_color = DialogTheme.GOLD
	focus.set_border_width_all(2)
	edit.add_theme_stylebox_override("focus", focus)
	edit.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	edit.add_theme_color_override("font_placeholder_color", Color(0.62, 0.74, 0.90, 0.58))


func _on_about_to_popup() -> void:
	var cfg := CloudSync.google_config_values()
	if _gd_id_edit.text == "" and str(cfg.get("desktop_id", "")) != "":
		_gd_id_edit.text = str(cfg.get("desktop_id", ""))
	if _gd_sec_edit.text == "" and str(cfg.get("desktop_secret", "")) != "":
		_gd_sec_edit.text = str(cfg.get("desktop_secret", ""))
	_refresh()
	# Window::popup() emite about_to_popup ANTES de aplicar el tamano que le paso popup_centered()
	# (window.cpp, popup(): emit_signal, luego set_size(screen_rect.size)), asi que un ajuste hecho
	# aqui se pierde. El ajuste definitivo va diferido, al final del mismo fotograma.
	_fit.call_deferred()


## El texto del cuerpo. No va por dialog_text: esa etiqueta es la que hace crecer la ventana sin
## limite, y es justo lo que dejaba los botones fuera de la pantalla.
func _set_body(text: String) -> void:
	dialog_text = ""
	_body_label.text = text
	_body_label.visible = text != ""
	# Label no avisa a su contenedor cuando su alto minimo cambia al ajustar el texto (solo lo hace
	# si recorta): sin esto el VBox se queda con el alto de la forma anterior y el scroll miente.
	_body_label.update_minimum_size()


func _on_body_child_resized() -> void:
	_body.update_minimum_size()
	if visible:
		_fit.call_deferred()


## Lo que la ventana necesita: el tamano natural de siempre, recortado a lo que cabe en pantalla.
func _want_size() -> Vector2i:
	if not is_inside_tree():
		return size
	var canvas: Vector2 = get_tree().root.get_visible_rect().size
	if canvas.x <= 0.0 or canvas.y <= 0.0:
		return size
	var panel := get_theme_stylebox("panel", "AcceptDialog")
	var h_margins: float = panel.get_margin(SIDE_LEFT) + panel.get_margin(SIDE_RIGHT)
	var v_margins: float = panel.get_margin(SIDE_TOP) + panel.get_margin(SIDE_BOTTOM)
	var bar: Control = get_ok_button().get_parent() as Control
	var bar_size: Vector2 = bar.get_combined_minimum_size()
	var body_w_min: float = _body.get_combined_minimum_size().x
	var want_w: float = minf(maxf(maxf(float(min_size.x), bar_size.x + h_margins), body_w_min + h_margins),
			canvas.x - 2.0 * EDGE)
	# La etiqueta ajusta el texto, asi que su alto depende del ancho que va a tener: se mide a ese
	# ancho, no al que tenia. get_minimum_size() vuelve a dar forma al texto al cambiar el ancho.
	_body_label.size = Vector2(want_w - h_margins, _body_label.size.y)
	_body_label.update_minimum_size()
	var body_h := 0.0
	var shown := 0
	for child in _body.get_children():
		var c := child as Control
		if c == null or not c.visible:
			continue
		body_h += _body_label.get_minimum_size().y if c == _body_label else c.get_combined_minimum_size().y
		shown += 1
	body_h += float(_body.get_theme_constant("separation") * maxi(0, shown - 1))
	var want_h: float = body_h + bar_size.y + float(get_theme_constant("buttons_separation", "AcceptDialog")) + v_margins
	# La ventana dibuja su titulo por ENCIMA de su rect (el borde incrustado tiene margen de
	# expansion): si no se reserva ese alto, la ventana cabe pero el titulo queda fuera de pantalla.
	var border := get_theme_stylebox("embedded_border", "Window")
	var above: float = border.expand_margin_top if border != null else 0.0
	var below: float = border.expand_margin_bottom if border != null else 0.0
	return Vector2i(int(ceil(want_w)), int(ceil(minf(want_h, canvas.y - above - below - 2.0 * EDGE))))


## Ajusta la ventana al contenido sin pasarse nunca del lienzo. Se llama al refrescar y cuando el
## lienzo cambia de tamano (rotar el telefono, redimensionar la ventana en el PC).
func _fit() -> void:
	if not is_inside_tree():
		return
	_canvas = get_tree().root.get_visible_rect().size
	var want := _want_size()
	var before := Vector2i(size)
	if before == want:
		return
	size = want
	# El titulo vive por encima del rect: la ventana nunca se pega al borde de arriba.
	var border := get_theme_stylebox("embedded_border", "Window")
	if border != null:
		position.y = maxi(position.y, int(border.expand_margin_top + EDGE))
	# popup_centered() centro el tamano que pedia el contenido, que puede ser mas alto que la
	# pantalla: al recortarlo se corre media diferencia para seguir centrado en vez de colgar por
	# encima del borde de arriba, donde no se ve el titulo ni se puede arrastrar la ventana.
	position += (before - want) / 2


## Un cambio de lienzo no es un cambio de contenido: la ventana tiene que seguir centrada en el
## lienzo nuevo, no en el punto donde estaba.
func _on_canvas_resized() -> void:
	if not visible:
		return
	var before := _canvas
	_fit()
	if before.x > 0.0 and before.y > 0.0:
		position += Vector2i((_canvas - before) / 2.0)


func _tr(ar: String, es: String, en: String) -> String:
	if Assets.lang == "a":
		return ar
	return es if Assets.lang == "s" else en


func _refresh() -> void:
	for button in _buttons:
		remove_button(button)
		button.queue_free()
	_buttons.clear()
	var spanish := Assets.lang == "s"
	var arabic := Assets.lang == "a"
	title = _tr("التخزين السحابي", "Sincronización en la nube", "Cloud Sync")
	get_ok_button().text = _tr("إغلاق", "Cerrar", "Close")

	if not CloudSync.available():
		_box.visible = false
		_set_body(_tr(
			"التخزين غير متاح للكتابة على هذا الجهاز.",
			"El almacenamiento no está disponible en este dispositivo.",
			"Storage is not writable on this device."))
		_fit()
		return

	if CloudSync.state == "off":
		_show_setup_view()
		_fit()
		return

	_box.visible = false
	var lines := PackedStringArray()
	match CloudSync.state:
		"linking":
			if CloudSync.browser_mode:
				lines.append(_tr(
					"تم فتح المتصفح على صفحة Google: اختر حسابك واسمح بالوصول. ستتحدّث هذه النافذة تلقائياً.",
					"Se abrió tu navegador con la página de Google: elige tu cuenta y permite el acceso. Esta ventana se actualizará sola.",
					"Your browser opened Google's page: choose your account and allow access. This window updates by itself."))
				if CloudSync.verification_url != "":
					_add(_tr("فتح مجدداً", "Abrir de nuevo", "Open again"), "open")
			elif CloudSync.user_code == "" and CloudSync.provider == "google":
				lines.append(_tr("جارٍ الاتصال بـ Google…", "Conectando con Google…", "Contacting Google…"))
			elif CloudSync.user_code == "":
				lines.append(_tr("جارٍ التحقق من حساب GitHub…", "Verificando cuenta de GitHub…", "Verifying GitHub account…"))
			else:
				if _copied_code != CloudSync.user_code:
					_copied_code = CloudSync.user_code
					DisplayServer.clipboard_set(CloudSync.user_code)
				lines.append_array(
					["1. افتح \u200e%s\u200e" % CloudSync.verification_url, "2. أدخل هذا الرمز (تم نسخه):",
					"        %s" % CloudSync.user_code, "3. اختر حسابك واسمح بالوصول. ستتحدّث هذه النافذة تلقائياً."] if arabic else (
					["1. Abre %s" % CloudSync.verification_url, "2. Escribe este código (ya copiado):",
					"        %s" % CloudSync.user_code, "3. Elige tu cuenta y permite el acceso. Esta ventana se actualizará sola."] if spanish
					else ["1. Open %s" % CloudSync.verification_url, "2. Enter this code (already copied):",
					"        %s" % CloudSync.user_code, "3. Choose your account and allow access. This window updates by itself."]))
				_add(_tr("فتح الصفحة", "Abrir página", "Open page"), "open")
			_add(_tr("إلغاء", "Cancelar", "Cancel"), "cancel")
		"conflict":
			lines.append(_tr(
				"تغيّر الحفظ على هذا الجهاز وفي السحابة بشكل منفصل. أيهما تريد الاحتفاظ به؟ تبقى النسخة الأخرى متاحة كنسخة احتياطية.",
				"Esta partida y la de la nube cambiaron por separado. ¿Cuál conservar? La descartada sigue disponible como respaldo.",
				"This save and the cloud save changed separately. Which one to keep? The other stays available as a backup."))
			lines.append("")
			lines.append(_describe(CloudSync.conflict.local, _tr("هذا الجهاز", "Este dispositivo", "This device"), spanish, arabic))
			# Linea en blanco entre los dos bloques: sin ella los dos resumenes se leen como una
			# sola lista de once filas en vez de dos listas de cinco.
			lines.append("")
			lines.append(_describe(CloudSync.conflict.remote, _tr("السحابة", "Nube", "Cloud"), spanish, arabic))
			lines.append("")
			_add(_tr("استخدام حفظ السحابة", "Usar la de la nube", "Use cloud save"), "remote")
			_add(_tr("استخدام حفظ الجهاز", "Usar la de este dispositivo", "Use this device"), "local")
		_:
			var acct := CloudSync.account_label if CloudSync.account_label != "" else ("GitHub Gist" if CloudSync.provider == "github" else "Google Drive")
			var prov_line := _tr("الحساب: \u200e%s\u200e", "Cuenta: %s", "Account: %s") % acct
			match CloudSync.state:
				"syncing":
					lines.append(prov_line)
					lines.append(_tr("جارٍ المزامنة…", "Sincronizando…", "Syncing…"))
				"error":
					lines.append(prov_line)
					lines.append(_tr("خطأ: ", "Error: ", "Error: ") + CloudSync.detail)
				_:
					lines.append(prov_line)
					lines.append(_tr("متصل. آخر مزامنة: \u200e%s\u200e", "Conectado. Última sincronización: %s", "Connected. Last sync: %s")
							% (_date(CloudSync.last_sync) if CloudSync.last_sync > 0 else _tr("أبداً", "nunca", "never")))
					lines.append(_tr(
						"تتم مزامنة البطاقات والمجموعات والمباراة المحفوظة تلقائياً بين الهاتف والكمبيوتر.",
						"Tus cartas, barajas y duelo guardado se sincronizan automáticamente entre móvil y PC.",
						"Cards, decks and saved duels sync automatically between Phone and PC."))
					if CloudSync.detail != "":
						lines.append(CloudSync.detail)
			_add(_tr("مزامنة الآن", "Sincronizar ahora", "Sync now"), "sync")
			_add(_tr("فصل الحساب", "Desconectar", "Disconnect"), "unlink")
	_set_body("\n".join(lines))
	_fit()


func _show_setup_view() -> void:
	_set_body("")
	_box.visible = true
	_banner_title.text = _tr("☁️ بوابة المزامنة السحابية للبطاقات والحفظ", "☁️ Sincronización en la Nube", "☁️ Cloud Save & Trunk Sync")
	_banner_sub.text = _tr(
		"احفظ أوراقك ومجموعاتك وتقدمك واربطها بين الهاتف والكمبيوتر بأمان تام",
		"Sincroniza tus cartas, mazos y progreso entre móvil y PC",
		"Keep your cards, decks, and duel progress synced across Phone & PC"
	)
	_tab_github.text = ("◆ " if _tab == "github" else "") + _tr("مزامنة سريعة (Gist خاص)", "Sincronización Rápida (Gist)", "Quick Sync (Private Gist)")
	_tab_google.text = ("◆ " if _tab == "google" else "") + "Google Drive"
	_paste_btn.text = _tr("📋 لصق", "📋 Pegar", "📋 Paste")
	_open_token_btn.text = _tr("🔑 استخراج الرمز", "🔑 Crear token", "🔑 Get Token")
	_gd_id_edit.placeholder_text = _tr("معرّف عميل Desktop (Client ID)", "Desktop Client ID", "Desktop Client ID")
	_gd_sec_edit.placeholder_text = _tr("الرمز السري للعميل (Client Secret)", "Desktop Client Secret", "Desktop Client Secret")

	if _tab == "github":
		_github_row.visible = true
		_google_box.visible = false
		_info_label.text = _tr(
			"مزامنة فورية للبطاقات والمجموعات والمباراة الجارية بين الهاتف والكمبيوتر عبر حسابك في GitHub (Gist خاص وسري):\n1. اضغط «إنشاء رمز» (صلاحية gist محددة تلقائياً) وانسخ الرمز.\n2. الصقه هنا واضغط «اتصال» — واستخدم نفس الرمز على الجهاز الآخر.",
			"Sincroniza cartas, barajas y duelos entre móvil y PC con un Gist privado de GitHub:\n1. Pulsa «Crear token» (permiso gist) y cópialo.\n2. Pégalo aquí y pulsa «Conectar» (usa el mismo token en el otro dispositivo).",
			"Sync cards, decks and in-progress duels between Phone and PC via a private GitHub Gist:\n1. Tap «Create Token» (gist scope) and copy it.\n2. Paste it here and tap «Connect» (use the same token on your other device).")
		_add(_tr("اتصال ومزامنة", "Conectar y sincronizar", "Connect & Sync"), "link_github")
	else:
		_github_row.visible = false
		if CloudSync.google_available() and not _editing_google:
			_google_box.visible = false
			_info_label.text = _tr(
				"قم بمزامنة البطاقات والمجموعات والمباراة الجارية بين الكمبيوتر وأندرويد عبر Google Drive. لا ترى اللعبة سوى الملفات التي تنشئها.",
				"Sincroniza cartas, barajas y resultados entre PC y Android con tu Google Drive. El juego solo puede ver los archivos que crea él mismo.",
				"Sync cards, decks and saved duels between PC and Android through your Google Drive. The game only sees files it creates.")
			_add(_tr("اتصال بـ Google Drive", "Conectar Google Drive", "Connect Google Drive"), "link")
			_add(_tr("تعديل المفاتيح", "Editar claves", "Edit OAuth Keys"), "edit_google")
		else:
			_google_box.visible = true
			_info_label.text = _tr(
				"يحتاج Google Drive إلى بيانات عميل OAuth (من نوع Desktop App في Google Cloud Console)؛ تُحفظ محلياً في cloud.cfg.\nملاحظة: خيار GitHub يعمل فوراً بدون هذه الخطوات.",
				"Google Drive requiere un cliente OAuth (Desktop App de Google Cloud Console); se guarda localmente en cloud.cfg.\nNota: la pestaña GitHub funciona sin configurar OAuth.",
				"Google Drive requires a Desktop OAuth Client ID and Secret (saved locally to cloud.cfg).\nTip: the GitHub tab works immediately without OAuth setup.")
			_add(_tr("حفظ بيانات Google", "Guardar claves Google", "Save Google Keys"), "save_google")
			if CloudSync.google_available():
				_add(_tr("رجوع", "Volver", "Back"), "cancel_edit_google")

	_status_label.visible = CloudSync.detail != ""
	_status_label.text = CloudSync.detail


func _add(text: String, action: String) -> void:
	_buttons.append(add_button(text, false, action))


func _action(action: StringName) -> void:
	match action:
		"link":
			CloudSync.link()
		"link_github":
			CloudSync.link_github(_token_edit.text)
		"edit_google":
			_editing_google = true
			_refresh()
		"cancel_edit_google":
			_editing_google = false
			_refresh()
		"save_google":
			var did := _gd_id_edit.text.strip_edges()
			var dsec := _gd_sec_edit.text.strip_edges()
			if did == "" or dsec == "":
				_status_label.visible = true
				_status_label.text = _tr("أدخل كلاً من Client ID و Client Secret.", "Introduce Client ID y Client Secret.", "Enter both Client ID and Client Secret.")
				_fit()
				return
			if CloudSync.save_google_config(did, dsec):
				_editing_google = false
				CloudSync.detail = ""
			else:
				CloudSync.detail = _tr("تعذر حفظ الإعدادات.", "No se pudo guardar la configuración.", "Could not save configuration.")
			_refresh()
		"open":
			OS.shell_open(CloudSync.verification_url)
		"cancel":
			CloudSync.cancel_link()
		"sync":
			CloudSync.sync_now(true)
		"unlink":
			CloudSync.unlink()
		"local", "remote":
			CloudSync.resolve_conflict(action)


static func _describe(side: Dictionary, label: String, spanish: bool, arabic := false) -> String:
	# Un campo por linea. En una linea larga el texto arabe reordena los numeros y cada cifra
	# acaba pegada a la etiqueta equivocada; ademas los dos lados quedaban en orden distinto y
	# no se podian comparar de un vistazo, que es justo para lo que esta esta ventana.
	var head := ("\u200e%s\u200e (\u200e%s\u200e, \u200e%s\u200e)" if arabic
			else "%s (%s, %s)") % [label, side.device, _date(side.time)]
	var rows: Array = []
	if arabic:
		rows = ["\u200eالبطاقات: %d" % side.cards, "\u200eبطاقات مختلفة: %d" % side.distinct,
			"\u200eالفوز: %d" % side.wins, "\u200eالخسارة: %d" % side.losses,
			"\u200eديك الأونلاين: %d ورقة" % int(side.get("online_deck", 0))]
	elif spanish:
		rows = ["Cartas: %d" % side.cards, "Distintas: %d" % side.distinct, "Victorias: %d" % side.wins,
			"Derrotas: %d" % side.losses, "Mazo online: %d cartas" % int(side.get("online_deck", 0))]
	else:
		rows = ["Cards: %d" % side.cards, "Distinct: %d" % side.distinct, "Wins: %d" % side.wins,
			"Losses: %d" % side.losses, "Online deck: %d cards" % int(side.get("online_deck", 0))]
	return "\n".join([head] + rows)


static func _date(unix: int) -> String:
	var local = unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Time.get_datetime_string_from_unix_time(local, true).left(16)
