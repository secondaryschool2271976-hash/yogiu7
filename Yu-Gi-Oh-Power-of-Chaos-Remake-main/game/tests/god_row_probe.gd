extends Node
## Dev probe: what does the loaded database actually hold for the three god cards?
func _ready() -> void:
	Assets.lang = "a"
	CardDB.load_db()
	for id in [2500, 2501, 2502, 2503]:
		var c: Dictionary = CardDB.by_id(id)
		if c.is_empty():
			print("GODROW id=%d ABSENT from CardDB" % id)
			continue
		print("GODROW id=%d eng=%s ara=%s atk=%s def=%s lvl=%s type=%s cat=%s keys=%s" % [
			id, str(c.get("names", {}).get("eng", "")), CardDB.text(c, "names"),
			str(c.get("atk")), str(c.get("defense")), str(c.get("level")), str(c.get("type_id")),
			str(c.get("category")), str(c.keys())])
	get_tree().quit()
