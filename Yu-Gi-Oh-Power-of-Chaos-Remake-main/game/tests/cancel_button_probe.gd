extends Node
## Dev tool: pulsa los botones del selector de lista como los pulsa un jugador y lee lo que el
## selector devuelve. Es el tramo que el arnes no alcanza: alli la respuesta viene del fixture.
##   -2 = Cancelar (solo cuando el texto impreso hace opcional el efecto): declina el efecto.
##   -1 = Eleccion automatica: NO es cancelar, elige el primer candidato.

func _pick(text: String, cancelable: bool) -> int:
	var got: Array[int] = []
	var picker: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	add_child(picker)
	picker.call("setup", "list", "اختر بطاقة", func(v: int) -> void: got.append(v),
		["Alpha", "Beta"], cancelable)
	await get_tree().process_frame
	await get_tree().process_frame
	var texts: Array[String] = []
	var target: Button = null
	for b: Button in _all_buttons(picker):
		texts.append(b.text)
		if b.text == text:
			target = b
	print("CANCEL_PROBE buttons=%s want=%s cancelable=%s" % [str(texts), text, str(cancelable)])
	if target == null:
		return 99
	target.emit_signal("pressed")
	await get_tree().process_frame
	return got[0] if got.size() > 0 else 98

func _all_buttons(n: Node) -> Array[Button]:
	var out: Array[Button] = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_all_buttons(c))
	return out

func _ready() -> void:
	Assets.lang = "a"
	var cancel := await _pick("إلغاء", true)
	var auto := await _pick("اختيار تلقائي", true)
	var no_cancel := await _pick("إلغاء", false)
	print("CANCEL_PROBE cancel_button=%d auto_button=%d cancel_absent_when_mandatory=%d" % [cancel, auto, no_cancel])
	var ok := cancel == -2 and auto == -1 and no_cancel == 99
	print("CANCEL_PROBE verdict=%s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
