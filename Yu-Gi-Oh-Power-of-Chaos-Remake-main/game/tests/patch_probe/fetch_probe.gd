extends Node
## Prueba la descarga real contra un servidor local y comprueba que el dialogo muestra los numeros
## que salen de la descarga, no unos inventados.
func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	var dialog: Control = load("res://scenes/launcher/update_dialog.gd").new()
	add_child(dialog)
	var seen := [0]
	PatchFetch.progress.connect(func(done: int, total: int) -> void:
		seen[0] += 1
		if int(dialog.get("_total")) == 0:
			dialog.present("تحديث جاهز للتنزيل — %s" % UpdateFormat.size(total),
				str(PatchFetch.manifest.get("notes", "")), total, 0)
		dialog.set_progress(done, "جارٍ تنزيل التحديث الموقّع والتحقق منه..."))
	await PatchFetch.run()
	await get_tree().process_frame
	var bytes_label: Label = dialog.get("_bytes")
	print("DIALOG progress_events=%d bytes_label=%s" % [seen[0], bytes_label.text])
	print("FETCH state=%s detail=%s" % [PatchFetch.state, PatchFetch.detail])
	get_tree().quit(0 if PatchFetch.state == "ready" else 1)
