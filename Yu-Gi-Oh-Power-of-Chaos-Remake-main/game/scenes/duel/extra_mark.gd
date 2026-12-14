extends RefCounted
## The green dot that says "something in this Extra Deck can be Special Summoned right now", and the same dot
## on the card that has the route inside the pile window.
##
## ASKED FOR BY THE PLAYER, TWICE (2026-12-14, telegram 126703105): «قولتلك خلي نقطة خضرا تظهر على رزمة
## الاستدعاء والورقة المتاح استدعيها لما يكون هناك طريقة للاستدعاء الخاص وليس الدمج فقط» - a green mark on the
## summon pile AND on the card that can be summoned, whenever a special-summon route exists, not only Fusion.
##
## ONE ANSWER FOR BOTH MARKS. The state is DuelPortF.extra_deck_summonable, and it is the SAME list the pile
## menu offers from (_m_extra_act_slots -> CustomCardEffects.can_special_summon with LOC_FUSION), so the mark
## cannot say "summonable" while the tap opens nothing, and cannot stay dark while the tap would summon.
## That list is not Fusion-only: 2554 Egyptian God Slime is summoned by tributing a Level 10 Aqua with 0 ATK
## (custom_effects_monsters_1.gd:266), 2513/2514 Armityle by contact fusion (:219), 2686-2692 by their own
## two-and-three-monster routes (:303-310). Each is a different route and every one of them lights the dot.
##
## THE GATE, and why it is not just the flag. extra_deck_summonable is a pure state read: it stays true in the
## Battle Phase and on the opponent's turn, where the tap really does open nothing. The pile's own offer
## (duel_port_m.gd f5710d0 loc 12) is gated on the Main phases, so the mark is gated the same way: the mark
## and the tap answer the same question.

## Colour of the dot. The harness's frame reader counts a mark sprite by this colour (g > 0.9, r < 0.5,
## b < 0.6 on the sprite's modulate), so it is the one place the colour is written.
const GREEN := Color(0.10, 1.00, 0.20)
## Edge of the dot, drawn dark so the green still reads over the light card art.
const EDGE := Color(0.03, 0.16, 0.04)
const RADIUS := 7.0
const TEXTURE_PX := 28

static var _disc: ImageTexture


## Does the pile of seat `p` offer a Special Summon RIGHT NOW? Phase and turn are the offer's own gates
## (duel_port_m.gd f5710d0 loc 12 asks the Main phases); the card list is the resolver's.
static func offers(duel, p: int) -> bool:
	if duel == null:
		return false
	var tp := int(duel.m.u8(0xa133f2))
	var phase := (tp >> 1) & 7
	if phase != 2 and phase != 4:
		return false
	if (tp & 1) != (p & 1):
		return false
	return bool(duel.extra_deck_summonable(p & 1))


## A white disc with a dark rim, tinted by the sprite's modulate. Generated once: the project ships no
## "dot" art and inventing a file for it would put a binary in the tree for eight pixels of colour.
static func disc() -> Texture2D:
	if _disc == null:
		var n := TEXTURE_PX
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var c := (n - 1) / 2.0
		for y in n:
			for x in n:
				var d := Vector2(x - c, y - c).length()
				if d > c:
					continue
				# 1 px of soft edge on the outside, a 2 px dark rim, then the solid core.
				var edge := clampf(c - d, 0.0, 1.0)
				var rim := clampf(d - (c - 2.5), 0.0, 1.0)
				var col := EDGE.lerp(Color(1, 1, 1), 1.0 - rim)
				col.a = edge
				img.set_pixel(x, y, col)
		_disc = ImageTexture.create_from_image(img)
	return _disc


## The dot as a sprite for the board: a child of the node that draws the pile, centred on `at`.
static func sprite(at: Vector2, radius := RADIUS) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = disc()
	s.position = at
	s.scale = Vector2.ONE * (radius * 2.0 / float(TEXTURE_PX))
	s.modulate = GREEN
	# The rim is part of the texture, so a plain blend keeps the dot solid over bright art. The material is
	# set because the frame reader identifies a mark by having one.
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	s.material = mat
	s.z_index = 2
	return s
