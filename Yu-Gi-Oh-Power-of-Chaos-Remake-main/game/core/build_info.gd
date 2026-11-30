class_name BuildInfo
extends RefCounted
## Rotulo con la version de la compilacion: lo escribe el CI en build_version.txt
## (0.48.<run>-custom-android, el mismo versionName del APK) y en desarrollo vale
## application/config/version de project.godot. Sirve para saber de que version es
## una captura; no captura entrada (mouse_filter IGNORE) y va en una esquina.

const STAMP_PATH := "res://build_version.txt"


static func text() -> String:
	if FileAccess.file_exists(STAMP_PATH):
		var stamped := FileAccess.get_file_as_string(STAMP_PATH).strip_edges()
		if stamped != "":
			return stamped
	return str(ProjectSettings.get_setting("application/config/version", "dev"))


## Esquina del rotulo: abajo a la izquierda (titulo) o arriba a la derecha (duelo).
static func make_label(top_right := false) -> Label:
	var label := Label.new()
	label.name = "BuildVersionLabel"
	label.text = text()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.size = Vector2(240, 18)
	if top_right:
		# En el duelo: pequena y tenue, sin tapar tablero ni el boton de chat.
		label.modulate = Color(1, 1, 1, 0.65)
		label.add_theme_font_size_override("font_size", 12)
		label.position = Vector2(552, 6)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		label.modulate = Color(1, 1, 1, 0.9)
		label.add_theme_font_size_override("font_size", 14)
		label.position = Vector2(8, 578)
	return label
