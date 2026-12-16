extends SceneTree
## Are the three fan gods in the duel-win pool? One read of the pool the duel result draws from
## (CardDB.obtainable_in), for each game, plus the release flag that can hold a card out of it.
##   xvfb-run -a godot --path game --script res://tests/fan_god_pool.gd -- --data=DIR
func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	for game in ["yugi", "kaiba", "joey"]:
		var pool: Array = db.obtainable_in(game)
		var ids := {}
		for c in pool:
			ids[int(c.get("internal_id", -1))] = true
		var line := "FAN_GOD_POOL game=%s pool=%d" % [game, pool.size()]
		for cid in [3990, 3991, 3992]:
			var card: Dictionary = db.by_id(cid)
			line += " | %d in_pool=%s released=%s" % [cid, str(ids.has(cid)), str(db.is_released(card))]
		print(line)
	quit(0)
