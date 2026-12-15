extends Node
## A handoff that ends with nothing written to status_error is two different sentences, and this cell
## is what keeps them apart:
##   - OUR setup failed (the deck/seed sync closed the session, lan_connect's `_sync_error`) -> setup_failed
##   - nothing on our side broke (the other side left, the socket closed)                     -> peer_left
## It also proves the two things the change was allowed to keep: his own cancel stays silent, and a real
## reason (expired, timeout, version_mismatch...) still wins over the setup flag.
##
## RED IF THE NEW CODE IS REMOVED: with `setup_failed` gone from Online.lan_failure_text(), the first
## assertion gets the unknown-code fallback ("Could not reach server...") and fails, which is the whole
## point - a setup failure must never be answered with the generic line again.
## Run: godot --headless --path game res://tests/launcher/lan_setup_failed_text_cell.tscn

const AR := "تجهيز المبارزة فشل. اعمل غرفة جديدة وجرّب تاني."
const ES := "No se pudo preparar el duelo. Crea una sala nueva e inténtalo otra vez."
const EN := "Duel setup failed. Create a new room and try again."
const GENERIC_EN := "Could not reach server. Check your internet connection."
const PEER_LEFT_EN := "The connection with the opponent dropped before the match started."

var _failures := 0
var _saved_lang := ""


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_saved_lang = str(Assets.lang)

	# The three languages, in the language each is written in.
	Assets.lang = "e"
	var en: String = Game.lan_exit_notice("", "", false, true)
	_check("SETUP FAILED (en) is its own sentence", en == EN, en)
	_check("SETUP FAILED (en) is not the generic line", en != GENERIC_EN, en)
	_check("SETUP FAILED (en) does not blame the opponent", en != PEER_LEFT_EN, en)

	Assets.lang = "a"
	var ar: String = Game.lan_exit_notice("", "", false, true)
	_check("SETUP FAILED (ar) is its own sentence", ar == AR, ar)

	Assets.lang = "s"
	var es: String = Game.lan_exit_notice("", "", false, true)
	_check("SETUP FAILED (es) is its own sentence", es == ES, es)

	# The control that must NOT move: a silent handoff with nothing broken on our side is still peer_left,
	# because silence being caught is the defect this path exists to fix.
	Assets.lang = "e"
	var silent: String = Game.lan_exit_notice("", "", false, false)
	_check("SILENT handoff still says the opponent dropped", silent == PEER_LEFT_EN, silent)
	_check("SILENT handoff is not the setup sentence", silent != EN, silent)

	# His own cancel says nothing at all, with or without the setup flag.
	_check("CANCEL stays silent", Game.lan_exit_notice("", "", true, false) == "", "not empty")
	_check("CANCEL stays silent even with the setup flag", Game.lan_exit_notice("", "", true, true) == "", "not empty")

	# A real reason still wins over the setup flag: the specific sentence beats the general one.
	var expired: String = Game.lan_exit_notice("expired", "", false, true)
	_check("a real reason wins over the setup flag", expired == "Room expired or closed by host.", expired)
	var timeout: String = Game.lan_exit_notice("timeout", "", false, true)
	_check("timeout keeps its own sentence", timeout == "Connection timed out. Please try again.", timeout)
	var mismatch: String = Game.lan_exit_notice("version_mismatch", "", false, true)
	_check("version_mismatch keeps its own sentence", mismatch.begins_with("Your game version"), mismatch)

	# The unknown code still falls back rather than going silent: the rule the table was built on.
	var unknown: String = Game.lan_exit_notice("something_this_build_never_sent", "", false, true)
	_check("an unknown code still gets a sentence, not silence", unknown == GENERIC_EN, unknown)

	Assets.lang = _saved_lang
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
