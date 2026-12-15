extends RefCounted
## Draws a corrected Arabic description over the text box of a packed card face.
##
## Why this exists: in a duel the only text a player gets is the card FACE, and for the Arabic faces that face is a
## scan from arab-duelists.com (assets/cards/arabic_cards.zip) whose printed description is baked into the pixels. A
## correction made in translations/arabic-cards.json therefore never reaches the duel - the panel shows the corrected
## row and the card in play still prints the old one. This composites the corrected row into the scan's own box.
##
## The pack is never rewritten (pack_art.py owns the zip and refuses to rewrite an entry): the composite is made in
## memory and cached per card.
##
## Fit: the box is fixed at the face's size, so the text has to fit it by wrapping. A description that does not fit
## at MIN_SIZE is LEFT ALONE and reported, because a clipped last line hides an effect the player cannot recover.

const BOX_SCAN_FROM := 0.35
const LIGHT := 0.72
const MIN_SIZE := 7
const MAX_SIZE := 9
const PAD := 2
## A row is "part of the box" while this much of it is light: a row that carries text is still mostly paper.
const ROW_KEEP := 0.30
const GROW_LIMIT := 14


static func _row_light(face: Image, y: int, x0: int, x1: int) -> float:
	var n := 0
	for x in range(x0, x1):
		var c: Color = face.get_pixel(x, y)
		if (c.r + c.g + c.b) / 3.0 > LIGHT:
			n += 1
	return float(n) / float(maxi(1, x1 - x0))


## How much of the strip just outside the box (left and right of it) is light. A bright ILLUSTRATION behind the box
## has light there too; the box does not, because the frame around it is coloured. This is what keeps a white burst of
## artwork from being read as part of the box.
static func _outside_light(face: Image, y: int, left: int, right: int) -> float:
	var w: int = face.get_width()
	var l0: int = maxi(0, left - 9)
	var l1: int = maxi(0, left - 2)
	var r0: int = mini(w, right + 3)
	var r1: int = mini(w, right + 10)
	var n := 0
	var lit := 0
	for x in range(l0, l1):
		n += 1
		if (face.get_pixel(x, y).r + face.get_pixel(x, y).g + face.get_pixel(x, y).b) / 3.0 > LIGHT:
			lit += 1
	for x in range(r0, r1):
		n += 1
		if (face.get_pixel(x, y).r + face.get_pixel(x, y).g + face.get_pixel(x, y).b) / 3.0 > LIGHT:
			lit += 1
	return float(lit) / float(maxi(1, n))


## The face's description box: a large light RECTANGLE in the lower part of the card. Rows with a long light run are
## grouped by where that run starts and ends, and the biggest group with the same edges wins - a bright illustration
## gives long runs too, but they wander in width, so they do not hold one rectangle. The rect is then grown up and
## down while the rows are still mostly paper AND the paper stays inside the rect, which puts the scan's own top text
## line inside the box instead of above it.
static func _box_rect_runs(face: Image) -> Rect2i:
	var w: int = face.get_width()
	var h: int = face.get_height()
	# Rows of the box that carry no text give a long light run with the box's own left/right edges; the rows between
	# text lines do the same, so a group is built from rows that agree on the edges even when text rows sit between
	# them. A bright illustration gives long runs too, but its edges wander, so it never holds one group.
	var groups: Array = []
	for y in range(int(h * BOX_SCAN_FROM), h):
		var run_start := -1
		var best_run := 0
		var best_start := -1
		for x in w:
			var c: Color = face.get_pixel(x, y)
			var light: bool = (c.r + c.g + c.b) / 3.0 > LIGHT
			if light:
				if run_start < 0:
					run_start = x
			elif run_start >= 0:
				var ln: int = x - run_start
				if ln > best_run:
					best_run = ln
					best_start = run_start
				run_start = -1
		if run_start >= 0:
			var ln2: int = w - run_start
			if ln2 > best_run:
				best_run = ln2
				best_start = run_start
		if best_run < int(w * 0.5):
			continue
		var e: int = best_start + best_run
		var joined := false
		for g in groups:
			if absi(best_start - int(g["start"])) <= 4 and absi(e - int(g["end"])) <= 4:
				g["start"] = mini(int(g["start"]), best_start)
				g["end"] = maxi(int(g["end"]), e)
				g["top"] = mini(int(g["top"]), y)
				g["bot"] = maxi(int(g["bot"]), y)
				g["rows"] = int(g["rows"]) + 1
				joined = true
				break
		if not joined:
			groups.append({"start": best_start, "end": e, "top": y, "bot": y, "rows": 1})
	var best: Dictionary = {}
	for g in groups:
		if int(g["rows"]) < 4 or int(g["bot"]) - int(g["top"]) < 12:
			continue
		if best.is_empty() or int(g["bot"]) > int(best["bot"]) \
				or (int(g["bot"]) == int(best["bot"]) and int(g["rows"]) > int(best["rows"])):
			best = g
	if best.is_empty():
		return Rect2i()
	var top := int(best["top"])
	var bot := int(best["bot"])
	var left := int(best["start"])
	var right := int(best["end"])
	var grown := 0
	while top > 0 and grown < GROW_LIMIT and _row_light(face, top - 1, left, right) > ROW_KEEP \
			and _outside_light(face, top - 1, left, right) < 0.35:
		top -= 1
		grown += 1
	grown = 0
	while bot < h - 1 and grown < GROW_LIMIT and _row_light(face, bot + 1, left, right) > ROW_KEEP \
			and _outside_light(face, bot + 1, left, right) < 0.35:
		bot += 1
		grown += 1
	return Rect2i(left, top, right - left + 1, bot - top + 1)


