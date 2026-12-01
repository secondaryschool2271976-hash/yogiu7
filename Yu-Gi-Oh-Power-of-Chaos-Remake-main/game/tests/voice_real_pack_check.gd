extends SceneTree
## Comprobacion manual con archivos reales: godot --headless --path game --script res://tests/voice_real_pack_check.gd -- <dir con <juego>/voice/{e,a}>
## Para cada linea de data/<juego>/voice/a/internal comprueba lang a -> voice/a y lang e -> voice/e; para una linea sin doblaje, a -> voice/e.
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var A: Node = root.get_node("Assets")
	var dir := OS.get_cmdline_user_args()[0]
	A._index.clear()
	A._scan(dir, "")
	A._voice_packs = {"yugi": {"languages": ["e"], "default": "e"}, "kaiba": {"languages": ["e"], "default": "e"}, "joey": {"languages": ["e"], "default": "e"}}
	A._add_indexed_voice_languages()
	A._voice_lang_cache.clear(); A.voice_fallbacks.clear()
	var ok_a := 0; var ok_e := 0; var bad := 0; var fb_ok := 0; var fb_n := 0
	for g in ["yugi", "kaiba", "joey"]:
		var d := DirAccess.open("%s/%s/voice/a/internal" % [dir, g])
		var arabic := {}
		for f in d.get_files(): arabic[f.get_basename()] = true
		var e := DirAccess.open("%s/%s/voice/e/internal" % [dir, g])
		for f in e.get_files():
			var b := f.get_basename()
			var rel := "%s/voice/internal/%s.wav" % [g, b]
			A.lang = "a"
			var pa: String = A.resolve(rel)
			A.lang = "e"
			var pe: String = A.resolve(rel)
			if pe.contains("/voice/e/"): ok_e += 1
			else: bad += 1; print("BAD e ", rel, pe)
			if arabic.has(b):
				if pa.contains("/voice/a/"): ok_a += 1
				else: bad += 1; print("BAD a ", rel, pa)
			else:
				fb_n += 1
				if pa.contains("/voice/e/"): fb_ok += 1
				else: bad += 1; print("BAD fallback ", rel, pa)
	print("lang a -> Arabic: %d ok | lang e -> English: %d ok | no dub, a -> English: %d/%d | bad %d | fallbacks logged %d" % [ok_a, ok_e, fb_ok, fb_n, bad, A.voice_fallbacks.size()])
	quit(0 if bad == 0 else 1)
