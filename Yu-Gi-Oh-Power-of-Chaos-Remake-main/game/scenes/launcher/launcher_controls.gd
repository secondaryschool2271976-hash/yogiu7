extends Node2D
## Botones propios del selector: ajustes y sonido abajo a la izquierda, salir a la derecha.
## Medallones dorados. La
## configuracion: musica, aspecto, FPS y velocidad de simulacion.
## Audio en SaveData; aspecto, FPS y simulacion en LauncherSettings (content.cfg).

signal changed
signal exit_requested
signal update_requested
signal github_repo_requested
var update_available := false
## Lo que el pie reserva abajo (release_footer.bottom_offset). El boton de actualizaciones se
## queda por encima de la fila de enlaces en vez de taparla.
var footer_reserve := 0.0
## Banda que el selector reserva para su dock de primera ejecucion: el boton de
## actualizaciones no baja nunca de su borde superior.
var dock_reserve_top := 0.0
## Si es > 0, la pantalla que manda coloca el boton de actualizaciones en su propia fila con el
## borde de arriba en ese y, pegado a la derecha. Lo usa la pantalla del telefono: en su banda de
## abajo no cabe (entre la fila de logos y el pie quedan 98 px y la pila pide 130), y ahi el boton
## es una accion secundaria que va con el resto del cromo, no en la banda de juego.
var check_top := 0.0
## Apaga el boton del todo. Lo usa la pantalla del telefono por debajo de 480 px de alto: ahi la
## barra mide 62, el titulo dibujado llega a 96 y el subtitulo a 100, y la primera fila del dock
## empieza en 128, asi que no queda ninguna fila libre para el boton. Una accion secundaria que no
## esta se lee mejor que un recuadro encima del titulo.
var check_hidden := false
## True while the online hub (or any of its panels) is showing. The check button is drawn at a fixed
## top band on Android (launcher_android.gd:282, CHECK_TOP = 58) that overlaps the hub's first tab
## row, and this control's _input runs before the hub's, so without this flag a tab press in that
## band also opened the version dialog. The check belongs to the main screen only.
var hub_open := false
## True while the hub's FULL-SCREEN panel is the thing on the canvas (not the login or the edition
## picker, which start below this bar and leave it visible and live). The hub panel is opaque and
## covers the bottom of the screen, so these circles are drawn under it and cannot be seen, but this
## control's _input runs before the hub layer's controls and took the press anyway: measured at the
## phone canvas, a tap on the chat composer's "إرسال" button at (681,1375) is inside the Drive circle
## at (699,1381) r=23, so the press opened the Drive dialog and the send never fired. Inert while the
## hub is up, exactly like the update-check button (hub_open above).
var hub_full := false

const DialogTheme = preload("res://scenes/launcher/dialog_theme.gd")
const _CardBackArt = preload("res://core/card_back_art.gd")
const RADIUS := 23.0
## Boton de texto de actualizaciones, en el grupo de abajo a la derecha.
const CHECK_FONT_SIZE := 16
const CHECK_PAD_X := 16.0
const CHECK_HEIGHT := 34.0
const MARGIN := 18.0
const ICON_SIZE := 21.0
const GOLD := DialogTheme.GOLD
const GOLD_LIGHT := DialogTheme.GOLD_LIGHT
const GOLD_DARK := DialogTheme.GOLD_DARK
const BRONZE := Color(0.18, 0.56, 0.78)
const STONE := DialogTheme.BG_VOID
const OUTLINE := DialogTheme.OUTLINE
const CYAN := DialogTheme.CYAN
const CYAN_SOFT := DialogTheme.CYAN_SOFT
const PANEL_SIZE := Vector2(560, 588)
const PANEL_MARGIN := 12.0      # aire entre el panel y el borde del lienzo cuando no cabe entero
const PANEL_INSET := 4.0        # aire entre las filas y el borde interior del panel
const ROW_TOP := 82.0             # primera fila bajo la cabecera del panel
const ROW_PITCH := 43.0
const CONTROL_X := 240.0          # columna de valores, alineada en todas las filas
const PILL_H := 29.0              # alto del control de una fila
const FOOTER_ROOM := 40.0         # pie del panel bajo la ultima fila: filete y linea de estado
const ROW_AIR := 10.0             # aire minimo entre la ultima fila y el filete del pie
const ROW_GAP := 6.0              # el rectangulo de una fila es este tanto mas bajo que el paso
const KEY_STEP := 0.01            # one percent per key press (ui_left / ui_right)
const SLIDERS := 3                # row 0 = music, row 1 = voices, row 2 = effects; selectors start after them
## Aire extra bajo la fila del modo para su linea de aviso. Medido, no supuesto: a 16 px la fuente
## mide 22 px de alto (ascenso 17, descenso 5; esta nota decia 19, ascenso 15 y descenso 4, y esa
## medida es de otra fuente) y se dibuja centrada 10 px bajo el rectangulo de la fila, asi que su CAJA
## empieza 1 px por encima del borde inferior de la fila y ocupa 21 de los 30 que dejan este valor mas
## ROW_GAP. Es caja, no tinta: en un frame capturado (tests/zz_settings_shot) la tinta del aviso
## empieza justo en el borde (y=182.0) y la del rotulo de la fila termina en y=179.2, asi que en
## pantalla no se tocan. El suelo es ese 21: mas abajo la linea choca con la fila siguiente. El ancho
## a 16 px es 292 arabe, 460 espanol, 374 ingles (medido), contra 476 de panel en un lienzo de 540.
const ASPECT_HINT_PITCH := 24.0
const SLIDER_KEYS := ["slider", "voice_slider", "sfx_slider"]
const OPTION_KEYS := ["aspect", "fps", "speed", "fast_play", "translations", "card_style", "bg_style", "card_back", "dub"]
const Tips = preload("res://scenes/launcher/tooltip_texts.gd")
const TOOLTIP_DELAY := 0.45

# Iconos de linea estilo Feather (viewBox 24), trazo blanco para tintarlos al dibujar.
const SVG_HEAD := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='#ffffff' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'>"
const SVG_SOUND := SVG_HEAD + "<polygon points='11 5 6 9 2 9 2 15 6 15 11 19 11 5'/><path d='M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07'/></svg>"
const SVG_MUTED := SVG_HEAD + "<polygon points='11 5 6 9 2 9 2 15 6 15 11 19 11 5'/><line x1='23' y1='9' x2='17' y2='15'/><line x1='17' y1='9' x2='23' y2='15'/></svg>"
const SVG_GEAR := SVG_HEAD + "<circle cx='12' cy='12' r='3'/><path d='M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z'/></svg>"
const SVG_CLOSE := SVG_HEAD + "<line x1='18' y1='6' x2='6' y2='18'/><line x1='6' y1='6' x2='18' y2='18'/></svg>"
const SVG_EXIT := SVG_HEAD + "<path d='M18.36 6.64a9 9 0 1 1-12.73 0'/><line x1='12' y1='2' x2='12' y2='12'/></svg>"
const SVG_UPDATE := SVG_HEAD + "<path d='M20 7a9 9 0 1 0 1 9'/><polyline points='20 2 20 8 14 8'/></svg>"
const SVG_CLOUD := SVG_HEAD + "<path d='M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z'/><polyline points='10 13 12 11 14 13'/><line x1='12' y1='11' x2='12' y2='16'/></svg>"

## Out of the box the music sits at 70%, the same default Audio.load_saved_volumes() applies, so the
## slider shows what the bus is doing on a fresh install. The slider still reaches 100%.
const DEFAULT_VOLUME := 0.7
var volume := DEFAULT_VOLUME      # music, 0..1
var voice_volume := 1.0           # character voices, 0..1
var sfx_volume := 1.0             # effects: everything that is not music or a voice, 0..1
var _drag_row := -1               # slider being dragged, -1 when none
var muted := false
var pointer_mode := "menu"
var panel_open := false

var _icons := {}             # nombre -> {tex, offset} (offset = centrado optico medido)
var _hover := ""             # "sound", "settings", "close", "slider", "mute"
var _dragging := false
var _focused_row := -1            # -1 = ninguna fila elegida: el panel se abre sin anillo en
                                  # ninguna fila; el primer movimiento de navegacion elige una
var _time := 0.0
var _tip_key := ""
var _tip_point := Vector2.ZERO
var _tip_at := 0.0
var _tip_text := ""
var _tip_paragraph := TextParagraph.new()
var _font: Font = Assets.ui_font(700)
var _reset_dialog := ConfirmationDialog.new()
var _reset_result := AcceptDialog.new()
var _revert_dialog := ConfirmationDialog.new()
var _revert_result := AcceptDialog.new()
var _export_dialog := FileDialog.new()
var _import_dialog := FileDialog.new()
var _ydc_dialog := FileDialog.new()
var _ydc_export_dialog := FileDialog.new()
var _cloud_dialog: AcceptDialog = preload("res://scenes/launcher/cloud_dialog.gd").new()
const SaveStore = preload("res://core/save_store.gd")
var _save_choice := "reset"  # fila Partida: "reset" o "pack" (Importar .pck, solo Android)
var _backup_choice := "export"