## Fallback for the faces the run detector cannot see: a dense Arabic description fills most of a row, so the box has
## no long unbroken run left (2500 carries 417 characters and its longest run is 137px). Here the box's rows are the
## rows that still have paper at the paper's own left and right edges - the ATK/DEF strip under the box has paper only
## on its right, so it stays out. Only used when the run detector finds nothing, so a card that already draws keeps
## exactly the box it had.
static func _box_rect_edges(face: Image) -> Rect2i:
	var w: int = face.get_width()
	var h: int = face.get_height()
	var lg: int = int(w * 0.07)
	var rg: int = int(w * 0.93)
	var top := -1
	var bot := -1
	for y in range(int(h * 0.5), h):
		if _row_light(face, y, lg, lg + 16) > 0.5 and _row_light(face, y, rg - 15, rg + 1) > 0.5:
			if top < 0:
				top = y
			bot = y
	if top < 0 or bot - top < 8:
		return Rect2i()
	var left := w
	var right := 0
	for y in range(top, bot + 1):
		for x in w:
			if _is_light(face.get_pixel(x, y)):
				left = mini(left, x)
				right = maxi(right, x)
	if left >= right or right - left < int(w * 0.4):
		return Rect2i()
	left = maxi(left, lg - 8)
	right = mini(right, rg + 8)
	# The ATK/DEF strip under the box is separated by a rule: a row whose ink runs across most of the box. The box
	# stops above it, because flattening that strip would delete the card's numbers - the one thing on the face a
	# player reads before anything else.
	var div := -1
	for y in range(bot, top, -1):
		var dark_run := 0
		var cur := 0
		for x in range(left, right + 1):
			if _is_light(face.get_pixel(x, y)):
				cur = 0
			else:
				cur += 1
				dark_run = maxi(dark_run, cur)
		if float(dark_run) > float(right - left + 1) * 0.55:
			div = y
			break
	if div > top + 12:
		bot = div - 1
	var grown := 0
	while top > 0 and grown < GROW_LIMIT and _row_light(face, top - 1, left, right) > ROW_KEEP \
			and _row_light(face, top - 1, left, left + 16) > 0.5:
		top -= 1
		grown += 1
	grown = 0
	while bot < h - 1 and grown < GROW_LIMIT and _row_light(face, bot + 1, left, right) > ROW_KEEP \
			and _row_light(face, bot + 1, left, left + 16) > 0.5 and (div < 0 or bot + 1 < div):
		bot += 1
		grown += 1
	return Rect2i(left, top, right - left + 1, bot - top + 1)


static func _is_light(c: Color) -> bool:
	return (c.r + c.g + c.b) / 3.0 > LIGHT


