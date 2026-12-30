extends RefCounted
## The address the client dials for the relay, and what happens to an address an install already has
## saved. No scene, no autoload, no SaveData: the whole rule is four static functions, so
## game/tests/relay_address_test.gd can call it without a booted game.
##
## WHY THIS FILE EXISTS (2026-12-30). The relay itself did not move - the owner's words were
## "متنقلش اي حاجة". What moved is the NAME the client dials: poc-online-relay.onrender.com is
## filtered by name on his network, so a Cloudflare Worker in front of the same relay
## (poc-relay.abdulrahman-anime.workers.dev) is the address the client ships from now on. Shipping a
## new default alone is not enough: every install in the field carries the old address on disk
## (SaveData lan.relay_url, and the account session's own copy), so an install that never re-typed
## anything would keep dialling the old name for ever.
##
## THE RULE. A saved address is the player's own only when it is NOT one of the addresses this client
## itself used to ship. A saved value equal to an old default is this client's history, not a choice,
## so it resolves to the current default. Any other saved value is kept exactly as saved, because a
## player who points the client at their own relay must not be dragged back to ours.
##
## THE SAME RULE READ THE OTHER WAY: no saved value overrides the shipped default with a default.
## That is what stops the session file - a mirror of whatever server_url was at the last save - from
## silently reverting the address a new build ships with on the next launch.
##
## WHEN THE DEFAULT MOVES AGAIN: append the outgoing address to LEGACY_DEFAULTS. That list is the
## entire migration, and it is idempotent - a migrated value is the current default, which is never
## rewritten, so a second pass changes nothing.

const DEFAULT_URL := "https://poc-relay.abdulrahman-anime.workers.dev"

## Addresses this client used to ship. A saved value equal to one of these is migrated, not honoured.
const LEGACY_DEFAULTS := [
	"https://poc-online-relay.onrender.com",
]


## One spelling for every address: http(s) scheme, no trailing slash. Empty stays empty - the caller
## decides what an empty value means, so this function never invents an address.
static func normalize(raw: String) -> String:
	var url: String = raw.strip_edges()
	if url == "":
		return ""
	if url.begins_with("wss://"):
		url = "https://" + url.substr(6)
	elif url.begins_with("ws://"):
		url = "http://" + url.substr(5)
	elif not url.begins_with("https://") and not url.begins_with("http://"):
		url = "https://" + url
	while url.ends_with("/"):
		url = url.substr(0, url.length() - 1)
	return url


## True when `raw` is exactly one of the defaults this client used to ship.
static func is_legacy_default(raw: String) -> bool:
	var url: String = normalize(raw)
	if url == "":
		return false
	for old in LEGACY_DEFAULTS:
		if url == normalize(str(old)):
			return true
	return false


## True when `raw` is an address somebody put there on purpose: not empty, not an old default and not
## the default this client ships. Those three are the client's own values, not a player's choice.
static func is_saved_choice(raw: String) -> bool:
	var url: String = normalize(raw)
	if url == "" or url == normalize(DEFAULT_URL):
		return false
	return not is_legacy_default(url)


## The address to dial. `ship_default` is what this build says (the online_duel/relay_url project
## setting, may be empty), `lan_saved` is SaveData lan.relay_url (the field a player types into) and
## `session_saved` is the copy in the account session file.
##
## Precedence: a deliberate address wins over the shipped default, and SaveData wins over the session
## mirror (SaveData is what the field writes; the session is only a record of the last save). With no
## deliberate address anywhere, the shipped default is used, and an old default in either file
## resolves to the current one.
static func resolve(ship_default: String, lan_saved: String, session_saved: String) -> String:
	var base: String = normalize(ship_default)
	if base == "" or is_legacy_default(base):
		base = normalize(DEFAULT_URL)
	for saved in [lan_saved, session_saved]:
		if is_saved_choice(str(saved)):
			return normalize(str(saved))
	return base
