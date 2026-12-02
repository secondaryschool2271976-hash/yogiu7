class_name RankedStore
## Local persistence of the player's ranked points, inside SaveData (data["ranked"]).
## Only the online path writes here (see RankedDuel). A save without the key reads as
## RankedPoints.START_POINTS, so nothing needs migrating and offline saves are never touched.

const KEY := "ranked"


static func points() -> int:
	var block: Variant = SaveData.data.get(KEY)
	if block is Dictionary:
		return RankedPoints.normalize((block as Dictionary).get("points"))
	return RankedPoints.START_POINTS


## True once the player has a stored record (used by the tab to say "default" vs "yours").
static func has_record() -> bool:
	var block: Variant = SaveData.data.get(KEY)
	return block is Dictionary and (block as Dictionary).has("points")


## Applies one duel outcome and saves (persist=false only for tests). Returns the new points.
static func apply_outcome(outcome: int, persist := true) -> int:
	var now_points: int = RankedPoints.apply(points(), outcome)
	var block: Dictionary = SaveData.data.get_or_add(KEY, {})
	block["points"] = now_points
	if outcome == RankedPoints.WIN:
		block["wins"] = int(block.get("wins", 0)) + 1
	elif outcome == RankedPoints.LOSS:
		block["losses"] = int(block.get("losses", 0)) + 1
	if persist:
		SaveData.save()
	return now_points
