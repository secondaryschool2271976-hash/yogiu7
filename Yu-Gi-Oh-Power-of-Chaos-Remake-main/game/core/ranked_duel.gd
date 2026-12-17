class_name RankedDuel
## Ranked points for the online duel: glue between the duel result and RankedStore.
##
## The winner is NOT decided here. normal_duel.gd already settles it (`_duel.winner()` in
## `_start_result`, or the forfeit path `_finish_online_forfeit_win`); this file is called from
## those two places and only turns that result into points, once per duel, on the online path.
##
## Agreement: each client sends the outcome it computed (from its own point of view). The two
## claims must be opposite (one WIN, one LOSS) or both DRAW. If both claim a win (or both a loss) nothing is
## scored on either side. A missing or malformed claim never blocks anything: the wait is a
## short background timer and the result screen is not held back (see AGREEMENT_MISSING_SCORES).
##
## The claim travels as an ordinary Lan.CUSTOM_PICK packet with a reserved sequence number, so a
## build without ranked simply stores it in custom_inbox and ignores it (no engine-queue
## pollution, no PROTOCOL_VERSION change).

const CLAIM_SEQ := 0xfff0
## Tag in the second value; a claim without it is treated as malformed.
const CLAIM_MAGIC := 0x52414e4b
## How long to wait for the peer's claim before deciding without it.
const AGREEMENT_WAIT_SEC := 3.0
const AGREEMENT_POLL_SEC := 0.25
## true: if the peer's claim never arrives (older build, dropped packet) the local result still
## scores. false: no claim means no points.
const AGREEMENT_MISSING_SCORES := true

## --- THE TWO SILENCES, SAID OUT LOUD (owner's complaint 6) --------------------------------
## A resign in a non-ranked match and a loss at the zero floor print the SAME nothing today: the first
## scores nothing because no session is ranked, the second scores and the number does not move because it
## cannot go below zero. A player cannot tell them apart, and the second must not read like a reward.
##
## THE WORDS ARE THE OWNER'S. No player-facing Arabic is authored in this tree - the one time it was, it
## was wrong in a way only he could see. Each constant below is the KEY the branch reads; while a key has
## no text the branch falls back to exactly what shipped before it, so filling the strings in is the whole
## change and no second pass through this file is needed.
const NOTICE_NOT_RANKED := "ranked_not_ranked"   # (i) this match does not count for ranking
const NOTICE_FLOOR := "ranked_floor"             # (ii) it counted, and the floor left the number where it was
const NOTICE_COUNTED := "ranked_counted"         # (iii) it counted and the number moved - the normal line


## TODO(owner): the three Arabic lines, and they drop in here. Empty means "say nothing", which is the
## behaviour that shipped before this branch existed, so nothing changes for a player until they arrive.
static func notice_text(key: String) -> String:
	match key:
		NOTICE_NOT_RANKED: return ""
		NOTICE_FLOOR: return ""
		NOTICE_COUNTED: return ""
	return ""


## Shows one of the three lines when it has words. Returns false when the key is still empty, so every
## caller can fall back to the notice it used to print.
static func _say(key: String) -> bool:
	var text: String = notice_text(key)
	if text == "" or not is_instance_valid(Online):
		return false
	Online.show_top_notice(text, 5.0)
	return true

## decide() results besides WIN/LOSS.
const NO_POINTS := 0

static var _last_token := -1
## Tests turn this off so they never write the real save file.
static var persist := true


## Online path only: relay transport, online duel mode, one of the two ranked pools, and not a
## duel between friends. Offline, hot-seat and direct LAN never score; matchmaking, a typed room
## code and a challenge between non-friends do, on the board of the pool they were played in.
static func active() -> bool:
	return is_instance_valid(Game) and Game.duel_mode == 3 \
			and is_instance_valid(Lan) and Lan.is_online() \
			and not Lan.friend_duel \
			and RankedPoints.POOLS.has(Lan.online_pool)


## The board this session scores on: the pool the duel was played in.
static func session_pool() -> String:
	if not is_instance_valid(Lan):
		return RankedPoints.POOL_COMPETITIVE
	return RankedPoints.pool_of(Lan.online_pool)


## Packet for the peer: u16 CUSTOM_PICK, u16 CLAIM_SEQ, s32 outcome, s32 magic.
static func claim_packet(outcome: int) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(12)
	p.encode_u16(0, Lan.CUSTOM_PICK)
	p.encode_u16(2, CLAIM_SEQ)
	p.encode_s32(4, outcome)
	p.encode_s32(8, CLAIM_MAGIC)
	return p


## Parses what Lan stored in custom_inbox for CLAIM_SEQ ([outcome, magic]) into the peer's
## outcome (WIN/LOSS/DRAW), or 0 when it is absent or malformed.
static func parse_claim(raw: Variant) -> int:
	if not (raw is Array) or (raw as Array).size() != 2:
		return 0
	var a: Array = raw
	if int(a[1]) != CLAIM_MAGIC:
		return 0
	var o: int = int(a[0])
	return o if o in [RankedPoints.WIN, RankedPoints.LOSS, RankedPoints.DRAW] else 0


## Pure decision. `mine` is my outcome, `peer` the parsed claim (0 = none). Returns the outcome to
## score (WIN/LOSS) or NO_POINTS.
static func decide(mine: int, peer: int) -> int:
	if mine != RankedPoints.WIN and mine != RankedPoints.LOSS and mine != RankedPoints.DRAW:
		return NO_POINTS
	if peer == 0:
		return mine if AGREEMENT_MISSING_SCORES else NO_POINTS
	var consistent: bool = (mine == RankedPoints.WIN and peer == RankedPoints.LOSS) \
			or (mine == RankedPoints.LOSS and peer == RankedPoints.WIN) \
			or (mine == RankedPoints.DRAW and peer == RankedPoints.DRAW)
	return mine if consistent else NO_POINTS


