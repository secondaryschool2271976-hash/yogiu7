extends CanvasLayer
## The rewarded-ad offer: the screen that asks the player whether to watch a short video for one
## extra spin of the packs wheel (عجلة المجموعات).
##
## It shows Google's TEST ad and says so on the screen ("إعلان تجريبي"), because a build that is
## serving test ads must never look like it is serving real ones. The badge disappears on its own
## the day REWARDED_UNIT_ID stops being Google's demo unit (RewardedAds.is_test_unit()).
##
## Nothing is granted here. The ad's payout arrives at autoload/rewarded_ads.gd, which calls
## core/rewarded_ad_reward.gd; this screen only reports what happened and offers the wheel.

signal closed
## The player asked to go to the packs wheel after earning the spin.
signal wheel_requested

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
const LAYER := 112

var _backdrop := ColorRect.new()
var _panel := PanelContainer.new()
var _title := Label.new()
var _badge := Label.new()
var _status := Label.new()
var _primary := Button.new()
var _close_btn := Button.new()
var _open := false
var _earned := false
var _built := false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()
	if RewardedAds.available():
		if not RewardedAds.ad_loaded.is_connected(_on_ad_loaded):
			RewardedAds.ad_loaded.connect(_on_ad_loaded)
			RewardedAds.ad_failed.connect(_on_ad_failed)
			RewardedAds.ad_shown.connect(_on_ad_shown)
			RewardedAds.ad_dismissed.connect(_on_ad_dismissed)
			RewardedAds.reward_granted.connect(_on_reward_granted)


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	_earned = false
	show()
	_refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	hide()
	closed.emit()


func _build() -> void:
	if _built:
		return
	_built = true
	_backdrop.color = Color(0.012, 0.015, 0.045, 0.82)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(center)
	_panel.theme = DialogTheme.theme()
	_panel.add_theme_stylebox_override("panel", _panel_style())
	_panel.custom_minimum_size = Vector2(430, 0)
	center.add_child(_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	_panel.add_child(content)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_override("font", Assets.ui_font(700))
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	content.add_child(_title)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.add_theme_font_override("font", Assets.ui_font(700))
	_badge.add_theme_font_size_override("font_size", 12)
	_badge.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	content.add_child(_badge)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_override("font", Assets.ui_font(400))
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
	content.add_child(_status)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	content.add_child(buttons)
	for button: Button in [_primary, _close_btn]:
		button.custom_minimum_size = Vector2(150, 44)
		button.theme = DialogTheme.theme()
		button.add_theme_font_override("font", Assets.ui_font(700))
		buttons.add_child(button)
	_primary.pressed.connect(_on_primary)
	_close_btn.pressed.connect(close)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = DialogTheme.BACKGROUND
	style.border_color = DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.55)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	style.anti_aliasing = true
	return style


func _refresh() -> void:
	_title.text = _tr("إعلان مكافأة", "Anuncio con recompensa", "Reward ad")
	_badge.visible = RewardedAds.is_test_unit()
	_badge.text = _tr("إعلان تجريبي - Test Ad", "Anuncio de prueba - Test Ad", "Test Ad - not a real ad")
	_close_btn.text = _tr("إغلاق", "Cerrar", "Close")
	if _earned:
		_status.text = _tr(
			"تم! لك لفة إضافية في عجلة المجموعات.",
			"¡Hecho! Tienes un giro extra en la ruleta de mazos.",
			"Done! You have an extra spin on the packs wheel."
		)
		_primary.text = _tr("اذهب إلى العجلة", "Ir a la ruleta", "Go to the wheel")
		_primary.disabled = false
		return
	if not RewardedAds.available():
		_status.text = _tr(
			"الإعلانات غير متاحة في هذا الإصدار.",
			"Los anuncios no están disponibles en esta versión.",
			"Ads are not available in this build."
		)
		_primary.disabled = true
		_primary.text = _tr("شاهد الإعلان", "Ver anuncio", "Watch ad")
		return
	if not RewardedAdReward.can_grant_today():
		_status.text = _tr(
			"وصلت إلى عدد لفات الإعلانات المسموح به اليوم. تعود غداً.",
			"Ya usaste los giros por anuncio de hoy. Vuelve mañana.",
			"You have used today's ad spins. Come back tomorrow."
		)
		_primary.disabled = true
		_primary.text = _tr("شاهد الإعلان", "Ver anuncio", "Watch ad")
		return
	_primary.text = _tr("شاهد الإعلان", "Ver anuncio", "Watch ad")
	if RewardedAds.is_ready():
		_primary.disabled = false
		_status.text = _tr(
			"شاهد إعلاناً قصيراً واحصل على لفة إضافية لعجلة المجموعات.",
			"Mira un anuncio corto y gana un giro extra en la ruleta de mazos.",
			"Watch a short ad and earn one extra spin of the packs wheel."
		)
	else:
		_primary.disabled = true
		_status.text = _tr("جارٍ تحميل الإعلان…", "Cargando el anuncio…", "Loading the ad…")
		RewardedAds.request_load()


func _on_primary() -> void:
	if _earned:
		close()
		wheel_requested.emit()
		return
	if RewardedAds.show_ad():
		_primary.disabled = true
		_status.text = _tr(
			"أكمل مشاهدة الإعلان لتحصل على اللفة.",
			"Termina el anuncio para recibir el giro.",
			"Finish the ad to get the spin."
		)
	else:
		_status.text = _tr("جارٍ تحميل الإعلان…", "Cargando el anuncio…", "Loading the ad…")
		_primary.disabled = true
		RewardedAds.request_load()


func _on_ad_loaded() -> void:
	if _open and not _earned:
		_refresh()


func _on_ad_failed(message: String) -> void:
	print("rewarded ad: ", message)
	if not _open or _earned:
		return
	_status.text = _tr(
		"تعذّر تحميل الإعلان. جرّب مرة أخرى بعد قليل.",
		"No se pudo cargar el anuncio. Inténtalo más tarde.",
		"The ad could not be loaded. Try again in a moment."
	)
	_primary.disabled = true


func _on_ad_shown() -> void:
	if not _open:
		return
	_status.text = _tr(
		"أكمل مشاهدة الإعلان لتحصل على اللفة.",
		"Termina el anuncio para recibir el giro.",
		"Finish the ad to get the spin."
	)


func _on_ad_dismissed() -> void:
	if not _open or _earned:
		return
	_status.text = _tr(
		"أُغلق الإعلان قبل نهايته، فلا مكافأة هذه المرة.",
		"El anuncio se cerró antes de terminar: sin recompensa esta vez.",
		"The ad was closed early, so there is no reward this time."
	)
	_refresh()


func _on_reward_granted() -> void:
	_earned = true
	if _open:
		_refresh()


func _tr(ar: String, es: String, en: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		return ar
	return es if lang == "s" else en
