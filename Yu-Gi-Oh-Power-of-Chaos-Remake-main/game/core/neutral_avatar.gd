extends RefCounted
## The picture drawn where a player has no avatar: a head and shoulders, centred on whatever disc the
## row draws behind it. One drawing for every surface that shows another player's name, so a missing
## picture looks the same everywhere and nobody reads an empty ring as a broken image.
##
## Drawn with arithmetic into a small Image and cached once: no art ships with the repository, and
## nothing is fetched, so a missing avatar cannot stall a row or load anything from a stranger.

const SIZE := 64
## The figure occupies the middle of the image and leaves a margin, because the row's button draws a
## ring around its icon and a figure that filled the button would cover the ring.
const HEAD_CENTER := Vector2(32.0, 24.0)
const HEAD_RADIUS := 9.0
const SHOULDER_CENTER_X := 32.0
const SHOULDER_TOP := 38.0
const SHOULDER_RX := 15.0
const SHOULDER_RY := 17.0
const INK := Color(0.74, 0.80, 0.88, 0.92)

static var _tex: ImageTexture = null


static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in SIZE:
		for x in SIZE:
			var px := float(x) + 0.5
			var py := float(y) + 0.5
			var hx := px - HEAD_CENTER.x
			var hy := py - HEAD_CENTER.y
			if hx * hx + hy * hy <= HEAD_RADIUS * HEAD_RADIUS:
				img.set_pixel(x, y, INK)
				continue
			var sx := (px - SHOULDER_CENTER_X) / SHOULDER_RX
			var sy := (py - SHOULDER_TOP) / SHOULDER_RY
			if sy >= 0.0 and sx * sx + sy * sy <= 1.0:
				img.set_pixel(x, y, INK)
	_tex = ImageTexture.create_from_image(img)
	return _tex
