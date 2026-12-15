extends Node
## Cell: what a won duel pays, how the payout is split across the reward screen, and the
## new-cards-only switch that decides which cards can appear in it.
##
## WHY: the owner asked (2026-12-14) for 3 cards for one offline duel, 6 for a full match (3 then 3)
## and 8 online (4 then 4), plus a settings switch «كسب ورق جديد فقط» that pays only cards he owns
## zero copies of. Before this the same three cases paid 1, 3 and 4, written inline at two call sites
## in scenes/duel/duel_result.gd, and the reward screen had fixed x positions for at most four cards,
## so a fifth card would have been drawn on top of the fourth. This cell holds down the counts, the
## page split, the filter, the state machine that turns the page, and the settings row that flips it.
##
## WHAT IT MEASURES
##   COUNT   CardReward.total for the three modes, and DuelResult's own _reward_total() through
##           setup(): the number the screen will actually ask for.
##   PAGES   the split (3 / 3+3 / 4+4) and the state machine: a click at the end of a page turns the
##           page instead of leaving the screen, and the last page's click leaves it.
##   NEWONLY the offer drawn with the switch on contains only cards with zero copies, never repeats
##           one, and shrinks to the unowned cards instead of filling with owned ones.
##   SETTING the flag's default, its round trip through content.cfg, and that the panel row that
##           carries it changes THIS setting (and that the dubbing row changes dubbing - the two rows
##           were mis-mapped before this change and a green cell on the wrong row would hide it).
##
## WHAT IT DOES NOT MEASURE: a real duel's payout end to end. That needs the user's card data import
## (common/db/cards.json, the decks and the bins), which no build ships, so this cell runs against a
## small synthetic cards.json supplied with --data. It drives DuelResult.setup() for the count, but
## it does not play a duel to reach the result screen.
##
## RUN
##   godot --headless --path game res://tests/card_reward_cell.tscn -- --data=/tmp/fakedata --storage=/tmp/fakestore

const REWARD := preload("res://core/card_reward.gd")
const RESULT := preload("res://scenes/duel/duel_result.gd")
const CONTROLS := preload("res://scenes/launcher/launcher_controls.gd")

## Stated, not derived: a check that stops running has to fail the run instead of shrinking it.
const EXPECTED_CHECKS := 46

var _fails := 0
var _printed := 0


func _check(ok: bool, line: String) -> void:
	_printed += 1
	print(("OK   " if ok else "FAIL ") + line)
	if not ok:
		_fails += 1


func _ids(pick: Array) -> Array:
	var out := []
	for c in pick:
		out.append(int(c["id"]))
	return out


