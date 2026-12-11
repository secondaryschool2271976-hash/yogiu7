extends Node
## El interruptor "pueden verme" en el lado del anfitrion: que se guarde, que la clave sea la que el
## hub va a escribir, y que con el apagado no salga ninguna instantanea aunque el relevo diga que hay
## espectadores.
##
## El relevo hace cumplir lo mismo por su cuenta (lista, attach y contador); esto prueba la mitad del
## anfitrion, que es la que puede seguir emitiendo si alguien cambia solo el relevo.
##
##   godot --headless --path <game dir> res://tests/duel_harness/allow_watch_probe.tscn
## Exit 1 si alguna comprobacion falla. Deja el valor original guardado al terminar.

const KEY_SECTION := "online"
const KEY_NAME := "allow_watch"

var _fails := 0


func _ready() -> void:
	var original: bool = LauncherSettings.allow_watch
	# 1. Ida y vuelta por disco: lo que el hub escribe es lo que el anfitrion lee al arrancar.
	LauncherSettings.set_allow_watch(false)
	LauncherSettings.reload_preferences()
	_check("apagado sobrevive a recargar", LauncherSettings.allow_watch, false)
	LauncherSettings.set_allow_watch(true)
	LauncherSettings.reload_preferences()
	_check("encendido sobrevive a recargar", LauncherSettings.allow_watch, true)

	# 2. La clave en el archivo, tal cual la va a escribir la pestana de ajustes.
	var config := ConfigFile.new()
	_check("el archivo de ajustes se puede leer", config.load(Paths.settings_path()), OK)
	_check("la clave es online/allow_watch", config.get_value(KEY_SECTION, KEY_NAME, "falta"), true)

	# 3. El candado del anfitrion: con el interruptor apagado y el relevo diciendo que hay siete
	#    espectadores, no sale nada. Sin esto, apagar el interruptor solo cambiaria la pantalla.
	LauncherSettings.set_allow_watch(false)
	Lan.observer_count = 7
	_check("apagado gana al contador del relevo", Lan.public_view_block_reason(), "watch_off")
	LauncherSettings.set_allow_watch(true)
	Lan.observer_count = 0
	_check("encendido con cero espectadores no emite", Lan.public_view_block_reason(), "no_observers")
	Lan.observer_count = 7
	_check("encendido con espectadores y sin relevo no emite", Lan.public_view_block_reason(), "no_relay")

	# 4. Y el envio real obedece al mismo candado.
	LauncherSettings.set_allow_watch(false)
	_check("_send_public_view se niega con el interruptor apagado", Lan._send_public_view(Lan.PUBLIC_VIEW, "{}"), false)

	# Restaurar: el archivo de ajustes es del jugador, no de la prueba.
	LauncherSettings.set_allow_watch(original)
	Lan.observer_count = 0
	print("ALLOWWATCH %s" % ("PASS" if _fails == 0 else "FAIL"))
	get_tree().quit(0 if _fails == 0 else 1)


func _check(label: String, got: Variant, want: Variant) -> void:
	if typeof(got) == typeof(want) and got == want:
		print("  ok   %s" % label)
	else:
		_fails += 1
		print("  !!   %s is %s, expected %s" % [label, str(got), str(want)])
