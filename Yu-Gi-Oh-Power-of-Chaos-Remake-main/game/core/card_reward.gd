class_name CardReward
extends RefCounted
## What a win pays, how the cards are picked, and how they are split across the reward screen.
##
## THE COUNTS ARE THE OWNER'S, 2026-12-14: an offline single duel pays 3 cards, a full offline match
## pays 6, an online duel pays 8. Before this the same three cases paid 1, 3 and 4, written inline at
## two call sites in scenes/duel/duel_result.gd (setup and the Joey offer), which is how a count and
## its filter drift apart.
##
## WHY 6 IS "3 THEN 3" AND 8 IS "4 THEN 4": the reward screen lays its cards out in ONE row with
## fixed x positions for 1, 2, 3 or 4 cards (duel_result.gd:_card_x) on an 800 px canvas. A fifth card
## would be drawn on top of the fourth, so a payout bigger than one row has to be shown in pages. The
## row holds 3 cards offline and 4 online - the sizes those two screens already used - so a match's 6
## is two pages of 3 and an online duel's 8 is two pages of 4.
##
## Online is a single duel in this build (Game.duel_mode == 3, one duel, then Lan.close() at
## game.gd:1287), so the 8 cannot be two duel wins; it is one payout shown in two pages.
##
## NEW ONLY: when LauncherSettings.new_cards_only is on, the offer is drawn from the cards the player
## owns ZERO copies of. This game has no playset cap to go past - a collection entry is a copy count
## that stops at 255 (duel_result.gd:_save_cards) - so "new" means not owned at all. If fewer unowned
## cards exist than the payout asks for, the payout is that many cards and never an owned filler: a
## "new only" win that hands over a card you already have is the one outcome the setting exists to
## prevent.

const OFFLINE_SINGLE := 3
const OFFLINE_MATCH := 6
const ONLINE := 8
## Cards the reward screen draws in one row, by the screen that draws them.
const PAGE_OFFLINE := 3
const PAGE_ONLINE := 4


## How many cards a won duel pays, before the new-only rule can shorten it.
static func total(online: bool, match: bool) -> int:
	if online:
		return ONLINE
	return OFFLINE_MATCH if match else OFFLINE_SINGLE


static func page_size(online: bool) -> int:
	return PAGE_ONLINE if online else PAGE_OFFLINE


## The payout split into the pages the reward screen shows, in order.
static func pages(online: bool, match: bool) -> Array[int]:
	var out: Array[int] = []
	var left := total(online, match)
	var size := page_size(online)
	while left > 0:
		var page := mini(size, left)
		out.append(page)
		left -= page
	return out


## The offer itself: `n` distinct cards from `pool` (rows with "index" and "internal_id").
## `count_of` answers how many copies of an id the player owns, `draw_mod` returns 0..size-1.
##
## With new_only off this is the behaviour the game shipped: up to three rounds, each a fresh set of
## distinct cards, stopping at the first round that contains a card the player does not own, where the
## number of rounds rises with how much of the pool he already has (>= 80 % and >= 90 %).
## With new_only on there is nothing to re-roll for - every candidate is unowned - so it is one round
## over the unowned cards only.
## EL POOL QUE SE PUEDE ENTREGAR: solo las cartas que este build da por publicadas.
##
## Medido 2026-12-16: CardDB.obtainable_in NO filtra por release, e is_released lo leian el editor
## de mazos, los modales de premio y SaveData.is_playable_card - pero no el sorteo del resultado del
## duelo. Asi que 3992 (release "incomplete") se podia GANAR en un duelo y despues no aparecer en el
## editor: entregado y no utilizable, que es peor que cualquiera de los dos extremos. El flag tiene
## que valer donde se entrega la carta.
## obtainable_in sigue sin filtrar porque game.gd la usa como denominador del % de coleccion; el
## filtro vive aqui, en el unico sitio que entrega.
## `is_released` entra como Callable y no como CardDB.is_released a proposito: core/ no referencia
## autoloads (el estatico del proyecto lo prohibe en el motor y aqui se mantiene la misma regla).
static func released_only(pool: Array, is_released: Callable) -> Array:
	var out: Array = []
	for card in pool:
		if bool(is_released.call(card)):
			out.append(card)
	return out


static func choose(pool: Array, n: int, count_of: Callable, draw_mod: Callable, new_only: bool) -> Array:
	var candidates: Array = []
	if new_only:
		for card in pool:
			if int(count_of.call(int(card["internal_id"]))) == 0:
				candidates.append(card)
	else:
		candidates = pool.duplicate()
	var want := mini(n, candidates.size())
	var pick: Array = []
	if want <= 0:
		return pick
	var tries := 1
	if not new_only:
		var owned := 0
		for card in pool:
			if int(count_of.call(int(card["internal_id"]))) > 0:
				owned += 1
		var pct := owned * 100 / maxi(1, pool.size())
		tries = 1 + int(pct > 79) + int(pct > 89)
	for attempt in tries:
		pick = []
		var any_new := false
		while pick.size() < want:
			var id := int(candidates[int(draw_mod.call(candidates.size()))]["internal_id"])
			if pick.any(func(c): return c["id"] == id):
				continue
			var fresh := int(count_of.call(id)) == 0
			any_new = any_new or fresh
			pick.append({"id": id, "new": fresh})
		if any_new or new_only:
			break
	return pick
