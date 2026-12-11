extends Node
## Offline: a character voice line holds the NEXT action until the line has finished.
##   godot --headless --path game res://tests/voice_wait_test.tscn   (a scene: it needs the autoloads at compile time)
## Reads DuelPresentation._active_finished() with a voice line that is still playing (a queue entry in
## Audio, the same signal sfx_finished() reads). The line is the longest bundled one, 2.00 s = 60 ticks.
## It must stay unfinished for every tick of the line, finish when the line ends, and still give up at
## a hard cap so a stuck clip cannot freeze the duel.
## Controls: (1) "line ended" must read finished; (2) the cap must release a line that never ends.
## Online is not exercised here: by code read, _begin() clears wait_voice when net_skip_voice_wait is set.
const DP := preload("res://scenes/duel/duel_presentation.gd")
const LINE_TICKS := 60
var _fail := 0


func _ready() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fail += 1


func _run() -> void:
	var A: Node = get_tree().root.get_node("Assets")
	var AU: Node = get_tree().root.get_node("Audio")
	var LS: Node = get_tree().root.get_node("LauncherSettings")
	var rel_y := "yugi/voice/internal/yugi_18.wav"
	var rel_k := "kaiba/voice/internal/ka65.wav"
	var rel_j := "joey/voice/internal/joey_62.wav"
	A._index = {"yugi/voice/e/internal/yugi_18.wav": "/x/yugi_18.wav", "kaiba/voice/e/internal/ka65.wav": "/x/ka65.wav",
		"joey/voice/e/internal/joey_62.wav": "/x/joey_62.wav"}
	A._voice_packs = {"yugi": {"languages": ["e"], "default": "e"}, "kaiba": {"languages": ["e"], "default": "e"}, "joey": {"languages": ["e"], "default": "e"}}
	A._add_indexed_voice_languages()
	A._voice_lang_cache.clear()
	var saved_lang: String = A.lang
	A.lang = "e"
	var saved_fast: bool = LS.fast_play
	LS.fast_play = false
	AU.level = 127
	var dp = DP.new("yugi")
	for g in [["yugi", rel_y, "yugi_18"], ["kaiba", rel_k, "ka65"], ["joey", rel_j, "joey_62"]]:
		var game_id: String = g[0]
		var rel: String = g[1]
		dp.game = game_id
		var resolved: String = A.resolve(rel)
		_check("%s: the test line resolves to a path" % game_id, resolved != "")
		for mode in ["voice", "portrait_native"]:
			var first_early := -1
			AU._speech_queue.clear()
			AU._speech_queue.append({"path": resolved})
			var base := 33 if mode == "portrait_native" else 0
			for f in range(0, base + LINE_TICKS):
				dp.active = {"mode": mode, "wait_voice": true, "sound_file": g[2], "frames": 1}
				dp.frame = f
				if dp._active_finished():
					first_early = f
					break
			_check("%s %s: still playing, the next action does not start before tick %d (first release at %d)" % [game_id, mode, base + LINE_TICKS, first_early], first_early == -1)
			AU._speech_queue.clear()
			dp.active = {"mode": mode, "wait_voice": true, "sound_file": g[2], "frames": 1}
			dp.frame = base + LINE_TICKS
			_check("%s %s CONTROL: line ended -> finished" % [game_id, mode], dp._active_finished())
			AU._speech_queue.clear()
			AU._speech_queue.append({"path": resolved})
			dp.frame = 100000
			_check("%s %s CONTROL: a line that never ends is released by the hard cap" % [game_id, mode], dp._active_finished())
	AU._speech_queue.clear()
	A.lang = saved_lang
	LS.fast_play = saved_fast
	dp.free()
	print("VOICE WAIT ", "PASS" if _fail == 0 else "FAIL (%d)" % _fail)
	get_tree().quit(0 if _fail == 0 else 1)
