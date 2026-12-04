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


## The ranked record shown on the leaderboard and the rank card.
static func record() -> Dictionary:
	var block: Variant = SaveData.data.get(KEY)
	var b: Dictionary = block if block is Dictionary else {}
	return {
		"points": points(),
		"wins": maxi(0, int(b.get("wins", 0))),
		"losses": maxi(0, int(b.get("losses", 0))),
		"draws": maxi(0, int(b.get("draws", 0))),
		"streak": maxi(0, int(b.get("streak", 0))),
		"best_streak": maxi(0, int(b.get("best_streak", 0))),
	}


## Applies one duel outcome and saves (persist=false only for tests). Returns the new points.
## Streak = consecutive wins: a loss resets it, a draw leaves it (their rule for draws is not
## visible on the site; this one is our choice).
static func apply_outcome(outcome: int, persist := true) -> int:
	var now_points: int = RankedPoints.apply(points(), outcome)
	var block: Dictionary = SaveData.data.get_or_add(KEY, {})
	block["points"] = now_points
	if outcome == RankedPoints.WIN:
		block["wins"] = int(block.get("wins", 0)) + 1
		block["streak"] = int(block.get("streak", 0)) + 1
		block["best_streak"] = maxi(int(block.get("best_streak", 0)), int(block["streak"]))
	elif outcome == RankedPoints.LOSS:
		block["losses"] = int(block.get("losses", 0)) + 1
		block["streak"] = 0
	elif outcome == RankedPoints.DRAW:
		block["draws"] = int(block.get("draws", 0)) + 1
	if persist:
		SaveData.save()
	return now_points