func _ready() -> void:
	z_index = 10
	add_child(_reset_dialog)
	add_child(_reset_result)
	_reset_dialog.confirmed.connect(_confirm_reset)
	add_child(_revert_dialog)
	add_child(_revert_result)
	_revert_dialog.confirmed.connect(_confirm_revert)
	_revert_result.ok_button_text = "OK"
	_export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_dialog.use_native_dialog = true
	_export_dialog.current_file = "system.json"
	_export_dialog.filters = PackedStringArray(["*.json;Save JSON;application/json"])
	_export_dialog.file_selected.connect(_on_export_save)
	add_child(_export_dialog)
	_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_dialog.use_native_dialog = true
	_import_dialog.filters = PackedStringArray(["*.json;Save JSON;application/json", "*.zip;Private card art;application/zip", "*.*;All files;*/*"])
	_import_dialog.file_selected.connect(_on_import_save)
	add_child(_import_dialog)
	_ydc_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_ydc_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_ydc_dialog.use_native_dialog = true
	_ydc_dialog.filters = PackedStringArray(["*.ydc,*.YDC;YDC Deck File;application/octet-stream", "*.*;All files;*/*"])
	_ydc_dialog.file_selected.connect(_on_import_ydc)
	add_child(_ydc_dialog)
	_ydc_export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_ydc_export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_ydc_export_dialog.use_native_dialog = true
	_ydc_export_dialog.current_file = "Deck.ydc"
	_ydc_export_dialog.filters = PackedStringArray(["*.ydc;YDC Deck File;application/octet-stream"])
	_ydc_export_dialog.file_selected.connect(_on_export_ydc)
	add_child(_ydc_export_dialog)
	add_child(_cloud_dialog)
	DialogTheme.apply(_reset_dialog, true)
	DialogTheme.apply(_reset_result)
	DialogTheme.apply(_revert_dialog, true)
	DialogTheme.apply(_revert_result)
	DialogTheme.apply(_cloud_dialog)
	_reset_result.ok_button_text = "OK"
	CloudSync.changed.connect(_cloud_changed)
	get_window().mouse_exited.connect(_clear_tooltip)
	get_viewport().size_changed.connect(_clear_tooltip)
	# Los iconos se rasterizan grandes y se dibujan reducidos: con mipmaps no se ven dentados.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var saved: Dictionary = SaveData.data.get("launcher", {})
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	volume = clampf(float(config.get_value("launcher", "music_volume", saved.get("music_volume", DEFAULT_VOLUME))), 0.0, 1.0)
	voice_volume = clampf(float(config.get_value("launcher", "voice_volume", saved.get("voice_volume", 1.0))), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("launcher", "sfx_volume", saved.get("sfx_volume", 1.0))), 0.0, 1.0)
	Audio.set_music_percent(roundi(volume * 100.0))
	Audio.set_voice_percent(roundi(voice_volume * 100.0))
	Audio.set_sfx_percent(roundi(sfx_volume * 100.0))
	muted = bool(config.get_value("launcher", "music_muted", saved.get("music_muted", false)))
	pointer_mode = "menu"
	for pair in [["sound", SVG_SOUND], ["muted", SVG_MUTED], ["gear", SVG_GEAR],
			["close", SVG_CLOSE], ["exit", SVG_EXIT], ["update", SVG_UPDATE], ["cloud", SVG_CLOUD]]:
		_icons[pair[0]] = _rasterize(pair[1])
	_icons["reimport"] = _rasterize(SVG_UPDATE.replace("stroke-width='2'", "stroke-width='3.4'"))


## Volumen efectivo de la musica (0..1).
func level() -> float:
	return 0.0 if muted else Audio.percent_to_amplitude(roundi(volume * 100.0))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


# --- geometria -----------------------------------------------------------------------------

## Pantalla visible: el selector se estira al ancho del monitor (aspecto EXPAND), asi que los
## botones van a las esquinas reales y el panel al centro real.
func _screen() -> Vector2:
	# Called from _layout during _ready, which can run before this node is in the tree: get_viewport_rect()
	# outside the tree prints an engine ERROR on every launch and returns Rect2(), so the corners would be
	# placed from zero. The fallback is the project's own configured viewport size and not a guess, and
	# launcher.gd connects the viewport's size_changed to _layout, so a real size replaces it as soon as there
	# is one. It returns a Vector2 on purpose: an earlier attempt returned a Control's `size` here and the
	# Android build rejected the parse.
	if not is_inside_tree():
		return Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 800)),
			float(ProjectSettings.get_setting("display/window/size/viewport_height", 600)))
	return get_viewport_rect().size


func _sound_center() -> Vector2:
	return _settings_center() + Vector2(RADIUS * 2.0 + 14.0, 0)


func _exit_center() -> Vector2:
	return Vector2(_screen().x - MARGIN - RADIUS, _screen().y - MARGIN - RADIUS)


## Google Drive: medallon propio junto al de salir (antes en el panel de ajustes).
func _cloud_center() -> Vector2:
	return _exit_center() - Vector2(RADIUS * 2.0 + 14.0, 0)


## Etiqueta del boton en el idioma del menu.
func _check_label() -> String:
	return _tr("التحقق من وجود تحديثات", "Buscar actualizaciones", "Check for updates")


## Caja del boton: encima del icono de sincronizacion, alineada al borde derecho del grupo.
## El ancho sale del texto medido, asi que la etiqueta nunca se recorta.
func _check_rect() -> Rect2:
	if check_hidden or hub_open:
		return Rect2()
	var label_w := _font.get_string_size(_check_label(), HORIZONTAL_ALIGNMENT_LEFT, -1, CHECK_FONT_SIZE).x
	var width := label_w + CHECK_PAD_X * 2.0
	var right := _exit_center().x + RADIUS
	if check_top > 0.0:
		return Rect2(Vector2(right - width, check_top), Vector2(width, CHECK_HEIGHT))
	var bottom := _cloud_center().y - RADIUS - 8.0
	# El pie sube bottom_offset y su fila de enlaces ocupa 50 px sobre eso: a 800x600 la fila
	# llega hasta la derecha y el boton la tapaba ("حقوق النشر" quedaba medio detras). El boton
	# no baja nunca del borde superior de esa fila.
	if footer_reserve > 0.0:
		bottom = minf(bottom, _screen().y - footer_reserve - 50.0 - 6.0)
	if dock_reserve_top > 0.0:
		bottom = minf(bottom, dock_reserve_top - 8.0)
	return Rect2(Vector2(right - width, bottom - CHECK_HEIGHT), Vector2(width, CHECK_HEIGHT))


## Mismo lenguaje que los botones del menu; dorado cuando el actualizador sabe de una version nueva.
func _draw_check_updates() -> void:
	if check_hidden or hub_open or panel_open or _dialog_visible():
		return
	var box := _check_rect()
	var hot := _hover == "update"
	var fill := DialogTheme.SURFACE_HOVER if hot else DialogTheme.SURFACE
	var border := GOLD if (hot or update_available) else Color(CYAN, 0.52)
	_round_rect(box, fill, 8, border)
	var label := _check_label()
	var baseline := Vector2(box.position.x, box.get_center().y + _baseline(CHECK_FONT_SIZE))
	draw_string_outline(_font, baseline, label, HORIZONTAL_ALIGNMENT_CENTER, box.size.x,
			CHECK_FONT_SIZE, 4, Color(0, 0, 0, 0.7))
	draw_string(_font, baseline, label, HORIZONTAL_ALIGNMENT_CENTER, box.size.x,
			CHECK_FONT_SIZE, GOLD_LIGHT)


func _settings_center() -> Vector2:
	return Vector2(MARGIN + RADIUS, _screen().y - MARGIN - RADIUS)


## Alto del panel segun su contenido: una fila menos que antes (el codigo de carta se canjea desde
## el boton de la pantalla principal), mas la fila de revertir cuando existe copia, mas la linea de
## aviso del modo. El pie (separador y nota de traducciones) cuelga del borde inferior del panel, asi
## que al crecer el panel el pie baja con el y no puede chocar con la ultima fila.
func _panel_content_height() -> float:
	return _row_top() + float(_last_row()) * _base_pitch() + (_base_pitch() - ROW_GAP) \
			+ ASPECT_HINT_PITCH + _panel_air() + FOOTER_ROOM


## Aire entre la ultima fila y el pie. Sale del paso de fila (19 con 31, 18 con 30), que es lo que el
## panel ya media: los dos numeros fijos que habia aqui (560 y 549) escondian el pie y el relleno
## dentro del alto como si fueran filas.
func _panel_air() -> float:
	return _base_pitch() - 12.0


## Alto maximo que cabe en el lienzo; si el contenido lo supera, solo entonces se aprieta el paso de fila.
func _panel_max_height() -> float:
	return _screen().y - 4.0


## Ancho del panel: su tamano nominal, salvo que el lienzo sea mas estrecho, y entonces el ancho del
## lienzo menos un margen por lado. Con 560 fijos sobre un lienzo de 548 el marco se salia por los dos
## bordes y el panel parecia correr de canto a canto sin marco; el marco es lo que lo separa del fondo.
func _panel_rect() -> Rect2:
	var width := minf(PANEL_SIZE.x, _screen().x - PANEL_MARGIN * 2.0)
	var panel_size := Vector2(width, minf(_panel_content_height(), _panel_max_height()))
	return Rect2((_screen() - panel_size) / 2.0, panel_size)


func _row_top() -> float:
	return 58.0 if _mobile_controls() else 62.0


## Paso de fila con el que se dibuja el panel cuando cabe entero.
func _base_pitch() -> float:
	return 30.0 if _mobile_controls() else 31.0


## Paso de fila. `over` se mide contra el alto que el panel acaba teniendo y contra las filas que se
## dibujan, no contra el contenido nominal: el nominal cuenta el pie y el relleno como si fueran
## filas, asi que en un lienzo de 600 de alto apretaba el paso sin que hiciera falta. El pie se ancla
## al borde del panel, de modo que cuando el lienzo lo recorta sube hasta tocar la ultima fila; por
## eso se descuenta ROW_AIR antes de repartir el sobrante entre las filas.
func _row_pitch() -> float:
	var base := _base_pitch()
	var room := minf(_panel_content_height(), _panel_max_height()) - FOOTER_ROOM
	var over := _rows_bottom_at_base() + ROW_AIR - room
	if over <= 0.0:
		return base
	return base - over / float(_last_row() + 1)


## Borde inferior de la ultima fila si el paso fuera el base.
func _rows_bottom_at_base() -> float:
	return _row_top() + float(_last_row()) * _base_pitch() + ASPECT_HINT_PITCH + (_base_pitch() - ROW_GAP)


## Primer movimiento de navegacion: elige la primera fila (abajo) o la ultima (arriba). A partir de
## ahi envuelve como siempre.
func _step_focus(step: int) -> void:
	if _focused_row < 0:
		_focused_row = 0 if step > 0 else _last_row()
	else:
		_focused_row = wrapi(_focused_row + step, 0, _last_row() + 1)


## Anillo de la fila elegida: el dibujo y la celda de prueba preguntan lo mismo, para que la celda no
## pueda pasar mirando otra cosa que lo que se pinta.
func _row_ringed(row: int) -> bool:
	return _focused_row == row


func _mobile_controls() -> bool:
	return OS.has_feature("mobile") or Paths.cmdline_value("mobile-controls") == "true"


func _mode_rect(mode: String) -> Rect2:
	return _control_rect(OPTION_KEYS.size() + SLIDERS) if mode == "menu" else Rect2()


func _reset_row() -> int:
	return (OPTION_KEYS.size() + SLIDERS + 1) if _mobile_controls() else (OPTION_KEYS.size() + SLIDERS)


func _backup_row() -> int:
	return _reset_row() + 1


