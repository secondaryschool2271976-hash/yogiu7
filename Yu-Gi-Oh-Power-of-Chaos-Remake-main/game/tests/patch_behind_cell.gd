extends Node
## Cell: what a player is actually TOLD when the feed's base is not his build's code (2026-12-19).
##
## WHY: the feed offers one patch line for one base. Two players can be on the wrong side of it,
## and they are told opposite things, so this cell produces both lines instead of arguing about
## which branch runs.
##
##   A  a client OLDER than the feed's base (2.3.7 = 97618909 against a feed offering 97625074):
##      patch_fetch sets behind_build, the panel says "there is a newer update, but it needs a
##      newer version of the game", and the always-visible status line says "you are on the latest
##      version" because the APK feed is older still. Contradiction, but he is not left silent.
##   B  a client NEWER than the feed's base (the state after a full APK build that nobody re-cut
##      the patch line for): behind_build is false, no branch matches, and the panel says
##      "no update is waiting". That is the silent one.
##   C  behind_build is computed from the direction of the mismatch, not set on any mismatch.
##
## Offline: no network, no APK, no phone. The singleton state is assigned directly, which is the
## same state the fetch leaves behind (patch_fetch.gd:231-237).
##
## Run: godot --headless --path . res://tests/patch_behind_cell.tscn

const AR_BEHIND := "فيه تحديث جديد، بس محتاج نسخة أحدث من اللعبة."
const AR_NOTHING := "مفيش تحديث جديد مستني."
const AR_LATEST := "أنت على أحدث نسخة"

var checks := 0
var fails := 0


func _check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, ("  [" + detail + "]") if detail != "" else ""])


func _ready() -> void:
	var footer = load("res://scenes/launcher/release_footer.gd").new()
	var pf = PatchFetch
	var uf = UpdateFeed

	var lang_before: String = Assets.lang
	Assets.lang = "a"   # the strings under test are the Arabic ones the player reads
	var state_before: String = pf.state
	var detail_before: String = pf.detail
	var behind_before: bool = pf.behind_build
	var feed_before: String = uf.state

	# A. older client, feed base newer: the direction that sets behind_build.
	pf.behind_build = true
	pf.state = "error"
	pf.detail = "base_version_mismatch want=97625074 have=97618909"
	uf.state = "current"
	var a: PackedStringArray = footer._status_facts()
	_check("A1 an older client is told the update needs a newer game", AR_BEHIND in a, str(a))
	_check("A2 and is not told that nothing is waiting", not (AR_NOTHING in a), str(a))
	_check("A3 the status line still says he is on the latest version", footer.hint() == AR_LATEST,
		"hint=%s" % footer.hint())

	# B. newer client, feed base older: behind_build false, no branch matches.
	pf.behind_build = false
	pf.state = "error"
	pf.detail = "base_version_mismatch want=97625074 have=97668800"
	uf.state = "current"
	var b: PackedStringArray = footer._status_facts()
	_check("B1 a newer client falls through to nothing waiting", AR_NOTHING in b, str(b))
	_check("B2 and is not told his update needs a newer game", not (AR_BEHIND in b), str(b))
	_check("B3 the status line says he is on the latest version", footer.hint() == AR_LATEST,
		"hint=%s" % footer.hint())

	# C. the order of the branches, which is a claim that can fail: a client that has a usable
	# patch waiting must be told about the patch, not sent to look for a newer app.
	pf.behind_build = true
	pf.manifest = {"patch_version": 36, "patch_size_bytes": 6096460}
	pf.installed_version = 35
	pf.state = "ready"
	uf.state = "current"
	var c: PackedStringArray = footer._status_facts()
	_check("C1 a ready patch wins over the behind-build line", not (AR_BEHIND in c), str(c))
	_check("C2 and the panel offers the download", "فيه تحديث جاهز للتنزيل" in str(c), str(c))
	pf.manifest = {}
	pf.installed_version = 0

	Assets.lang = lang_before
	pf.state = state_before
	pf.detail = detail_before
	pf.behind_build = behind_before
	uf.state = feed_before
	footer.free()
	print("== patch behind cell: %d checks, %d failed" % [checks, fails])
	get_tree().quit(0 if fails == 0 else 1)
