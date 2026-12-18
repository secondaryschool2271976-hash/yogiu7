extends Node

var _checks := 0
var _fails := 0


func _ready() -> void:
	call_deferred("_run")


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


func _run() -> void:
	# Keep this cell away from the player's actual save file, including when launched without --save.
	Paths.save_dir = OS.get_cache_dir().path_join("poc-favorites-scope-cell")
	DirAccess.make_dir_recursive_absolute(Paths.save_dir)
	SaveData.persistence_error = ""
	SaveData.data = {
		"version": SaveData.VERSION,
		"collection": {},
		"decks": {},
		"stats": {},
		"favorites": {
			"card": {
				"yugi": {"7001": true},
				"kaiba": {"7002": true},
				"joey": {"7005": true},
			},
		},
	}
	SaveData.data.erase(SaveData.FAVORITES_CARD_SHARED_MIGRATION_KEY)
	_check("legacy save fixture writes", SaveData.save(), SaveData.path())

	# Reload must migrate before the next read. The old rows are deliberately retained.
	SaveData.load_or_create()
	var shared: Dictionary = SaveData.favorites(SaveData.FAVORITE_CARD, "")
	_check("migration unions saved stars from all three editions",
			shared.has("7001") and shared.has("7002") and shared.has("7005"), str(shared.keys()))
	var rows: Dictionary = SaveData.data[SaveData.FAVORITES_KEY][SaveData.FAVORITE_CARD]
	_check("migration keeps the original edition rows",
			rows["yugi"].has("7001") and rows["kaiba"].has("7002") and rows["joey"].has("7005"), "")
	_check("migration records completion", bool(SaveData.data.get(SaveData.FAVORITES_CARD_SHARED_MIGRATION_KEY, false)), "")
	var persisted: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveData.path()))
	var persisted_favorites: Dictionary = persisted.get(SaveData.FAVORITES_KEY, {}) if persisted is Dictionary else {}
	var persisted_cards: Dictionary = persisted_favorites.get(SaveData.FAVORITE_CARD, {})
	_check("first-load union is written to disk",
			(persisted_cards.get("", {}) as Dictionary).has("7001")
			and (persisted_cards.get("", {}) as Dictionary).has("7002")
			and (persisted_cards.get("", {}) as Dictionary).has("7005"), SaveData.path())

	# A star written while in one edition is readable from every edition; controls stay empty.
	_check("star under Yugi", SaveData.set_favorite(SaveData.FAVORITE_CARD, "yugi", 7003, true), "id=7003")
	for scope in ["yugi", "kaiba", "joey"]:
		_check("Yugi star reads in %s" % scope, SaveData.is_favorite(SaveData.FAVORITE_CARD, scope, 7003), "id=7003")
		_check("unstarred control stays empty in %s" % scope, not SaveData.is_favorite(SaveData.FAVORITE_CARD, scope, 7004), "id=7004")
		_check("favourite count is shared in %s" % scope, SaveData.favorite_count(SaveData.FAVORITE_CARD, scope) == 4, "count=4")

	# Retained legacy rows must not resurrect a card after its shared star is removed.
	SaveData.set_favorite(SaveData.FAVORITE_CARD, "yugi", 7001, false)
	var before_repeat: Dictionary = SaveData.favorites(SaveData.FAVORITE_CARD, "").duplicate(true)
	SaveData.load_or_create()
	var after_repeat: Dictionary = SaveData.favorites(SaveData.FAVORITE_CARD, "").duplicate(true)
	_check("reloading does not rerun or undo the completed migration", before_repeat == after_repeat and not after_repeat.has("7001"), str(after_repeat.keys()))
	rows = SaveData.data[SaveData.FAVORITES_KEY][SaveData.FAVORITE_CARD]
	_check("legacy row remains intact after shared unstar", rows["yugi"].has("7001"), "")
	_check("unstar stays off when read from another edition", not SaveData.is_favorite(SaveData.FAVORITE_CARD, "joey", 7001), "id=7001")

	print("FAV_SCOPE_CELL: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