## Fila Diagnostico: copia al portapapeles el informe de core/diagnostics_report.gd. Va JUSTO debajo
## de Respaldo y no al final de la lista, porque una fila que hay que buscar es una fila que no se
## encuentra: en Android el marcador y el log viven en la carpeta privada de la app, que ningun gestor
## de archivos abre, asi que esta fila es la unica via por la que el texto sale del telefono.
func _diag_row() -> int:
	return _backup_row() + 1


## La fila de revertir solo existe si hay copia de la coleccion anterior al codigo de
## desbloqueo. El codigo de carta ya no tiene fila: se canjea desde el boton de la pantalla
## principal, que abre el mismo dialogo.
func _has_revert_row() -> bool:
	return SaveData.has_unlock_snapshot()


func _revert_row() -> int:
	return _diag_row() + 1


## Ultima fila que el panel dibuja hoy: la navegacion y el paso de fila terminan aqui.
func _last_row() -> int:
	return _revert_row() if _has_revert_row() else _diag_row()


func _repo_row() -> int:
	return _last_row() + 1


## Fila Revertir: el control ocupa toda la columna de valores, la misma forma que la fila Reset de
## arriba, asi que la fila se lee como rotulo a la izquierda y un solo objeto a la derecha.
##
## 1.4.1 dibujaba aqui una pastilla del 42% del ancho (suelo 120 px) con la etiqueta centrada y sin
## recorte. Cabia la etiqueta arabe (107 px en 119) y no cabia la espanola (134) ni la inglesa (147):
## las palabras se salian por los dos extremos redondeados y la pastilla desaparecia detras de ellas,
## con lo que la fila se leia como una sola linea de texto. Un porcentaje que hoy encaja hay que
## reajustarlo el dia que entre otra lengua; el ancho de la columna no.
##
## Caja del boton Revertir. Vacia cuando la fila no existe: la fila solo se dibuja si hay una
## instantanea de desbloqueo, y una caja valida sin fila es justo la que acaba en un dibujo fantasma
## el dia que alguien recorra las filas en vez de preguntar por _has_revert_row().
func _revert_rect() -> Rect2:
	if not _has_revert_row():
		return Rect2()
	return _control_rect(_revert_row())


## Recursos por paquete .pck: Importar .pck sustituye el paquete (p. ej. para añadir Kaiba).
func _pack_available() -> bool:
	return FileAccess.file_exists(Paths.user_content_pack_path())


## Fila Partida: reiniciar; en Android con recursos, a la derecha Importar .pck.
func _save_rect(choice: String) -> Rect2:
	var box := _control_rect(_reset_row())
	if not _pack_available():
		return box if choice == "reset" else Rect2()
	var width := (box.size.x - 8.0) / 2.0
	return Rect2(box.position + Vector2(width + 8.0 if choice == "pack" else 0.0, 0), Vector2(width, box.size.y))


## Fila Respaldo: Export .json / Import .json / Import .ydc / Export .ydc para transferir cartas, progreso y mazos.
func _backup_rect(choice: String) -> Rect2:
	var box := _control_rect(_backup_row())
	var gap := 5.0
	var width := (box.size.x - gap * 3.0) / 4.0
	var idx := 0
	if choice == "import_save":
		idx = 1
	elif choice == "import_ydc":
		idx = 2
	elif choice == "export_ydc":
		idx = 3
	return Rect2(box.position + Vector2((width + gap) * float(idx), 0), Vector2(width, box.size.y))


## Fila Diagnostico: una sola pastilla a lo ancho de la columna de valores, la misma forma que la
## fila Respaldo de arriba.
func _diag_rect() -> Rect2:
	return _control_rect(_diag_row())


## Que dice la fila despues de pulsarla. Vive hasta que el panel se cierra: sin temporizador no hay
## nada que pueda quedar a medias, y el jugador ve la confirmacion mientras sigue en el panel.
var _diag_status := ""


## Copia el informe al portapapeles y NO cierra el panel. Ningun camino de aqui puede sacar al
## jugador de la pantalla de ajustes: si el portapapeles no esta, lo dice en la misma fila y se queda
## donde estaba. Un diagnostico que rompe el menu es peor que no tener diagnostico.
func _copy_diagnostics() -> void:
	_diag_status = ""
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		_diag_status = _tr("الحافظة غير متاحة", "Portapapeles no disponible", "Clipboard unavailable")
		queue_redraw()
		return
	var text := ""
	var report = load("res://core/diagnostics_report.gd")
	if report != null:
		text = str(report.build("android" if OS.has_feature("android") else str(OS.get_name())))
	if text.strip_edges() == "":
		_diag_status = _tr("التقرير فاضي", "Informe vacio", "Report empty")
		queue_redraw()
		return
	DisplayServer.clipboard_set(text)
	_diag_status = _tr("اتنسخ %d حرف", "Copiado %d car.", "Copied %d chars") % text.length()
	queue_redraw()


func _close_center() -> Vector2:
	var r := _panel_rect()
	return Vector2(r.end.x - 34, r.position.y + 36)


## Fila completa del panel: 0 = musica, 1..5 = selectores.
## El marco va fuera del panel y el relleno dentro, asi que el relleno es lo que se aprieta cuando el
## lienzo es estrecho: 18/14 px de relleno dejaban la columna de valores en 268 px sobre un lienzo de
## 548 y el valor mas largo del panel ("Modern (Arab Duelists)") tocaba sus chevrones. Con 4 px la
## columna vuelve a 292 sin mover el marco ni la columna de rotulos, que en espanol ya va justa.
## El rectangulo de la fila es mas bajo que el paso (ROW_GAP), y la pastilla de 29 es mas alta que el,
## asi que sobresale media diferencia por arriba y por abajo: por eso el aire del pie se mide desde la
## pastilla y no desde el rectangulo.
func _row_rect(row: int) -> Rect2:
	var r := _panel_rect()
	var pitch := _row_pitch()
	var extra := ASPECT_HINT_PITCH if row > SLIDERS else 0.0
	return Rect2(r.position.x + PANEL_INSET, r.position.y + _row_top() + row * pitch + extra,
			r.size.x - PANEL_INSET * 2.0, pitch - ROW_GAP)


## Caja de valor de una fila, con la misma columna y anchura para musica y selectores.
func _control_rect(row: int) -> Rect2:
	var line := _row_rect(row)
	var x := _panel_rect().position.x + _control_x()
	# El alto se capa al paso: si el paso baja de 29 dos pastillas seguidas se solapan (28.875 en el
	# movil a 540 daba -0.125). A paso base devuelve 29 y no cambia nada.
	var h := minf(PILL_H, _row_pitch() - 1.0)
	return Rect2(x, line.get_center().y - h / 2.0, line.end.x - PANEL_INSET - x, h)


func _slider_rect(row := 0) -> Rect2:
	var box := _control_rect(row)
	return Rect2(box.position.x + 14, box.get_center().y - 4, box.size.x - 86, 8)


func _option_rect(row: int) -> Rect2:
	return _control_rect(row + SLIDERS)


func _hit(pos: Vector2) -> String:
	if panel_open:
		if _has_revert_row() and _revert_rect().has_point(pos):
			return "revert_unlock"
		for choice in ["export_save", "import_save", "import_ydc", "export_ydc"]:
			if _backup_rect(choice).has_point(pos):
				return choice
		if _diag_rect().has_point(pos):
			return "diagnostics"
		for choice in ["reset", "pack"]:
			if _save_rect(choice).has_point(pos):
				return choice
		if _mobile_controls() and _mode_rect("menu").has_point(pos):
			return "menu"
		if pos.distance_to(_close_center()) <= 16:
			return "close"
		if _slider_rect().grow_individual(8, 12, 8, 12).has_point(pos):
			return "slider"
		if _slider_rect(1).grow_individual(8, 12, 8, 12).has_point(pos):
			return "voice_slider"
		if _slider_rect(2).grow_individual(8, 12, 8, 12).has_point(pos):
			return "sfx_slider"
		for row in OPTION_KEYS.size():
			if _option_rect(row).has_point(pos):
				return OPTION_KEYS[row]
		return "panel" if _panel_rect().has_point(pos) else "outside"
	if hub_full:
		return ""
	if pos.distance_to(_sound_center()) <= RADIUS:
		return "sound"
	if pos.distance_to(_settings_center()) <= RADIUS:
		return "settings"
	if pos.distance_to(_exit_center()) <= RADIUS:
		return "exit"
	if pos.distance_to(_cloud_center()) <= RADIUS:
		return "cloud"
	if _check_rect().has_point(pos):
		return "update"
	return ""


# --- entrada -------------------------------------------------------------------------------