func _ready() -> void:
	var save: Node = get_tree().root.get_node("/root/SaveData")
	var game_node: Node = get_tree().root.get_node("/root/Game")
	print("DB cards=%d obtainable_yugi=%d" % [CardDB.cards.size(), CardDB.obtainable_in("yugi").size()])
	_check(CardDB.cards.size() >= 10, "the synthetic card table loaded (>= 10 rows)")
	var pool: Array = CardDB.obtainable_in("yugi")

	# ---- COUNT: the three modes ----
	_check(REWARD.total(false, false) == 3, "one offline duel pays 3 cards")
	_check(REWARD.total(false, true) == 6, "a full offline match pays 6 cards")
	_check(REWARD.total(true, false) == 8, "an online duel pays 8 cards")
	_check(REWARD.pages(false, false) == [3], "3 is shown as one page of 3")
	_check(REWARD.pages(false, true) == [3, 3], "6 is shown as 3 then 3")
	_check(REWARD.pages(true, false) == [4, 4], "8 is shown as 4 then 4")
	_check(REWARD.page_size(true) == 4 and REWARD.page_size(false) == 3,
		"a row holds 4 cards online and 3 offline")

	# ---- COUNT through DuelResult: the number the screen asks for - -
	var dr: Node2D = RESULT.new()
	add_child(dr)
	dr.game = "yugi"
	# setup() reads the outcome from Game.match_outcome for modes 0/1/3, which is what
	# record_duel_result() writes before the result screen is built.
	game_node.match_outcome = 1
	SaveData.data["collection"] = {}
	game_node.duel_mode = 0
	dr.setup("yugi", 1)
	print("SETUP offline single cards=%d granted=%d" % [dr._cards.size(), SaveData.data["collection"].size()])
	_check(dr._cards.size() == 3, "setup() on a single offline win offers 3 cards")
	_check(SaveData.data["collection"].size() == 3, "and grants all 3 at once")
	SaveData.data["collection"] = {}
	game_node.duel_mode = 1
	dr.setup("yugi", 1)
	print("SETUP offline match cards=%d granted=%d" % [dr._cards.size(), SaveData.data["collection"].size()])
	_check(dr._cards.size() == 6, "setup() on a match win offers 6 cards")
	_check(SaveData.data["collection"].size() == 6,
		"and grants all 6 at once: the 3+3 is the reveal, not two payouts")
	_check(dr._reward_total() == 6, "_reward_total() is what the match paid")
	dr._online_reward = true
	_check(dr._reward_total() == 8, "_reward_total() pays 8 when the duel is online")
	_check(dr._choose_cards(dr._reward_total()).size() == 8, "the online offer really draws 8 cards")
	dr._online_reward = false
	dr.queue_free()
	game_node.duel_mode = 0

	# ---- PAGES: the split, and the state machine that turns it ----
	var paged: Node2D = RESULT.new()
	add_child(paged)
	paged.game = "yugi"
	paged._match = true
	paged._online_reward = false
	paged._cards = REWARD.choose(pool, REWARD.total(false, true), SaveData.card_count,
		UiRandom.draw_mod, false)
	paged._state = 6
	paged._banner = 0x100
	_check(paged._shown().size() == 3, "page 0 of a 6-card match shows 3 cards")
	_check(paged._has_next_page(), "a 6-card match has a second page")
	paged._t = (paged._shown().size() + 4) * 0x100 - 8
	paged._clicked = true
	paged._step()
	print("PAGE after first click page=%d state=%d shown=%d" % [paged._page, paged._state, paged._shown().size()])
	_check(paged._page == 1, "a click at the end of page 0 turns the page")
	_check(paged._state == 6, "and the screen stays up for the second page")
	_check(paged._shown().size() == 3, "page 1 shows the remaining 3 cards")
	_check(not paged._has_next_page(), "page 1 is the last page")
	paged._t = (paged._shown().size() + 4) * 0x100 - 8
	paged._clicked = true
	paged._step()
	print("PAGE after second click page=%d state=%d" % [paged._page, paged._state])
	_check(paged._state == 7, "the last page's click leaves the reward screen")
	paged._online_reward = true
	paged._cards = REWARD.choose(pool, REWARD.total(true, false), SaveData.card_count,
		UiRandom.draw_mod, false)
	paged._page = 0
	_check(paged._shown().size() == 4, "an online payout shows 4 cards on page 0")
	_check(paged._has_next_page(), "and has a second page")
	paged._next_page()
	_check(paged._shown().size() == 4 and not paged._has_next_page(),
		"its second page holds the other 4 and is the last")
	paged.queue_free()

	# Joey's reward screen has its own accept path (the offer can be re-rolled there), so its page
	# turn is driven through that path and not assumed from the shared one.
	var joey: Node2D = RESULT.new()
	add_child(joey)
	joey.game = "joey"
	joey._match = true
	joey._cards = REWARD.choose(pool, REWARD.total(false, true), SaveData.card_count,
		UiRandom.draw_mod, false)
	joey._joey_saved = false
	joey._state = 6
	joey._joey_accept()
	print("JOEY after first accept page=%d state=%d saved=%s" % [joey._page, joey._state, str(joey._joey_saved)])
	_check(joey._page == 1 and joey._state == 6 and not joey._joey_saved,
		"joey: the first accept turns the page instead of leaving the screen")
	joey._joey_accept()
	_check(joey._state == 7 and joey._joey_saved,
		"joey: the last page's accept takes the offer and leaves")
	joey.queue_free()

	# ---- NEWONLY: the offer, with and without the switch ----
	SaveData.data["collection"] = {}
	var plain: Array = REWARD.choose(pool, 3, SaveData.card_count, UiRandom.draw_mod, false)
	_check(plain.size() == 3, "an empty collection still draws 3 cards")
	_check(plain.all(func(c): return c["new"]), "and every one of them is new")
	var plain_ids := _ids(plain)
	_check(plain_ids.size() == 3 and plain_ids[0] != plain_ids[1] and plain_ids[1] != plain_ids[2]
			and plain_ids[0] != plain_ids[2], "the three are distinct cards")

	# Own everything but four cards: the new-only offer can only be those four.
	var owned := 0
	for card in pool:
		if owned < pool.size() - 4:
			SaveData.data["collection"][str(int(card["internal_id"]))] = 1
			owned += 1
	var unowned := pool.size() - owned
	var fresh: Array = REWARD.choose(pool, 8, SaveData.card_count, UiRandom.draw_mod, true)
	print("NEWONLY pool=%d owned=%d unowned=%d offered=%d" % [pool.size(), owned, unowned, fresh.size()])
	_check(fresh.size() == mini(8, unowned), "the new-only offer is capped at the unowned cards")
	_check(fresh.all(func(c): return int(SaveData.card_count(int(c["id"]))) == 0),
		"and no offered card is one he already owns")
	var fresh_ids := _ids(fresh)
	var distinct := {}
	for id in fresh_ids:
		distinct[id] = true
	_check(distinct.size() == fresh_ids.size(), "the new-only offer never repeats a card")

	# Everything owned: a new-only win pays nothing rather than an owned filler.
	for card in pool:
		SaveData.data["collection"][str(int(card["internal_id"]))] = 1
	var empty_offer: Array = REWARD.choose(pool, 3, SaveData.card_count, UiRandom.draw_mod, true)
	print("NEWONLY fully-owned offered=%d" % empty_offer.size())
	_check(empty_offer.is_empty(), "with nothing unowned the new-only offer is empty, not an owned filler")
	var normal_offer: Array = REWARD.choose(pool, 3, SaveData.card_count, UiRandom.draw_mod, false)
	_check(normal_offer.size() == 3, "with the switch off the same collection still pays 3 cards")

	# ---- SETTING: default, round trip, and the panel row that carries it ----
	SaveData.data["collection"] = {}
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	config.set_value("launcher", "new_cards_only", null)
	config.save(Paths.settings_path())
	LauncherSettings.reload_preferences()
	_check(LauncherSettings.new_cards_only == false, "the switch is off when nothing is saved")
	LauncherSettings.set_new_cards_only(true)
	var reread := ConfigFile.new()
	reread.load(Paths.settings_path())
	_check(bool(reread.get_value("launcher", "new_cards_only", false)), "turning it on reaches content.cfg")
	LauncherSettings.reload_preferences()
	_check(LauncherSettings.new_cards_only, "and survives a reload")
	LauncherSettings.set_new_cards_only(false)
	LauncherSettings.reload_preferences()
	_check(not LauncherSettings.new_cards_only, "turning it off also survives a reload")

	var controls: Node2D = CONTROLS.new()
	add_child(controls)
	await get_tree().process_frame
	controls._open_panel(true)
	var row: int = controls.OPTION_KEYS.find("new_cards_only")
	print("PANEL option_keys=%d new_cards_only_row=%d values=%d" % [
		controls.OPTION_KEYS.size(), row, controls.option_values().size()])
	_check(row >= 0, "the panel carries a new_cards_only row")
	_check(controls.option_values().size() == controls.OPTION_KEYS.size(),
		"every option row has a value to draw")
	_check(controls.option_values()[row] == controls._tr("معطّل", "Desactivado", "Off"),
		"the row reads off while the switch is off")
	controls._cycle_option(row, 1)
	_check(LauncherSettings.new_cards_only, "pressing the row turns the switch on")
	_check(controls.option_values()[row] == controls._tr("مفعّل", "Activado", "On"),
		"and the row reads on")
	var style_before: String = LauncherSettings.card_style
	var dub_row: int = controls.OPTION_KEYS.find("dub")
	var dub_before: String = Assets.dub_lang()
	controls._cycle_option(dub_row, 1)
	print("DUB before=%s after=%s card_style=%s" % [dub_before, Assets.dub_lang(), LauncherSettings.card_style])
	_check(Assets.dub_lang() != dub_before, "the dubbing row changes the dubbing")
	_check(LauncherSettings.card_style == style_before, "and no longer changes the card style")
	controls.queue_free()
	LauncherSettings.set_new_cards_only(false)

	print("CHECKS printed=%d expected=%d" % [_printed, EXPECTED_CHECKS])
	if _printed != EXPECTED_CHECKS:
		_fails += 1
		print("FAIL printed %d checks, expected %d" % [_printed, EXPECTED_CHECKS])
	print("FAILS %d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
