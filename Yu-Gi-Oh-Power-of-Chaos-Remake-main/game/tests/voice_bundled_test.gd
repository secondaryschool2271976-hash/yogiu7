extends SceneTree
## Prueba ejecutada: el doblaje arabe empaquetado (res://assets/voice_ar) se resuelve y carga como stream.
## Uso: godot --headless --main-pack PowerOfChaos.pck -s res://tests/voice_bundled_test.gd  (o --path game)

func _initialize() -> void:
	var fails := 0
	var assets: Node = root.get_node("Assets")
	assets.reindex()
	var audio: Node = root.get_node("Audio")
	var total := 0
	for game in ["joey", "kaiba", "yugi"]:
		var dir := DirAccess.open("res://assets/voice_ar/%s/voice/a/internal" % game)
		if dir == null:
			print("FAIL no dir ", game); fails += 1; continue
		for f in dir.get_files():
			if f.get_extension() != "dubogg": continue
			total += 1
			var rel := "%s/voice/a/internal/%s.ogg" % [game, f.get_basename()]
			assets.lang = "a"
			var p: String = assets.resolve(rel)
			if p == "" or not p.begins_with("res://assets/voice_ar/"):
				print("FAIL resolve ", rel, " -> ", p); fails += 1; continue
			var s: Variant = audio._load(p)
			if s == null or not (s is AudioStreamOggVorbis) or s.get_length() <= 0.05:
				print("FAIL stream ", rel); fails += 1
	print("voice_bundled_test files=%d fails=%d" % [total, fails])
	if total != 193: fails += 1; print("FAIL expected 175")
	print("RESULT ", "PASS" if fails == 0 else "FAIL")
	quit(0 if fails == 0 else 1)
