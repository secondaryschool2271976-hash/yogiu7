extends Node
## Dev tool: mide la caja del nivel del tablero contra la franja libre (x=180 a x=288).
## Imprime el ancho de las dos formas del texto y donde queda la caja con el texto mas largo,
## para no decidir a ojo si cabe.

func _ready() -> void:
	Assets.lang = "a"
	var font := Assets.ui_font(700)
	var cases := ["المستوى 1", "المستوى 9", "المستوى 10", "المستوى 12", "المستوى 99", "المستوى 1 · 0/4", "المستوى 9 · 9/9"]
	var band := 288.0 - 180.0
	for c in cases:
		var tw := font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var box: float = maxf(66.0, tw + 6.0)
		var x: float = 196.0
		if x + box > 286.0:
			x = maxf(180.0, 286.0 - box)
		print("FIT text=[%s] text_w=%.1f box=%.1f x=%.1f right=%.1f band=%.1f fits=%s" % [
			c, tw, box, x, x + box, band, str(x >= 180.0 and x + box <= 286.0)])
	print("FIT RESULT done")
	get_tree().quit(0)
