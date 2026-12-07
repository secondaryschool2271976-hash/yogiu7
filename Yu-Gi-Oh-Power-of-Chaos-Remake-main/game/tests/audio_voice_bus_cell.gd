extends Node
## Cell: which bus a duel character voice actually lands on.
##
## The user says the music drowns the voices. The sliders are wired right (tests/audio_mix_cell),
## so the open question is whether a duel voice reaches Duel Voice at all: play_sfx routes a
## character voice to VOICE_BUS only when is_character_voice(rel_path) says so, and a miss there
## would put every voice on the Effects pool, where the voice slider does nothing.
##
##   A (defecto) is_character_voice() says yes for each game's duel voice path.
##   B (defecto) playing a duel voice lands on Duel Voice, read from the player that took it.
##   C (control) a non-voice path played through the same call lands on Effects, so B is not
##               passing because everything lands on Duel Voice.
##
##   xvfb-run -a godot --path game res://tests/audio_voice_bus_cell.tscn -- --data=/tmp/data --storage=/tmp/poc10
## Sale con 1 si alguna comprobacion falla.

var _fails := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _playing_bus() -> String:
	for p: AudioStreamPlayer in Audio.get("_sfx"):
		if p.playing:
			return String(p.bus)
	return "none"


func _ready() -> void:
	Assets.set_language("a")
	Assets.lang = "a"
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	print("DATA ", _arg("data", ""))

	# A: the predicate the router uses.
	for g in ["yugi", "kaiba", "joey"]:
		var rel := ("kaiba/voice/internal/ka01.wav" if g == "kaiba" else "%s/voice/internal/%s_42.wav" % [g, g])
		var ok: bool = Audio.call("is_character_voice", rel)
		_check(ok, "A is_character_voice(%s) = %s" % [rel, str(ok)])

	print("RESOLVE_MUSIC ", Assets.resolve("yugi/voice/stream/m_duel1.wav"))
	print("RESOLVE_MUSIC2 ", Assets.resolve("yugi/voice/stream/j_bm.wav"))
	var voice_rel := "yugi/voice/internal/yugi_42.wav"
	var resolved: String = Assets.resolve(voice_rel)
	print("RESOLVE ", voice_rel, " -> ", resolved)
	_check(resolved != "", "the voice file resolves in this data pack")

	# B: a duel voice through the router the duel uses.
	Audio.play_sfx(voice_rel)
	await _frames(2)
	var voice_bus := _playing_bus()
	_check(voice_bus == "Duel Voice", "B a duel voice lands on Duel Voice (bus=%s)" % voice_bus)
	for p: AudioStreamPlayer in Audio.get("_sfx"):
		p.stop()
	await _frames(2)

	# C: a non-voice path through the same call is not a voice.
	var sfx_rel := "yugi/voice/internal/damage.wav"
	_check(not bool(Audio.call("is_character_voice", sfx_rel)), "C %s is not a character voice" % sfx_rel)
	Audio.play_sfx(sfx_rel)
	await _frames(2)
	var sfx_bus := _playing_bus()
	_check(sfx_bus == "Effects", "C a non-voice sound lands on Effects (bus=%s)" % sfx_bus)

	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