## Called from normal_duel._start_result with the winner as this client sees it (1 me, 2 rival).
## Returns at once; scoring happens when the peer's claim arrives or the wait runs out.
static func begin_result(token: int, winner: int) -> void:
	if not active():
		# The match does not score at all. Until this branch existed that was the same silence as a
		# floor-eaten loss, so the player had no way to know which one he was in.
		_say(NOTICE_NOT_RANKED)
		return
	if token == _last_token:
		return
	_last_token = token
	var mine: int = RankedPoints.WIN if winner == 1 else (RankedPoints.LOSS if winner == 2 else RankedPoints.DRAW)
	Lan.send(claim_packet(mine))
	_await_peer(mine, session_pool())


## Manda la reclamacion de este lado por el canal que ranked ya usa. Se llama ANTES de Lan.close():
## despues del cierre el paquete no sale. Un cliente anterior lo guarda en custom_inbox y no lo toca.
static func announce_claim(outcome: int) -> void:
	print("RANKED_ANNOUNCE outcome=%d active=%s online=%s state=%d" % [outcome, str(active()), str(Lan.is_online()) if is_instance_valid(Lan) else "?", int(Lan.state) if is_instance_valid(Lan) else -1])
	if not active():
		return
	Lan.send(claim_packet(outcome))


## Empate: este lado manda DRAW y decide con la reclamacion del rival si llego. Si el rival reclamo
## VICTORIA las dos reclamaciones son incompatibles y decide() da NO_POINTS en los dos lados, asi
## que las dos maquinas dicen lo mismo: no gana nadie. Sin reclamacion del rival puntua como
## siempre (cero en el empate, victoria en la reclamacion de abandono).
static func settle_claim(token: int, mine: int, peer: int) -> void:
	if not active() or token == _last_token:
		return
	_last_token = token
	print("RANKED_CLAIM mine=%d peer=%d" % [mine, peer])
	_score(decide(mine, peer), session_pool())


## La reclamacion del rival, leida ANTES de Lan.close(): el cierre vacia custom_inbox, asi que
## despues del cierre la reclamacion que si llego ya no existe para decide().
## La reclamacion del rival sin consumirla, para la ventana del que reclama: mira si ya llego.
static func peek_peer_claim() -> int:
	if not is_instance_valid(Lan):
		return 0
	return parse_claim(Lan.custom_inbox.get(CLAIM_SEQ, null))


static func take_peer_claim() -> int:
	if not is_instance_valid(Lan):
		return 0
	var raw: Variant = Lan.take_custom(CLAIM_SEQ)
	print("RANKED_TAKE raw=%s parsed=%d" % [str(raw), parse_claim(raw)])
	return parse_claim(raw)


## Called from normal_duel._finish_online_forfeit_win. `lost` = this client is the one that left
## (surrender / timeout). The peer is gone or already agreed by notice, so no claim exchange.
static func settle_forfeit(token: int, lost: bool) -> void:
	if not active():
		_say(NOTICE_NOT_RANKED)
		return
	if token == _last_token:
		return
	_last_token = token
	_score(RankedPoints.LOSS if lost else RankedPoints.WIN, session_pool())


static func _await_peer(mine: int, pool: String) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var waited := 0.0
	while true:
		var peer: int = parse_claim(Lan.take_custom(CLAIM_SEQ)) if is_instance_valid(Lan) else 0
		if peer != 0 or tree == null or waited >= AGREEMENT_WAIT_SEC:
			_score(decide(mine, peer), pool)
			return
		await tree.create_timer(AGREEMENT_POLL_SEC).timeout
		waited += AGREEMENT_POLL_SEC


static func _score(outcome: int, pool: String) -> void:
	if outcome == NO_POINTS:
		# The two clients disagreed (or nothing was claimed and this build does not score without it):
		# nothing is written, and that has to be a different sentence from "your points did not move".
		_say(NOTICE_NOT_RANKED)
		return
	var before: int = RankedStore.points(pool)
	var after: int = RankedStore.apply_outcome(outcome, pool, persist)
	if is_instance_valid(Online):
		var delta: int = after - before
		# No delta, no parenthetical: a loss at the zero floor moves nothing, and "(+0)" on the screen where
		# the player has just lost reads like a reward. A sign flip would print "-0", the same odd string on
		# the same screen, so the parenthetical is dropped instead.
		if delta == 0:
			# Counted, and the floor left the number where it was. The bare label is what shipped; the
			# owner's line replaces it when it arrives and it must not read like a reward.
			if not _say(NOTICE_FLOOR):
				Online.show_top_notice("%s: %d" % [notice_label(pool), after], 5.0)
		else:
			var sign := "+" if delta > 0 else "-"
			var moved := "%s: %d (%s%d)" % [notice_label(pool), after, sign, absi(delta)]
			if not _say(NOTICE_COUNTED):
				Online.show_top_notice(moved, 5.0)


## The notice names the board when it is the sandbox one, so a player never mixes the two.
static func notice_label(pool := RankedPoints.POOL_COMPETITIVE) -> String:
	var sandbox: bool = RankedPoints.pool_of(pool) == RankedPoints.POOL_SANDBOX
	match Assets.lang if is_instance_valid(Assets) else "e":
		"a": return "نقط الساندبوكس" if sandbox else "النقط"
		"s": return "Puntos sandbox" if sandbox else "Puntos"
	return "Sandbox points" if sandbox else "Points"
