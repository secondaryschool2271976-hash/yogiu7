extends SceneTree
## Headless check for the 14 Elemental HERO cards added on top of hero2-on-b92.
##   godot --headless --path . --script res://tests/hero14_add_test.gd

const EXPECT := [
	[3260, "40854197", "Elemental HERO Absolute Zero", "الصفر المطلق، بطل العناصر", 2500, 2000, 8, "fusion", 1895429320],
	[3261, "11502550", "Elemental HERO Air Neos", "نيوس الجوي، بطل العناصر", 2500, 2000, 7, "fusion", 3472487624],
	[3262, "64655485", "Elemental HERO Brave Neos", "نيوس الباسل، بطل العناصر", 2500, 2000, 7, "fusion", 788133064],
	[3263, "95486586", "Elemental HERO Core", "النواة، بطل العناصر", 2700, 2200, 9, "fusion", 3002735836],
	[3264, "90050480", "Elemental HERO Cosmo Neos", "نيوس الكوني، بطل العناصر", 3500, 3000, 11, "fusion", 922402092],
	[3265, "31111109", "Elemental HERO Divine Neos", "نيوس السماوي، بطل العناصر", 2500, 2500, 12, "fusion", 955905274],
	[3266, "29343734", "Elemental HERO Electrum", "إلكتروم، بطل العناصر", 2900, 2600, 10, "fusion", 888816900],
	[3267, "16304628", "Elemental HERO Gaia", "جايا، بطل العناصر", 2200, 2600, 6, "fusion", 2902046980],
	[3268, "40080312", "Elemental HERO Nebula Neos", "نيوس السديم، بطل العناصر", 3000, 2500, 9, "fusion", 3002751226],
	[3269, "69572169", "Elemental HERO Flash", "البرق، بطل العناصر", 1100, 1600, 4, "effect", 687135904],
	[3270, "41077745", "Elemental HERO Ice Edge", "الحافّة الثلجية، بطل العناصر", 800, 900, 3, "effect", 1727307866],
	[3271, "59392529", "Elemental HERO Liquid Soldier", "الجندي السائل، بطل العناصر", 1400, 1300, 4, "effect", 1760893058],
	[3272, "51085303", "Elemental HERO Poison Rose", "وردة السم، بطل العناصر", 1900, 2000, 6, "effect", 2901769416],
	[3273, "45195443", "Elemental HERO Solid Soldier", "الجندي الصلب، بطل العناصر", 1300, 1100, 4, "effect", 2834629742],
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
	print("HERO14 extra_cards=%d total=%d" % [db.extra_cards.size(), db.cards.size()])
	for e: Array in EXPECT:
		var iid: int = e[0]
		var c: Dictionary = db.by_id(iid)
		var tag := "id %d" % iid
		if c.is_empty():
			_check(tag + " present", false, "not found")
			continue
		_check(tag + " password", str(c.get("password", "")) == e[1], "%s vs %s" % [c.get("password", ""), e[1]])
		_check(tag + " name eng", db.name_of(iid, "eng") == e[2], db.name_of(iid, "eng"))
		_check(tag + " name ara", db.name_of(iid, "ara") == e[3], db.name_of(iid, "ara"))
		_check(tag + " stats", int(c.get("atk", -1)) == e[4] and int(c.get("defense", -1)) == e[5] and int(c.get("level", -1)) == e[6],
			"%d/%d L%d" % [c.get("atk", -1), c.get("defense", -1), c.get("level", -1)])
		_check(tag + " kind", str(c.get("monster_kind", "")) == e[7], str(c.get("monster_kind", "")))
		_check(tag + " prop", int(c.get("prop", 0)) == e[8], str(c.get("prop", 0)))
		_check(tag + " text ara", db.text(c, "descriptions", "ara") != "" and db.text(c, "descriptions", "eng") != "", "")
		_check(tag + " art", db.has_card_art(c), str(c.get("image", "")))
		var tex: Texture2D = db.card_texture(iid)
		_check(tag + " texture", tex != null and tex.get_width() > 0, "null" if tex == null else "%dx%d" % [tex.get_width(), tex.get_height()])
		_check(tag + " usable yugi/kaiba/joey", db.is_usable(iid, "yugi") and db.is_usable(iid, "kaiba") and db.is_usable(iid, "joey"), "")
	# Rose Bud 25090294 - the Spell Poison Rose needs; 15th record, index 1860.
	var rb: Dictionary = db.by_id(3274)
	_check("3274 present", not rb.is_empty(), "not found")
	if not rb.is_empty():
		_check("3274 password", str(rb.get("password", "")) == "25090294", str(rb.get("password", "")))
		_check("3274 index", int(rb.get("index", -1)) == 1860, str(rb.get("index", -1)))
		_check("3274 name eng", db.name_of(3274, "eng") == "Rose Bud", db.name_of(3274, "eng"))
		_check("3274 name ara", db.name_of(3274, "ara") == "\u0628\u0631\u0639\u0645 \u0627\u0644\u0648\u0631\u062f\u0629", db.name_of(3274, "ara"))
		_check("3274 category", str(rb.get("category", "")) == "spell", str(rb.get("category", "")))
		_check("3274 prop", int(rb.get("prop", 0)) == 23068672, str(rb.get("prop", 0)))
		_check("3274 text ara", db.text(rb, "descriptions", "ara") != "" and db.text(rb, "descriptions", "eng") != "", "")
		_check("3274 art", db.has_card_art(rb), str(rb.get("image", "")))
		var rbtex: Texture2D = db.card_texture(3274)
		_check("3274 texture", rbtex != null and rbtex.get_width() == 200 and rbtex.get_height() == 290, "null" if rbtex == null else "%dx%d" % [rbtex.get_width(), rbtex.get_height()])
		_check("3274 usable yugi/kaiba/joey", db.is_usable(3274, "yugi") and db.is_usable(3274, "kaiba") and db.is_usable(3274, "joey"), "")
		_check("3274 material Knospe present", not db.by_id(3157).is_empty() and db.name_of(3157, "eng") == "Elemental HERO Knospe", db.name_of(3157, "eng"))
		_check("3274 target Poison Rose present", not db.by_id(3272).is_empty() and db.name_of(3272, "eng") == "Elemental HERO Poison Rose", db.name_of(3272, "eng"))
	print("HERO14 fails=%d" % fails)
	quit(1 if fails > 0 else 0)
