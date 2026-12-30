extends SceneTree
## The relay address table: which saved value the client dials, and which one it refuses to.
##
## 2026-12-30. The client moved to a Cloudflare Worker hostname in front of the same relay because the
## old hostname is filtered by name on the owner's network. A new default alone would have changed
## nothing for any install already in the field: SaveData lan.relay_url and the account session both
## carry the old address, and the session's copy used to be re-applied AFTER the default was resolved,
## so it reverted the address on every launch. This file pins the rule that replaced it.
##
## The cases that matter, and why each one is here:
##   ship default = the OLD address   a patched install whose project.binary still carries it (a patch
##                                    cannot replace project.binary) must still dial the new one.
##   session = the OLD address        his install: signed in, so the session holds the old default.
##   SaveData = a typed address       must win over the session and over the shipped default.
##   SaveData = typed, session = old  the old default must not drag a typed address back.
##   anything else saved              kept exactly as saved, never "helpfully" migrated.
##
## Run: godot --headless --path <game> --script res://tests/relay_address_test.gd
## Exit code 0 = every row matched, 1 = at least one did not.

const RelayAddress := preload("res://core/relay_address.gd")

const OLD := "https://poc-online-relay.onrender.com"
const CUSTOM := "https://relay.example.net"
const OTHER := "https://other.example.org:8443"

var _failures := 0
var _rows := 0


func _initialize() -> void:
	# The address the client ships, stated once here so a typo in the constant cannot pass silently.
	_expect("DEFAULT_URL", RelayAddress.DEFAULT_URL, "https://poc-relay.abdulrahman-anime.workers.dev")
	_expect_true("the old default is listed as legacy", RelayAddress.is_legacy_default(OLD))

	# --- what the client dials -------------------------------------------------------------------
	_expect("nothing saved anywhere", RelayAddress.resolve("", "", ""), RelayAddress.DEFAULT_URL)
	_expect("a build setting that is empty", RelayAddress.resolve("", "", ""), RelayAddress.DEFAULT_URL)
	_expect("the build setting IS the old default (patched install)", RelayAddress.resolve(OLD, "", ""), RelayAddress.DEFAULT_URL)
	_expect("the session holds the old default (his install)", RelayAddress.resolve(OLD, "", OLD), RelayAddress.DEFAULT_URL)
	_expect("SaveData holds the old default", RelayAddress.resolve(OLD, OLD, ""), RelayAddress.DEFAULT_URL)
	_expect("the old default in all three", RelayAddress.resolve(OLD, OLD, OLD), RelayAddress.DEFAULT_URL)

	# --- a typed address is the player's, and nothing takes it back ------------------------------
	_expect("a typed address", RelayAddress.resolve(OLD, CUSTOM, ""), CUSTOM)
	_expect("a typed address with the old default in the session", RelayAddress.resolve(OLD, CUSTOM, OLD), CUSTOM)
	_expect("a typed address in the session only", RelayAddress.resolve(OLD, "", CUSTOM), CUSTOM)
	_expect("two typed addresses: SaveData wins", RelayAddress.resolve(OLD, CUSTOM, OTHER), CUSTOM)
	_expect("a typed address wins over a custom build setting", RelayAddress.resolve(OTHER, CUSTOM, ""), CUSTOM)
	_expect("a custom build setting with nothing saved", RelayAddress.resolve(OTHER, "", ""), OTHER)

	# --- spelling: one address, however it was written ------------------------------------------
	_expect("trailing slashes", RelayAddress.resolve("", "https://relay.example.net///", ""), CUSTOM)
	_expect("wss:// saved", RelayAddress.resolve("", "wss://relay.example.net", ""), CUSTOM)
	_expect("a bare host saved", RelayAddress.resolve("", "relay.example.net", ""), CUSTOM)
	_expect("the old default with a trailing slash", RelayAddress.resolve(OLD, "https://poc-online-relay.onrender.com/", ""), RelayAddress.DEFAULT_URL)
	_expect("the new default typed by hand", RelayAddress.resolve(OLD, RelayAddress.DEFAULT_URL, OLD), RelayAddress.DEFAULT_URL)

	# --- is_saved_choice: the three values that are the client's own, not a player's ------------
	_expect_true("empty is not a choice", not RelayAddress.is_saved_choice(""))
	_expect_true("the current default is not a choice", not RelayAddress.is_saved_choice(RelayAddress.DEFAULT_URL))
	_expect_true("an old default is not a choice", not RelayAddress.is_saved_choice(OLD))
	_expect_true("a typed address is a choice", RelayAddress.is_saved_choice(CUSTOM))

	print("RELAY_ADDRESS rows=", _rows, " failed=", _failures)
	quit(1 if _failures > 0 else 0)


func _expect(what: String, got: String, want: String) -> void:
	_rows += 1
	if got == want:
		return
	_failures += 1
	print("FAIL ", what, ": got '", got, "' want '", want, "'")


func _expect_true(what: String, ok: bool) -> void:
	_rows += 1
	if ok:
		return
	_failures += 1
	print("FAIL ", what)
