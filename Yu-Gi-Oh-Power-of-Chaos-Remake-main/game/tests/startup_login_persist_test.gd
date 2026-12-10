extends Node
## El cuadro de login de arranque no debe volver en el segundo arranque.
##
## Arranque 1: el jugador cierra el cuadro, que es lo que hace online_hub.gd (pone
## Online.startup_prompt_dismissed = true) y la preferencia se guarda.
## Arranque 2: se lee lo que un proceso nuevo leeria del disco y se aplica la misma puerta que
## usan launcher.gd y launcher_android.gd:
##   not Online.is_logged_in() and not Online.startup_prompt_dismissed
##
##   xvfb-run -a godot --path game res://tests/startup_login_persist_test.tscn
##
## Escena y no --script: en modo --script los autoloads no existen como identificadores.
##
## Rojo antes del arreglo: la bandera vive solo en memoria, la clave no esta en el archivo, y la
## puerta del segundo arranque queda abierta. Las dos primeras comprobaciones fallan ahi; la
## tercera solo existe cuando el arreglo esta puesto, y comprueba que la recarga la trae del disco.

var failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		failures += 1
	print("%s %s%s" % ["ok   " if ok else "FALLA", name, "" if ok else " -> " + detail])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Arranque 1: el jugador cierra el cuadro de login y se guardan las preferencias.
	LauncherSettings.reload_preferences()
	Online.startup_prompt_dismissed = true
	LauncherSettings.save_preferences()

	# Arranque 2: memoria limpia; se lee el archivo como lo haria un proceso nuevo.
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	var dismissed_on_disk := bool(config.get_value("online", "startup_prompt_dismissed", false))
	_check("la clave esta en el archivo", dismissed_on_disk,
			"clave ausente en " + Paths.settings_path() + " tras cerrar el cuadro")
	var gate: bool = not Online.is_logged_in() and not dismissed_on_disk
	_check("el segundo arranque no abre el cuadro", not gate,
			"la puerta del cuadro sigue abierta tras cerrarlo una vez")
	if "startup_prompt_dismissed" in LauncherSettings:
		LauncherSettings.reload_preferences()
		_check("la recarga trae la bandera del disco", LauncherSettings.startup_prompt_dismissed,
				"reload_preferences dejo la bandera en false")
	print("login de arranque: %s" % ("todas las comprobaciones pasan" if failures == 0 else "%d fallan" % failures))
	get_tree().quit(0 if failures == 0 else 1)