## _input: va antes que el _unhandled_input del selector, que asi no mueve la seleccion
## ni abre un juego mientras se usan estos botones o el panel.
func _input(event: InputEvent) -> void:
	if _dialog_visible():
		_clear_tooltip()
		return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch:
		_clear_tooltip()
	var local_pos := Vector2.ZERO
	if event is InputEventMouse:
		local_pos = get_global_transform_with_canvas().affine_inverse() * event.position
	if event is InputEventMouseMotion:
		_hover = _hit(local_pos)
		if event.device != InputEvent.DEVICE_ID_EMULATION and not _dragging and event.button_mask == 0:
			_track_tooltip(local_pos)
		else:
			_clear_tooltip()
		if _dragging:
			_set_volume_from(local_pos.x, _drag_row)
		if panel_open or _hover != "":
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if _dragging:
				_dragging = false
				_save()
			if panel_open:
				get_viewport().set_input_as_handled()
			return
		match _hit(local_pos):
			"sound":
				_toggle_mute()
			"settings":
				_open_panel(true)
			"exit":
				exit_requested.emit()
			"update":
				update_requested.emit()
			"reset":
				_focused_row = _reset_row()
				_save_choice = "reset"
				_request_reset()
			"cloud":
				_cloud_dialog.popup_centered()
			"pack":
				_focused_row = _reset_row()
				_save_choice = "pack"
				_import_pack()
			"export_save":
				_focused_row = _backup_row()
				_backup_choice = "export"
				_request_export_save()
			"import_save":
				_focused_row = _backup_row()
				_backup_choice = "import"
				_request_import_save()
			"import_ydc":
				_focused_row = _backup_row()
				_backup_choice = "ydc"
				open_ydc_import()
			"export_ydc":
				_focused_row = _backup_row()
				_backup_choice = "export_ydc"
				open_ydc_export()
			"diagnostics":
				_focused_row = _diag_row()
				_copy_diagnostics()
			"revert_unlock":
				_focused_row = _revert_row()
				_request_revert()
			"menu":
				pointer_mode = "menu"
				_focused_row = OPTION_KEYS.size() + SLIDERS
				_save_pointer_mode()
			"close", "outside":
				_open_panel(false)
			"slider", "voice_slider", "sfx_slider":
				_drag_row = SLIDER_KEYS.find(_hit(local_pos))
				_focused_row = _drag_row
				_dragging = true
				_set_volume_from(local_pos.x, _drag_row)
			"aspect", "fps", "speed", "fast_play", "translations", "card_style", "bg_style", "card_back", "dub":
				_focused_row = OPTION_KEYS.find(_hit(local_pos)) + SLIDERS
				_cycle_option(_focused_row - SLIDERS, 1)
			"panel":
				pass
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if not panel_open:
		return
	# Arriba/abajo eligen fila; izquierda/derecha cambian su valor.
	if event.is_action_pressed("ui_cancel"):
		_open_panel(false)
	elif event.is_action_pressed("ui_up"):
		_step_focus(-1)
	elif event.is_action_pressed("ui_down"):
		_step_focus(1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step := -1 if event.is_action_pressed("ui_left") else 1
		if _focused_row < 0:
			# Sin fila elegida no hay valor que cambiar: izquierda/derecha no eligen fila.
			pass
		elif _focused_row < SLIDERS:
			nudge_volume(_focused_row, step)
		elif _focused_row < _reset_row():
			_cycle_option(_focused_row - SLIDERS, step)
		elif _focused_row == _reset_row() and _pack_available():
			_save_choice = "pack" if _save_choice == "reset" else "reset"
		elif _focused_row == _backup_row():
			var choices := ["export", "import", "ydc", "export_ydc"]
			_backup_choice = choices[wrapi(choices.find(_backup_choice) + step, 0, choices.size())]
	elif event.is_action_pressed("ui_accept"):
		if _focused_row == _diag_row():
			_copy_diagnostics()
		elif _focused_row == _revert_row() and _has_revert_row():
			_request_revert()
		elif _focused_row == _backup_row():
			if _backup_choice == "import":
				_request_import_save()
			elif _backup_choice == "ydc":
				open_ydc_import()
			elif _backup_choice == "export_ydc":
				open_ydc_export()
			else:
				_request_export_save()
		elif _focused_row == _reset_row():
			if _save_choice == "pack" and _pack_available():
				_import_pack()
			else:
				_request_reset()
		elif _focused_row >= SLIDERS:
			_cycle_option(_focused_row - SLIDERS, 1)
	get_viewport().set_input_as_handled()


func _import_pack() -> void:
	var setup: Control = load("res://scenes/launcher/android_content_setup.gd").new()
	setup.replace = true
	Game.goto(setup)


func _request_export_save() -> void:
	_export_dialog.current_file = "system.json"
	_export_dialog.popup_file_dialog()


func _request_import_save() -> void:
	_import_dialog.popup_file_dialog()


## Abre el dialogo de sincronizacion desde otra pantalla (p. ej. el aviso del dike online).
func open_cloud() -> void:
	_cloud_dialog.popup_centered()


func open_ydc_import() -> void:
	_ydc_dialog.popup_file_dialog()


func open_ydc_export() -> void:
	_ydc_export_dialog.current_file = "Deck.ydc"
	_ydc_export_dialog.popup_file_dialog()


func _count_collection(save: Dictionary) -> Vector2i:
	var total := 0
	var coll: Dictionary = save.get("collection", {})
	for key in coll:
		total += int(coll[key])
	return Vector2i(coll.size(), total)


func _tr(ar: String, es: String, en: String) -> String:
	if Assets.lang == "a":
		return ar
	return es if Assets.lang == "s" else en


func _on_export_save(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_reset_result.title = _tr("فشل التصدير", "Error al exportar", "Export failed")
		_reset_result.dialog_text = _tr("تعذر حفظ الملف: ", "No se pudo guardar el archivo: ", "Could not write file: ") + error_string(FileAccess.get_open_error())
		_reset_result.popup_centered()
		return
	file.store_string(JSON.stringify(SaveData.data, "\t"))
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK:
		_reset_result.title = _tr("فشل التصدير", "Error al exportar", "Export failed")
		_reset_result.dialog_text = _tr("خطأ في الكتابة: ", "Error al escribir la partida: ", "Write error: ") + error_string(err)
	else:
		var counts := _count_collection(SaveData.data)
		_reset_result.title = _tr("تم تصدير الحفظ", "Partida exportada", "Save exported")
		_reset_result.dialog_text = _tr(
			"تم الحفظ بنجاح (%d بطاقة مميزة، %d إجمالاً).",
			"Guardado correctamente (%d cartas distintas, %d en total).",
			"Exported successfully (%d unique cards, %d total)."
		) % [counts.x, counts.y]
	_reset_result.popup_centered()


func _resolve_card_id(entry: Variant) -> int:
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if entry is int or entry is float:
		var numeric_id: int = int(entry)
		if not CardDB.by_id(numeric_id).is_empty():
			return numeric_id
	var raw: String = str(entry).strip_edges()
	if raw.is_empty():
		return -1
	if raw.is_valid_int():
		var parsed_id: int = raw.to_int()
		if not CardDB.by_id(parsed_id).is_empty():
			return parsed_id
	var padded_pwd: String = raw.lpad(8, "0") if raw.is_valid_int() else ""
	var needle: String = raw.to_lower()
	for card: Dictionary in CardDB.cards:
		var cid: int = int(card.get("internal_id", -1))
		if cid <= 0:
			continue
		if padded_pwd != "":
			var card_pwd: String = str(card.get("password", "")).strip_edges()
			if card_pwd != "" and (card_pwd == raw or card_pwd.lpad(8, "0") == padded_pwd):
				return cid
		if CardDB.name_of(cid, "eng").strip_edges().to_lower() == needle \
				or CardDB.name_of(cid, "ara").strip_edges().to_lower() == needle \
				or CardDB.name_of(cid, "spa").strip_edges().to_lower() == needle:
			return cid
	return -1


func _import_card_pack(parsed: Dictionary) -> void:
	if CardDB.cards.is_empty():
		CardDB.load_db()
	if SaveData.data.is_empty():
		SaveData.load_or_create()
	var added_unique: int = 0
	if bool(parsed.get("unlock_all", false)):
		SaveData.unlock_all()
		added_unique = CardDB.cards.size()
	var spec: Variant = parsed.get("add_cards", null)
	if spec is Dictionary:
		SaveData.data.erase("starter_pending")
		var coll: Dictionary = SaveData.data.get_or_add("collection", {})
		for raw_key: Variant in (spec as Dictionary).keys():
			var cid: int = _resolve_card_id(raw_key)
			if cid <= 0:
				continue
			var wanted: int = clampi(int((spec as Dictionary)[raw_key]), 1, 99)
			coll[str(cid)] = maxi(wanted, SaveData.card_count(cid))
			added_unique += 1
		SaveData.save()
	elif spec is Array:
		SaveData.data.erase("starter_pending")
		var coll: Dictionary = SaveData.data.get_or_add("collection", {})
		for item: Variant in (spec as Array):
			var cid: int = _resolve_card_id(item)
			if cid <= 0:
				continue
			coll[str(cid)] = maxi(3, SaveData.card_count(cid))
			added_unique += 1
		SaveData.save()
	changed.emit()
	var counts := _count_collection(SaveData.data)
	_reset_result.title = _tr("تمت إضافة البطاقات", "Cartas añadidas", "Cards added")
	_reset_result.dialog_text = _tr(
		"تمت إضافة %d بطاقة إلى مجموعتك مع الحفاظ على تقدمك (%d بطاقة مميزة، %d إجمالاً).",
		"Se añadieron %d cartas conservando tu progreso (%d distintas, %d en total).",
		"Added %d cards while keeping your progress (%d unique, %d total)."
	) % [added_unique, counts.x, counts.y]
	_reset_result.popup_centered()


## A ZIP picked in "Import .json" is private card art (private_cards.zip), stored in the game folder.
func _import_private_art(path: String) -> void:
	var count := Assets.install_private_art(path)
	if count < 0:
		_reset_result.title = _tr("فشل الاستيراد", "Error al importar", "Import failed")
		_reset_result.dialog_text = _tr("ملف ZIP لا يحتوي على صور بطاقات صالحة.", "El ZIP no contiene imágenes de cartas válidas.", "The ZIP has no valid card images.")
	else:
		_reset_result.title = _tr("تم الاستيراد", "Importado", "Imported")
		_reset_result.dialog_text = _tr("تم استيراد %d صورة بطاقة خاصة.", "Se importaron %d imágenes de cartas privadas.", "Imported %d private card images.") % count
		changed.emit()
	_reset_result.popup_centered()


func _on_import_save(path: String) -> void:
	var head := FileAccess.open(path, FileAccess.READ)
	if head != null:
		var magic := head.get_buffer(4)
		head.close()
		if magic.size() == 4 and magic[0] == 0x50 and magic[1] == 0x4B and magic[2] == 0x03 and magic[3] == 0x04:
			_import_private_art(path)
			return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_reset_result.title = _tr("فشل الاستيراد", "Error al importar", "Import failed")
		_reset_result.dialog_text = _tr("تعذر فتح الملف: ", "No se pudo abrir el archivo: ", "Could not open file: ") + error_string(FileAccess.get_open_error())
		_reset_result.popup_centered()
		return
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary and (parsed.has("add_cards") or bool(parsed.get("unlock_all", false))):
		_import_card_pack(parsed)
		return
	if not SaveStore.valid(parsed):
		_reset_result.title = _tr("ملف غير صالح", "Archivo no válido", "Invalid save file")
		_reset_result.dialog_text = _tr(
			"الملف المحدد ليس ملف system.json أو ملف بطاقات صالحاً.",
			"El archivo seleccionado no es un system.json ni un archivo de cartas válido.",
			"The selected file is not a valid system.json save or card pack."
		)
		_reset_result.popup_centered()
		return
	if SaveData.data.has("launcher"):
		parsed["launcher"] = SaveData.data["launcher"]
	var err := SaveStore.write_save(SaveData.path(), parsed)
	if err != OK:
		_reset_result.title = _tr("فشل الاستيراد", "Error al importar", "Import failed")
		_reset_result.dialog_text = _tr("تعذر كتابة ملف الحفظ: ", "No se pudo escribir la partida: ", "Could not write save: ") + error_string(err)
		_reset_result.popup_centered()
		return
	SaveData.load_or_create()
	SaveData.saved.emit()
	changed.emit()
	var counts := _count_collection(SaveData.data)
	_reset_result.title = _tr("تم استيراد الحفظ", "Partida importada", "Save imported")
	_reset_result.dialog_text = _tr(
		"تمت استعادة البطاقات والتقدم (%d بطاقة مميزة، %d إجمالاً).",
		"Cartas y progreso restaurados (%d cartas distintas, %d en total).",
		"Cards and progress restored (%d unique cards, %d total)."
	) % [counts.x, counts.y]
	_reset_result.popup_centered()


func _on_import_ydc(path: String) -> void:
	var res := SaveData.import_ydc_to_all_games(path)
	if not bool(res.get("ok", false)):
		_reset_result.title = "Import .YDC"
		if str(res.get("error", "")) == "deck_refused":
			var parts := PackedStringArray()
			var unknown: Array = res.get("unknown", [])
			if not unknown.is_empty():
				var unk := PackedStringArray()
				for id: Variant in unknown:
					unk.append(str(int(id)))
				parts.append(_tr("بطاقات غير موجودة في نسختك (كود تالف): %s",
					"Cartas que esta versión no tiene (código dañado): %s",
					"Cards this version does not have (damaged code): %s") % ", ".join(unk))
			var unplayable: Array = res.get("unplayable", [])
			if not unplayable.is_empty():
				var unp := PackedStringArray()
				for id: Variant in unplayable:
					unp.append(str(int(id)))
				parts.append(_tr("بطاقات موجودة لكن نسختك لا تستطيع لعبها: %s",
					"Cartas que esta versión no puede jugar: %s",
					"Cards this version cannot play: %s") % ", ".join(unp))
			var overflow: Dictionary = res.get("overflow", {})
			for zone: String in ["main", "fusion", "side"]:
				if not overflow.has(zone):
					continue
				var part: Dictionary = overflow[zone]
				var zone_name: String = {"main": _tr("الديك الرئيسي", "el mazo principal", "the main deck"), "fusion": _tr("ديك الدمج", "el mazo de fusión", "the fusion deck"), "side": _tr("الديك الجانبي", "el mazo lateral", "the side deck")}[zone]
				parts.append(_tr("%s فيه %d بطاقة والحد %d",
					"%s tiene %d cartas y el límite es %d",
					"%s holds %d cards and the limit is %d") % [zone_name, int(part.get("cards", 0)), int(part.get("cap", 0))])
			_reset_result.dialog_text = _tr("لم يتم الاستيراد:", "Importación cancelada:", "Import cancelled:") + "\n" + "\n".join(parts)
		else:
			_reset_result.dialog_text = _tr(
				"الملف المحدد ليس ملف مجموعة (.ydc) صالحاً.",
				"El archivo seleccionado no es un mazo (.ydc) válido.",
				"The selected file is not a valid .ydc deck file."
			)
		_reset_result.popup_centered()
		return
	SaveData.saved.emit()
	changed.emit()
	var deck_name := str(res.get("name", "Deck"))
	var main_c := int(res.get("main_count", 0))
	var fusion_c := int(res.get("fusion_count", 0))
	var side_c := int(res.get("side_count", 0))
	_reset_result.title = "Import .YDC"
	_reset_result.dialog_text = _tr(
		"تم استيراد المجموعة '%s' (%d رئيسية، %d دمج، %d جانبية) وتفعيلها في الأجزاء الثلاثة (Yugi / Kaiba / Joey).",
		"Mazo '%s' importado (%d principal, %d fusión, %d side) y disponible en los 3 juegos.",
		"Imported deck '%s' (%d Main, %d Fusion, %d Side) across all 3 games (Yugi / Kaiba / Joey)."
	) % [deck_name, main_c, fusion_c, side_c]
	var saved_total := 0
	var decks_dir := Paths.save_dir.path_join("decks")
	if DirAccess.dir_exists_absolute(decks_dir):
		for f in DirAccess.get_files_at(decks_dir):
			if f.get_extension().to_lower() == "ydc":
				saved_total += 1
	_reset_result.dialog_text += "\n" + _tr(
		"محفوظة في قائمة المجموعات باسم '%s' (إجمالي المجموعات المحفوظة: %d). تظهر في محرر المجموعات (استيراد) في الأعلى.",
		"Guardado en la lista de mazos como '%s' (mazos guardados: %d). Aparece arriba en Importar del editor.",
		"Saved in the deck list as '%s' (saved decks: %d). It shows at the top of the editor's Import list."
	) % [deck_name, saved_total]
	_reset_result.popup_centered()


func _on_export_ydc(path: String) -> void:
	var res := SaveData.export_ydc_deck(path)
	if not bool(res.get("ok", false)):
		_reset_result.title = "Export .YDC"
		_reset_result.dialog_text = _tr(
			"تعذر استخراج ملف المجموعة (.ydc).",
			"No se pudo exportar el mazo (.ydc).",
			"Could not export the .ydc deck file."
		)
		_reset_result.popup_centered()
		return
	var deck_name := str(res.get("name", "Deck"))
	var main_c := int(res.get("main_count", 0))
	var fusion_c := int(res.get("fusion_count", 0))
	var side_c := int(res.get("side_count", 0))
	_reset_result.title = "Export .YDC"
	_reset_result.dialog_text = _tr(
		"تم استخراج المجموعة '%s.ydc' بنجاح (%d رئيسية، %d دمج، %d جانبية).",
		"Mazo '%s.ydc' exportado correctamente (%d principal, %d fusión, %d side).",
		"Exported deck '%s.ydc' successfully (%d Main, %d Fusion, %d Side)."
	) % [deck_name, main_c, fusion_c, side_c]
	_reset_result.popup_centered()


func _request_reset() -> void:
	_reset_dialog.title = _tr("إعادة ضبط اللعبة", "Reiniciar juego", "Reset game")
	_reset_dialog.dialog_text = _tr(
		"العودة إلى الحالة الأولية؟\nسيتم إعادة ضبط البطاقات والمجموعات والنتائج والتقدم والإعادات والإعدادات.\nستبقى المجموعات المبدئية الثلاث جاهزة، مع الحفاظ على الموارد المستوردة.\nسيتم الاحتفاظ بنسخة احتياطية من الحالة السابقة.",
		"¿Volver al estado inicial?\nSe reiniciarán cartas, barajas, resultados, progreso, repeticiones y ajustes.\nLas tres barajas iniciales quedarán listas. Tus recursos importados se conservan.\nSe guardará una copia de seguridad del estado anterior.",
		"Return to the initial state?\nCards, decks, results, progress, replays and settings will be reset.\nAll three starter decks will be ready. Imported resources are preserved.\nA backup of the previous state will be kept."
	)
	_reset_dialog.ok_button_text = "YES"
	_reset_dialog.cancel_button_text = "NO"
	_reset_dialog.popup_centered()
	_reset_dialog.get_cancel_button().grab_focus()


func _confirm_reset() -> void:
	var result := SaveData.reset_game()
	if result.error == "":
		LauncherSettings.reload_preferences()
		LauncherSettings.apply_timing()
		Assets.set_language(Assets.preferred_language())
		volume = DEFAULT_VOLUME
		voice_volume = 1.0
		sfx_volume = 1.0
		Audio.set_music_percent(roundi(volume * 100.0))
		Audio.set_voice_percent(roundi(voice_volume * 100.0))
		Audio.set_sfx_percent(roundi(sfx_volume * 100.0))
		muted = false
		pointer_mode = "menu"
		if is_instance_valid(Game._mobile_pointer):
			Game._mobile_pointer.cancel()
		_dragging = false
		_focused_row = 0
		changed.emit()
	_reset_result.title = _tr("تمت إعادة الضبط", "Juego reiniciado", "Game reset") if result.error == "" else _tr("فشل إعادة الضبط", "Error al reiniciar", "Reset failed")
	_reset_result.dialog_text = (_tr("تمت استعادة الحالة الأولية.\nالنسخة الاحتياطية: ", "Estado inicial restaurado.\nCopia de seguridad: ", "Initial state restored.\nBackup: ") + result.backup) if result.error == "" else str(result.error)
	_reset_result.popup_centered()


func _request_revert() -> void:
	_revert_dialog.title = _tr("إلغاء فتح البطاقات", "Revertir desbloqueo", "Revert unlock")
	_revert_dialog.dialog_text = _tr("ستعود مجموعتك كما كانت قبل كود الفتح وستفقد النسخ الإضافية.\nهل أنت متأكد؟", "Tu colección volverá a como estaba antes del código y perderás las copias extra.\n¿Seguro?", "Your collection goes back to how it was before the unlock code and you lose the extra copies.\nAre you sure?")
	_revert_dialog.ok_button_text = "YES"
	_revert_dialog.cancel_button_text = "NO"
	_revert_dialog.popup_centered()
	_revert_dialog.get_cancel_button().grab_focus()


func _confirm_revert() -> void:
	var ok := SaveData.revert_unlock_all()
	if ok and is_instance_valid(Online):
		Online.clear_all_cards_unlocked()
	_revert_result.title = _tr("تمت الاستعادة", "Colección restaurada", "Collection restored") if ok else _tr("لا توجد نسخة", "Sin copia previa", "No snapshot")
	_revert_result.dialog_text = _tr("عادت مجموعتك الحقيقية.", "Tu colección real ha vuelto.", "Your real collection is back.") if ok else _tr("لا توجد مجموعة محفوظة قبل الكود.", "No hay colección guardada anterior al código.", "There is no saved collection from before the code.")
	_revert_result.popup_centered()
	queue_redraw()
	if ok and is_instance_valid(Online) and Online.is_logged_in():
		_push_reverted_collection()
	# Sin copia, la fila de revertir deja de existir: el foco vuelve a la ultima fila real.
	_focused_row = mini(_focused_row, _last_row())


## The account's stored collection has to match the reverted save, or the next session merges the
## free cards straight back in and the revert looks broken. The relay replaces the stored list when
## the push says replace: true, and this push never merges the account's cards in first.
func _push_reverted_collection() -> void:
	var res: Dictionary = await Online.push_collection_replace_now()
	if bool(res.get("ok", false)):
		_revert_result.dialog_text = _tr("عادت مجموعتك الحقيقية، وحُدِّثت نسخة حسابك.", "Tu colección real ha vuelto y tu cuenta ya tiene esa copia.", "Your real collection is back, and your account now holds that copy.")
	else:
		_revert_result.dialog_text = _tr("عادت مجموعتك على هذا الجهاز، لكن تعذّر تحديث نسخة حسابك. اتصل بالشبكة ثم أعد المحاولة.", "Tu colección ha vuelto en este dispositivo, pero no se pudo actualizar tu cuenta. Conéctate y vuelve a intentarlo.", "Your collection is back on this device, but your account copy could not be updated. Reconnect and try again.")
	_revert_result.popup_centered()


## Un conflicto surgido al volver al selector se pregunta en cuanto aparece.
func _cloud_changed() -> void:
	if CloudSync.state == "conflict" and not _cloud_dialog.visible and not _reset_dialog.visible and not _reset_result.visible:
		_cloud_dialog.popup_centered()


## La fila elige el aspecto de la MESA, no el del lanzador. Este canvas esta pensado para EXPAND (lo dice
## el comentario del selector) y escribir aqui el valor del juego estiraba el propio panel a 2.37x hasta
## el siguiente cambio de pantalla: el aviso del pie prometia que no se quitaba y el codigo si lo quitaba.
## Con un duelo en pantalla si se aplica, porque ahi el jugador esta mirando la mesa; si no, la eleccion
## queda guardada y game.gd:660 la aplica al empezar la partida.
func _apply_aspect_live() -> void:
	if not (is_instance_valid(Game) and Game.is_in_match()):
		return
	var tree := get_tree()
	if tree != null and tree.root != null:
		tree.root.content_scale_aspect = LauncherSettings.gameplay_aspect()


## Una linea corta bajo "نسبة العرض" que dice lo que el jugador va a ver en la mesa.
func _aspect_hint() -> String:
	match LauncherSettings.aspect:
		"stretch":
			return _tr("البطاقات تطلع أطول من شكلها", "Las cartas salen más altas que su forma", "Cards come out taller than their shape")
		"balanced":
			return _tr("البطاقات تحفظ شكلها", "Las cartas mantienen su forma", "Cards keep their shape")
		"original":
			return _tr("البطاقات تحفظ شكلها مع فراغ أسود", "Las cartas mantienen su forma, con franjas negras", "Cards keep their shape, with black bands")
		_:
			return _tr("البطاقات تحفظ شكلها فوق خلفية", "Las cartas mantienen su forma sobre un fondo", "Cards keep their shape over a backdrop")


func _cycle_option(row: int, step: int) -> void:
	match row:
		0:
			var choices := LauncherSettings.ASPECTS
			LauncherSettings.aspect = choices[wrapi(choices.find(LauncherSettings.aspect) + step, 0, choices.size())]
			_apply_aspect_live()
		1:
			var choices := LauncherSettings.FRAME_RATES
			LauncherSettings.frame_rate = choices[wrapi(choices.find(LauncherSettings.frame_rate) + step, 0, choices.size())]
		2:
			LauncherSettings.simulation_speed = 2.0 if LauncherSettings.simulation_speed == 1.0 else 1.0
		3:
			LauncherSettings.fast_play = not LauncherSettings.fast_play
		4:
			LauncherSettings.improved_card_texts = not LauncherSettings.improved_card_texts
		5:
			var card_choices := LauncherSettings.CARD_STYLES
			var next_style: String = card_choices[wrapi(card_choices.find(LauncherSettings.card_style) + step, 0, card_choices.size())]
			LauncherSettings.set_card_style(next_style)
			changed.emit()
			queue_redraw()
			return
		6:
			var bg_choices := LauncherSettings.BG_STYLES
			var next_bg: String = bg_choices[wrapi(bg_choices.find(LauncherSettings.bg_style) + step, 0, bg_choices.size())]
			LauncherSettings.set_bg_style(next_bg)
			changed.emit()
			queue_redraw()
			return
		7:
			var back_choices := LauncherSettings.CARD_BACKS.duplicate()
			if not LauncherSettings.has_custom_card_back():
				back_choices.erase("custom")
			var back_idx := back_choices.find(LauncherSettings.card_back)
			LauncherSettings.set_card_back(back_choices[wrapi(back_idx + step, 0, back_choices.size())])
			changed.emit()
			queue_redraw()
			return
		8:
			# Dub: only the voice set. UI language and card text language are not touched.
			var dub_now := Assets.dub_lang()
			LauncherSettings.set_dub_language("e" if dub_now == "a" else "a")
			changed.emit()
			queue_redraw()
			return
		9:
			pointer_mode = "menu"
			_save_pointer_mode()
	LauncherSettings.save_preferences()
	if row == 4 and LauncherSettings.improved_card_texts:
		CardTranslations.ensure_spanish_pack()
	queue_redraw()


func _open_panel(open: bool) -> void:
	panel_open = open
	_dragging = false
	_hover = ""
	# La confirmacion de la fila Diagnostico es de esta visita al panel: al cerrarlo se borra, para
	# que la proxima vez que lo abra no lea el resultado de una copia de hace una hora.
	_diag_status = ""
	_clear_tooltip()


func _toggle_mute() -> void:
	muted = not muted
	_save()


func _set_volume_from(x: float, row := 0) -> void:
	var r := _slider_rect(row)
	var v := (x - r.position.x) / r.size.x
	match row:
		1: _set_voice_volume(v)
		2: _set_sfx_volume(v)
		_: _set_volume(v)


## Keyboard / controller: one percent per press, for any of the three sliders.
func nudge_volume(row: int, step: int) -> void:
	match row:
		1: _set_voice_volume(voice_volume + KEY_STEP * step)
		2: _set_sfx_volume(sfx_volume + KEY_STEP * step)
		_: _set_volume(volume + KEY_STEP * step)
	_save()


func _set_volume(v: float) -> void:
	volume = snappedf(clampf(v, 0.0, 1.0), 0.01)
	Audio.set_music_percent(roundi(volume * 100.0))
	# Subir el volumen desde el panel quita el silencio, como en cualquier mezclador.
	if volume > 0.0 and muted:
		muted = false
	changed.emit()


func _set_voice_volume(v: float) -> void:
	voice_volume = snappedf(clampf(v, 0.0, 1.0), 0.01)
	Audio.set_voice_percent(roundi(voice_volume * 100.0))
	changed.emit()


func _set_sfx_volume(v: float) -> void:
	sfx_volume = snappedf(clampf(v, 0.0, 1.0), 0.01)
	Audio.set_sfx_percent(roundi(sfx_volume * 100.0))
	changed.emit()


func _save() -> void:
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	config.set_value("launcher", "music_volume", volume)
	config.set_value("launcher", "voice_volume", voice_volume)
	config.set_value("launcher", "sfx_volume", sfx_volume)
	config.set_value("launcher", "music_muted", muted)
	var error := config.save(Paths.settings_path())
	if error != OK:
		push_error("No se pudo guardar el sonido del launcher: " + error_string(error))
	changed.emit()


func _save_pointer_mode() -> void:
	SaveData.data.get_or_add("launcher", {})["pointer_mode"] = pointer_mode
	if Paths.has_data():
		SaveData.save()
	changed.emit()


# --- dibujo --------------------------------------------------------------------------------

func _draw() -> void:
	_medallion(_settings_center(), RADIUS, "gear", _hover == "settings" or panel_open)
	_medallion(_sound_center(), RADIUS, "muted" if muted else "sound", _hover == "sound")
	_medallion(_exit_center(), RADIUS, "exit", _hover == "exit")
	_draw_cloud_badge(_cloud_center(), RADIUS, _hover == "cloud")
	_draw_check_updates()
	if panel_open:
		_draw_panel()
	_draw_tooltip()


func _draw_cloud_badge(c: Vector2, r: float, hot: bool) -> void:
	var s := r * (1.10 if hot else 1.0)
	var pulse := 0.5 + 0.5 * sin(_time * 2.8)
	var outer_pts := PackedVector2Array()
	var mid_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	for i in 8:
		var ang := float(i) * (TAU / 8.0) + PI / 8.0
		var dir := Vector2(cos(ang), sin(ang))
		outer_pts.append(c + dir * (s + 2.0))
		mid_pts.append(c + dir * (s - 1.2))
		inner_pts.append(c + dir * (s - 4.8))
	outer_pts.append(outer_pts[0])
	mid_pts.append(mid_pts[0])
	if hot:
		draw_circle(c, s + 9.0, Color(CYAN, 0.18), true)
	draw_colored_polygon(inner_pts, Color(0.05, 0.08, 0.22, 0.96))
	draw_polyline(outer_pts, GOLD_LIGHT if hot else Color(GOLD, 0.85), 2.2, true)
	draw_polyline(mid_pts, CYAN_SOFT if hot else Color(CYAN, 0.55 + 0.25 * pulse), 1.6, true)
	# Corner diamond accents
	for ang_deg: float in [0.0, 90.0, 180.0, 270.0]:
		var rad := deg_to_rad(ang_deg)
		var pt := c + Vector2(cos(rad), sin(rad)) * (s - 0.5)
		_diamond(pt, 2.4, GOLD_LIGHT if hot else GOLD)
	draw_icon_on(self, "cloud", c, ICON_SIZE * (1.10 if hot else 1.0), Color.WHITE if hot else CYAN_SOFT)
	# Sin vincular no se dibuja el punto: un punto gris apagado sobre el boton se lee como un
	# aviso sin leer. El estado sigue en _cloud_dot() y el punto vuelve al vincular la cuenta.
	# Ni con la cuenta al dia: un punto gris sobre el boton no dice nada y solo se lee como algo
	# pendiente. El punto vuelve cuando hay algo que contar: trabajando, vinculando o error.
	if CloudSync.state == "off" or CloudSync.state == "idle":
		return
	var dot_pos := c + Vector2(16, -16)
	draw_circle(dot_pos, 6.2, STONE)
	draw_circle(dot_pos, 4.6, _cloud_dot())


func _dialog_visible() -> bool:
	return _reset_dialog.visible or _reset_result.visible or _revert_dialog.visible or _revert_result.visible or _cloud_dialog.visible or _export_dialog.visible or _import_dialog.visible or _ydc_dialog.visible or _ydc_export_dialog.visible


func _clear_tooltip() -> void:
	_tip_key = ""


func _track_tooltip(point: Vector2) -> void:
	var key := _hover
	if key == "panel":
		# Los rótulos explican el mismo ajuste sin ampliar su área de clic.
		key = ""
		for row in OPTION_KEYS.size() + SLIDERS:
			if _row_rect(row).has_point(point):
				key = SLIDER_KEYS[row] if row < SLIDERS else OPTION_KEYS[row - SLIDERS]
				break
	elif key == "outside":
		key = ""
	if key != _tip_key:
		_tip_key = key
		_tip_at = _time
	_tip_point = point


func _tooltip_text() -> String:
	if _tip_key.is_empty() or _time - _tip_at < TOOLTIP_DELAY or _dialog_visible():
		return ""
	match _tip_key:
		"sound": return Tips.text("unmute" if muted else "mute", Assets.lang)
		"update": return Tips.text("update", Assets.lang) % UpdateFeed.available_version() if update_available else ""
	return Tips.text(_tip_key, Assets.lang)


func _draw_tooltip() -> void:
	var text := _tooltip_text()
	if text.is_empty():
		return
	if text != _tip_text:
		_tip_text = text
		_tip_paragraph.clear()
		_tip_paragraph.width = minf(290, ceilf(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x))
		_tip_paragraph.add_string(text, _font, 15)
	var size := _tip_paragraph.get_size().ceil() + Vector2(20, 14)
	var point := _tip_point + Vector2(14, 20)
	var screen := _screen()
	if point.y + size.y > screen.y - 8:
		point.y = _tip_point.y - size.y - 12
	point = point.clamp(Vector2(8, 8), (screen - size - Vector2(8, 8)).max(Vector2(8, 8)))
	_round_rect(Rect2(point, size), Color(0.032, 0.038, 0.095, 0.98), 6, Color(CYAN, 0.6))
	_tip_paragraph.draw(get_canvas_item(), (point + Vector2(10, 7)).round(), GOLD_LIGHT)


## Punto de estado de Drive: gris sin vincular, verde al dia, oro trabajando, rojo error o conflicto.
func _cloud_dot() -> Color:
	return {"off": Color(0.42, 0.46, 0.54), "idle": Color(0.28, 0.88, 0.56), "syncing": CYAN,
		"linking": GOLD}.get(CloudSync.state, Color(0.95, 0.34, 0.32))


## Medallon arcano: sombra, bisel dorado/cian, fondo obsidiana.
func _medallion(c: Vector2, r: float, icon: String, hot: bool) -> void:
	var s := r * (1.08 if hot else 1.0)
	if hot:
		for k in 4:
			draw_circle(c, s + 10 - k * 2.5, Color(CYAN, 0.07 + k * 0.045), true, -1.0, true)
	draw_circle(c + Vector2(1.5, 2.5), s + 0.5, Color(0, 0, 0, 0.55), true, -1.0, true)
	draw_circle(c, s, GOLD_DARK, true, -1.0, true)
	draw_circle(c, s - 1.5, CYAN.lerp(GOLD, 0.45) if hot else BRONZE.lerp(GOLD, 0.55), true, -1.0, true)
	draw_circle(c, s - 4.2, Color(0.06, 0.08, 0.18), true, -1.0, true)
	draw_circle(c, s - 5.6, STONE, true, -1.0, true)
	draw_arc(c, s - 2.8, PI * 1.15, PI * 1.85, 16, Color(CYAN_SOFT if hot else GOLD_LIGHT, 0.85), 1.5, true)
	draw_arc(c, s - 8.0, PI * 0.15, PI * 0.85, 16, Color(CYAN, 0.22), 2.5, true)
	draw_icon_on(self, icon, c, ICON_SIZE * (1.08 if hot else 1.0), Color.WHITE if hot else GOLD)


func draw_icon_on(surface: CanvasItem, name: String, center: Vector2, size: float, color: Color) -> void:
	var icon: Dictionary = _icons[name]
	var tex: Texture2D = icon["tex"]
	var k := size / tex.get_width()
	var rect := Rect2(center - tex.get_size() * k / 2.0 + icon["offset"] * size, tex.get_size() * k)
	surface.draw_texture_rect(tex, rect, false, color)


func _draw_panel() -> void:
	draw_rect(Rect2(Vector2.ZERO, _screen()), Color(0.01, 0.015, 0.04, 0.78))
	var r := _panel_rect()
	var frame := StyleBoxFlat.new()
	frame.bg_color = DialogTheme.BACKGROUND
	frame.border_color = CYAN.lerp(GOLD, 0.55)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(14)
	frame.shadow_color = Color(0, 0, 0, 0.72)
	frame.shadow_size = 20
	frame.shadow_offset = Vector2(0, 6)
	draw_style_box(frame, r)
	var inner := StyleBoxFlat.new()
	inner.draw_center = false
	inner.border_color = Color(CYAN, 0.24)
	inner.set_border_width_all(1)
	inner.set_corner_radius_all(10)
	draw_style_box(inner, r.grow(-7))
	# Cabecera: titulo y filete con rombo.
	_title_text(Assets.port_label(1), Vector2(r.get_center().x, r.position.y + 44), 23)
	_rule(r.get_center().x, r.position.y + 62, r.size.x / 2.0 - 40)
	_medallion(_close_center(), 15.0, "close", _hover == "close")
	var arabic := Assets.lang == "a"
	var spanish := Assets.lang == "s"
	var names := [Assets.port_label(2), _tr("صوت الشخصيات", "Voces", "Voices"), _tr("المؤثرات الصوتية", "Efectos", "Effects")]
	names.append_array(
		["نسبة العرض", "FPS", "سرعة اللعب", "لعب سريع", "ترجمة البطاقات", "شكل البطاقات", "شكل الخلفية", "خلفية البطاقة", "الدبلجة"] if arabic else (
		["Aspecto", "FPS", "Simulación", "Juego rápido", "Traducciones", "Diseño cartas", "Fondo", "Reverso carta", "Doblaje"] if spanish else
		["Aspect", "FPS", "Simulation", "Quick play", "Translations", "Card style", "Background", "Card back", "Dubbing"]))
	var values := option_values()
	var keys := SLIDER_KEYS + OPTION_KEYS
	for row in OPTION_KEYS.size() + SLIDERS:
		var line := _row_rect(row)
		var hot: bool = _focused_row == row or _hover == keys[row] or (row < SLIDERS and _dragging and _drag_row == row)
		if _row_ringed(row):
			_round_rect(line, Color(CYAN, 0.08), 8)
		_label_mid(names[row], Vector2(r.position.x + 36, line.get_center().y), 16, GOLD_LIGHT)
		if row == SLIDERS:
			# Linea completa bajo la fila del modo, al mismo cuerpo que las etiquetas: dice lo que el
			# jugador va a notar en la mesa (la forma de las cartas), no el nombre del modo.
			_label_mid(_aspect_hint(), Vector2(r.position.x + 36, line.end.y + 10.0), 16, Color(GOLD_LIGHT, 0.86))
		var box := _control_rect(row)
		_round_rect(box, Color(0.032, 0.04, 0.095), 7, CYAN if hot else Color(CYAN, 0.35))
		if row < SLIDERS:
			_draw_slider(row)
		else:
			_draw_selector(box, values[row - SLIDERS], hot)
	if _mobile_controls():
		_label_mid(_tr("التحكم باللمس", "Control táctil", "Touch controls"), Vector2(r.position.x + 36, _control_rect(OPTION_KEYS.size() + SLIDERS).get_center().y), 16, GOLD_LIGHT)
		var box := _mode_rect("menu")
		_round_rect(box, Color(CYAN, 0.16), 7, CYAN)
		var label := _tr("ضغطة واحدة للخيارات", "Un toque → menú", "Tap card → options")
		var width := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_label_mid(label, box.get_center() - Vector2(width / 2.0, 0), 15, GOLD_LIGHT)
	var reset_box := _save_rect("reset")
	var reset_hot := _hover == "reset" or (_focused_row == _reset_row() and _save_choice == "reset")
	_label_mid(_tr("بيانات الحفظ", "Partida", "Save data"), Vector2(r.position.x + 36, reset_box.get_center().y), 16, GOLD_LIGHT)
	_round_rect(reset_box, Color(0.24, 0.04, 0.07), 7, GOLD if reset_hot else Color(GOLD, 0.35))
	var reset_label := _tr("إعادة الضبط", "Reiniciar", "Reset")
	_label_mid(reset_label, reset_box.get_center() - Vector2(_font.get_string_size(reset_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0, 0), 15, GOLD_LIGHT)
	if _pack_available():
		var pack_box := _save_rect("pack")
		var pack_hot := _hover == "pack" or (_focused_row == _reset_row() and _save_choice == "pack")
		_round_rect(pack_box, STONE, 7, CYAN if pack_hot else Color(CYAN, 0.35))
		var pack_label := _tr("استيراد .pck", "Importar .pck", "Import .pck")
		_label_mid(pack_label, pack_box.get_center() - Vector2(_font.get_string_size(pack_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2.0, 0), 14, GOLD_LIGHT)
	var export_box := _backup_rect("export_save")
	var import_box := _backup_rect("import_save")
	var ydc_box := _backup_rect("import_ydc")
	var ydc_exp_box := _backup_rect("export_ydc")
	var export_hot := _hover == "export_save" or (_focused_row == _backup_row() and _backup_choice == "export")
	var import_hot := _hover == "import_save" or (_focused_row == _backup_row() and _backup_choice == "import")
	var ydc_hot := _hover == "import_ydc" or (_focused_row == _backup_row() and _backup_choice == "ydc")
	var ydc_exp_hot := _hover == "export_ydc" or (_focused_row == _backup_row() and _backup_choice == "export_ydc")
	_label_mid(_tr("نسخ احتياطي", "Respaldo", "Backup"), Vector2(r.position.x + 36, export_box.get_center().y), 16, GOLD_LIGHT)
	_round_rect(export_box, STONE, 7, CYAN if export_hot else Color(CYAN, 0.35))
	var labels := backup_labels()
	var export_label: String = labels[0]
	_label_wrapped(export_label, export_box, 10, GOLD_LIGHT)
	_round_rect(import_box, STONE, 7, CYAN if import_hot else Color(CYAN, 0.35))
	var import_label: String = labels[1]
	_label_wrapped(import_label, import_box, 10, GOLD_LIGHT)
	_round_rect(ydc_box, STONE, 7, GOLD if ydc_hot else Color(CYAN, 0.35))
	# Las cuatro pastillas de Respaldo envuelven su texto por palabras: a 10 px "Import .ydc" mide
	# 65.0 y la pastilla 63.25 en el movil, asi que iba 1.75 px fuera de su borde. Envolver las dos
	# de .ydc como las otras dos deja las cuatro a dos lineas y al mismo cuerpo, sin mover nada.
	var ydc_label: String = labels[2]
	_label_wrapped(ydc_label, ydc_box, 10, GOLD_LIGHT)
	_round_rect(ydc_exp_box, STONE, 7, GOLD if ydc_exp_hot else Color(CYAN, 0.35))
	var ydc_exp_label: String = labels[3]
	_label_wrapped(ydc_exp_label, ydc_exp_box, 10, GOLD_LIGHT)
	var diag_box := _diag_rect()
	var diag_hot: bool = _hover == "diagnostics" or _focused_row == _diag_row()
	_label_mid(_tr("تقرير اللعبة", "Informe del juego", "Game report"), Vector2(r.position.x + 36, diag_box.get_center().y), 16, GOLD_LIGHT)
	_round_rect(diag_box, STONE, 7, CYAN if diag_hot else Color(CYAN, 0.35))
	var diag_label: String = _diag_status if _diag_status != "" else _tr("نسخ التقرير", "Copiar informe", "Copy report")
	_label_mid(diag_label, diag_box.get_center() - Vector2(_font.get_string_size(diag_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x / 2.0, 0), 12, GOLD_LIGHT)
	if _has_revert_row():
		var revert_box := _revert_rect()
		var revert_hot := _hover == "revert_unlock" or _focused_row == _revert_row()
		# La fila lleva su nombre a la izquierda, como todas las del panel: el rotulo dice de que es
		# la fila y el boton dice que hace al pulsarlo.
		_label_mid(_tr("إلغاء فتح البطاقات", "Revertir desbloqueo", "Revert unlock"), Vector2(r.position.x + 36, revert_box.get_center().y), 16, GOLD_LIGHT)
		_round_rect(revert_box, Color(0.24, 0.04, 0.07), 7, GOLD if revert_hot else Color(GOLD, 0.35))
		var revert_label := _tr("استعادة مجموعتي", "Restaurar colección", "Restore my collection")
		_label_mid(revert_label, revert_box.get_center() - Vector2(_font.get_string_size(revert_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x / 2.0, 0), 12, GOLD_LIGHT)
	if LauncherSettings.improved_card_texts or arabic:
		var foot := r.end.y - 26
		draw_line(Vector2(r.position.x + 36, foot - 14), Vector2(r.end.x - 36, foot - 14), Color(CYAN, 0.2), 1.0, true)
		var status: String = CardTranslations.status_text(spanish, arabic)
		var width := minf(_font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, r.size.x - 72)
		draw_string(_font, Vector2(r.get_center().x - width / 2.0, foot + _baseline(12)), status,
			HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 72, 12, Color(CYAN_SOFT, 0.75))


## Valores que el panel dibuja hoy en cada fila de selector, en el idioma activo. Getter de solo
## lectura: el panel lo usa para dibujar y la celda lo usa para medir cada cadena contra su caja.
func option_values() -> Array:
	var arabic := Assets.lang == "a"
	var spanish := Assets.lang == "s"
	var aspects := (
		["متوازن (ملء الشاشة)", "ممتد (ملء العرض)", "أصلي بدون خلفية", "إطار جانبي (Overlay)"] if arabic else (
		["Equilibrado", "Estirado", "Original sin fondo", "Overlay"] if spanish else
		["Balanced (Fullscreen)", "Stretched", "Original, no background", "Overlay"]))
	var aspect_idx := LauncherSettings.ASPECTS.find(LauncherSettings.aspect)
	var trans_label := ("العربية (مفعّلة)" if arabic else (
		("Mejoradas (ES)" if spanish else "Enhanced (ES)") if LauncherSettings.improved_card_texts else ("Originales" if spanish else "Original")))
	var card_style_lbl := LauncherSettings.card_style_label(LauncherSettings.card_style, Assets.lang)
	var bg_label := LauncherSettings.bg_style_label(LauncherSettings.bg_style, Assets.lang)
	var back_label := _CardBackArt.label_for(LauncherSettings.card_back, Assets.lang)
	# El numero y su unidad son un run latino dentro de una frase arabe. Sin aislarlo, bidi pone
	# "Hz" delante del numero y la fila lee "Hz 60". LRI/PDI lo fijan sin dejar un RLM invisible
	# dentro de la cadena de formato, que es lo que se pierde en la siguiente edicion.
	var fps_value := "%d Hz" % LauncherSettings.display_fps()
	var fps_label := ("الشاشة (" + "\u2066" + fps_value + "\u2069" + ")") if arabic else ("Display (%s)" % fps_value)
	var values := [str(aspects[maxi(0, aspect_idx)]),
		(fps_label if LauncherSettings.frame_rate == 0 else str(LauncherSettings.frame_rate)),
		_tr("عادي", "Normal", "Normal") if LauncherSettings.simulation_speed == 1.0 else "2×",
		_tr("مفعّل", "Activado", "On") if LauncherSettings.fast_play else _tr("معطّل", "Desactivado", "Off"),
		trans_label,
		card_style_lbl,
		bg_label,
		back_label,
		"العربية" if Assets.dub_lang() == "a" else "English"]
	return values


## Las cuatro etiquetas de la fila Respaldo, en el idioma activo. Getter de solo lectura, igual
## que option_values(): el panel dibuja lo que devuelve y la celda mide lo que se dibuja.
func backup_labels() -> Array:
	return [_tr("حفظ الورق على جهازك", "Guardar al equipo", "Save cards to device"),
		_tr("استرداد الورق من جهازك", "Cargar del equipo", "Load cards from device"),
		_tr("استيراد .ydc", "Importar .ydc", "Import .ydc"),
		_tr("تصدير .ydc", "Exportar .ydc", "Export .ydc")]


## Selector: valor centrado entre dos chevrones que indican que se puede cambiar.
func _draw_selector(box: Rect2, value: String, hot: bool) -> void:
	var color := GOLD_LIGHT if hot else GOLD
	var y := box.get_center().y
	for side: float in [-1.0, 1.0]:
		var x := box.get_center().x + side * (box.size.x / 2.0 - 16)
		draw_polyline(PackedVector2Array([Vector2(x - side * 3.5, y - 6), Vector2(x + side * 2.5, y), Vector2(x - side * 3.5, y + 6)]),
				Color(color, 0.9 if hot else 0.55), 2.0, true)
	var width := _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_label_mid(value, Vector2(box.get_center().x - width / 2.0, y), 16, Color.WHITE if hot else GOLD_LIGHT)


func _draw_slider(row := 0) -> void:
	var t := _slider_rect(row)
	var shown: float = [volume, voice_volume, sfx_volume][clampi(row, 0, 2)]
	var on := not muted or row != 0
	_round_rect(t, Color(0.0, 0.0, 0.0, 0.6), 4, Color(GOLD, 0.3))
	if shown > 0.0:
		_round_rect(Rect2(t.position, Vector2(maxf(t.size.x * shown, 8.0), t.size.y)), GOLD if on else Color(0.4, 0.35, 0.3), 4)
	var knob := Vector2(t.position.x + t.size.x * shown, t.get_center().y)
	var hot: bool = _hover == SLIDER_KEYS[clampi(row, 0, 2)] or (_dragging and _drag_row == row)
	var radius := 9.0 if hot else 8.0
	draw_circle(knob + Vector2(1, 2), radius, Color(0, 0, 0, 0.5), true, -1.0, true)
	draw_circle(knob, radius, GOLD_DARK, true, -1.0, true)
	draw_circle(knob, radius - 1.5, GOLD_LIGHT if hot else GOLD, true, -1.0, true)
	draw_circle(knob, 3, GOLD_DARK, true, -1.0, true)
	var text := "%d%%" % roundi(shown * 100)
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_label_mid(text, Vector2(_control_rect(row).end.x - 16 - width, t.get_center().y), 16, GOLD_LIGHT)


## Etiqueta del respaldo en dos lineas centradas: la frase árabe no cabe en una sola caja.
## La columna de valores. Son 240 y no 224 porque la etiqueta mas larga ("Revertir desbloqueo" a
## 16 px) mide 184 y con 224 solo cabian 180: se salia 4 px en los dos layouts. 240 deja 196, que
## son 12 px de aire para la proxima metrica o la proxima traduccion. Cortar la etiqueta seria peor.
func _control_x() -> float:
	return CONTROL_X


func _label_wrapped(text: String, box: Rect2, size: int, color: Color) -> void:
	var parts := text.split(" ", false)
	var mid := int(ceil(parts.size() / 2.0))
	var lines := [" ".join(parts.slice(0, mid)), " ".join(parts.slice(mid))]
	for i in lines.size():
		var line: String = lines[i]
		if line == "":
			continue
		var width := _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var y := box.get_center().y + (-size * 0.55 if i == 0 else size * 0.75)
		_label_mid(line, Vector2(box.get_center().x - width / 2.0, y), size, color)


## Texto centrado verticalmente en `left_mid.y` (por altura de letra, no por linea base).
func _label_mid(text: String, left_mid: Vector2, size: int, color: Color) -> void:
	var pos := Vector2(left_mid.x, left_mid.y + _baseline(size))
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.7))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _baseline(size: int) -> float:
	return (_font.get_ascent(size) - _font.get_descent(size)) / 2.0


func _round_rect(rect: Rect2, fill: Color, radius: int, border := Color.TRANSPARENT) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(1)
	draw_style_box(box, rect)


## Filete: dos lineas que se desvanecen hacia fuera y un rombo en el centro.
func _rule(mid: float, y: float, half: float) -> void:
	for dir: float in [-1.0, 1.0]:
		draw_polyline_colors(PackedVector2Array([Vector2(mid + dir * 10.0, y), Vector2(mid + dir * half, y)]),
				PackedColorArray([Color(GOLD, 0.8), Color(GOLD, 0.0)]), 1.5, true)
	_diamond(Vector2(mid, y), 5.0, GOLD_LIGHT)


func _title_text(text: String, center: Vector2, size: int) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(center.x - w / 2.0, center.y)
	draw_string_outline(_font, pos + Vector2(2, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, 0.6))
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, OUTLINE)
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, GOLD)


func _diamond(c: Vector2, d: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0),
			c + Vector2(0, d), c + Vector2(-d, 0)]), color)


## Rasteriza el SVG a 4x y mide su centroide de alfa: `offset` (en fracciones del tamano)
## desplaza el icono para que su centro visual, no su caja, quede en el centro del medallon.
static func _rasterize(svg: String) -> Dictionary:
	var image := Image.new()
	image.load_svg_from_string(svg, 4.0)
	var sum := Vector2.ZERO
	var total := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var a := image.get_pixel(x, y).a
			if a > 0.0:
				sum += Vector2(x + 0.5, y + 0.5) * a
				total += a
	var size := Vector2(image.get_size())
	var centroid := sum / total if total > 0.0 else size / 2.0
	return {"tex": ImageTexture.create_from_image(image), "offset": (size / 2.0 - centroid) / size.x}
