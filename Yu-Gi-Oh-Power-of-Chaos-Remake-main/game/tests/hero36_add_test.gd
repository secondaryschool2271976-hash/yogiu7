extends SceneTree
## Headless presence check for the 32 HERO cards added on top of hero14-add.

const EXPECT := [
	[3275, "53586134", "Bubble Blaster"],
	[3276, "80075749", "Bubble Illusion"],
	[3277, "61968753", "Bubble Shuffle"],
	[3278, "23204029", "Contrast HERO Chaos"],
	[3279, "29612557", "Cyclone Boomerang"],
	[3280, "13243124", "Favorite HERO Flame Wingman"],
	[3281, "87758525", "Favorite HERO Shining Flare Wingman"],
	[3282, "19394153", "Feather Shot"],
	[3283, "71060915", "Feather Wind"],
	[3284, "85787173", "Generation Next"],
	[3285, "191749", "Hero Flash!!"],
	[3286, "81167171", "Hero Spirit"],
	[3287, "11913700", "Instant Neo Space"],
	[3288, "10759529", "Kid Guard"],
	[3289, "58270977", "Magistery Alchemist"],
	[3290, "35255456", "Miracle Contact"],
	[3291, "43452193", "Mirror Gate"],
	[3292, "42015635", "Neo Space"],
	[3293, "85840608", "Neo Space Connector"],
	[3294, "47274077", "Neos Force"],
	[3295, "14088859", "Neos Fusion"],
	[3296, "5126490", "Neos Wiseman"],
	[3297, "74414885", "NEXT"],
	[3298, "63703130", "O - Oversoul"],
	[3299, "54283059", "Parallel World Fusion"],
	[3309, "37318031", "R - Righteous Justice"],
	[3310, "86346643", "Rainbow Neos"],
	[3311, "18302224", "Reverse of Neos"],
	[3312, "97362768", "Spark Blaster"],
	[3313, "26509612", "Terra Firma Gravity"],
	[3314, "52098461", "Wrath of Neos"],
	[3315, "6480253", "Wroughtweiler"],
]

var fails := 0

func _init() -> void:
	_run.call_deferred()

func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		fails += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	print("HERO36 extra_cards=%d total=%d" % [db.extra_cards.size(), db.cards.size()])
	for e: Array in EXPECT:
		var iid: int = e[0]
		var c: Dictionary = db.by_id(iid)
		var tag := "id %d" % iid
		if c.is_empty():
			_check(tag + " present", false, "not found")
			continue
		_check(tag + " password", str(c.get("password", "")) == e[1], str(c.get("password", "")))
		_check(tag + " name", db.name_of(iid, "eng") == e[2], db.name_of(iid, "eng"))
		_check(tag + " text ara", db.text(c, "descriptions", "ara") != "", "")
		_check(tag + " art", db.has_card_art(c), str(c.get("image", "")))
		var tex: Texture2D = db.card_texture(iid)
		_check(tag + " texture", tex != null and tex.get_width() == 200 and tex.get_height() == 290, "null" if tex == null else "%dx%d" % [tex.get_width(), tex.get_height()])
		_check(tag + " usable 3 games", db.is_usable(iid, "yugi") and db.is_usable(iid, "kaiba") and db.is_usable(iid, "joey"), "")
	print("HERO36 fails=%d" % fails)
	quit(1 if fails > 0 else 0)
