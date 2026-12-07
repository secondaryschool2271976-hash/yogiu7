extends Node
## Dev probe: what text does the duel detail panel actually get for one card in Arabic?
func _ready() -> void:
	Assets.lang = "a"
	CardDB.load_db()
	for idx in [620, 68, 331]:
		var card: Dictionary = CardDB.by_index(idx) if CardDB.has_method("by_index") else {}
		if card.is_empty():
			for c in CardDB.cards:
				if int(c.get("index", -1)) == idx:
					card = c
					break
		if card.is_empty():
			print("TEXT_PROBE idx=%d not in pool" % idx)
			continue
		var via_db := CardDB.text(card, "descriptions")
		var via_tr := CardTranslations.text(card, "descriptions", "ara")
		print("TEXT_PROBE idx=%d internal=%s db_len=%d tr_len=%d db_head=%s" % [idx, str(card.get("internal_id")), via_db.length(), via_tr.length(), via_db.substr(0, 60)])
	get_tree().quit()
