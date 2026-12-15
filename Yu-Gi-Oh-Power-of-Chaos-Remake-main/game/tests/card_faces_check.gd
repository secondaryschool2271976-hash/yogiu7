extends Node
## Chequeo de regresion de las caras sueltas. Corre como ESCENA, no como --script, porque necesita
## los autoloads (Assets, Paths, CardDB) y con --script no existen.
##
##   godot --headless --path game res://tests/card_faces_check.tscn -- --data=/path/to/data
##
## QUE CUENTA COMO "RESUELVE"
## Un stem resuelve si las dos caras que el juego dibuja existen y se decodifican: la grande
## (common/card/<stem>, 200x290) y la mini (common/mini/<stem>, 50x72). No basta con que
## el archivo exista: se exige textura no nula y con el tamano esperado, porque una cara que existe y
## no decodifica se ve como un hueco, que es justo el fallo que hay que cazar.
##
## QUE IMPRIME
## Una linea por stem que falla, con el motivo, y al final:
##   CARD_FACES stems=<n> loose=<n> big_ok=<n> mini_ok=<n> failed=<n>
## `loose` es cuantas caras se resolvieron por archivo suelto y no por el zip. failed=0 es el unico
## resultado que vale como pase; sale con codigo != 0 en cualquier otro caso.

const BIG := Vector2i(200, 290)
const MINI := Vector2i(50, 72)


## Los stems salen del ARCHIVO, no del directorio de caras sueltas. Enumerar el directorio hace el
## chequeo vacio: quitar una cara la saca de la lista y el pase sale verde con una carta menos. El
## archivo es la lista de cartas que deben existir; el directorio es solo de donde se leen.
const STEMS_MANIFEST := "res://assets/cards/faces/stems.txt"


func _expected_stems() -> PackedStringArray:
	# 1) el manifiesto que escribe build_card_faces.py: sigue ahi aunque el archivo se haya borrado,
	#    que es justo el estado que hay que poder comprobar;
	if FileAccess.file_exists(STEMS_MANIFEST):
		var out := PackedStringArray()
		for line: String in FileAccess.get_file_as_string(STEMS_MANIFEST).split("\n"):
			var stem := line.strip_edges().to_lower()
			if stem != "" and stem != "card_ura":
				out.append(stem)
		if not out.is_empty():
			return out
	# 2) el archivo, mientras siga viajando.
	return _zip_stems()


func _zip_stems() -> PackedStringArray:
	var stems := PackedStringArray()
	var zip_path := "res://assets/cards/arabic_cards.zip"
	if not FileAccess.file_exists(zip_path):
		print("CARD_FACES note: the archive is absent, enumerating the loose faces only")
		return Assets.card_face_stems()
	var reader := ZIPReader.new()
	if reader.open(zip_path) != OK:
		print("CARD_FACES note: the archive did not open, enumerating the loose faces only")
		return Assets.card_face_stems()
	for entry: String in reader.get_files():
		if entry.ends_with("/"):
			continue
		var stem := entry.get_file().get_basename().to_lower()
		# card_ura es el dorso, no una cara: el loader lo excluye a proposito del camino de caras
		# sueltas y se resuelve por el camino de dorsos.
		if stem != "" and stem != "card_ura" and not stems.has(stem):
			stems.append(stem)
	reader.close()
	return stems


func _ready() -> void:
	var stems := _expected_stems()
	var loose := 0
	var big_ok := 0
	var mini_ok := 0
	var failed := 0
	for stem: String in stems:
		var why := _check(stem)
		if why == "":
			big_ok += 1
			mini_ok += 1
			if FileAccess.file_exists("res://assets/cards/faces/" + stem + ".webpbin"):
				loose += 1
		else:
			failed += 1
			print("FAIL ", stem, " ", why)
	print("CARD_FACES stems=%d loose=%d big_ok=%d mini_ok=%d failed=%d" % [stems.size(), loose, big_ok, mini_ok, failed])
	get_tree().quit(0 if failed == 0 else 1)


func _check(stem: String) -> String:
	if not Assets.exists("common/card/" + stem):
		return "big_missing"
	if not Assets.exists("common/mini/" + stem):
		return "mini_missing"
	var big := Assets.texture("common/card/" + stem)
	if big == null:
		return "big_undecodable"
	if big.get_size() != Vector2(BIG):
		return "big_size=%s" % str(big.get_size())
	var mini := Assets.texture("common/mini/" + stem)
	if mini == null:
		return "mini_undecodable"
	if mini.get_size() != Vector2(MINI):
		return "mini_size=%s" % str(mini.get_size())
	return ""
