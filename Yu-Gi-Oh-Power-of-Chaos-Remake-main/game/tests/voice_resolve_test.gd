extends SceneTree
## Resolucion de voces por idioma: lang "a" usa voice/a/ si existe y cae a voice/e/; lang "e" ignora voice/a/.
##   godot --headless --path game --script res://tests/voice_resolve_test.gd
## Control falso: la linea 'yugi_02' solo existe en ingles, asi que pedirla en "a" NO debe dar la ruta a/.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fail += 1


func _run() -> void:
	var A: Node = root.get_node("Assets")
	A._index = {
		"yugi/voice/e/internal/yugi_01.ogg": "/x/e/yugi_01.ogg",
		"yugi/voice/e/internal/yugi_02.ogg": "/x/e/yugi_02.ogg",
		"yugi/voice/a/internal/yugi_01.ogg": "/x/a/yugi_01.ogg",
		"yugi/voice/e/stream/m_x.ogg": "/x/e/m_x.ogg",
		"kaiba/voice/e/internal/ka01.ogg": "/x/e/ka01.ogg",
	}
	A._voice_packs = {"yugi": {"languages": ["e"], "default": "e"}, "kaiba": {"languages": ["e"], "default": "e"}}
	A._add_indexed_voice_languages()
	A._voice_lang_cache.clear()
	A.voice_fallbacks.clear()
	var saved: String = A.lang
	A.lang = "a"
	_check("a: Arabic file wins (known good)", A.resolve("yugi/voice/internal/yugi_01.wav") == "/x/a/yugi_01.ogg")
	_check("a: missing Arabic falls back to English", A.resolve("yugi/voice/internal/yugi_02.wav") == "/x/e/yugi_02.ogg")
	_check("a: missing Arabic is logged once", A.voice_fallbacks.has("yugi/voice/internal/yugi_02.wav") and A.voice_fallbacks.size() == 1)
	_check("a: Arabic present is not logged", not A.voice_fallbacks.has("yugi/voice/internal/yugi_01.wav"))
	_check("a: game with no Arabic files plays English, no log", A.resolve("kaiba/voice/internal/ka01.wav") == "/x/e/ka01.ogg" and not A.voice_fallbacks.has("kaiba/voice/internal/ka01.wav"))
	_check("a: 'a' registered as a voice language for yugi", A.voice_language("yugi") == "a")
	A.lang = "e"
	_check("e: English file even though Arabic exists", A.resolve("yugi/voice/internal/yugi_01.wav") == "/x/e/yugi_01.ogg")
	_check("e: voice_language is e", A.voice_language("yugi") == "e")
	# Controles falsos: estas expectativas son erroneas a proposito y deben fallar.
	var before := _fail
	A.lang = "a"
	_check("CONTROL (must FAIL): a resolves yugi_02 to Arabic path", A.resolve("yugi/voice/internal/yugi_02.wav") == "/x/a/yugi_02.ogg")
	A.lang = "e"
	_check("CONTROL (must FAIL): e resolves yugi_01 to Arabic path", A.resolve("yugi/voice/internal/yugi_01.wav") == "/x/a/yugi_01.ogg")
	var controls_failed := _fail - before
	A.lang = saved
	print("controls failed as designed: %d/2" % controls_failed)
	var real_fail := _fail - controls_failed
	print("RESULT %s (real failures: %d)" % ["PASS" if real_fail == 0 and controls_failed == 2 else "FAIL", real_fail])
	quit(0 if real_fail == 0 and controls_failed == 2 else 1)
