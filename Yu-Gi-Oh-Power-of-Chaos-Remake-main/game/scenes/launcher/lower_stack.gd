class_name LowerStack
## La aritmetica de la pila inferior de un launcher, en un solo sitio para las DOS pantallas que
## la tienen (launcher.gd en escritorio, launcher_android.gd en telefono). Antes cada una llevaba
## su copia de los mismos numeros y las dos se desincronizaron del pie: el heroe acababa encima de
## la fila de la version. Aqui solo hay cuentas; los anchos, las fuentes y el relleno siguen siendo
## de cada pantalla, porque son lo unico que de verdad cambia entre las dos.
##
## Escalones, del mas holgado al mas apretado: separacion entre filas, alto del heroe, alto de las
## filas del dock y separacion entre ellas.
const STEPS := [
	{"gap": 8.0, "hero": 50.0, "row": 34.0, "row_gap": 10.0},
	{"gap": 6.0, "hero": 46.0, "row": 32.0, "row_gap": 8.0},
	{"gap": 4.0, "hero": 42.0, "row": 30.0, "row_gap": 6.0},
	{"gap": 2.0, "hero": 36.0, "row": 28.0, "row_gap": 4.0},
	{"gap": 2.0, "hero": 32.0, "row": 26.0, "row_gap": 2.0},
]


## Reparto de `count` botones en `rows` filas lo mas parejas posible, como rangos [lo, hi).
static func splits(count: int, rows: int) -> Array:
	var out: Array = []
	if count <= 0 or rows <= 0:
		return out
	var per: int = maxi(1, ceili(float(count) / float(rows)))
	var at: int = 0
	while at < count:
		out.append([at, mini(at + per, count)])
		at += per
	return out


## Alto real de un bloque de filas: cada fila por su alto mas la separacion entre ellas.
static func block_height(rows: int, row_h: float, row_gap: float) -> float:
	if rows <= 0:
		return 0.0
	return row_h * float(rows) + row_gap * float(rows - 1)


## Alto real de una fila que no es del dock. Se usa el tamano que ya tiene si lo tiene: en una
## etiqueta con ajuste de linea, el minimo combinado medido con ancho 0 es el alto de todas sus
## lineas envueltas, y eso metia una fila de estado de 360 px en una pila de tres filas.
static func row_height(c: Control) -> float:
	if c == null:
		return 0.0
	if c.size.y >= 1.0:
		return c.size.y
	return maxf(c.get_combined_minimum_size().y, 1.0)


## Alto que necesita la pila con ese numero de filas de dock y ese escalon. `hero_min` es el alto
## minimo REAL del boton (no se puede pedir menos: su fuente y su relleno mandan).
static func need(rows: int, step: Dictionary, hero_on: bool, hero_min: float) -> float:
	var total: float = block_height(rows, float(step["row"]), float(step["row_gap"])) + float(step["gap"])
	if hero_on:
		total += maxf(float(step["hero"]), hero_min) + float(step["gap"])
	return total


## El escalon mas holgado con el que la pila cabe en `available` px por encima del pie; si ninguno
## cabe, el mas apretado (el que llama decide entonces si sube la pila entera).
static func pick(rows: int, hero_on: bool, hero_min: float, extra_h: float, available: float) -> Dictionary:
	for step: Dictionary in STEPS:
		if need(rows, step, hero_on, hero_min) + extra_h <= available:
			return step
	return STEPS[STEPS.size() - 1]
