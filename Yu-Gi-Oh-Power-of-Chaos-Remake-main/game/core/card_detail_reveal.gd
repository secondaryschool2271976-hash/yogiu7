extends RefCounted
## Panel nativo: Yu440ff0/Jo45a0b0, una palabra por tick en idiomas occidentales.
## La variante japonesa Yu45d580 consume cuatro glifos, sin contar formato ni BR.
## Presupuesto de la revelacion en SEGUNDOS de reloj, no en ticks. La clase no cuenta ticks: reparte
## el texto sobre este tiempo, asi que acaba igual de rapido a 60 fps que a 5. El tope de ticks por
## fotograma de las pantallas (NativeClock, 4 por fotograma) acota trabajo, y por debajo de 7.5 fps
## recortaba tambien el reloj: la revelacion se estiraba con el telefono lento. Medido antes del
## arreglo en tests/card_detail_reveal_time_test.gd: 45 palabras tardaban 1.500 s a 60 fps y 2.400 s
## a 5 fps.
##
## Un presupuesto fijo por texto hacia que un texto largo se revelara a un ritmo ilegible (90
## palabras a 120 palabras por segundo), asi que el ritmo tiene suelo: hasta 60 palabras se revelan
## en REVEAL_SECONDS, y de ahi arriba el ritmo se queda en REVEAL_WORDS_PER_SECOND (60 en 0.75 s)
## hasta el techo de REVEAL_MAX_SECONDS. Una sola constante y un solo clamp.
const REVEAL_SECONDS := 0.75
const REVEAL_MAX_SECONDS := 2.0
const REVEAL_WORDS_PER_SECOND := 80.0

var _ends := PackedInt32Array()
var _at := 0
var _elapsed := 0.0
var _duration := REVEAL_SECONDS
var visible := 0


func reset(text: String, japanese: bool) -> void:
	_ends.clear()
	_at = 0
	_elapsed = 0.0
	_duration = REVEAL_SECONDS
	visible = 0
	if Assets.lang == "a":
		visible = -1
		return
	var cursor := 0
	if japanese:
		var glyphs := 0
		while cursor < text.length():
			var letter := text[cursor]
			cursor += 1
			if letter in ["\n", "\r"]: continue
			glyphs += 1
			if glyphs % 4 == 0: _ends.append(cursor)
	else:
		while cursor < text.length():
			# BR no consume el presupuesto de palabras.
			while cursor < text.length() and text[cursor] in ["\n", "\r"]:
				cursor += 1
			var has_letter := false
			var start := cursor
			while cursor < text.length() and text[cursor] not in ["\n", "\r"]:
				var letter := text[cursor]
				cursor += 1
				if letter in [" ", "-"]:
					if has_letter: break
				else:
					has_letter = true
			if cursor > start: _ends.append(cursor)
	if text.length() > 0 and (_ends.is_empty() or _ends[-1] != text.length()):
		_ends.append(text.length())
	_duration = clampf(float(_ends.size()) / REVEAL_WORDS_PER_SECOND, REVEAL_SECONDS, REVEAL_MAX_SECONDS)


## Un fotograma de reloj: reparte el texto sobre REVEAL_SECONDS y no depende de cuantos ticks
## nativos haya dejado correr el fotograma. Devuelve los caracteres visibles, como step().
func advance(delta: float) -> int:
	if Assets.lang == "a":
		visible = -1
		return -1
	var total := _ends.size()
	if total <= 0:
		return visible
	_elapsed = minf(_elapsed + maxf(delta, 0.0), _duration)
	var want := total
	if _elapsed < _duration:
		want = int(floor(_elapsed / _duration * float(total)))
	want = clampi(want, 0, total)
	if want > _at:
		_at = want
		visible = _ends[_at - 1]
	return visible


## Un paso por llamada, sin reloj. Se queda para lo que ya lo llamaba; las tres pantallas del panel
## usan advance(delta), que es el camino que termina en REVEAL_SECONDS mire el fotograma o no.
func step() -> int:
	if Assets.lang == "a":
		visible = -1
		return -1
	if _at < _ends.size():
		visible = _ends[_at]
		_at += 1
	return visible