static func box_rect(face: Image) -> Rect2i:
	var box: Rect2i = _box_rect_runs(face)
	if box.size.x > 0:
		return box
	return _box_rect_edges(face)


## Erase the scan's text by tiling a text-free strip of the box's own paper over it, so the box keeps the scan's
## grain and tone instead of turning into a flat patch. Falls back to the box's mean colour when no strip is clean.
static func _flatten(face: Image, fill: Rect2i, box: Rect2i) -> void:
	var strip_h := 6
	var strip_y := box.position.y + box.size.y - strip_h - 1
	var clean := strip_y > box.position.y
	if clean:
		for y in range(strip_y, strip_y + strip_h):
			for x in range(box.position.x, box.position.x + box.size.x):
				var c: Color = face.get_pixel(x, y)
				if (c.r + c.g + c.b) / 3.0 < 0.55:
					clean = false
					break
			if not clean:
				break
	if clean:
		for y in range(fill.position.y, fill.position.y + fill.size.y):
			for x in range(fill.position.x, fill.position.x + fill.size.x):
				var sy: int = strip_y + ((y - fill.position.y) % strip_h)
				var sx: int = box.position.x + ((x - fill.position.x) % box.size.x)
				face.set_pixel(x, y, face.get_pixel(sx, sy))
		return
	var bg := Color(0, 0, 0, 0)
	var n := 0
	for y in range(box.position.y, box.position.y + box.size.y):
		for x in range(box.position.x, box.position.x + box.size.x):
			var c: Color = face.get_pixel(x, y)
			if (c.r + c.g + c.b) / 3.0 > LIGHT:
				bg += c
				n += 1
	bg = (bg / float(maxi(1, n))) if n > 0 else Color(0.93, 0.92, 0.86, 1)
	face.fill_rect(fill, bg)


## The ink colour the scan used: the darkest pixel inside the box.
static func _ink(face: Image, box: Rect2i) -> Color:
	var ink := Color(0.12, 0.11, 0.10, 1)
	var best := 1.0
	for y in range(box.position.y, box.position.y + box.size.y):
		for x in range(box.position.x, box.position.x + box.size.x):
			var c: Color = face.get_pixel(x, y)
			var lum: float = (c.r + c.g + c.b) / 3.0
			if lum < best:
				best = lum
				ink = c
	return ink


