class_name DuelGeometry
extends RefCounted
## Coordenadas absolutas del PE (59ba98..59bbb8), viewport original800x600.
const FIELD_X := 230
const FIELD_SIZE := Vector2(50, 72)
const HAND_SIZE := Vector2(100, 145)
## Distancia del centro de la carta de mano al borde de pantalla (la carta se dibuja centrada en y).
## 28 = MEDIDO contra la fila de Magias/Trampas del rival, no elegido a ojo. Una carta de mano ocupa
## position + (-50,-72) .. +50,+73 (replay_viewer.gd _card: centred=false con offset (-50,-72)), asi que su
## borde inferior es HAND_INSET + HAND_BOTTOM; la fila S/T del rival (zonas 5-9) empieza en
## rival_field_top() = 140 - 36 = 104. Con 48 el borde inferior caia en 121 y tapaba 17 px de esa fila, y
## las dos ventanas medidas (750x562 = la de su captura, y 1280x720) dan el mismo 17 px logicos: no es un
## defecto de una resolucion. Con 28 queda en 101, 3 px por encima.
## 72 y 48 eran las dos capturas entre las que el usuario eligio antes de que existiera esta medida: no
## volver a ninguna de las dos sin repetirla.
const HAND_INSET := 28
## El borde inferior de una carta de mano dibujada con su centro en y=0 (ver HAND_INSET).
const HAND_BOTTOM := 73.0
## Own hand only (p0): 32 px lower than HAND_INSET, so the row sits on the bottom edge and the card is
## clipped (the user accepted the clipping). 16 is the lowest value where the card still reads: the name bar,
## the level stars and 3/4 of the art window stay visible, the own field row (bottom 496) and the deck pile
## (bottom 504) stay clear at rest, and the rightmost card's 32 px hover lift (top 479.5) clears the deck count
## digits (bottom 468). The opponent hand keeps HAND_INSET.
const HAND_INSET_OWN := 16
const PREVIEW_RECT := Rect2(5, 72, 200, 290)
const COLUMNS := [369, 447, 525, 603, 681]
const DECK := [Vector2(760, 460), Vector2(290, 140)]
const GRAVE := [Vector2(760, 360), Vector2(290, 240)]

## 540a90 usa200x290 antes de reducir la carta de mano a100x145.
static func hand_cursor_offset(p: int) -> Vector2:
	return Vector2(-50, -72) if p == 0 else Vector2(49, 71)

## Joey 45c280 (tabla 5db5e0) coloca la zona de campo aparte; Yugi y Kaiba comparten la suya.
const JOEY_FIELD := [Vector2(286, 353), Vector2(766, 236)]
const JOEY_EXCLUDED := [Vector2(762, 308), Vector2(292, 292)] # 45c280, tabla 5db5f0.

static func zone(p: int, z: int, game := "") -> Vector2:
	if z == 10:
		if game == "joey": return JOEY_FIELD[p]
		return Vector2(290, 360) if p == 0 else Vector2(760, 240)
	var column := z if z < 5 else z - 5
	if p == 1: column = 4 - column
	return Vector2(COLUMNS[column], [352, 248][p] if z < 5 else [460, 140][p])

## El borde superior de la fila de Magias/Trampas del rival (zonas 5-9): 140 - 36 = 104. Calculado, no
## escrito a mano, para que se mueva con las filas si algun dia se mueven.
static func rival_field_top() -> float:
	return zone(1, 5).y - FIELD_SIZE.y / 2.0

static func hand(p: int, i: int, count: int, raised: bool = false) -> Vector2:
	# 441de0: ancho original/2, centro525 y separación limitada a512.
	var span := mini((int(HAND_SIZE.x) + 8) * count, 512) - int(HAND_SIZE.x)
	var x := 525 - span / 2 * (1 if p == 0 else -1)
	if count > 1: x += (span * i / (count - 1)) * (1 if p == 0 else -1)
	var y := float(600 - HAND_INSET_OWN) if p == 0 else float(HAND_INSET)
	if raised:
		# La carta propia sube 32 hacia el campo. La del rival BAJABA 32, o sea hacia su propia fila S/T: un
		# toque sobre la mano del rival deslizaba un reverso encima de las Trampas, el mismo defecto que en
		# reposo y en el mismo sitio. Su levantamiento se limita a lo que queda libre hasta el borde de esa
		# fila (1 px de margen), asi que nunca puede cruzar rival_field_top() haga lo que haga HAND_INSET.
		y += -32.0 if p == 0 else minf(32.0, maxf(0.0, rival_field_top() - 1.0 - (HAND_INSET + HAND_BOTTOM)))
	return Vector2(x, y)

static func location(p: int, loc: int, i: int = 0, count: int = 1) -> Vector2:
	if loc < 11: return zone(p, loc + i if loc in [0, 5] else loc)
	if loc == 11: return hand(p, i, count)
	if loc == 12: return Vector2(290, 460) if p == 0 else Vector2(760, 140)
	if loc == 13: return DECK[p]
	if loc == 14: return GRAVE[p]
	if loc == 15: return Vector2(760, 298) if p == 0 else Vector2(290, 302)
	return Vector2(525, 300)

static func packed(value: int, duel: Duel) -> Vector2:
	var p := value & 1
	return location(p, (value >> 1) & 15, (value >> 5) & 511, duel.m.u8(DuelMem.pl(p) + 2))
