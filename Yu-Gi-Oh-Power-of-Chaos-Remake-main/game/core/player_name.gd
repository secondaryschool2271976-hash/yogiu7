class_name PlayerName
extends RefCounted
## The player name cap, 12 characters, for each player. His rule, 13 Dec.
##
## One owner for the number so a field, a save path and the relay cannot drift apart. Godot's
## String.length() and String.left() count Unicode characters, so Arabic letters cost one each and a
## name is never cut in the middle of a character. The relay counts the same way with Array.from(),
## which counts code points rather than UTF-16 units.
##
## cap() never refuses a name, it shortens it. That is deliberate: a name that already exists and is
## longer than the cap gets truncated when it is loaded, not rejected.

const MAX := 12


## Trim, then cut to MAX characters.
static func cap(value: String) -> String:
	var cleaned := value.strip_edges()
	return cleaned if cleaned.length() <= MAX else cleaned.left(MAX)


## True when cap() would change this name, so a caller can persist the shortened form once instead
## of rewriting it on every load.
static func needs_cap(value: String) -> bool:
	return cap(value) != value