## Composite `text` into the face's box. Returns {"ok", "reason", "lines", "size", "box"}.
##
## A size that fails is not the end of the ladder. A paragraph taller than the box, glyphs that land outside it, or a
## size where nothing could be drawn are all fixed by trying the next size down, so those attempts continue instead of
## returning. 3073 is the measured case: its row spills at 9px and draws at 8px. Only a face whose box cannot be found
## stops the ladder, because the box is a property of the image and no font size finds one.
##
## Nothing is written to `face` until a size is accepted: every attempt measures its glyphs first, and only the
## accepted one flattens the box and blits. A caller that gets ok=false therefore gets its image back untouched.
static func composite(face: Image, text: String, font: Font, direction: int) -> Dictionary:
	var box: Rect2i = box_rect(face)
	if box.size.x <= 0:
		return {"ok": false, "reason": "no box found"}
	var inner := Rect2i(box.position + Vector2i(PAD, PAD), box.size - Vector2i(PAD * 2, PAD * 2))
	var ink: Color = _ink(face, box)
	var last_reason := ""
	for size_px in range(MAX_SIZE, MIN_SIZE - 1, -1):
		var para := TextParagraph.new()
		para.width = float(inner.size.x)
		para.direction = direction
		para.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		para.add_string(text, font, size_px)
		var total := int(ceil(para.get_size().y))
		if total > inner.size.y:
			last_reason = "does not fit at %dpx" % size_px
			continue
		var ts := TextServerManager.get_primary_interface()
		var span_top := 9999
		var span_bottom := -1
		var y0 := inner.position.y + maxi(0, (inner.size.y - total) / 2)
		var y_pen := 0.0
		var spacing: float = 0.0
		if para.has_method("get_line_spacing"):
			spacing = float(para.get_line_spacing())
		# Measure first, draw later: an attempt abandoned below must leave the face exactly as it arrived.
		var marks: Array = []
		for li in para.get_line_count():
			var lrid: RID = para.get_line_rid(li)
			var lsz: Vector2 = para.get_line_size(li)
			var ascent: float = lsz.y * 0.8
			if para.has_method("get_line_ascent"):
				ascent = float(para.get_line_ascent(li))
			var pen := Vector2(float(inner.position.x) + float(inner.size.x) - lsz.x, y0 + y_pen + ascent)
			y_pen += lsz.y + spacing
			var glyphs: Array = ts.shaped_text_get_glyphs(lrid)
			for g in glyphs:
				var gidx: int = int(g["index"])
				var gsize: int = int(g["font_size"])
				var gf: RID = g["font_rid"]
				var adv: float = float(g["advance"])
				var key := Vector2i(gsize, 0)
				ts.font_render_glyph(gf, key, gidx)
				var tidx: int = ts.font_get_glyph_texture_idx(gf, key, gidx)
				# Un glifo SIN textura devuelve -1 y pedir su imagen hace que el motor imprima
				# "Index p_texture_index = -1 is out of bounds" en cada nombre compuesto. Es el
				# ESPACIO (indice 3 en DejaVuSans, medido en tests/face_overlay_space): no hay nada que
				# dibujar y el avance ya lo da `adv`, asi que se salta la consulta en vez de pedir una
				# textura que no existe. El dibujo no cambia - la imagen sale byte a byte identica.
				if tidx < 0:
					pen.x += adv
					continue
				var atlas: Image = ts.font_get_texture_image(gf, key, tidx)
				if atlas == null:
					pen.x += adv
					continue
				var uv: Rect2 = ts.font_get_glyph_uv_rect(gf, key, gidx)
				if uv.size.x < 1.0 or uv.size.y < 1.0:
					pen.x += adv
					continue
				var goff: Vector2 = ts.font_get_glyph_offset(gf, key, gidx)
				var at := Vector2i(int(round(pen.x + g["offset"].x + goff.x)), int(round(pen.y + g["offset"].y + goff.y)))
				var src := Rect2i(int(uv.position.x), int(uv.position.y), int(uv.size.x), int(uv.size.y))
				if at.x + src.size.x <= 0 or at.y + src.size.y <= 0 or at.x >= face.get_width() or at.y >= face.get_height():
					pen.x += adv
					continue
				marks.append([atlas, src, at])
				span_top = mini(span_top, at.y)
				span_bottom = maxi(span_bottom, at.y + src.size.y)
				pen.x += adv
		if marks.is_empty():
			last_reason = "nothing drawn"
			continue
		if span_bottom > box.position.y + box.size.y or span_top < box.position.y:
			last_reason = "spilled out of the box"
			continue
		_flatten(face, box, box)
		for m in marks:
			_blit_glyph(face, m[0], m[1], m[2], ink)
		return {"ok": true, "reason": "", "lines": para.get_line_count(), "size": size_px, "box": box}
	return {"ok": false, "reason": last_reason if last_reason != "" else "does not fit at %dpx" % MIN_SIZE, "box": box}


## One glyph: the atlas region is a mask (alpha, or luminance when the atlas has no alpha channel).
static func _blit_glyph(dst: Image, atlas: Image, src: Rect2i, at: Vector2i, ink: Color) -> void:
	var has_alpha := atlas.detect_alpha() != Image.ALPHA_NONE
	for y in src.size.y:
		var dy: int = at.y + y
		if dy < 0 or dy >= dst.get_height():
			continue
		for x in src.size.x:
			var dx: int = at.x + x
			if dx < 0 or dx >= dst.get_width():
				continue
			var c: Color = atlas.get_pixel(src.position.x + x, src.position.y + y)
			var a: float = c.a if has_alpha else (c.r + c.g + c.b) / 3.0
			if a <= 0.02:
				continue
			var under: Color = dst.get_pixel(dx, dy)
			dst.set_pixel(dx, dy, Color(
				lerpf(under.r, ink.r, a),
				lerpf(under.g, ink.g, a),
				lerpf(under.b, ink.b, a),
				1.0))
