class_name RankedPoints
## Ranked points (التصنيف) for online duels: the pure maths. No SaveData, no Lan, no scene access,
## so it can be tested headless and reused by the tab and the matchmaking client.
## Every tunable number lives in the constants below; nothing else in the project hardcodes them.
## The relay keeps its own copy of the matchmaking window in relay-server/ranked_match.js
## (keep both in step).

## Scoring copied from duelorigins.online (read from its public client code): win +10, draw +5,
## loss -5. (Our first cut used his example numbers, +10 / -8, and no points for a draw.)
const WIN_POINTS := 10
const DRAW_POINTS := 5
const LOSS_POINTS := 5
## A player with no record yet starts here. Points never go below MIN_POINTS. The 0 floor is
## INFERRED from their leaderboard numbers (never confirmed by their code): a loss at 0 costs nothing.
const START_POINTS := 0
const MIN_POINTS := 0
## The two ranked boards, kept apart: the competitive pool, and the sandbox pool (the card-test
## pool, every card unlocked). A duel scores on the board of the pool it was played in, and the two
## never mix.
const POOL_COMPETITIVE := "competitive"
const POOL_SANDBOX := "sandbox"
const POOLS := [POOL_COMPETITIVE, POOL_SANDBOX]
## The competitive pool, for callers that mean that board.
const RANKED_POOL := POOL_COMPETITIVE

## Matchmaking: two players may be paired when their points differ by at most the window.
## The window starts at MATCH_WINDOW_START and grows by MATCH_WINDOW_STEP every
## MATCH_WINDOW_TICK_SEC seconds the player has waited, so a queue never hangs.
## The start of 50 and the "any rank" end come from their matchmaking screen; how fast their
## window grows is not visible, so STEP / TICK / ANY_RANK_AFTER are our own choices.
const MATCH_WINDOW_START := 50
const MATCH_WINDOW_STEP := 50
const MATCH_WINDOW_TICK_SEC := 10
## After waiting this long the window is gone: any rank can be paired (their "Any rank").
const MATCH_ANY_RANK_AFTER_SEC := 120

## Tiers, thresholds as on their rank card. Ascending by min.
const TIERS := [
	{"id": "bronze", "min": 0},
	{"id": "silver", "min": 100},
	{"id": "gold", "min": 250},
	{"id": "platinum", "min": 500},
	{"id": "diamond", "min": 800},
	{"id": "legend", "min": 1200},
	{"id": "king", "min": 2000},
]

## Duel outcomes, same numbering as Game.record_duel_result / DuelResult.
const WIN := 1
const LOSS := 2
const DRAW := 3


## A pool id from anything the relay or a save can hold: only "sandbox" means the sandbox board.
static func pool_of(raw: Variant) -> String:
	if raw is String and (raw as String) == POOL_SANDBOX:
		return POOL_SANDBOX
	return POOL_COMPETITIVE


## Points change for an outcome (WIN/LOSS/DRAW). Anything else (0, garbage) changes nothing.
static func delta_for(outcome: int) -> int:
	if outcome == WIN:
		return WIN_POINTS
	if outcome == LOSS:
		return -LOSS_POINTS
	if outcome == DRAW:
		return DRAW_POINTS
	return 0


## New points after an outcome, floored at MIN_POINTS.
static func apply(points: int, outcome: int) -> int:
	return maxi(MIN_POINTS, points + delta_for(outcome))


## Cleans a stored/received value: anything that is not a non-negative whole number
## (missing, string garbage, negative, NaN) becomes START_POINTS.
static func normalize(raw: Variant) -> int:
	if raw is int:
		return START_POINTS if int(raw) < MIN_POINTS else int(raw)
	if raw is float:
		var f: float = raw
		if is_nan(f) or is_inf(f) or f < MIN_POINTS:
			return START_POINTS
		return int(f)
	if raw is String and (raw as String).is_valid_int():
		return normalize(int(raw))
	return START_POINTS


