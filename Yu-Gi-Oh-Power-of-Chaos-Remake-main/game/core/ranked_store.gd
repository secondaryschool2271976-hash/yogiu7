class_name RankedStore
## Local persistence of the player's ranked records, inside SaveData (data["ranked"]).
## One record per board (RankedPoints.POOLS): the competitive pool and the sandbox pool. They never
## mix - a duel in one pool only moves that pool's points.
## Only the online path writes here (see RankedDuel). A save without the key reads as
## RankedPoints.START_POINTS on both boards, and a save written before the second board keeps its
## flat record as the competitive one, so nothing needs a migration pass.

const KEY := "ranked"


## The stored record for a pool, or {} when the player has none there yet.
static func _block(pool: String) -> Dictionary:
	var top: Variant = SaveData.data.get(KEY)
	if not (top is Dictionary):
		return {}
	var b: Dictionary = top
	var p: String = RankedPoints.pool_of(pool)
	if b.get(p) is Dictionary:
		return b[p]
	# A save from before the second board: the flat record is the competitive one.
	if p == RankedPoints.POOL_COMPETITIVE and (b.has("points") or b.has("wins")):
		return b
	return {}


## The stored record for a pool, created (and a flat save migrated into the competitive slot) so it
## can be written.
static func _ensure(pool: String) -> Dictionary:
	var p: String = RankedPoints.pool_of(pool)
	if not (SaveData.data.get(KEY) is Dictionary):
		SaveData.data[KEY] = {}
	var b: Dictionary = SaveData.data[KEY]
	if not (b.get(p) is Dictionary):
		if p == RankedPoints.POOL_COMPETITIVE and (b.has("points") or b.has("wins")):
			var flat: Dictionary = b.duplicate(true)
			SaveData.data[KEY] = {p: flat}
			b = SaveData.data[KEY]
		else:
			b[p] = {}
	return b[p]


static func points(pool := RankedPoints.POOL_COMPETITIVE) -> int:
	return RankedPoints.normalize(_block(pool).get("points"))


## True once the player has a stored record on that board.
static func has_record(pool := RankedPoints.POOL_COMPETITIVE) -> bool:
	return _block(pool).has("points")


## The ranked record shown on the leaderboard and the rank card of one board.
static func record(pool := RankedPoints.POOL_COMPETITIVE) -> Dictionary:
	var b: Dictionary = _block(pool)
	return {
		"points": points(pool),
		"wins": maxi(0, int(b.get("wins", 0))),
		"losses": maxi(0, int(b.get("losses", 0))),
		"draws": maxi(0, int(b.get("draws", 0))),
		"streak": maxi(0, int(b.get("streak", 0))),
		"best_streak": maxi(0, int(b.get("best_streak", 0))),
	}


## Applies one duel outcome to a board and saves (persist=false only for tests). Returns the new
## points of that board.
## Streak = consecutive wins: a loss resets it, a draw leaves it (their rule for draws is not
## visible on the site; this one is our choice).
static func apply_outcome(outcome: int, pool := RankedPoints.POOL_COMPETITIVE, persist := true) -> int:
	var now_points: int = RankedPoints.apply(points(pool), outcome)
	var block: Dictionary = _ensure(pool)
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
