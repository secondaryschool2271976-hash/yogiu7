extends SceneTree
## Chequeo de regresion de las caras sueltas. UNRUN 2026-12-14: escrito sin rig, para que lo corra
## quien tenga los datos del juego.
##
##   godot --headless --path <game> --script res://tests/card_faces_check.gd
##
## QUE CUENTA COMO "RESUELVE"
## Un stem resuelve si, para el estilo activo, las dos caras que el juego dibuja existen y se
## decodifican: la grande (res://common/card/<stem>, 200x290) y la mini (res://common/mini/<stem>,
## 50x72). No basta con que el archivo exista: se exige textura no nula y con el tamano esperado,
## porque una cara que existe y no decodifica se ve como un hueco, que es justo el fallo que hay que
## cazar.
##
## QUE IMPRIME
## Una linea por stem que falla, con el motivo, y al final:
##   CARD_FACES stems=<n> big_ok=<n> mini_ok=<n> failed=<n>
## failed=0 es el unico resultado que vale como pase.

const BIG := Vector2i(200, 290)
const MINI := Vector2i(50, 72)


func _init() -> void:
	var stems := Assets.card_face_stems()
	var from_zip: int = Assets.card_pack_count()
	var big_ok := 0
	var mini_ok := 0
	var failed := 0
	for stem: String in stems:
		var why := _check(stem)
		if why == "":
			big_ok += 1
			mini_ok += 1
		else:
			failed += 1
			print("FAIL ", stem, " ", why)
	print("CARD_FACES stems=%d pack_count=%d big_ok=%d mini_ok=%d failed=%d" % [stems.size(), from_zip, big_ok, mini_ok, failed])
	quit(0 if failed == 0 else 1)


func _check(stem: String) -> String:
	if not Assets.exists("res://common/card/" + stem):
		return "big_missing"
	if not Assets.exists("res://common/mini/" + stem):
		return "mini_missing"
	var big := Assets.texture("res://common/card/" + stem)
	if big == null:
		return "big_undecodable"
	if big.get_size() != Vector2(BIG):
		return "big_size=%s" % str(big.get_size())
	var mini := Assets.texture("res://common/mini/" + stem)
	if mini == null:
		return "mini_undecodable"
	if mini.get_size() != Vector2(MINI):
		return "mini_size=%s" % str(mini.get_size())
	return ""
