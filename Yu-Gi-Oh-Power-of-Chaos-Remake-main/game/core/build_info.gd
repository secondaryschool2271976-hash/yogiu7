class_name BuildInfo
extends RefCounted
## Rotulo con la version de la compilacion: lo escribe el CI en build_version.txt
## (0.48.<run>-custom-android, el mismo versionName del APK) y en desarrollo vale
## application/config/version de project.godot. Sirve para saber de que version es
## una captura; no captura entrada (mouse_filter IGNORE) y va en una esquina.

const STAMP_PATH := "res://build_version.txt"

const INFO_PATH := "res://build_info.json"

## MARCA DE ENTREGA (2026-12-18). Este comentario existe para que el cuerpo cambie y el parche 3
## tenga algo que llevar: la prueba no es el cambio, es que el parche llegue, se instale y se monte,
## y la unica prueba visible que tiene el jugador es la linea del pie, que pasa a leer el numero de
## parche cuando hay uno montado. Sin cambio de contenido no hay parche que cortar.


## EL CODIGO DE VERSION DE ESTA COMPILACION, en el espacio de numeros de su plataforma: un build
## de Android lleva `android_version_code` y uno de PC `pc_version_code`, y los dos no se comparan
## entre si. ESTE ES EL UNICO LECTOR DE ESE CAMPO. Medido 2026-12-16: patch_boot leia solo
## `android_version_code` mientras patch_fetch leia el de su plataforma, asi que en PC el
## descargador aceptaba el parche (base 84) y el montador lo rechazaba (have=0) - el parche se
## bajaba, se instalaba y no se montaba nunca. Dos lectores del mismo campo es como se rompio.
static func version_code(platform := "") -> int:
	if not FileAccess.file_exists(INFO_PATH):
		return 0
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(INFO_PATH))
	if not (info is Dictionary):
		return 0
	var plat := platform if platform != "" else platform_id()
	var key := "pc_version_code" if plat == "pc" else "android_version_code"
	return int(info.get(key, 0))


## Que plataforma corre este cliente, con la misma palabra que usa el manifiesto del parche.
static func platform_id() -> String:
	return "pc" if not OS.has_feature("android") else "android"


static func text() -> String:
	if FileAccess.file_exists(STAMP_PATH):
		var stamped := FileAccess.get_file_as_string(STAMP_PATH).strip_edges()
		if stamped != "":
			return stamped
	return str(ProjectSettings.get_setting("application/config/version", "dev"))


## Texto con una sola "v" inicial, para cualquier pantalla.
static func display() -> String:
	var stamp := display_text()
	return stamp if stamp.begins_with("v") else "v" + stamp


## El rotulo que se lee en pantalla, con la plataforma que corre de verdad.
##
## Una compilacion de PC lleva el MISMO sufijo de plataforma que el APK ("-android", o
## "-custom-android" cuando el CI escribe el sello) porque el CI compila las dos desde el mismo
## project.godot y una sola cadena. En Windows eso se lee como una version de telefono: el rotulo
## del launcher decia "v2.3.6-ʂĦαdow-android" en un .exe, y el dueno lo reporto el 2026-12-18.
## Aqui se corrige SOLO al dibujar. text() sigue devolviendo la cadena exacta: es la que comparan
## el feed de actualizaciones y el manifiesto del parche, y cambiar su valor por una etiqueta mas
## bonita romperia esa comparacion sin que se note.
static func display_text() -> String:
	var stamp := text()
	if platform_id() != "pc":
		return stamp
	for suffix: String in ["-custom-android", "-android"]:
		if stamp.ends_with(suffix):
			return stamp.substr(0, stamp.length() - suffix.length()) + suffix.replace("android", "pc")
	return stamp


## Esquina del rotulo: abajo a la izquierda (titulo) o arriba a la derecha (duelo).
static func make_label(top_right := false) -> Label:
	var label := Label.new()
	label.name = "BuildVersionLabel"
	label.text = display_text()
	# Fuente explicita del proyecto, no la del tema por defecto ni un fallback del sistema: si el
	# rotulo cae en otra fuente, el texto (que lleva letras fuera de ASCII) se dibuja distinto o
	# con cuadros en un telefono con otro tipo de letra instalado.
	label.add_theme_font_override("font", Assets.ui_font(700))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.size = Vector2(240, 18)
	# Se suele anadir antes que el arte de la escena (titulo, fondos): sin z alto queda
	# tapado y la version no se ve. Sigue bajo los CanvasLayer de dialogos y overlays.
	label.z_index = 4096
	if top_right:
		# En el duelo: pequena, en la esquina, y sobre el arte de las cartas del rival. A 12 pt y al
		# 65% de opacidad el texto se perdia en el dibujo: en una captura parecia un rotulo cortado y
		# roto. Lleva una placa oscura pegada a las letras - mismo tamano, misma esquina, mismo borde
		# derecho en x=792 - para que se lea sin tapar mas tablero del que ya tapaba.
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.93, 0.95))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var font: Font = label.get_theme_font("font")
		var tw := 150.0
		if font != null:
			tw = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(0.03, 0.045, 0.08, 0.80)
		plate.set_corner_radius_all(3)
		plate.content_margin_left = 5.0
		plate.content_margin_right = 5.0
		plate.content_margin_top = 1.0
		plate.content_margin_bottom = 1.0
		label.add_theme_stylebox_override("normal", plate)
		label.size = Vector2(ceilf(tw) + 10.0, 18)
		label.position = Vector2(792.0 - label.size.x, 6)
	else:
		label.modulate = Color(1, 1, 1, 0.9)
		label.add_theme_font_size_override("font_size", 14)
		label.position = Vector2(8, 578)
	return label


## Rotulo destacado de la pantalla principal: va en su propia capa para que
## ningun arte, panel o efecto del titulo lo tape.
static func make_badge() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "BuildVersionLayer"
	layer.layer = 120
	var label := Label.new()
	label.name = "BuildVersionBadge"
	label.text = display()
	# Misma razon que en make_label: fuente del proyecto, fijada aqui, no la del sistema.
	label.add_theme_font_override("font", Assets.ui_font(700))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.06, 0.95))
	label.add_theme_constant_override("outline_size", 8)
	label.size = Vector2(420, 34)
	label.position = Vector2(12, 548)
	layer.add_child(label)
	return layer