## True when a value from the relay really is a points number (used to detect a relay that does
## not serve points yet, so the tab can fall back to local data instead of showing START_POINTS).
static func is_points(raw: Variant) -> bool:
	if raw is int:
		return int(raw) >= MIN_POINTS
	if raw is float:
		var f: float = raw
		return not is_nan(f) and not is_inf(f) and f >= MIN_POINTS
	return false


## Matchmaking window after waiting `waited_sec` seconds.
static func window_for(waited_sec: float) -> int:
	if waited_sec >= MATCH_ANY_RANK_AFTER_SEC:
		return 1 << 30
	var ticks: int = int(maxf(0.0, waited_sec) / float(MATCH_WINDOW_TICK_SEC))
	return MATCH_WINDOW_START + ticks * MATCH_WINDOW_STEP


## Whether two players can be paired. The wider of the two windows counts: the player who has
## waited longest decides how far the pairing may reach.
static func can_pair(points_a: int, waited_a: float, points_b: int, waited_b: float) -> bool:
	var window: int = maxi(window_for(waited_a), window_for(waited_b))
	return absi(points_a - points_b) <= window


## Sorts player dictionaries (relay shape: {playerId, displayName, stats:{points}}) by points
## descending; ties by display name then id so the order is stable on every client.
## A player without a valid "points" gets START_POINTS. Returns a new array of
## {id, name, points, rank, entry}.
static func ordered(players: Array) -> Array:
	var rows: Array = []
	for p_val: Variant in players:
		if not (p_val is Dictionary):
			continue
		var p: Dictionary = p_val
		var st: Variant = p.get("stats", {})
		var raw: Variant = (st as Dictionary).get("points") if st is Dictionary else null
		rows.append({
			"id": str(p.get("playerId", "")),
			"name": str(p.get("displayName", "")),
			"points": normalize(raw),
			"entry": p,
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["points"] != b["points"]:
			return a["points"] > b["points"]
		if a["name"] != b["name"]:
			return a["name"] < b["name"]
		return a["id"] < b["id"])
	var rank := 0
	var prev := -1
	for i in rows.size():
		# Players with equal points share a position ("1, 2, 2, 4").
		if rows[i]["points"] != prev:
			rank = i + 1
			prev = rows[i]["points"]
		rows[i]["rank"] = rank
	return rows


## Position of `own_id` in an ordered() result, or 0 when the player is not in it.
static func rank_of(rows: Array, own_id: String) -> int:
	for r: Dictionary in rows:
		if r["id"] == own_id:
			return int(r["rank"])
	return 0


## Tier id for a points value ("bronze".."king"). Garbage or negative counts as 0.
static func tier_of(points: int) -> String:
	var id: String = TIERS[0]["id"]
	for t: Dictionary in TIERS:
		if points >= int(t["min"]):
			id = t["id"]
	return id


static func tier_min(id: String) -> int:
	for t: Dictionary in TIERS:
		if t["id"] == id:
			return int(t["min"])
	return 0


## The next tier above `points` as {id, at}, or {} at the top tier.
static func next_tier(points: int) -> Dictionary:
	for t: Dictionary in TIERS:
		if int(t["min"]) > points:
			return {"id": t["id"], "at": int(t["min"])}
	return {}


## 0..1 progress inside the current tier toward the next one (1.0 at the top tier).
static func tier_progress(points: int) -> float:
	var nx: Dictionary = next_tier(points)
	if nx.is_empty():
		return 1.0
	var lo: int = tier_min(tier_of(points))
	return clampf(float(points - lo) / float(int(nx["at"]) - lo), 0.0, 1.0)


## Points still missing for the next tier (0 at the top tier).
static func points_to_next(points: int) -> int:
	var nx: Dictionary = next_tier(points)
	return 0 if nx.is_empty() else int(nx["at"]) - points


## Share of ranked duels won, 0..1. A draw counts as a duel played (their exact denominator is
## not visible on the site; this one is our choice, and the relay uses the same one).
static func win_rate(wins: int, losses: int, draws: int) -> float:
	var played: int = maxi(0, wins) + maxi(0, losses) + maxi(0, draws)
	if played <= 0:
		return 0.0
	return float(maxi(0, wins)) / float(played)
