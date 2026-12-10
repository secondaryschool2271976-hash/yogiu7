extends Node
## Headless card-effect harness (dev tool, excluded from APK builds via tests/* in export_presets).
##
## godot --headless --path game res://tests/duel_harness/duel_harness.tscn -- \
##     --data=/path/to/data --scenarios=res://tests/duel_harness/redeyes.json [--only=3131]
##
## --data is a folder holding common/bin/*.bin and common/duel/yugi_image.bin (the original game
## data, never committed). Each scenario sets hands/field/grave/deck/banish, then calls
## CustomCardEffects.can_activate() and resolve_chain_link() directly and prints the state.
## It does NOT run the engine's own activation flow (chain building, UI prompts, timing windows).

const LOC := {"fusion": 12, "hand": 11, "deck": 13, "grave": 14, "banish": 15, "field": 0, "st": 5, "fspell": 10}
var failures := 0
## Failures raised by the harness itself (mode mismatch, unanswered dialog, unknown key, nothing
## asserted). They are counted separately so an expect_fail control cannot swallow them as "the
## control failed as intended".
var guard_failures := 0
## Guards a fixture's expect_guards allowance ABSORBED, and guards CHARGED past it. guard_failures counts both and
## is increment-only, so without these two a run cannot tell a declared-and-covered guard from a declared-and-failed one.
var guards_absorbed := 0
var guards_charged := 0
## Cells whose act kind exists but is not implemented on THIS engine (Core-only kinds on joey and the reverse). They
## are failures - a cell that cannot run is not a green - but they are reported in their own bucket so a report can
## separate "the card is broken" from "this cell cannot be measured here".
var not_measurable := 0
## Cells that armed a SYNTHETIC engine dialog before their act (the `inject_dialog` key). This is a state injection,
## not a product flow: the harness writes duel.dialog_open itself, with the key the engine's own response prompt sets
## (duel_port_b.gd:310). Counted and printed in the trailer so a reader never has to guess whether a dialog in a cell
## was opened by the engine or by the instrument.
var dialog_injected := 0
## Readers this instrument CANNOT implement because the engine does not store what they read. A cell asserting one
## of these is BLOCKED-BY-ENGINE, not failed and never a pass: the key cannot be answered here at all, so counting it
## as a red would blame the card and counting it as green would be a lie. Kept as a named list so the trailer can
## carry the number and so the list shrinks only when the engine side lands.
##   spirit - TREE-DEPENDENT, decided at startup by a capability probe. The "spirit" reader asks CustomDuelOps.is_spirit_monster, which exists only on trees with the
##            sanct diff (sanct_summon_from_pile arms the sanct flag). The call lives in engine_probe_spirit.gd, next to this file, NOT here: a missing static function
##            is a parse error, so this file must never parse the call. _probe_capabilities() load()s the probe; if the load fails the "spirit" key is BLOCKED-BY-ENGINE
##            (capability "spirit"), never a red and never a pass. A tree with the helper needs no change.
##   pflag  - TREE-DEPENDENT, same probe pattern. pP.pflag.NAME reads CustomDuelOps.pflags(duel, P)[NAME], the per-player
##            custom-flag dictionary every once-per-turn limit in this port is written to; the accessor takes the name as a
##            plain string, so any flag reads by name. The call lives in engine_probe_pflag.gd. A flag that has never been
##            written this duel reads 0 and says so ("NOT SET this duel"), which is a real state and not a missing reader;
##            a tree without CustomDuelOps.pflags is BLOCKED-BY-ENGINE, never a red and never a pass.
const BLOCKED_READERS := []

## The phase field (0xa133f2 bits 1-3) as the game names it: custom_duel_ops.gd:6-11 has DP 0, SP 1, BP 3, EP 5,
## so 2 is Main Phase 1 and 4 is Main Phase 2. A harness line prints the name, never the bare number.
const PHASE_FIELD_NAMES := {0: "DP", 1: "SP", 2: "M1", 3: "BP", 4: "M2", 5: "EP"}

## Every act kind this harness implements. Keep in step with the dispatcher: a kind missing here fails its cell.
const ACT_KINDS := [
	"activate",
	"dialog_text",
	"fmenu_zone",
	"set_phase",
	"end_phase_tick",
	"pile_view",
	"sanct_place",
	"sanct_attack",
	"kh_chain",
	"sanct_final",
	"ai_battle",
	"attack_declare",
	"attr_list",
	"auto_turn",
	"battle_damage",
	"damage_calc",
	"battle_destroy",
	"battle_destroy_flow",
	"battle_end",
	"bom",
	"bounce",
	"can_attack_probe",
	"can_attack_target",
	"can_normal",
	"card_action",
	"card_event",
	"card_table_census",
	"cc",
	"control",
	"core_flute_summon",
	"core_hand_action",
	"core_menu",
	"ctx_gate",
	"ctx_probe",
	"summon_source_probe",
	"damage_step_pay_lp",
	"direct_check",
	"direct_flip_body",
	"dna_ui",
	"draw_standby",
	"ds_seq",
	"engine_standby",
	"fgate",
	"fgate2",
	"field_banish",
	"field_stats",
	"flute_probe",
	"fmenu",
	"fusion_list",
	"hold",
	"ids_census",
	"jigen_standby",
	"joey_ai",
	"joey_battle",
	"joey_pbattle",
	"joey_chain_ctx",
	"joey_endphase_link",
	"joey_evolve",
	"joey_flip",
	"joey_gate_drive",
	"joey_hand_action",
	"joey_menu",
	"joey_multi",
	"joey_native_cast",
	"joey_native_destroy",
	"joey_resolve",
	"joey_st_menu",
	"joey_sweep",
	"joey_turn_probe",
	"joey_zone_menu",
	"jplay",
	"lock_check",
	"lord_probe",
	"lv9_probe",
	"m2_phase",
	"menu_sweep",
	"native_destroy",
	"native_flip",
	"native_flip_summon",
	"net_destroyed",
	"net_draw_counter",
	"net_flag_hopt",
	"net_hopt",
	"net_spell",
	"ns_check",
	"p15_native_effect",
	"p16_steps",
	"p_jst",
	"pay_lp",
	"probe_pile",
	"ritual_census",
	"ritual_row",
	"prot",
	"scan_u32",
	"seq",
	"set_activate_probe",
	"soul_crossing",
	"gy_activate",
	"special_summon",
	"ss_prims",
	"ss_st_events",
	"st_native",
	"standby",
	"standby_tick",
	"summon_hook",
	"summon_trigger",
	"terrain_check",
	"turn_run",
	"wait_for",
	"wmc_cell",
	"zone_bytes",
	"zone_probe",
]
var blocked_by_engine := 0
var _blocked_keys := {}
var _all_blocked_cell: bool = false   # this cell's every expect key was BLOCKED-BY-ENGINE: no claim was tested, so no GREEN
var _sc_unmeasured: String = ""       # non-empty: the cell ended with the engine's question unanswered, so it is UNMEASURED
var _sc_unmeasured_count: int = 0
var _sc_unmeasured_instrument: bool = false
## NO DELTA: the value every declared expect key read BEFORE the act, and the keys whose value the act never changed.
## A cell whose every claim already held before the act asserts the board it set up, not a change - the commonest
## vacuous green in the corpus, and it needs no allowance: activate a card on an empty zone, declare "p0.lp": 8000,
## and the cell reads GREEN asserted+1 with nothing measured.
var _pre_expect: Dictionary = {}
var _no_delta_keys: Array[String] = []
# GAP A (2026-12-10): a step-level expect is a measurement too. _pre_step snapshots the value each step expect
# will read, before the act runs, and _step_moved counts the step expects that came out DIFFERENT - the act did
# produce a change the cell can point at even when every CELL-level key coincides with the opening board.
var _pre_step: Dictionary = {}
var _step_moved: int = 0
var _sc_unmeasured_nodelta: bool = false
## AUTO-ANSWERED PROMPTS. A prompt that opened while the cell declared no answer was answered by the ENGINE, and a cell
## that meant to declare a pick and forgot is then green on a choice nobody made (zz_levelup_pick: nine cells named
## "the player picks X", not one declaring a pick). One line per such prompt, with the cell name, and a trailer count.
var _auto_answered: int = 0
## Run-level total. _auto_answered is reset per cell (2212), so printing it in the trailer reported whatever the
## LAST cell happened to count: measured 2026-12-09, three AUTO-ANSWERED lines above "prompts=1".
var _auto_answered_total: int = 0
## ANSWERS declared vs consumed: a cell can declare answers that no branch on its act kind ever reads, and
## until this flag existed the only way to notice was a lane that happened to look (flip_blanks, ai_battle).
var _sc_kind: String = ""
var _ans_declared: int = 0
var _ans_consumed: int = 0
# COUNT ONLY: cells that declared an answer or a pick and whose run consumed none of it.
var _unconsumed_decl_cells: Array = []
# A DECLARED CHOICE NO WINDOW TOOK IS AN OUTCOME, NOT A FAILURE (2026-12-09). guard_failures made it a red,
# so three cells today that proved their point read as broken in three different lanes. It is counted here,
# named on its own line, and charged to the cell only under --strict.
var _decl_unused_cells: Array = []
var _decl_unused_total: int = 0
# A WINDOW THE END-OF-CELL PUMP ANSWERED: the prompt opened during the act and nothing in the act answered it,
# so _check_expect's pump closed it and the act measured the cell's aftermath rather than the decision. Label
# only - the verdict does not move - but a reader must be able to tell this from a window the act answered.
var _pump_at_end_cells: Array = []
var _pump_at_end_total: int = 0
var _auto_answered_cells: Array[String] = []
## Windows the cell logged, in order, with the identity of each, plus how many of each kind a DECLARED answer actually
## decided. The accusation is resolved at cell end from these two facts: a window counts as the engine's choice only if
## the pump consumed no declared answer for it. Counting rather than a boolean matters - a cell that declares ONE answer
## for a card that asks TWO prompts delivered the first and not the second, and a per-cell flag would call both delivered.
var _accuse_pending: Array = []
var _credit_log: Array = []                # one row per applied declared value: {key, sig}. The ledger names the
                                           # WINDOW an answer landed on, not only that one was consumed (2026-12-10).
var _wrong_window_n: int = 0               # ANSWER SPENT ON ANOTHER WINDOW lines this run (print-only so far)
var _wrong_window_charged: int = 0         # cells charged ANSWER SPENT ON ANOTHER WINDOW in this run
var _decl_consumed_dlg: int = 0
var _decl_consumed_list: int = 0
var _cell_answers_declared: bool = false
## STAGE 1, per window kind: a declaration answers a dialog or a list, and the reporter fires per kind. The single
## boolean above silenced every prompt in a cell, of either kind, once anything was declared anywhere - so a cell
## that answered its dialog and left a list window open printed nothing. A key this table cannot classify sets both
## flags, which preserves today's silence rather than inventing a firing arm (measured 2026-12-09: no cell in the
## corpus declares a bare "answers", so the ambiguous branch covers nobody).
const DECL_DLG_KEYS := ["dlg_ans", "dlg_answer", "answer", "confirm_answers"]
const DECL_LIST_KEYS := ["list_ans", "list_picks", "declare_picks", "prompt_pick", "prompt_picks", "pile_picks", "net_picks", "pick_ids"]
var _decl_dlg: bool = false
var _decl_list: bool = false
var _sc_allow_open: bool = false   # true when the reason is "every claim already held before the act"  # true when the reason is the INSTRUMENT's own guard, not an unanswered prompt     # cells that came back UNMEASURED this run (its own third state, never a pass, never a card finding)
var _unmeasured_cells: Array[String] = []
## INSTRUMENT guards raised so far: the harness itself says the thing did not happen (an unknown act kind, a budget
## blowout, a refused zone read, a stalled effect, a partly blocked claim, an act that never asserted, a setup step that
## did not apply). NEVER absorbable by expect_guards: an allowance covers a cell's own doubtful guards, not the tool's.
var _instrument_guards: int = 0
var _unasserted_guards: int = 0       # UNASSERTED guards raised so far: a cell with no claim, never absorbable by expect_guards
## Engine capabilities decided once at startup by _probe_capabilities(): name -> bool. A key whose capability is absent is
## BLOCKED-BY-ENGINE under that name (see _is_blocked_key and the "== BLOCKED-BY-ENGINE" line).
var _caps := {}
var _cap_probe := {}
var _blocked_caps := {}
## Every dialog answer given during the current act, whatever route answered it (driver, direct act
## key, step list). The earlier guard counted only the auto_dlg driver, so a cell answered by another
## route could be called "unanswered".
var _dlg_seen := 0
var _auto_implicit := false   # this cell left auto_answer at 0 without declaring answers/list_picks (see the guard at the verdict)
## WHICH PROMPT, NOT HOW MANY. `dlgseen` counts answered dialogs and says nothing about which one. Every dialog answered
## through _answer and every list window the pump or the auto drive closes is appended here with the fields the engine
## put on it, and the pN.dlgmsg / dlgtype / dlgtext / dlghas / listloc / listcount query keys read the log. Entries:
## {"k": "dlg", "msg", "type", "text"} and {"k": "list", "loc", "mode"}. Custom (ask_optional) prompts carry msg -1 and
## their question in "text" (the engine's `literal`), so msg alone cannot tell two custom Yes/No gates apart: use dlgtext.
## Reset per scenario with _dlg_seen. A prompt answered by a hook (net_test_hook, Joey custom_prompt) or by a direct
## answer_dialog call is NOT logged here; that gap is stated in the key table, not hidden.
var _prompt_log: Array = []
## A cell that declares `expect_no_dialog` says its act opens no dialog at all. When it is set the
## unused-answer charge of _note_dlg_use is skipped for that cell, and a dialog that DOES open is
## charged instead, so the declaration stays falsifiable. Unset (every existing cell) = no change.
var _no_dialog := false
## Was the expect_no_dialog declaration ever consulted? A declaration the driver never reads is a claim
## nothing tested, so it is charged at scenario end rather than passing quietly.
var _no_dialog_consulted := false
var _dlg_map := {}
## Setup-phase response clear, counted per cell so a green that needed a clear is visible on the verdict line
## and not only in the cell log (parent ruling 2026-12-08: an instrument fix must not be a blindfold).
var _setup_clears_here: int = 0
var _setup_clear_total: int = 0
var _confirm_i := 0     # confirm_answers: how many optional Yes/No gates this scenario has answered
var _validated: int = -1  # last action mask read by an act (fmenu), asserted as p0.validated
var _nsummon: int = -1  # mask on the Gate itself (fmenu), asserted as p0.nsummon
var ran := 0
## Cells a deliberate --only run filtered out. They are NOT missing: the filter is the operator's choice.
var _filter_skipped: Array[String] = []
var characterized := 0
var _cards_by_name := {}
# Unified live-expect bookkeeping (see _check_expect). All additive, test-only.
var _control := false        # --control: flip every expect and require the check to fail
var _strict_decl := false   # OFF by default: an unused declared choice is its OWN outcome (decl_unused=), not a red. --strict-decl charges it again.
var _strict := true          # DEFAULT ON: a scenario that asserted nothing, or only asserted late, or carries an unknown/ignored key, is a FAILURE. --lenient restores the old report-only behaviour (--strict is still accepted).
var _bad_keys: Array = []    # scenarios carrying keys no code reads
var _own_checks: Array = []  # core_resp / core_link / net_negate: own internal checks, listed so they are visible in the trailer
## THE KEYS THIS FILE ACTUALLY READS FROM act{} AND steps[] (2026-12-10), generated from every act.get/act[ ] and
## stp.get/stp[ ] in the file. The unknown-key check at the top of the cell reads the SCENARIO dict only, so a decorative
## or misspelled key one level down was invisible: `jdlg` declared at scenario level was caught, the same key declared
## inside an act kind that does not read it was not. Print-only: a key a route reads through a variable shows up here as
## unknown, so the population is measured before anything is charged.
const ACT_KEYS_READ := [
	"_plate_at" ,"action" ,"activate_first" ,"activate_z" ,"ai_idx" ,"amount" ,"ans" ,"answer",
	"answer_all" ,"answer_at" ,"answer_now" ,"answers" ,"ap" ,"arm" ,"atk_destroyed" ,"attack",
	"attackers" ,"auto_answer" ,"auto_dlg" ,"az" ,"bp" ,"btn" ,"by_battle" ,"bytes",
	"bz" ,"call_slots" ,"card" ,"cases" ,"cause" ,"cause_p" ,"chain_card" ,"chain_entry",
	"chain_run" ,"choice" ,"choose_owner" ,"chunk" ,"clear_a54e5c" ,"consume" ,"counters" ,"cpu",
	"ctx" ,"custom_destroy" ,"damage" ,"dbg" ,"decline_after_first" ,"def_destroyed" ,"designate_accept" ,"dest",
	"direct" ,"dlg" ,"dlg_ans" ,"dlg_answer" ,"dlg_any" ,"dlg_map" ,"dlg_seq" ,"dp",
	"drain" ,"drawer" ,"drive" ,"drive_frames" ,"dump_cmds" ,"dump_from" ,"dump_n" ,"dump_row",
	"dz" ,"dzs" ,"empty_only" ,"end_turn" ,"engine" ,"engine_p" ,"ep" ,"event",
	"every" ,"expect_activate" ,"expect_atk" ,"expect_can" ,"expect_cid" ,"expect_dialogs" ,"expect_f850" ,"expect_list",
	"expect_mask_has" ,"expect_mask_not" ,"expect_no_dialog" ,"expect_phases" ,"expect_state" ,"expect_summon" ,"expect_text" ,"expect_turn",
	"extra" ,"face" ,"face_down" ,"files" ,"flip" ,"flip_first" ,"force_a558b4" ,"force_ans",
	"frames" ,"frames_after" ,"from" ,"from_loc" ,"from_p" ,"from_phase" ,"from_z" ,"gy_zones",
	"handler" ,"hi" ,"hook" ,"hover" ,"how" ,"human" ,"id" ,"ids",
	"inject_dialog" ,"iters" ,"jdlg" ,"keep_marks" ,"kind" ,"kind_code" ,"kind_loc" ,"link",
	"links" ,"list_ans" ,"list_picks" ,"lo" ,"loc" ,"max" ,"max_frames" ,"menu_after",
	"mod" ,"mode" ,"msg" ,"n" ,"native_loop" ,"net" ,"net_answers" ,"net_picks",
	"net_val" ,"next_turn_first" ,"no_idle" ,"no_input" ,"only_mode" ,"opp_effect" ,"p" ,"phase",
	"pick" ,"pick2" ,"pick_ids" ,"pick_mark" ,"picks" ,"pile_card" ,"pile_loc" ,"plates",
	"pos" ,"pos_flags" ,"position" ,"post_frames" ,"pre_resolve" ,"probe" ,"probe_ids" ,"probe_spell",
	"probes" ,"pump_frames" ,"raw" ,"raw_refs" ,"rclick_pick" ,"repeat" ,"resolve" ,"resp",
	"resp2" ,"route" ,"router_funcs" ,"run_all" ,"rz" ,"seq" ,"set" ,"set_phase",
	"set_target" ,"settle" ,"sink" ,"src" ,"standby_p" ,"standby_turn_p" ,"start_state" ,"steps",
	"stop_atk" ,"stop_when_phases" ,"taps" ,"target" ,"target_card" ,"targets" ,"temp" ,"then_destroy",
	"then_end_phase" ,"then_ep" ,"then_menu_card" ,"then_on_destroyed" ,"then_remove" ,"then_summon" ,"tick_after" ,"tick_p",
	"tick_phase" ,"ticks_p0" ,"ticks_p1" ,"times" ,"to" ,"tp" ,"tp2" ,"tphase",
	"trace" ,"trap_engine_p" ,"tribs" ,"turn" ,"turn_after" ,"turn_engine_p" ,"turn_ep" ,"turn_hi",
	"turn_p" ,"turns" ,"tz" ,"tz2" ,"ui_ans" ,"ui_target" ,"value" ,"via",
	"wait" ,"watch_p" ,"watch_z" ,"which" ,"z" ,"zflag" ,"zflags" ,"zones",
]

const STEP_KEYS_READ := [
	"action" ,"answer_tail_frames" ,"answers" ,"atk_destroyed" ,"atk_idx" ,"auto_answer" ,"battle" ,"bp_ans",
	"by_battle" ,"calls" ,"can" ,"card" ,"clear" ,"count" ,"cpu" ,"ctx",
	"dbg" ,"dbg_frames" ,"declare_picks" ,"def_destroyed" ,"def_idx" ,"designate" ,"designate_accept" ,"direct",
	"discard_pick" ,"dlg" ,"dlg_ans" ,"do" ,"dp" ,"dz" ,"eff_pick" ,"end_ans",
	"expect" ,"expect_activate_bit" ,"expect_can" ,"expect_counters_after" ,"expect_flag_after" ,"expect_legal" ,"expect_mask_set" ,"expect_negated",
	"expect_phase" ,"expect_refused" ,"expect_ret" ,"expect_route" ,"face_up" ,"flags" ,"forced_z" ,"frames",
	"from" ,"from_loc" ,"how" ,"idx" ,"index" ,"kind" ,"label" ,"list_ans",
	"list_pick" ,"list_picks" ,"loc" ,"log_invoke" ,"mask_has" ,"mask_not" ,"max_reenter" ,"mode",
	"n" ,"op" ,"opp" ,"opp_effect" ,"owner" ,"p" ,"phase" ,"pick_i",
	"pick_ids" ,"pick_loc" ,"pick_p" ,"picks" ,"pile_picks" ,"resolve" ,"responder_card" ,"responder_zone",
	"set" ,"settle" ,"src_p" ,"targeted" ,"temp" ,"to" ,"tp" ,"tribute",
	"tribute_atks" ,"tributed_for" ,"tributes" ,"trigger" ,"turn" ,"ui_ans" ,"want" ,"was_tributed_for_p",
	"win_auto" ,"win_kinds" ,"z" ,"zone",
]

## OVER-APPROXIMATING SEED (parent ruling 2026-12-10). The two sets above are derived from literal
## act.get("...") / stp.get("...") reads, so a key read through a dictionary held in a variable is invisible
## to them and prints as UNKNOWN. declare_picks is exactly that case - sc.get("declare_picks",
## _sup_act.get("declare_picks", [])) at :3970 and :3991, and :2806 - which put 15 cells across 10 files
## into the noise. This seed adds EVERY literal key that appears as the first argument of a .get( call or
## inside a ["..."] index anywhere in this file. It over-approximates on purpose: a missed key costs one
## noise line, an invented one costs the validator. So "no UNKNOWN line" means "no key this file never
## names", NOT "every declared key is read".
var _ACT_KEYS_ALL: Dictionary = {}
var _STEP_KEYS_ALL: Dictionary = {}

func _seed_key_sets() -> void:
	if not _ACT_KEYS_ALL.is_empty():
		return
	for _k in ACT_KEYS_READ:
		_ACT_KEYS_ALL[str(_k)] = true
	for _k in STEP_KEYS_READ:
		_STEP_KEYS_ALL[str(_k)] = true
	var _f := FileAccess.open("res://tests/duel_harness/duel_harness.gd", FileAccess.READ)
	if _f == null:
		return
	var _txt := _f.get_as_text()
	_f.close()
	var _re := RegEx.new()
	_re.compile("\\.get\\(\\s*\"([A-Za-z0-9_]+)\"")
	for _m in _re.search_all(_txt):
		_ACT_KEYS_ALL[_m.get_string(1)] = true
		_STEP_KEYS_ALL[_m.get_string(1)] = true
	_re.compile("\\[\\s*\"([A-Za-z0-9_]+)\"\\s*\\]")
	for _m in _re.search_all(_txt):
		_ACT_KEYS_ALL[_m.get_string(1)] = true
		_STEP_KEYS_ALL[_m.get_string(1)] = true

## OVER-APPROXIMATING SEED FOR SCENARIO KEYS (parent ruling 2026-12-10, second patch). KNOWN_KEYS is a hand
## list, so a scenario key that the code reads through a dictionary held in a variable printed UNKNOWN and
## charged a failure event under --strict. _seed_known_keys() adds every literal key this file names as the
## first argument of a .get( call or inside a ["..."] index. Over-approximates on purpose: a missed key costs
## one noise line, an invented one costs the validator. "No UNKNOWN SCENARIO KEY" therefore means "no key this
## file never names", NOT "every declared key is checked".
var _KNOWN_KEYS_ALL: Dictionary = {}

func _seed_known_keys() -> void:
	if not _KNOWN_KEYS_ALL.is_empty():
		return
	for _k in KNOWN_KEYS:
		_KNOWN_KEYS_ALL[str(_k)] = true
	var _f := FileAccess.open("res://tests/duel_harness/duel_harness.gd", FileAccess.READ)
	if _f == null:
		return
	var _txt := _f.get_as_text()
	_f.close()
	var _re := RegEx.new()
	_re.compile("\\.get\\(\\s*\"([A-Za-z0-9_]+)\"")
	for _m in _re.search_all(_txt):
		_KNOWN_KEYS_ALL[_m.get_string(1)] = true
	_re.compile("\\[\\s*\"([A-Za-z0-9_]+)\"\\s*\\]")
	for _m in _re.search_all(_txt):
		_KNOWN_KEYS_ALL[_m.get_string(1)] = true

const KNOWN_KEYS := ["inject_dialog", "act", "allow_open_prompt", "allow_static_expect", "allow_st_zone_monster", "allow_unknown_ids", "answer", "answers", "auto_answer", "art", "atk_tgt", "banish", "bd_gy", "block_screen", "boot", "bp", "cancel_confirms", "card", "carddb", "caster", "cc", "characterization", "choice_steps", "clear_engine_dialog", "clear_hand", "click_mask", "clicks", "confirm_answers", "confirm_decline", "dbg_eng", "deck_extra", "deck_only", "deck_top", "declare", "declare_picks", "dest", "discard_pick", "dlg_ans", "dragon", "drive", "dump_cmds", "dump_packets", "effon", "ends", "engine_game", "every", "expect", "expect_baseline_atk", "expect_can", "expect_cancel_offered", "expect_declare", "expect_fail", "expect_guards", "expect_ids_dead", "expect_list_closed", "expect_noclaim_class", "expect_no_dialog", "expect_pass", "expect_prompt_options", "expect_pump", "expect_refused", "expect_text", "extra", "field", "first", "fix_target_flip", "flow", "forbid_prompt_options", "frames", "fusion", "gap", "grave", "gy_post", "hand", "hand_exact", "hook", "hook_only", "hopt_seed", "hot_seat", "opd_seed", "jfield", "jgy", "joey_standby", "jplace", "jst", "jst_up", "kind", "lang", "list_close_capture", "list_picks", "log_confirm", "lp", "mirror_break", "mutant", "name", "needs_prompt", "note", "order", "owner", "pend_ans", "phase", "phase2", "pick", "pick_ids", "pick_ids_route", "pick_loc", "pile_picks", "pool", "preequip", "pretm", "print_effect", "probe_piles", "prompt_cancel", "prompt_pick", "prompt_pick_any", "prompt_picks", "pump", "rng_seed", "seed", "set_pflags", "settle", "skip_resolve", "spell", "src_zone", "static_expect_mutant", "steps", "stolen_id", "summon_post", "synth", "targets", "thief_id", "transport", "trap", "turn_no", "two_step", "url", "victim", "weak_claim", "who", "role", "expect_a", "expect_b", "tc_window", "tc_same_side", "game", "b_busy", "chain_p", "moves_to", "mute_b", "reopen_at", "unmute_at", "close_at", "wall_ms", "trace", "click_gap", "click_val", "ss_loc", "abs_before", "act_dlg", "act_frames", "act_noclose", "act_tgt", "bat", "boost", "drv", "flip", "hand_act", "mill", "obe", "poll_stats", "pre", "resolve", "scan_names", "scan_race", "ss", "standby", "uiclick", "seed_deck40", "record_only", "record_reason", "list_ans", "ft_skip", "ft_turns", "ft_frames", "ft_dlg_ans", "tw_frames", "tw_turns", "tc_frames", "tc_zone", "te_frames", "te_zone"]
## Keys a cell can declare on the attack_declare act that this act never reads. The branch reads p, z and dz only, and
## "net" is armed before the dispatch, so net IS honoured; every other key a cell declares here is read only by the
## generic path, which that branch returns before. A declaration like that is a gate nobody sets, so the cell used to
## be green for a drive that never happened. MEASURED 2026-12-06 on driver c2d416d: ad_unread_keys.proof.txt holds one
## cell per key, GREEN on c2d416d and RED here with the key named. ONE KEY PER COMMIT, each with its own cell.
## Curated rather than computed: a per-act allowlist of honoured keys would red cells in every lane in one commit.
const ATTACK_DECLARE_UNREAD := ["turn", "expect_can", "turn_p", "counters", "zflag", "clear_engine_dialog"]
var _cur = null              # duel of the scenario currently running
var _picks_cur := -1          # which entry of act["picks"] is armed right now (one window at a time, later window preempts)
var _sc_checks := 0          # _check_expect calls that evaluated >=1 key in the current scenario
var _asserted := 0           # individual expect keys evaluated (live)
var _excluded := 0            # failed checks absorbed by an expect_fail control (expected failures)
var _expect_fail_ran := 0     # expect_fail scenarios that RAN (renamed from _controls_fail: the trailer printed
                              # it as controls_fail=, which reads as "controls that failed" and counts executions)
var _broken := 0              # expect_fail controls that unexpectedly passed: a RED of their own
var _in_control := false      # inside an expect_fail scenario, so a printed failure is the expected one
## STATIC-EXPECT WITNESS: cell name -> did its declared mutation make its own checks fail. A cell with
## allow_static_expect is only a measurement when the twin it names went RED here first. See _apply_mutant.
var _cell_mutant_red := {}
var _controls := 0           # flipped keys evaluated
var _control_caught := 0     # flipped keys that the check correctly rejected
var _control_holes := 0      # flipped keys that were wrongly accepted (check is not trustworthy)
var _late_checks := 0
## Late checks in the CURRENT cell, printed on its DONE line: a green with late>0 was checked after the
## state settled and must be quoted with the word late attached to it.
var _cell_late := 0
var _sc_cur: String = ""  # the scenario being run, for guards raised outside _run's scope
var _stalled_cells: Array[String] = []  # VOID cells: a prompt opened during resolution and nothing answered it (own trailer bucket)
## The stall verdict is armed right after resolution and judged after the answer pass (_check_expect ->
## _pump_choices). A prompt still waiting at the arm point may be one the declared picks answer a moment
## later; a detector that fires before the answer pass measures its own impatience, not the product.
var _stall_kind: String = ""      # "" (not armed) | "dialog" | "list" | "ui"
var _stall_lit: String = ""       # for "dialog": the literal the newly opened prompt carried
var _stall_note: String = ""      # the state snapshot, printed with the verdict
var _partial_blocked: Dictionary = {}  # cells that had SOME expect keys blocked and some compared: green on the rest
var _headless_prompt_cells: Array[String] = []  # cells that depend on a player choice, seen in a headless run
var _ran_keys: Dictionary = {}  # expect-family keys a reader actually consumed this cell (for the declared-vs-evaluated audit)
var _open_exempt: Array[String] = []  # scenarios that ended with a prompt open and were exempted by msg id (trailer reports the count and the id)        # scenarios whose expect only ran at end-of-scenario (handler returned early)
var _sc_ok := false        # set by every normal return of _scenario: a GDScript runtime error aborts the handler and leaves it false
## META_SELFTEST_PATCH_0006: set when a scenario never reached its act (board guard, refused act kind). The guard that
## stopped it already failed the cell and named the cause; _finish_expect must not fail it again for "asserting nothing".
var _act_refused := false
var _wrong_dialect: Array[String] = []  # cells THIS SWEEP cannot judge: the fixture declares a j-placement key
                                        # (jfield/jplace/jgy/jst/jst_up) and no `field` ids, under the Core engine,
                                        # where those placement blocks are gated on `eng != duel`. Its own bucket:
                                        # never a pass, never a reject, never in failed=.
var _sc_wrong_dialect := false          # the CURRENT cell is in that bucket
var _aborted: Array[String] = []   # scenarios whose handler died mid-way: never a PASS, always a failure
var _native_net: Array = []  # dna_net / net_mrs / core_net / ct_net / joey_net: own verdict path (NOT the shared evaluator). Their own internal checks DO bump _asserted, so the trailer's asserted= includes them; the == NATIVE-NET line prints each cell's own contribution.
var _unasserted: Array = []  # scenario names that executed but asserted nothing
var _prompt_fired := false
## A REAL picker window (declare_mode == "list", or a pile prompt) opened in this scenario. `_prompt_fired` also goes true on a plain
## Yes/No confirm (cancel_confirms, Joey confirm_answers, prompt_cancel), so it cannot tell a cell that exercised
## its pick from one whose only prompt was a gate. The pick guard reads THIS flag.
var _list_prompt_fired := false
## prompt_picks entries a list prompt actually consumed in this scenario. The hook counts them in a local array,
## so the count is mirrored here for the end-of-scenario guard.
var _pick_seq_i := 0
## Declared prompt-option keys already counted as assertions in this scenario (see _count_prompt_option_assert).
var _opt_keys_counted: Dictionary = {}
## PUMP GAP text already reported in this run: the pump runs from every _check_expect (a five-step st_native cell
## calls it six times), so one unconsumed declaration used to cost one failure event per step.
var _pump_gap_seen: Dictionary = {}
## Guards raised by PUMP GAP, subtracted from UNDECLARED GUARD in _run: a pump gap already fails the cell on its
## own, and counting it a second time as an undeclared guard inflated failed= by one per gap.
var _pump_gap_guards := 0
## Unread-key guards raised so far by _attack_declare_unread. Exempted from the expect_guards allowance the same way a
## PUMP GAP is (:1846): the guard charges its own failure event, so letting the allowance charge it again counted ONE
## dead declaration as two failure events (measured 2026-12-06: 6 cells read failed=12 guards=6 before this line).
var _unhonoured_guards := 0
## Cells whose ANSWER came from the fixture (prompt_pick / prompt_picks / pile_picks / net_picks). The trailer
## names them: such a cell proves what the client does with an answer, never that the card asks the question.
var _synthetic_cells: Array[String] = []
## Rows a cell asked for on pile prompts (ask_pile_card: "pick a card from this pile"), consumed in order.
## Without this the hook answered row 0 every time and a cell that named a row, or a mutant that withheld
## one, could not tell the difference.
var _pile_i := 0
var _pile_decl: Array = []   # a prompt_pick hook (Core or Joey) was really called in the current scenario
var _pump_gaps: Array = []   # "scenario: what the choice pump skipped or left open" (fails the run under --strict)


## Flags this file reads as --name=value. Anything else WITH a value is refused: a flag nobody reads is a lane
## believing it set something, and that is how `--game kaiba` (space form) ran every "Kaiba" cell as Yugi.
const ARG_VALUE_NAMES := ["data", "scenarios", "only", "game", "preflight", "cell-budget", "pf-dump", "cases", "pack-md5"]
## Bare flags (presence only) that this file or its runners pass. --strict is the default and is accepted so
## corpus.sh keeps working; --control and --lenient are read by the runner below.
const ARG_BARE_NAMES := ["control", "lenient", "strict", "refuse-unanswerable"]

var _argv: Dictionary = {}
var _argv_seen: Dictionary = {}
var _argv_problems: Array = []
var _argv_done := false


## Parses the user args ONCE and records every problem instead of dropping it. A refusal is rc=2 with no trailer:
## the run never started, so it produced no number. Silent defaulting is the one option this removes.
func _argv_parse() -> void:
	if _argv_done:
		return
	_argv_done = true
	var ua := OS.get_cmdline_user_args()
	var i := 0
	while i < ua.size():
		var a: String = ua[i]
		i += 1
		if not a.begins_with("--"):
			_argv_problems.append("stray argument '%s' (not --name=value): nothing reads it" % a)
			continue
		var body := a.substr(2)
		var eq := body.find("=")
		if eq < 0:
			var nxt := ""
			if i < ua.size() and not ua[i].begins_with("--"):
				nxt = ua[i]
				i += 1
			if ARG_VALUE_NAMES.has(body):
				_argv_problems.append("'%s%s' uses the SPACE form: this file only reads --%s=<value>, so the value was silently dropped and the run used the default (--game kaiba ran YUGI). Write --%s=%s." % [a, (" " + nxt) if nxt != "" else "", body, body, nxt if nxt != "" else "<value>"])
			elif ARG_BARE_NAMES.has(body):
				_argv_seen[body] = true
			else:
				print("  note: bare flag '%s' is not read by this file (accepted bare flags: %s)" % [a, str(ARG_BARE_NAMES)])
			continue
		var name := body.substr(0, eq)
		var val := body.substr(eq + 1)
		if not ARG_VALUE_NAMES.has(name):
			_argv_problems.append("unknown flag '%s' (this file reads only %s): a flag nobody reads measures nothing" % [a, str(ARG_VALUE_NAMES)])
			continue
		_argv[name] = val
		_argv_seen[name] = true


## ROUND 3, FIX 6: five readers used to hardcode res://tests/duel_harness/duel_harness.gd. Deployed under any other
## name (duel_harness_merged.gd is what the lane installed) every registry read a DIFFERENT file, or none, and turned
## off silently while the trailer printed that other file's identity. The running file's own resource_path instead;
## when it cannot be read the reader says so and fails loudly rather than falling back to an empty registry.
func _self_path() -> String:
	var gs: Variant = get_script()
	if gs == null:
		return ""
	var sp: String = str(gs.resource_path)
	if sp == "" or not FileAccess.file_exists(sp):
		return ""
	return sp


func _self_src() -> String:
	var sp := _self_path()
	if sp == "":
		return ""
	return FileAccess.get_file_as_string(sp)


func _arg(name: String, fallback := "") -> String:
	_argv_parse()
	if _argv.has(name):
		return str(_argv[name])
	return fallback


## Act names this file actually handles. Derived at runtime from the file's own comparisons, so it cannot go stale:
## a name with no handler anywhere in the file is absent here, and _check_act_kind_known turns it into a loud guard.
var _known_kinds: Dictionary = {}

func _check_act_kind_known(kind: String) -> void:
	if _known_kinds.is_empty():
		_known_kinds["activate"] = true  # the generic path: a card activation, not a named handler
		var src := _self_src()
		if src.is_empty():
			failures += 1
			print("  !! ACT KIND REGISTRY UNAVAILABLE: this script's own source could not be read (own path '" + _self_path() + "'), so an act name with no handler cannot be caught and would fall through to the generic activate path")
			guard_failures += 1
			# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
			_instrument_guards += 1
			return
		var re := RegEx.new()
		re.compile('act_kind == "([a-z0-9_]+)"')
		for mm in re.search_all(src):
			_known_kinds[mm.get_string(1)] = true
		var re2 := RegEx.new()
		re2.compile('act\\.get\\("kind", ?"[a-z]*"\\)\\) == "([a-z0-9_]+)"')
		for mm in re2.search_all(src):
			_known_kinds[mm.get_string(1)] = true
		print("  ACT KINDS: %d handled names, derived from this file's own comparisons" % _known_kinds.size())
	if not _known_kinds.has(kind):
		# The defect this exists for: a cell names an act nobody implements, the name falls through to the generic
		# activate path, that path asserts, and the cell reads green for a drive it never ran.
		print("  !! UNKNOWN ACT KIND '%s': nothing in this file compares it, so it falls through to the generic activate path and the cell cannot measure what its name says" % kind)
		guard_failures += 1
		# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
		_instrument_guards += 1


## META_SELFTEST_PATCH_0001
## Every key ANY handler in this file reads out of a dictionary, derived at runtime from the file's own
## `x.get("k")` / `x.has("k")` / `x["k"]` / `x.erase("k")` calls - the same trick as the act-kind registry above, so it
## cannot go stale. A key in an act or a step that appears nowhere here is read by nothing: the fixture is declaring a
## gate the instrument cannot express, and the cell would be credited for a drive that never happened. This is the
## README's open item ("a step whose parameters cannot express a card's gate makes that card unmeasurable, not green"),
## and the same rule the argv parser already applies to flags nobody reads.
const DOC_KEYS := ["note", "why", "claim", "comment", "doc", "desc", "about"]
var _known_keys: Dictionary = {}

func _key_registry() -> Dictionary:
	if not _known_keys.is_empty():
		return _known_keys
	var src := _self_src()
	if src.is_empty():
		failures += 1
		print("  !! KEY REGISTRY UNAVAILABLE: this script's own source could not be read (own path '" + _self_path() + "'), so an act/step key nothing reads cannot be caught and would be credited")
		guard_failures += 1
		# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
		_instrument_guards += 1
		return _known_keys
	var re := RegEx.new()
	re.compile('[A-Za-z_][A-Za-z0-9_]*\\.(?:get|has)\\("([A-Za-z0-9_]+)"')
	for mm in re.search_all(src):
		_known_keys[mm.get_string(1)] = true
	var re2 := RegEx.new()
	re2.compile('[A-Za-z_][A-Za-z0-9_]*\\["([A-Za-z0-9_]+)"\\]')
	for mm in re2.search_all(src):
		_known_keys[mm.get_string(1)] = true
	var re3 := RegEx.new()
	re3.compile('[A-Za-z_][A-Za-z0-9_]*\\.erase\\("([A-Za-z0-9_]+)"')
	for mm in re3.search_all(src):
		_known_keys[mm.get_string(1)] = true
	for dk in DOC_KEYS:
		_known_keys[dk] = true
	print("  ACT/STEP KEYS: %d handled keys, derived from this file's own dictionary reads" % _known_keys.size())
	return _known_keys

## Refuses a key nothing in this file reads. Called for the act dict and for every step dict, because both are
## dictionaries a fixture writes gates into and the driver reads keys out of.
func _check_dict_keys(d: Dictionary, where: String, sc_name: String) -> void:
	var reg := _key_registry()
	if reg.is_empty():
		return
	for k in d.keys():
		var ks := str(k)
		if reg.has(ks) or ks.begins_with("expect"):
			continue
		print("  !! UNKNOWN %s KEY '%s' in '%s': no code in this file reads it, so a gate it was meant to set was never set and this cell would be credited for a drive that did not happen" % [where, ks, sc_name])
		guard_failures += 1
		if _strict:
			failures += 1


## Names every key a cell declared that the attack_declare act does not read, and fails the cell. A dead declaration is
## not a small thing: the cell was green for a gate nobody set. Charged the way the scenario-level unread-key guard is
## charged - the key is named, guard_failures and failures both move - so a cell cannot stay green while it declares one.
func _attack_declare_unread(act: Dictionary, sc: Dictionary) -> void:
	for _k in ATTACK_DECLARE_UNREAD:
		var _lvl := "act" if act.has(_k) else ("scenario" if sc.has(_k) else "")
		if _lvl == "":
			continue
		printerr("!! HARNESS: act kind attack_declare does not honour %s key '%s' in '%s': it reads p, z, dz and, before the dispatch, net; the key is applied only on the generic path this act returns before, so the declaration never ran and this cell would be credited for a gate nobody set - drop the key, or make the act honour it" % [_lvl, str(_k), _sc_cur])
		_unhonoured_guards += 1
		guard_failures += 1
		failures += 1


func _ready() -> void:
	_probe_capabilities()
	_run.call_deferred()


## Asks the engine tree whether it can answer a question, by load()ing a one-function probe file that holds the call. A
## probe that fails to parse means the engine lacks the function: record the capability as absent and say so with a
## capability line. This is NOT a cell failure and prints nothing a reader should take for one. (Godot itself may log one
## engine-side parse error for the probe file on a tree without the helper; it is that probe failing, not a cell.)
func _probe_capabilities() -> void:
	var probes := {"spirit": "res://tests/duel_harness/engine_probe_spirit.gd",
		"tribreq": "res://tests/duel_harness/engine_probe_tribreq.gd",
		"pflag": "res://tests/duel_harness/engine_probe_pflag.gd"}
	for cap in probes:
		var ok := false
		var path: String = probes[cap]
		var why := "probe file missing"
		if FileAccess.file_exists(path):
			why = "probe did not load"
			var scr = load(path)
			if scr != null and scr is GDScript and (scr as GDScript).can_instantiate():
				ok = true
				_cap_probe[cap] = scr
				why = "probe loaded"
		_caps[cap] = ok
		print("== CAPABILITY %s=%s (%s: %s)" % [cap, "present" if ok else "ABSENT", path.get_file(), why])


## Validates every expect* key in the file against the vocabulary the lanes write against. Types are the ones the
## evaluators use; JSON numbers arrive as float, so a numeric field accepts int or float. A key carrying a suffix
## ("expect_ids_dead:1234") is only null-checked, because its value shape is the fixture's business.
func _validate_expect_fields(parsed: Dictionary) -> Array:
	var bad: Array = []
	var dict_keys := ["expect", "expect_declare", "expect_pump", "expect_refused", "expect_a", "expect_b"]
	var can_keys := ["expect_can"]  # the corpus writes this as a bool (284 sites, 60 files); an object is also accepted
	var arr_keys := ["expect_prompt_options", "expect_ids_dead"]
	var num_keys := ["expect_baseline_atk", "expect_guards", "expect_list_closed"]
	var bool_keys := ["expect_fail", "expect_pass", "expect_cancel_offered"]
	var str_keys := ["expect_noclaim_class"]
	for sc: Dictionary in parsed.get("scenarios", []):
		var nm := str(sc.get("name", sc.get("card", "?")))
		# expect_text is a LIST of substrings, one per entry: the battle_damage branch iterates it, so a bare
		# string there asserts one claim per CHARACTER and no counter can see them. Accept both; name the bad entry.
		if sc.has("expect_text"):
			var _etv: Variant = sc["expect_text"]
			if typeof(_etv) == TYPE_ARRAY:
				for _ei in range((_etv as Array).size()):
					if typeof((_etv as Array)[_ei]) != TYPE_STRING:
						bad.append("%s: expect_text[%d] is %s, must be a string" % [nm, _ei, type_string(typeof((_etv as Array)[_ei]))])
			elif typeof(_etv) != TYPE_STRING:
				bad.append("%s: expect_text is %s, must be a string or an array of strings" % [nm, type_string(typeof(_etv))])
		# The pump reads answers/list_picks as ARRAYS. A non-array (the FLIP lane's `{"*": 1}`) was silently ignored,
		# so the cell's declared choice was never made and the run still looked like it had declared one.
		var _act_d: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
		for _pk in ["answers", "list_picks"]:
			for _src in [sc, _act_d]:
				if _src.has(_pk) and typeof(_src[_pk]) != TYPE_ARRAY:
					bad.append("%s: key '%s' is %s, must be an array (the pump reads arrays; a non-array is ignored and the declared choice is never made)" % [nm, _pk, type_string(typeof(_src[_pk]))])
		# block_screen: true | frame count | {"frames": N}. A shape nothing reads is a hold nobody configured, so it is
		# refused here rather than run as a declaration that cannot hold anything.
		for _src_bs in [sc, _act_d]:
			if not _src_bs.has("block_screen"):
				continue
			var _bs_v: Variant = _src_bs["block_screen"]
			if typeof(_bs_v) == TYPE_DICTIONARY:
				for _bs_k in (_bs_v as Dictionary).keys():
					if not str(_bs_k) in ["frames", "note", "why", "claim"]:
						bad.append("%s: block_screen key '%s' is read by nothing (frames, plus a note) - the hold is not configured" % [nm, str(_bs_k)])
				if (_bs_v as Dictionary).has("frames") and not (typeof(_bs_v["frames"]) == TYPE_INT or typeof(_bs_v["frames"]) == TYPE_FLOAT):
					bad.append("%s: block_screen.frames is %s, must be a number of frames" % [nm, type_string(typeof(_bs_v["frames"]))])
			elif not (typeof(_bs_v) == TYPE_BOOL or typeof(_bs_v) == TYPE_INT or typeof(_bs_v) == TYPE_FLOAT):
				bad.append("%s: block_screen is %s, must be true/false, a frame count, or {\"frames\": N}" % [nm, type_string(typeof(_bs_v))])
		for k in sc:
			var ks := str(k)
			if not ks.begins_with("expect"):
				continue
			var v: Variant = sc[k]
			if v == null:
				bad.append("%s: key '%s' is null" % [nm, ks])
				continue
			if ks.contains(":"):
				continue
			var t := typeof(v)
			if dict_keys.has(ks) and t != TYPE_DICTIONARY:
				bad.append("%s: key '%s' is %s, must be an object" % [nm, ks, type_string(t)])
			elif can_keys.has(ks) and t != TYPE_BOOL and t != TYPE_DICTIONARY:
				bad.append("%s: key '%s' is %s, must be true/false or an object" % [nm, ks, type_string(t)])
			elif arr_keys.has(ks) and t != TYPE_ARRAY:
				bad.append("%s: key '%s' is %s, must be an array" % [nm, ks, type_string(t)])
			elif num_keys.has(ks) and t != TYPE_INT and t != TYPE_FLOAT:
				bad.append("%s: key '%s' is %s, must be a number" % [nm, ks, type_string(t)])
			elif bool_keys.has(ks) and t != TYPE_BOOL:
				bad.append("%s: key '%s' is %s, must be true/false (a null here used to kill the prompt hook and let the effect run)" % [nm, ks, type_string(t)])
			elif str_keys.has(ks) and t != TYPE_STRING:
				bad.append("%s: key '%s' is %s, must be a string" % [nm, ks, type_string(t)])
	return bad


## ===== SCOPE 3: PRE-FLIGHT FIXTURE VALIDATOR =====
## A fixture whose declared board cannot load gets as far as a cell printing a red that blames nothing:
## field_terrain cell 3 prints "!! BOARD NOT LOADED: the fixture declares cards under field" while its own
## block asks for card 2846 in the field zone and supplies an empty field list. The board guard cannot see
## that, because it runs AFTER the board is applied and asks "did anything load", not "could it".
##
## Everything below is a STATIC read of the fixture JSON plus the two card catalogs, so it runs before
## Duel.create() and before any cell. A rejected fixture is named with the declaration at fault, and the
## scenario is SKIPPED (never executed), so it cannot print a verdict that blames a card.
##   --preflight=<dir>  validate every *.json in that directory and REFUSE the run (rc=2, no trailer) on a
##                      reject: the census tool. Without it, the file named by --scenarios is validated and
##                      its rejected scenarios are skipped.
## Nothing here edits a fixture: a wrong declaration is a finding, and this reports it.
##
## Rule ids match preflight_fixtures.py, the runnable twin (same wording, same order).
var _pf_rejects: Array = []     # "file :: scenario :: declaration :: why [PFnn]"
## --refuse-unanswerable (OFF by default): a cell stopped before it runs because the cell as written cannot be
## answered. REFUSED is a THIRD outcome: neither pass nor fail, always printed with its reason, and it never charges a
## failure event. Every rule behind the flag, so a run without it prints exactly what it printed before.
var _refused_cells: Dictionary = {}   # cell name -> "R1 :: declaration :: why"
# PF21: wrong-player asserts are WARNINGS, not refusals, and a warning that lives only in a body line is a silent
# path. Every one is counted here and every warned CELL is named in the header block, so a sweep record that reads
# the header cannot miss it (parent ruling 2026-12-06).
var _pf21_warn_keys: int = 0
# PF21 UNATTRIBUTABLE: player-keyed claims the extractor could not turn into a card id (a count, a stat, a zone read
# whose value is not an id). They are never compared, so the guard is silent on them - and its silence was being read as
# agreement. Counted and dumped, never refused: a count claim is legitimate, it just cannot be checked this way.
var _pf21_unattr_keys: int = 0
# KEYED ON file::cell, NOT ON THE CELL NAME. 218 cell names in this corpus are carried by two or more files, so a
# name-keyed container silently merges them: measured 2026-12-06, 920 claims resolve to 561 file::cell pairs but only
# 532 distinct name strings - 29 real cells invisible in the only number the counter publishes. Both numbers print now,
# each labelled with what it counts.
var _pf21_unattr_pairs: Array = []   # "file::cell"
var _pf21_unattr_rows: Array = []   # "file :: cell :: key :: reader"
var _pf21_warn_pairs: Array = []    # "file::cell", same rule as the unattributable container
# PF24 TURN STEP WITHOUT "tp" (parent ruling 2026-12-06): a turn step writes the turn COUNTER only. Without "tp" the
# engine's turn-player byte keeps its old value, so the step changes half of what its name says and reports nothing -
# the same shape as the unknown step op. It produced one RED that blamed a card (phoenix_2630 scenario 1: "the
# opponent's Standby" declared with no turn player, so the owner's own delayed revive passed its gate) and one GREEN
# that passed for a reason its name does not describe (scenario 2, carried by the counter alone). COUNTED and printed,
# never silent and never fatal: a cell that means to change whose turn it is has to say so with "tp".
var _pf24_turn_no_tp_steps: int = 0
var _pf24_turn_no_tp_cells: Array = []
var _turn_no_tp_executed: int = 0
# FILES THE PRE-FLIGHT SKIPS, NAMED (parent ruling 2026-12-06): a `cases` list is not a harness fixture and this
# instrument runs nothing from it, but a file moved out of the scan is a file a census stops seeing - so the skip is
# printed per file, counted in the header and carried in the trailer. Never silent, never a silent pass either.
var _pf_skips: Array = []
const _pf_skip_consumers := {
	"choice_cases.json": "choice_run.gd and heal_pending_events.gd (their default --cases=)",
	"kitab_cases.json": "none in this tree (checked 2026-12-06): kept, its runner may live outside this tree"
}
# KEYED BY "file :: scenario", NOT BY SCENARIO NAME (parent ruling 2026-12-06). Two files can carry the same cell
# name - field_2619.json and field_2619_c4sub.json both have "2619 C4 mutation: same destroy with no BOSS monster in
# the deck - nothing to add" - and a name key made the second one invisible: the verdict printed 29 cells while the
# 38 events named 31 distinct file-cell pairs. `_pf_skip_pairs` is the count that matches the events; `_pf_skip_names`
# is kept because a MERGED run (several --scenarios files, one engine start) loses per-file identity and falls back
# to the name there. Both numbers print, so the difference is visible instead of silent.
var _pf_skip_pairs: Dictionary = {}   # "file :: scenario" the pre-flight rejected: never executed
var _pf_skip_names: Dictionary = {}   # distinct scenario names among those, for the merged-run fallback
var _pf_notes: Array = []
## PF31: TRUE when this data pack has NO complete card-id source at all (the engine's two tables are not both
## reachable AND the catalogs are not both loaded). PF12 then checks nothing, so a fixture naming an id the pack
## does not carry is accepted and measures another board. That is a refusal of the run, not a warning.
var _pf31_nosource := false
var _pf_files_done: Dictionary = {}  # a file is validated once, even if the dir and --scenarios name it twice
var _pf_cat: Dictionary = {}     # id -> category ("monster"/"spell"/"trap"), from both catalogs
var _pf_cat_rows: Array = [0, 0]     # rows loaded per catalog: [0]=extra pack, [1]=base catalog
var _pf_engine_ids: Dictionary = {}  # id -> true, the UNION of the two tables the engine loads (base + custom)
## WHAT THE DATA PACK CAN NAME, as opposed to what a JSON catalog claims. CardDB is the table the duel reads at run
## time, so an id it cannot resolve is an id the engine answers !! UNKNOWN CARD for. Counted, never refused: a cell
## declaring one is measured against a board the engine cannot name, and that has to be visible in every run.
var _pf_pack_ids: Dictionary = {}         # id -> true, resolved by CardDB on THIS data pack
var _pf_pack_ids_known: bool = false      # false when CardDB resolves nothing: the count is then UNVERIFIED, not zero
var _pf_pack_unnamed_cells: int = 0       # cells declaring >=1 id the pack cannot name
var _pf_pack_all_unnamed_cells: int = 0   # cells whose EVERY declared id is unnamed (unmeasured outright)
var _pf_pack_unnamed_ids: Dictionary = {} # id -> number of cells declaring it
var _pf_pack_decl_cells: int = 0          # cells that declare at least one card id at all (the denominator)
var _pf_engine_why: String = ""      # both paths and sizes on success, or WHICH half is not reachable
var _pf_names: Dictionary = {}   # lower english name -> id, from the CUSTOM PACK ONLY (see _index_names)
var _pf_segs: Dictionary = {}    # expect reader names _query implements
var _pf_kinds: Dictionary = {}   # act kinds this file compares
var _pf_st_declared: int = 0     # cells that declared allow_st_zone_monster: a monster in an S/T zone ON PURPOSE
var _pf_token_ids: Dictionary = {}  # id -> true: ids the ENGINE'S OWN spawn path can create as a token (PF20 exemption a)
var _pf_files_seen := 0   # fixture files the census actually walked (a file it never opened is not a file it cleared)
var _pf_cells_seen := 0   # scenarios it walked
var _pf_noclaim_cells := 0  # scenarios declaring no claim at all, by the SAME rule the runtime bucket uses (_count_declared)
# Act kinds that reach the generic prelude's pile/zone lookup ("var cid: int = _id(act[\"card\"])"). A kind
# dispatched ABOVE that line returns before the lookup, so its act.card is not required to be in any pile
# (measured: wmc_cell 2311, net_destroyed 2618, card_action 2689, jplay 2811). Derived from the own source.
var _pf_reaches: Dictionary = {"activate": true}

const PF_PAIR_KEYS := ["hand", "grave", "deck_top", "deck_only", "banish", "fusion", "summon_post", "gy_post", "bd_gy"]


## Fills _pf_pack_ids from CardDB, the table the duel actually reads. 4000 ids is the whole id space these packs use
## (the custom pack stops at 3696); a pack that resolves none of them leaves _pf_pack_ids_known false and the count
## UNVERIFIED rather than zero, because a fragment pack cannot answer the question at all.
func _pf_load_pack_ids() -> void:
	_pf_pack_ids.clear()
	var probe: Variant = CardDB.by_id(1924)
	if typeof(probe) != TYPE_DICTIONARY or (probe as Dictionary).is_empty():
		if CardDB.has_method("load_db"):
			CardDB.load_db()
	# The walk starts at 1, not 0: the base table carries one row with internal_id 0 (index 816, the
	# Blue-Eyes entry keyed by password 89631139), and CardDB resolves it. No cell can reference it -
	# id-declaration checks skip k <= 0 - so counting it here only made this line disagree with the
	# pre-flight's own id-file count by one (1950 vs 1949). Count what can be declared.
	for i in range(1, 4000):
		var c: Variant = CardDB.by_id(i)
		if typeof(c) == TYPE_DICTIONARY and not (c as Dictionary).is_empty():
			_pf_pack_ids[i] = true
	_pf_pack_ids_known = not _pf_pack_ids.is_empty()
	if _pf_pack_ids_known:
		print("== PRE-FLIGHT PACK NAMES %d id(s) on this data pack (CardDB, the table the duel reads) - a cell declaring an id it cannot name is COUNTED on the verdict line, never refused" % _pf_pack_ids.size())
	else:
		print("== PRE-FLIGHT PACK NAMES UNVERIFIED: CardDB resolved no ids on this data pack, so the unnamed-id count is NOT measured - this is a fragment pack, not a clean one")

func _pf_load_catalogs() -> void:
	# The name index must come from the custom pack alone: _index_names() reads only extra_cards.json, so a
	# base-catalog card named in English resolves to -1 there even though the card exists. The README puts it
	# plainly: a base card is not in extra_cards.json at all. Category comes from both catalogs.
	for i in 2:
		var p: String = "res://assets/cards/extra_cards.json" if i == 0 else "res://translations/arabic-cards.json"
		if not FileAccess.file_exists(p):
			_pf_notes.append("catalog missing: %s (id existence and category checks are SKIPPED)" % p)
			continue
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if typeof(doc) != TYPE_DICTIONARY:
			_pf_notes.append("catalog unreadable: %s (id existence and category checks are SKIPPED)" % p)
			continue
		var rows: Variant = (doc as Dictionary).get("cards", [])
		# "cards" is an ARRAY in extra_cards.json and an OBJECT keyed by id ("0".."1453") in arabic-cards.json,
		# whose rows carry english_name / password / name and NO id field. The old code took the array shape
		# only and continued SILENTLY otherwise, so on trees with the object shape _pf_cat held just the
		# 800-row pack and PF12 rejected 326 of 414 fixtures on ids the engine loads fine (lane measurement,
		# harness-v2). A catalog that yields nothing is now always a note, never a silent skip.
		var got: int = 0
		if typeof(rows) == TYPE_DICTIONARY:
			for rk in (rows as Dictionary).keys():
				var rv: Variant = (rows as Dictionary)[rk]
				if typeof(rv) != TYPE_DICTIONARY:
					continue
				got += _pf_catalog_row(rv, i, int(rk) if str(rk).is_valid_int() else -1)
		elif typeof(rows) == TYPE_ARRAY:
			for c in rows:
				if typeof(c) != TYPE_DICTIONARY:
					continue
				got += _pf_catalog_row(c, i, -1)
		if got == 0:
			_pf_notes.append("catalog yielded no rows: %s (\"cards\" is %s; id existence and category checks are incomplete - see the == PRE-FLIGHT CARD SOURCE line)" % [p, type_string(typeof(rows))])
		_pf_cat_rows[i] = got

## One catalog row into _pf_cat (and _pf_names from the pack only). key_id is the id when the row carries none
## (object-shaped "cards" keyed by id). Returns 1 when a usable id was consumed.
func _pf_catalog_row(cd: Dictionary, from_pack: int, key_id: int) -> int:
	var cid: int = int(cd.get("internal_id", cd.get("id", -1)))
	if cid < 0:
		cid = key_id
	if cid < 0:
		return 0
	if not _pf_cat.has(cid):
		_pf_cat[cid] = str(cd.get("category", cd.get("type", "")))
	if from_pack == 0:
		var nm: Variant = cd.get("names", {})
		var eng: String = str((nm as Dictionary).get("eng", "")) if typeof(nm) == TYPE_DICTIONARY else ""
		if eng != "" and not _pf_names.has(eng.to_lower()):
			_pf_names[eng.to_lower()] = cid
	return 1


## PF12 must guard with what the ENGINE can load, not with what a JSON catalog claims (catalog drift is how the
## 800-row pack came to reject the base set). The engine loads TWO DISJOINT tables and merges them at load time:
## <data>/common/db/cards.json (base set) and res://assets/cards/extra_cards.json (custom pack). Checking either
## half alone rejects the other half of the corpus - measured BOTH ways on harness-v2 (base-only: 326 of 414
## fixtures; custom-only after the first fix: 327 of 414). So PF12 checks the UNION, and if either file is not
## reachable _pf_engine_ids stays empty, _pf_engine_why says WHICH half, and PF12 checks nothing rather than
## half. _pf_engine_why holds both paths and sizes on success; the == PRE-FLIGHT CARD SOURCE line prints it.
func _pf_read_id_file(p: String, id_keys: Array) -> Dictionary:
	# id -> true from one card-table file. Shapes: {"cards": [...]} or a bare array of id-rows, or an object of
	# id-rows keyed by id. An unreadable or unrecognized file yields an empty dictionary, which the caller
	# treats as "not reachable" (and says so) rather than as "no cards exist".
	var out: Dictionary = {}
	if p == "" or not FileAccess.file_exists(p):
		return out
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if doc == null:
		return out
	var rows: Variant = doc
	if typeof(doc) == TYPE_DICTIONARY and (doc as Dictionary).has("cards"):
		rows = (doc as Dictionary)["cards"]
	if typeof(rows) == TYPE_DICTIONARY:
		for rk in (rows as Dictionary).keys():
			var rid: int = int(rk) if str(rk).is_valid_int() else -1
			var rv: Variant = (rows as Dictionary)[rk]
			if typeof(rv) == TYPE_DICTIONARY:
				for kk in id_keys:
					if (rv as Dictionary).has(kk):
						rid = int((rv as Dictionary)[kk])
						break
			if rid > 0:
				out[rid] = true
	elif typeof(rows) == TYPE_ARRAY:
		for r in rows:
			if typeof(r) == TYPE_DICTIONARY:
				for kk2 in id_keys:
					if (r as Dictionary).has(kk2):
						var rid2: int = int((r as Dictionary)[kk2])
						if rid2 > 0:
							out[rid2] = true
						break
			elif typeof(r) == TYPE_INT or typeof(r) == TYPE_FLOAT:
				out[int(r)] = true
	return out


func _pf_load_engine_table() -> void:
	var data_dir := _arg("data")
	var base_path: String = data_dir.path_join("common/db/cards.json") if data_dir != "" else ""
	var pack_path := "res://assets/cards/extra_cards.json"
	var base_ids: Dictionary = _pf_read_id_file(base_path, ["id", "internal_id", "password"])
	var pack_ids: Dictionary = _pf_read_id_file(pack_path, ["internal_id", "id"])
	var missing: Array = []
	if data_dir == "":
		missing.append("base (no --data given)")
	elif base_ids.is_empty():
		missing.append("base (%s)" % base_path)
	if pack_ids.is_empty():
		missing.append("custom (%s)" % pack_path)
	if not missing.is_empty():
		_pf_engine_why = " and ".join(missing)
		return
	for k in base_ids:
		_pf_engine_ids[k] = true
	for k2 in pack_ids:
		_pf_engine_ids[k2] = true
	_pf_engine_why = "base: %s %d ids + custom: %s %d ids" % [base_path, base_ids.size(), pack_path, pack_ids.size()]


func _pf_load_vocabulary() -> void:
	_pf_kinds["activate"] = true  # the DEFAULT kind and the generic path: it appears in no comparison of its own
	for k in ACT_KINDS:
		_pf_kinds[str(k)] = true
	for k2 in LOC:
		_pf_segs[str(k2)] = true
	var src := _self_src()
	if src == "":
		failures += 1
		_pf_notes.append("own source unavailable (own path '" + _self_path() + "'): the expect reader vocabulary is LOC only, so a typo'd reader cannot be caught - the preflight cannot vouch for reader names")
		return
	var re := RegEx.new()
	re.compile('act_kind == "([a-z0-9_]+)"')
	for mm in re.search_all(src):
		_pf_kinds[mm.get_string(1)] = true
	var re2 := RegEx.new()
	re2.compile('act\\.get\\("kind", ?"[a-z]*"\\)\\) == "([a-z0-9_]+)"')
	# Which kinds reach the prelude: their FIRST dispatch site sits at or after it. Without the marker, only the
	# generic activate path is assumed, because a false reject costs a lane more than a missed one.
	var pre_i := src.find("var cid: int = _id(act[\"card\"])")
	if pre_i < 0:
		_pf_notes.append("prelude marker not found: act-card checks limited to the generic activate path")
	else:
		var firsts := {}
		for mm4 in re.search_all(src):
			var k4 := mm4.get_string(1)
			if not firsts.has(k4) or mm4.get_start() < int(firsts[k4]):
				firsts[k4] = mm4.get_start()
		for mm5 in re2.search_all(src):
			var k5 := mm5.get_string(1)
			if not firsts.has(k5) or mm5.get_start() < int(firsts[k5]):
				firsts[k5] = mm5.get_start()
		for k6 in firsts:
			if int(firsts[k6]) > pre_i:
				_pf_reaches[str(k6)] = true
	for mm2 in re2.search_all(src):
		_pf_kinds[mm2.get_string(1)] = true
	# _query's own match block holds the readers it implements: everything between "match parts[1]:" and its
	# "_:" default. Derived, so a new reader is picked up with no edit here (same trick as _check_act_kind_known).
	var mstart := src.find("match parts[1]:")
	var mend := src.find("\n\t\t_:", mstart) if mstart >= 0 else -1
	if mstart >= 0 and mend > mstart:
		var re3 := RegEx.new()
		re3.compile('"([a-z0-9_]+)":')
		for mm3 in re3.search_all(src.substr(mstart, mend - mstart)):
			_pf_segs[mm3.get_string(1)] = true
	else:
		_pf_notes.append("could not derive the expect reader vocabulary from this file's own _query match block")


func _pf_load_token_ids() -> void:
	# PF20 exemption (a): a TOKEN has no declaration key, because it does not start in any pile - the act CREATES it.
	# CustomDuelOps.spawn_token computes the id itself (tid = 0x780 + clampi(token_type, 0, 4) on the Core path, and the
	# port's 0xa5 handler does b + 0x780), so the set is DERIVED from that one expression instead of hardcoded: an
	# exemption written as "1920 and 1924" would be exactly as broad as tonight's three fixtures and no further.
	# Fail closed: if the expression cannot be read, no id is exempt and PF20 behaves as before.
	var tp := "res://duel/core/custom_duel_ops.gd"
	if not FileAccess.file_exists(tp):
		_pf_notes.append("PF20 token exemption OFF: '" + tp + "' is not reachable, so a token expect still rejects")
		return
	var tsrc := FileAccess.get_file_as_string(tp)
	var tf := tsrc.find("func spawn_token")
	if tf < 0:
		_pf_notes.append("PF20 token exemption OFF: no spawn_token in '" + tp + "'")
		return
	var tre := RegEx.new()
	if tre.compile("0x([0-9a-fA-F]+)\\s*\\+\\s*clampi\\(token_type,\\s*0,\\s*([0-9]+)\\)") != OK:
		_pf_notes.append("PF20 token exemption OFF: the token id pattern did not compile")
		return
	var tm := tre.search(tsrc.substr(tf, 4000))
	if tm == null:
		_pf_notes.append("PF20 token exemption OFF: spawn_token no longer computes its id as 'base + clampi(token_type, 0, N)', so the set cannot be derived and nothing is exempt")
		return
	var tbase := int(tm.get_string(1).hex_to_int())
	var thi := int(tm.get_string(2))
	for ti in range(0, thi + 1):
		_pf_token_ids[tbase + ti] = true
	_pf_notes.append("PF20 token exemption ON: ids %d..%d, derived from spawn_token's own expression (never hardcoded)" % [tbase, tbase + thi])


func _pf_rej(fname: String, sname: String, decl: String, why: String, rule: String) -> void:
	_pf_rejects.append("%s :: %s :: %s :: %s [%s]" % [fname, sname, decl, why, rule])
	_pf_skip_pairs["%s :: %s" % [fname, sname]] = true
	_pf_skip_names[sname] = true


## A REFUSAL: the cell is skipped like a pre-flight reject, but counted apart and printed as its own verdict.
## Reached only under --refuse-unanswerable; nothing calls it without the flag.
func _refuse(fname: String, sname: String, decl: String, why: String, rule: String) -> void:
	# Skip bookkeeping WITHOUT _pf_rej: a reject charges a failure event, and a refusal must charge nothing. The cell
	# is counted as refused instead, and the exit turns non-zero on that count alone.
	_refused_cells[sname] = "%s :: %s :: %s" % [rule, decl, why]
	_pf_skip_pairs["%s :: %s" % [fname, sname]] = true
	_pf_skip_names[sname] = true
	print("== REFUSED [%s] %s :: %s :: %s" % [rule, sname, decl, why])


## What a value IS, in words, for a rejection message (type_string() is not on every engine build).
func _pf_shape_name(v: Variant) -> String:
	if v is Array:
		return "an Array"
	if v is Dictionary:
		return "a Dictionary"
	if v is String:
		return "a String"
	if v is bool:
		return "a bool"
	if v is int or v is float:
		return "a number"
	if v == null:
		return "null"
	return "an unsupported value"

func _pf_id(v: Variant) -> int:
	# _id() with no push_error: -1 means "a name the custom pack does not carry", which is a fixture fault
	# that used to be silent (the UNKNOWN CARD guard skips every id <= 0).
	if v is float or v is int:
		return int(v)
	var s := str(v)
	if s.is_valid_int():
		return s.to_int()
	var k := s.to_lower()
	if _pf_names.has(k):
		return int(_pf_names[k])
	return -1


func _pf_declared(sc: Dictionary) -> Dictionary:
	# id -> the keys that declare it. Same shape tolerance as _declared_ids.
	# A card CAN be declared in more than one pile on purpose: lv9 declares a copy in hand and a copy already
	# face-up on the field, audit_half_a a copy in hand and a copy in the grave. Keeping one key per id kept only
	# the LAST key of the walk below, so PF16 rejected such a cell for the earlier pile even though the act would
	# have found the card there (measured: eight cells on the post-set-10 census).
	var out: Dictionary = {}
	for key in ["hand", "grave", "deck_top", "deck_only", "deck_extra", "banish", "fusion", "summon_post", "gy_post", "bd_gy", "jfield", "jplace", "jgy", "jst", "jst_up", "field"]:
		if not sc.has(key) or typeof(sc[key]) != TYPE_ARRAY:
			continue
		for e in (sc[key] as Array):
			if typeof(e) == TYPE_ARRAY:
				for e2 in (e as Array):
					if typeof(e2) == TYPE_DICTIONARY:
						if (e2 as Dictionary).has("card"):
							_pf_declare_key(out, _pf_id((e2 as Dictionary)["card"]), key)
					else:
						_pf_declare_key(out, _pf_id(e2), key)
			elif typeof(e) == TYPE_DICTIONARY:
				if (e as Dictionary).has("card"):
					_pf_declare_key(out, _pf_id((e as Dictionary)["card"]), key)
			else:
				_pf_declare_key(out, _pf_id(e), key)
	return out


## One declaration into the id -> keys index. Every key is kept: a card declared in two piles is in both.
func _pf_declare_key(out: Dictionary, cid: int, key: String) -> void:
	if not out.has(cid):
		out[cid] = []
	var keys: Array = out[cid]
	if not keys.has(key):
		keys.append(key)


## The keys that declare one id, as message text: "hand", or "hand+grave".
func _pf_where(dec: Dictionary, cid: int) -> String:
	var raw: Variant = dec.get(cid, [])
	var parts := PackedStringArray()
	if typeof(raw) == TYPE_ARRAY:
		for k in (raw as Array):
			parts.append(str(k))
	else:
		parts.append(str(raw))
	return "+".join(parts)


## Is a FIXTURE VALUE claiming something? Zero, false, "0", "" and null mean no; anything else means yes. Written as
## type tests rather than `v != 0 and v != false` because a chained comparison across types RAISES in GDScript and
## a raising pre-flight check is a check that silently did not run (measured: 12 terrain cells, 2026-12-06).
func _pf_truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return bool(v)
		TYPE_INT:
			return int(v) != 0
		TYPE_FLOAT:
			return not is_zero_approx(float(v))
		TYPE_STRING:
			var t := str(v).strip_edges()
			return t != "" and t != "0" and t.to_lower() != "false"
	return true


func _pf_scenario(fname: String, sc: Dictionary) -> void:
	var sname := str(sc.get("name", sc.get("card", "?")))
	_pf_cells_seen += 1
	# The same counter the runtime bucket uses (_count_declared), so the census number and the trailer number are the
	# same question asked at the same place. Static: it needs no execution, which is why a capped run can still print it.
	_count_declared(sc)
	# PF28 - A DECLARATION SHAPE THAT CANNOT APPLY IS A REJECT, NOT A SILENT NO-OP. set_pflags takes a list of two
	# DICTIONARIES ([{flag: value}, {flag: value}]), while every other placement key takes [[p0...], [p1...]]. A lane's
	# first guess is therefore the nested shape, and the apply loop casts each element to Dictionary: a nested element
	# is dropped with no print, no guard and no state change, and the cell then reads as though the card never set the
	# flag - a plausible red that blames the card. Measured 2026-12-09: [[{disk_cmd_used: 1}], []] was accepted silently.
	if sc.has("set_pflags"):
		var spf_raw: Variant = sc["set_pflags"]
		if typeof(spf_raw) != TYPE_ARRAY:
			_pf_rej(fname, sname, "set_pflags", "set_pflags must be [{p0 flags}, {p1 flags}] - a list of two DICTIONARIES - and it is %s, so no flag can be applied and the cell would read as though the card never set one" % _pf_shape_name(spf_raw), "PF28")
		else:
			for spi in (spf_raw as Array).size():
				var spe: Variant = (spf_raw as Array)[spi]
				if typeof(spe) != TYPE_DICTIONARY:
					_pf_rej(fname, sname, "set_pflags[%d]" % spi, "set_pflags is [{p0 flags}, {p1 flags}] - a list of DICTIONARIES, not the [[p0],[p1]] shape the placement keys use. Element %d is %s, so the apply loop drops it with no print and no state change and the cell reads as though the card never set the flag" % [spi, _pf_shape_name(spe)], "PF28")
	# THE OTHER SHAPE, and the reason this line exists: _count_declared DOES read act.targets[].expect (7617-7632), so such a
	# cell is counted as declaring and never reaches the no-claim classifier - but the can_attack_target branch compares it
	# in-branch with a bare failures += 1 (3017-3019) that never touches _asserted. Counted, and asserted by nothing. It sits
	# outside the no-claim population entirely, so neither no_declared_claim nor the class split can see it, and a lane that
	# read either number alone would conclude these cells claim something they never check.
	var _te_act: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	if str(_te_act.get("kind", "")) == "can_attack_target":
		var te: Variant = _te_act.get("targets")
		if typeof(te) == TYPE_ARRAY:
			for tet in (te as Array):
				if typeof(tet) == TYPE_DICTIONARY and (tet as Dictionary).has("expect"):
					_pf_targets_expect_cells += 1
					_pf_targets_expect_files[fname] = true
					break
	if str(sc.get("role", "")) == "control":
		_pf_role_control += 1
	if sc.has("weak_claim"):
		_pf_weak_cells += 1
	if _cov_declared == 0:
		var _pf_rec := _record_reason_of(sc)
		if _pf_rec != "":
			_pf_record_cell(fname, sname, sc, _pf_rec)
		else:
			_pf_noclaim_cells += 1
			# ... and WHICH KIND of no-claim cell it is. no_declared_claim alone mixes a cell that asserts nothing with a
			# cell that asserts through a reader _count_declared cannot see; the split is recorded here, at the same place
			# and by the same population, so the classes and the counter can never describe different cells.
			_pf_noclaim_classify(fname, sname, sc)
			# PF27 - THE SILENT MIDDLE IS CLOSED (parent ruling 2026-12-06). A cell that declares no claim in any form the
			# instrument counts, and does not say it is record-only, is a cell somebody gave up on: its name usually
			# promises an outcome and nothing checks it. It is a REJECT, not a warning, because a census that walks past
			# it is a census whose clean number covers a cell that proves nothing. The fix is one of two: give the cell
			# the claim its name promises, or mark it record_only with a reason.
			_pf_rej(fname, sname, "declares no claim in any counted form and carries no record_only marker", "a cell that asserts nothing must say so: give it the claim its name promises, or mark it record_only with a reason (the trailer then counts it as RECORD, never as a pass)", "PF27")
	elif sc.has("record_only") and _pf_truthy(sc.get("record_only")):
		# PF28: the two answers are exclusive. A cell that declares a claim is judged; a cell that is record-only declares
		# none. A fixture that says both is telling two lanes two different things, and whichever number it lands in, the
		# other is a lie.
		_pf_rej(fname, sname, "record_only marker on a cell that declares %d claim(s)" % _cov_declared, "a cell cannot be both judged and record-only: drop the marker (it is a judged cell) or drop the claim (it is record-only)", "PF28")
	# ---- R1 (--refuse-unanswerable, OFF by default): a p16_steps step that names a card, declares no zone key, and
	# reaches an op that reads a zone, while the declared field places that card in a DIFFERENT zone than the op's
	# default. The step would act on a board the cell never described. Refused at setup with its derivation printed.
	# Without the flag nothing here runs, so output is byte-identical to a run that never had this rule.
	if OS.get_cmdline_user_args().has("--refuse-unanswerable"):
		var _r1_act: Variant = sc.get("act")
		if typeof(_r1_act) == TYPE_DICTIONARY and str((_r1_act as Dictionary).get("kind", "")) == "p16_steps" and typeof((_r1_act as Dictionary).get("steps")) == TYPE_ARRAY:
			var _r1_defaults := {"resolve_window": 11, "chainlink": 0, "window": 0, "spell_counters": 5, "arm_st": 5}
			var _r1_i := 0
			for _r1_st in ((_r1_act as Dictionary)["steps"] as Array):
				if typeof(_r1_st) == TYPE_DICTIONARY:
					var _r1_op := str((_r1_st as Dictionary).get("op", ""))
					var _r1_cid: int = int((_r1_st as Dictionary).get("card", -1))
					if _r1_defaults.has(_r1_op) and not (_r1_st as Dictionary).has("zone") and (_r1_st as Dictionary).has("card"):
						var _r1_fld: Variant = sc.get("field")
						var _r1_hit := ""
						if typeof(_r1_fld) == TYPE_ARRAY:
							for _r1_p in (_r1_fld as Array).size():
								var _r1_side: Variant = (_r1_fld as Array)[_r1_p]
								if typeof(_r1_side) != TYPE_ARRAY:
									continue
								for _r1_k in (_r1_side as Array).size():
									var _r1_e: Variant = (_r1_side as Array)[_r1_k]
									if typeof(_r1_e) == TYPE_DICTIONARY and int((_r1_e as Dictionary).get("card", -1)) == _r1_cid and int((_r1_e as Dictionary).get("zone", 0)) != int(_r1_defaults[_r1_op]):
										_r1_hit = "field[%d][%d] places card %d in zone %d" % [_r1_p, _r1_k, _r1_cid, int((_r1_e as Dictionary).get("zone", 0))]
						if _r1_hit != "":
							_refuse(fname, sname, "R1 act.steps[%d] op '%s' card %d has no zone key" % [_r1_i, _r1_op, _r1_cid], "derivation: %s, but the op reads zone default %d, so the step would act on a zone the cell never described. Declare \"zone\" on the step." % [_r1_hit, int(_r1_defaults[_r1_op])], "R1")
				_r1_i += 1
	# ---- PF03: every two-row key the loader indexes [0]/[1] and then iterates.
	for key in PF_PAIR_KEYS:
		if not sc.has(key):
			continue
		var v: Variant = sc[key]
		if typeof(v) != TYPE_ARRAY:
			_pf_rej(fname, sname, "%s=%s" % [key, str(v).substr(0, 80)], "must be [[player0],[player1]]; the loader indexes [0] and [1] and reads a card id where a row belongs", "PF03")
			continue
		var arr: Array = v
		for p in mini(2, arr.size()):
			if typeof(arr[p]) != TYPE_ARRAY:
				_pf_rej(fname, sname, "%s[%d]=%s" % [key, p, str(arr[p]).substr(0, 60)], "row %d must be a list; the loader iterates it, so a card id here aborts the handler" % p, "PF03")
	# ---- PF04..PF09: the field declarations.
	var fld: Variant = sc.get("field")
	var frows: Array = []          # [p, index, id, entry]
	var zused: Dictionary = {}
	if fld != null and typeof(fld) != TYPE_ARRAY:
		_pf_rej(fname, sname, "field=%s" % str(fld).substr(0, 80), "field must be [[{card,zone,c}...],[...]]", "PF03")
	elif typeof(fld) == TYPE_ARRAY:
		# ---- PF30: a field array with one side. The loader reads field[0] and field[1]; with a single side the act
		# aborts at runtime with "Invalid access of index '1' on a base object of type: 'Array'" and the cell is
		# recorded ABORTED - neither green nor red, and nothing in the log says the fixture was the problem.
		# Measured: 0 of 3,793 corpus cells carry this shape, so the rule is additive and changes no existing verdict.
		if (fld as Array).size() < 2:
			_pf_rej(fname, sname, "field has %d side(s)" % (fld as Array).size(), "field must carry BOTH sides, [[...],[]], even when one is empty: the loader reads field[0] and field[1], and a one-sided field aborts the act handler instead of measuring anything", "PF30")
		for p in mini(2, (fld as Array).size()):
			if typeof((fld as Array)[p]) != TYPE_ARRAY:
				_pf_rej(fname, sname, "field[%d]=%s" % [p, str((fld as Array)[p]).substr(0, 60)], "row %d must be a list of entries" % p, "PF03")
				continue
			var ri: int = 0
			for e in ((fld as Array)[p] as Array):
				var decl := "field[%d][%d]=%s" % [p, ri, str(e).substr(0, 80)]
				ri += 1
				if typeof(e) != TYPE_DICTIONARY:
					_pf_rej(fname, sname, decl, "a field entry must be an object {card,zone,c}", "PF04")
					continue
				var ed: Dictionary = e
				if not ed.has("card"):
					_pf_rej(fname, sname, decl, "no card key: the loader does e[\"card\"], which raises and aborts the handler, so the cell reports ABORTED with its act never run", "PF04")
					continue
				var cid: int = _pf_id(ed["card"])
				frows.append([p, ri - 1, cid, ed])
				if not ed.has("zone"):
					print("   fixture warning %s :: %s :: %s :: no zone, and e.get(\"zone\",0) puts it in monster zone 0 [W09]" % [fname, sname, decl])
				var z: int = int(ed.get("zone", 0))
				if z < 0 or z > 10:
					_pf_rej(fname, sname, decl, "zone=%d is outside 0..10 (0-4 monsters, 5-9 Spell/Trap, 10 Field Spell); the engine has no such zone" % z, "PF05")
					continue
				var cpos: int = int(ed.get("c", 0))
				if not (cpos == 0 or cpos == 1 or cpos == 11):
					_pf_rej(fname, sname, decl, "c=%d is not one of 0 (face-up attack), 1 (face-up defense; face-down for S/T), 11 (face-down defense)" % cpos, "PF06")
				if zused.has("%d:%d" % [p, z]):
					_pf_rej(fname, sname, decl, "zone %d of player %d already holds field[%d][%d]: one of the two is silently lost" % [z, p, p, int(zused["%d:%d" % [p, z]])], "PF07")
				zused["%d:%d" % [p, z]] = ri - 1
				var cat: String = str(_pf_cat.get(cid, ""))
				if z == 10 and cat != "" and cat != "spell":
					_pf_rej(fname, sname, decl, "card %d is a %s and zone 10 is the Field Spell zone (the terrain nibble and destroy_zone(p,10) both read it as one)" % [cid, cat], "PF08")
				elif cat != "" and z >= 5 and z <= 9 and cat != "spell" and cat != "trap" and bool(sc.get("allow_st_zone_monster", false)):
					# OPT-IN, NOT A HOLE. Some cells put a monster in an S/T zone on purpose - a Union/equip-style
					# placement, a Millennium monster set in the S/T zone so a special-summon-from-S/T can be driven.
					# The rule stays: an UNDECLARED monster in an S/T zone is still refused, because that is the setup
					# mistake PF08 exists to catch. A declared one is allowed, counted, and named in the log.
					_pf_st_declared += 1
					print("   fixture note %s :: %s :: %s :: allow_st_zone_monster: true - card %d is a %s in S/T zone %d BY DECLARATION (the placement is this cell's subject)" % [fname, sname, decl, cid, cat, z])
				elif cat != "" and z >= 5 and z <= 9 and cat != "spell" and cat != "trap":
					# A WARNING IS A LINE NOBODY READS. This branch printed and nothing else, so a card in a zone its
					# category forbids was visible in every preflight log and never failed a run (measured
					# 2026-12-07: 14 entries across nine files). PF08 fails on zone 10 for this same class of
					# mistake; it now fails here too. The red is the FIXTURE's, not the card's.
					_pf_rej(fname, sname, decl, "card %d is a %s placed in an S/T zone %d - the board this fixture builds is one the game cannot produce, so every cell built on it measures nothing" % [cid, cat, z], "PF08")
				elif cat != "" and z <= 4 and (cat == "spell" or cat == "trap"):
					_pf_rej(fname, sname, decl, "card %d is a %s placed in a monster zone %d - the board this fixture builds is one the game cannot produce, so every cell built on it measures nothing" % [cid, cat, z], "PF08")
				if _arg("game", "") == "joey" and z >= 5 and z <= 9:
					print("   fixture warning %s :: %s :: %s :: a Core-shaped field entry in an S/T zone is NOT translated on joey (a named guard); use jst/jst_up [W03]" % [fname, sname, decl])
	# ---- PF11/PF12: every declared id resolves and exists.
	# allow_unknown_ids: a fixture whose SUBJECT is the unknown-card path (unknown_card_probe.json, id 99999)
	# declares it and PF12 stands aside, loudly; otherwise PF12 rejects it before the engine-side UNKNOWN CARD
	# guard it exists to prove ever runs. Declared in the fixture, never inferred from a name.
	var _pf_allow_unknown: bool = bool(sc.get("allow_unknown_ids", false))
	if _pf_allow_unknown:
		print("   fixture note %s :: %s :: allow_unknown_ids: true - PF12 id-existence SKIPPED by declaration (this fixture tests the unknown-card path; the engine-side UNKNOWN CARD guard is its subject)" % [fname, sname])
	var dec: Dictionary = _pf_declared(sc)
	var _pf_pack_cell_named: bool = false
	var _pf_pack_cell_unnamed: bool = false
	if _pf_pack_ids_known and not dec.is_empty():
		_pf_pack_decl_cells += 1
	for did in dec.keys():
		var k: int = int(did)
		if k <= 0:
			_pf_rej(fname, sname, "%s holds a card that resolves to %d" % [_pf_where(dec, k), k], "_id() returns -1 for a name the custom pack does not carry, and the UNKNOWN CARD guard skips every id <= 0, so the card vanishes with no guard", "PF11")
			continue
		if _pf_allow_unknown:
			continue
		if not _pf_engine_ids.is_empty():
			if not _pf_engine_ids.has(k):
				_pf_rej(fname, sname, "%s holds card %d" % [_pf_where(dec, k), k], "not in the engine's card tables (base common/db/cards.json + custom extra_cards.json, union %d ids) on this tree, so the deal drops it and the cell measures another board (the engine answers !! UNKNOWN CARD)" % _pf_engine_ids.size(), "PF12")
		if _pf_pack_ids_known and k > 0:
			if _pf_pack_ids.has(k):
				_pf_pack_cell_named = true
			else:
				_pf_pack_cell_unnamed = true
				_pf_pack_unnamed_ids[k] = int(_pf_pack_unnamed_ids.get(k, 0)) + 1
		# else: no source at all - PF12 is UNVERIFIED, announced on the CARD SOURCE line and in _pf_notes. It never silently allows.
	if _pf_pack_ids_known and _pf_pack_cell_unnamed:
		_pf_pack_unnamed_cells += 1
		if not _pf_pack_cell_named:
			_pf_pack_all_unnamed_cells += 1
	# ---- PF13..PF19: the act line.
	var act: Variant = sc.get("act", {})
	if act != null and typeof(act) != TYPE_DICTIONARY:
		_pf_rej(fname, sname, "act=%s" % str(act).substr(0, 60), "act must be an object", "PF13")
		act = {}
	var ad: Dictionary = {}
	if typeof(act) == TYPE_DICTIONARY:
		ad = act
	var kind := str(ad.get("kind", "activate"))
	# A CONTROL cell may name a kind on purpose: unknown_act_ctl.json exists to prove the UNKNOWN ACT KIND guard
	# fires (duel_harness.gd:292), so refusing it here would delete the control.
	if (not _pf_kinds.is_empty() and not _pf_kinds.has(kind)
			and not bool(sc.get("expect_fail", false))
			and not sname.to_upper().begins_with("CONTROL")):
		_pf_rej(fname, sname, "act.kind='%s'" % kind, "nothing in this file compares this name, so it falls through to the generic activate path and the cell cannot measure what its name says", "PF13")
	# A list the kind loops with no default: an empty one asserts nothing (PF18).
	var needs: Dictionary = {
		"st_native": ["steps", "the handler loops act.steps and reads stp[\"op\"] and stp[\"card\"] with no default, so an empty step list asserts nothing and a step without \"op\" aborts the handler"],
		"p16_steps": ["steps", "the handler loops act.steps; an empty list runs no step"],
		"ds_seq": ["steps", "the handler loops act[\"steps\"] unguarded"],
		"ids_census": ["files", "act.files defaults to [\"spells\"], so a census with no files key reports one file as if it were the corpus"],
	}
	if needs.has(kind):
		var nk: Array = needs[kind]
		var got: Variant = ad.get(str(nk[0]), sc.get(str(nk[0]), null))
		if typeof(got) != TYPE_ARRAY or (got as Array).is_empty():
			_pf_rej(fname, sname, "act.kind=%s with %s=%s" % [kind, str(nk[0]), str(got).substr(0, 50)], str(nk[1]), "PF18")
	if not ad.is_empty():
		if ad.has("card"):
			var acard: int = _pf_id(ad["card"])
			var loc := str(ad.get("loc", "hand"))
			if not LOC.has(loc):
				_pf_rej(fname, sname, "act.loc='%s'" % loc, "not a location this file knows (%s): LOC.get(.., 11) turns an unknown location into the HAND, so the act reads a pile the fixture never mentioned" % str(LOC.keys()), "PF14")
			elif loc == "field" or loc == "st" or loc == "fspell":
				var z2: int = int(ad.get("z", -1))
				var on_field := false
				for fr in frows:
					if int(fr[2]) == acard and (z2 < 0 or int((fr[3] as Dictionary).get("zone", 0)) == z2):
						on_field = true
				# A card can reach the field through summon_post, pretm or jplace, so "not in a field entry" alone is
				# not a fault. What cannot happen is a card the fixture never declares: the zone search then leaves
				# z=-1 (2968-2973) with no guard at all.
				# Only the kinds that hand z/cid to the engine care: every other kind runs its own drive with
				# z=-1 and a vestigial act.card is harmless (measured on p16_steps, ai_battle, terrain_check).
				if not on_field and not dec.has(acard) and (kind == "activate" or kind == "special_summon"):
					_pf_rej(fname, sname, "act.card=%d loc='%s'%s" % [acard, loc, "" if z2 < 0 else (" z=%d" % z2)], "the card is in no declaration of this fixture at all, so the zone search at 2968-2973 leaves z=-1 and the act runs against zone -1 with no guard - its red then blames the card", "PF15")
			elif _pf_reaches.has(kind):
				# The pile branch at 2959-2967 has no kind gate of its own: every kind that gets this far and
				# names a pile dies on "!! card N is not in that pile". Kinds handled above never get here.
				var where: Variant = dec.get(acard, [])
				var wkeys: Array = []
				if typeof(where) == TYPE_ARRAY:
					wkeys = where
				var ok_pile: bool = false
				for wk in wkeys:
					if str(wk) == loc or str(wk) == "summon_post" or str(wk) == "gy_post" or str(wk) == "deck_top":
						ok_pile = true
					# jgy STAGES THE GRAVE, so it satisfies loc='grave'. The loader summons the card from the hand
					# and sends it to the GY (the jgy block above), and on Joey pile_count maps LOC_GRAVE to the
					# Joey grave pile (custom_duel_ops.gd:962-972), which is the pile this act reads. This check used
					# to compare a declared key STRING against a literal loc name without ever asking the engine
					# which pile that loc reads, so a joey cell that staged its grave through jgy was rejected as
					# undeclared (measured: leg_joey joey_ctd_grave_banish_add_normal_trap). The hand declaration is
					# required too: without it the loader's own jgy guard skips the send, so the card would reach no
					# pile at all and the act would be right to fail.
					elif str(wk) == "jgy" and loc == "grave" and wkeys.has("hand"):
						ok_pile = true
				# The opening deal draws from deck_only, so a deck_only card can be in the hand - and it is in the
				# deck as well, which is what a cell asking for loc="deck" means.
				if not ok_pile and wkeys.has("deck_only") and (loc == "hand" or loc == "deck"):
					ok_pile = true
				if not ok_pile:
					_pf_rej(fname, sname, "act.card=%d loc='%s'" % [acard, loc], "the card is not declared in %s, so the act stops on '!! card N is not in that pile' before it does anything" % loc, "PF16")
		# field_stats is NOT here: it reads the zone act.z names (eff_atk/eff_def/zone_idx at 4457-4458), so a cell
		# with z and no card is legitimate (measured: jzone10.json, jzone10b.json both pass that way).
		elif kind == "activate" or kind == "special_summon":
			_pf_rej(fname, sname, "act.kind=%s with no card" % kind, "the generic activate path needs act.card; without it cid=-1 and can_activate(-1) is false, which reads as a card red", "PF17")
	if kind == "terrain_check":
		var has_fs := false
		for fr2 in frows:
			if int((fr2[3] as Dictionary).get("zone", 0)) == 10:
				has_fs = true
		var wants_terrain := false
		var ex0: Variant = sc.get("expect", {})
		if typeof(ex0) == TYPE_DICTIONARY:
			for ek in (ex0 as Dictionary).keys():
				# ONE TEST, NOT THREE CHAINED ONES. This read `v != 0 and v != false and v != "0"`, and GDScript
				# refuses to compare a float to a bool: on a NUMERIC terrain claim the expression raised
				# "Invalid operands 'float' and 'bool'" and evaluated false, so wants_terrain stayed false and the
				# zone-10 guard below never fired for the 12 cells it exists for. _pf_truthy does the same job with
				# no cross-type comparison, so no fixture value can make it raise.
				if str(ek).ends_with(".terrain") and _pf_truthy((ex0 as Dictionary)[ek]):
					wants_terrain = true
		if wants_terrain and not has_fs:
			_pf_rej(fname, sname, "act.kind=terrain_check, field has no entry at zone 10", "the terrain nibble (0xa133ec & 15) is computed by refresh_field_terrain from the Field Spell in zone 10; with none the cell can only read terrain=0, so the expect is unsatisfiable and its red names no cause", "PF19")
	# ---- PF21..PF23 and PF20: the expect block.
	var exp: Dictionary = {}
	var raw_ex: Variant = sc.get("expect", {})
	if typeof(raw_ex) == TYPE_ARRAY:
		for item in (raw_ex as Array):
			var s := str(item)
			var cut := s.find("==")
			if cut <= 0:
				_pf_rej(fname, sname, "expect item '%s'" % s, "needs 'query == value'; a list item without it is dropped and the cell is green unless --strict", "PF23")
				continue
			exp[s.substr(0, cut).strip_edges()] = _parse_lit(s.substr(cut + 2).strip_edges())
	elif typeof(raw_ex) == TYPE_DICTIONARY:
		exp = raw_ex as Dictionary
	for ek2 in exp.keys():
		var q := str(ek2)
		# A bound key ("p0.dlgseen>=1") is validated on its READER, not on the whole string: the bound is the
		# evaluator's business (_bound/_bound_ok), the reader name is what this check is about.
		var bnd_pf := _bound(q)
		if not bnd_pf.is_empty():
			q = str(bnd_pf["base"])
		var parts := q.split(".")
		if q.begins_with("chainneg."):
			continue   # read by _query before the split (6885-6891): no p0/p1 head, and the key is legal
		if parts.size() < 2 or not (parts[0] == "p0" or parts[0] == "p1"):
			_pf_rej(fname, sname, "expect key '%s'" % q, "a query starts p0. or p1.; _query does int(parts[0].substr(1)) on it", "PF21")
			continue
		if not _pf_segs.is_empty() and not _pf_segs.has(parts[1]):
			_pf_rej(fname, sname, "expect key '%s'" % q, "no reader named '%s' in _query (its default branch does LOC[parts[1]], which raises and aborts the handler, so the cell reports ABORTED instead of a verdict)" % parts[1], "PF21")
			continue
		# PF22 (round 6d): two rules, both about a third segment that is not what the reader takes it for.
		# (a) has:/count are PILE reads. On any other reader there is no pile to read, and int("has:1234") is 1234
		#     while int("count") is 0, so the answer would be about a zone nobody named.
		# (b) a ZONE reader's parts[2] must be a number in 0..10: int() turns "has:1234" and "count" into 0, so the
		#     reader would answer about MONSTER ZONE 0 while the log named the key the lane wrote.
		# The range check applies to the zone readers ONLY. On the other readers a numeric parts[2] is a card id
		# (canopt/canhopt/canopd: p0.canopt.2523.2 asks whether card 2523 may be placed in zone 2), an opcode (cmds),
		# a deck index (deckat) or a chain-entry index (chainneg), and none of those live in 0..10. Round 6c
		# range-checked every numeric third segment and fired 18 times on real files for exactly that reason
		# (p0.canopt.2523.2, p1.canopt.2523.2, p0.canopt.2677.0, p0.canopt.2726.0, p0.canhopt.2534,
		# p0.canhopt.2588.2, p0.canopd.2739, p1.cmds.55, p1.cmds.32821). Round 6d limits it to this list.
		# Why each name below is a zone reader, from _query's own arms: field -> zone_id(duel, p, parts[2]);
		# level/race/attr -> zone_idx(duel, p, parts[2]) (the wrapper turns a zone into a record index, and it is
		# applied to exactly those three); zb -> DuelMem.zone(p, parts[2]); zflag/flag -> zflags(duel, p, z); zlock ->
		# zone_locked(duel, p, z); atk/def -> eff_atk/eff_def(duel, p, z), and every other call site in this file
		# passes a zone variable (:3287 "zone %d ... eff_atk(eng, p, tsz)"); canatk -> can_attack(duel, p, z) (:3224
		# prints "ATK zone %d"); atkpos/up -> is_atk_pos/is_face_up(duel, p, z) (:3123 passes tz); hasatk ->
		# has_attacked(duel, p, z) (:1976 passes tgt, a zone); usable -> monster_zone_usable(duel, p, z); direct ->
		# can_direct_attack(duel, p, z) (:4911 passes z); cantgt -> can_attack_target(duel, p, z, dp, dz); spirit ->
		# the probe's ask(duel, p, z), documented as "the card in P's Monster Zone Z"; counter -> get_counter(duel, p,
		# z, "spell"), the one helper here that is NOT wrapped in zone_idx, so its third argument is the zone itself;
		# equip_link / equip_link_tgt -> they key state["equip_links"] with "p:z".
		var pf_zone_readers := ["field", "atkpos", "level", "atk", "maxatk", "def", "race", "attr", "isnamed", "up", "hasatk", "usable",
			"zlock", "zb", "zflag", "flag", "canatk", "cantgt", "direct", "spirit", "counter", "equip_link",
			"equip_link_tgt"]
		var pf_pile_readers := ["hand", "grave", "deck", "banish", "fusion", "st", "fspell", "delayed"]
		if parts.size() >= 3 and (parts[2] == "count" or parts[2].begins_with("has:")):
			# dlgtext.has:<text> is a text search of the prompt log, not a pile read: the one non-pile reader that takes has:.
			if not pf_pile_readers.has(parts[1]) and parts[1] != "dlgtext":
				_pf_rej(fname, sname, "expect key '%s'" % q, "'%s' has no pile to read: has:/count are only meaningful on the pile readers (%s), and a zone reader takes parts[2] as a zone index, where int('%s') would make it 0 and the cell would assert on zone 0 whatever was meant; write pN.field.<zone> for a zone" % [parts[1], ", ".join(pf_pile_readers), parts[2]], "PF22")
		elif parts.size() >= 3 and pf_zone_readers.has(parts[1]) and not parts[2].is_valid_int() and not parts[2].begins_with("any:"):
			_pf_rej(fname, sname, "expect key '%s'" % q, "'%s' takes parts[2] as a zone index and '%s' is not one; int() would make it 0" % [parts[1], parts[2]], "PF22")
		elif parts.size() >= 3 and pf_zone_readers.has(parts[1]) and not parts[2].begins_with("any:"):
			var zz: int = parts[2].to_int()
			if zz < 0 or zz > 10:
				_pf_rej(fname, sname, "expect key '%s'" % q, "zone %d is outside 0..10; the reader indexes a zone array with it" % zz, "PF22")
		var want_id := 0
		# JSON numbers arrive as float in Godot 4 (the same reason _validate_expect_fields accepts both), so an
		# id written as 2846 is a float here: testing for TYPE_INT alone would make this rule never fire.
		if (parts[1] == "field" or parts[1] == "top" or parts[1] == "decktop" or parts[1] == "equip_link") and (typeof(exp[ek2]) == TYPE_INT or typeof(exp[ek2]) == TYPE_FLOAT) and int(exp[ek2]) > 0:
			want_id = int(exp[ek2])
		for p3 in parts:
			if p3.begins_with("has:") and p3.substr(4).is_valid_int():
				want_id = p3.substr(4).to_int()
		if want_id > 0 and not dec.has(want_id):
			# PF20 EXEMPTION (b): a cell marked expect_fail exists to assert something FALSE - "is this id real" is not a
			# meaningful question about a deliberate red, and rejecting it makes a control indistinguishable from a typo.
			if bool(sc.get("expect_fail", false)):
				_pf_notes.append("%s :: %s :: PF20 not applied: expect_fail cell, so its id is not required to be real" % [fname, sname])
				continue
			# PF20 EXEMPTION (a): an id the ENGINE CAN SPAWN AS A TOKEN, in a FIELD read. A token starts in no pile, so
			# no declaration can ever name it and the reject would be permanent for a correct cell. The set comes from
			# spawn_token's own expression (_pf_load_token_ids), and the field-read condition keeps the exemption from
			# covering a hand/grave/deck read, where a token can never legitimately be.
			if parts.size() >= 2 and parts[1] == "field" and _pf_token_ids.has(want_id):
				_pf_notes.append("%s :: %s :: PF20 not applied: card %d is a token the engine spawns (field read), and a token is created by the act, not declared" % [fname, sname, want_id])
				continue
			_pf_rej(fname, sname, "expect %s == %s" % [q, str(exp[ek2])], "card %d is in no declaration of this fixture (hand/grave/deck/field/banish/fusion), so the engine cannot put it there: the expect can only fail, and its red names no cause" % want_id, "PF20")
			continue
		# ---- PF24: a hand.has: expect naming a filler id. 2521 and 2522 are the two ids the 40-card filler deck is
		# built on (_filler(): 2521/2522 alternating from index 0, at the FRONT of the deck). They are NOT two stand-in
		# Traps: 2521 is Bottomless Trap Hole (a Trap) and 2522 is Brain Control (a NORMAL SPELL), so a cell that
		# expects "a filler Trap" expects a card the filler never puts there. Both players draw 5,
		# so an opening hand is 2521,2522,2521,2522,2521 and holds BOTH ids before the act runs. The read is true
		# before the cell does anything, so no declaration can make it a claim about a card: there is no exemption
		# here on purpose. deck_only is the one shape with no filler deck in it.
		if parts.size() >= 3 and (parts[1] == "hand" or parts[1] == "deck") and parts[2].begins_with("has:") and not sc.has("deck_only"):
			var fill_s: String = parts[2].substr(4)
			if fill_s.is_valid_int() and (fill_s.to_int() == 2521 or fill_s.to_int() == 2522):
				# deck.has: is filler-satisfiable for the same reason as the hand: the filler IS the front of the deck,
				# so both ids are in it before the act and stay there unless the effect moves one. The pile is named in
				# the message so a lane can tell which read it wrote.
				var fill_pile: String = "hand" if parts[1] == "hand" else "deck"
				var fill_why: String = "the opening draw puts BOTH of them in every hand" if parts[1] == "hand" else "the deck is 40 fillers minus the 5 drawn, so BOTH ids are still in it"
				_pf_rej(fname, sname, "expect %s == %s" % [q, str(exp[ek2])], "%s.%s is one of the harness's 40 filler cards (2521/2522, the front of every deck) and %s, so this read is already true when the cell starts: it cannot be a claim about a card. Assert the pile the card should end in (grave/banish) or a declared id" % [fill_pile, fill_s, fill_why], "PF24")
	# ---- warnings about meaning (a declaration that loads but will not mean what the cell says).
	var hands: Dictionary = {}
	if sc.has("hand") and typeof(sc["hand"]) == TYPE_ARRAY:
		for p in mini(2, (sc["hand"] as Array).size()):
			if typeof((sc["hand"] as Array)[p]) == TYPE_ARRAY:
				for x in ((sc["hand"] as Array)[p] as Array):
					hands[_pf_id(x)] = true
	for kp in ["summon_post", "gy_post"]:
		if not sc.has(kp) or typeof(sc[kp]) != TYPE_ARRAY:
			continue
		for p in mini(2, (sc[kp] as Array).size()):
			if typeof((sc[kp] as Array)[p]) != TYPE_ARRAY:
				continue
			for x in ((sc[kp] as Array)[p] as Array):
				if hands.has(_pf_id(x)):
					print("   fixture warning %s :: %s :: card %d in hand AND in %s :: the loader appends summon_post/gy_post ids to the declared hand, so this is TWO real copies in the deck [W01]" % [fname, sname, _pf_id(x), kp])
	for ek3 in exp.keys():
		if str(ek3).ends_with(".hand.count"):
			print("   fixture warning %s :: %s :: expect %s :: the hand is 5 fillers off the front of the 40-card filler deck (2521/2522) plus the declared cards, so this number is 5 + declared + the act's delta and is not a fixed count; assert the pile the card ends in (grave/banish) instead [W04]" % [fname, sname, str(ek3)])
		if str(ek3).ends_with(".deck.count"):
			print("   fixture warning %s :: %s :: expect %s :: the deck is 40 fillers minus the 5 drawn plus the declared cards, so this number is 35 + declared + the act's delta and is not a fixed count; any edit to _filler() rewrites it [W04]" % [fname, sname, str(ek3)])
	for ek4 in exp.keys():
		var q4 := str(ek4)
		var p4 := q4.split(".")
		if p4.size() >= 3 and p4[1] == "field" and (p4[2] == "count" or p4[2].begins_with("has:")):
			print("   fixture warning %s :: %s :: expect %s :: the field reader takes parts[2] as a ZONE index, so this asks for zone 0 (int(\"has:N\") and int(\"count\") are both 0) and answers that zone's card whatever was meant; write pN.field.<zone> [W10]" % [fname, sname, q4])
	# ---- W11: a grave/banish read naming a filler id. A FALSE claim here is sound: a filler only reaches a grave
	# or a banish pile through a real move, so "2521 is not in the grave" is a claim the effect can break. The TRUE
	# form is the fragile one - it holds only because _filler() alternates from index 0, which puts 2521 at hand
	# index 0, so the random-discard cells pass by deck order and any edit to _filler() silently rewrites them.
	for ek5 in exp.keys():
		var q5 := str(ek5)
		var p5 := q5.split(".")
		if p5.size() >= 3 and (p5[1] == "grave" or p5[1] == "banish") and p5[2].begins_with("has:"):
			var f5: String = p5[2].substr(4)
			if f5.is_valid_int() and (f5.to_int() == 2521 or f5.to_int() == 2522):
				print("   fixture warning %s :: %s :: expect %s :: %s is a filler id; a false claim here is sound, but the true form passes only because _filler() alternates 2521/2522 from index 0, so any edit to _filler() silently rewrites it (prefer grave.count, or declare and read a real card) [W11]" % [fname, sname, q5, f5])
	var _w05 := []
	for _k05 in ["jfield", "jplace", "jgy", "jst", "jst_up"]:
		if sc.has(_k05):
			_w05.append(_k05)
	if not _w05.is_empty():
		print("   fixture warning %s :: %s :: places with %s :: since the reader flip these p values are the players the expects read; a pre-migration file has them one player over [W05]" % [fname, sname, "/".join(_w05)])
	if sc.has("expect_guards"):
		print("   fixture warning %s :: %s :: expect_guards=%s :: an allowance, not a check: the guards it covers still fired [W06]" % [fname, sname, str(sc["expect_guards"])])


func _pf_file(path: String, fname: String) -> void:
	if _pf_files_done.has(path):
		return
	_pf_files_done[path] = true
	var txt := FileAccess.get_file_as_string(path)
	if txt == "":
		_pf_rej(fname, "-", path, "cannot be read (empty or missing), so nothing in it can be validated", "PF01")
		return
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		_pf_rej(fname, "-", "top level is %s" % type_string(typeof(parsed)), "the runner reads parsed.get(\"scenarios\", []) from an object; anything else executes zero cells and the only signal is NOTHING RAN", "PF01")
		return
	var scs: Variant = (parsed as Dictionary).get("scenarios", null)
	if (typeof(scs) != TYPE_ARRAY or (scs as Array).is_empty()) and typeof((parsed as Dictionary).get("cases", null)) == TYPE_ARRAY:
		# A `cases` LIST IS NOT A FIXTURE: it is the old schema (trigger/script/min_prompts/expect_pos) read by the
		# legacy case runners, and this instrument runs zero cells from it. Refusing it made every directory census
		# refuse; silently dropping it would be the same defect wearing a different hat. Skipped, by name, counted.
		print("== PRE-FLIGHT SKIP %s :: a `cases` list, not a harness fixture (no `scenarios` array, so this instrument runs nothing from it) :: consumer: %s" % [fname, str(_pf_skip_consumers.get(fname, "not named in _pf_skip_consumers"))])
		_pf_skips.append(fname)
		return
	if typeof(scs) != TYPE_ARRAY or (scs as Array).is_empty():
		_pf_rej(fname, "-", "scenarios=%s" % str(scs).substr(0, 50), "no scenarios array: the file runs nothing", "PF01")
		return
	# COUNTED HERE, NOT ON OPEN: files= used to be incremented before the `cases` skip and the scenarios check, so a
	# directory where every file was a cases list printed files=N cells=0 rejected=0 and passed - files= counted files
	# OPENED and overlapped skipped_files. A file now counts when it is a fixture this census actually validated.
	_pf_files_seen += 1
	for sc in (scs as Array):
		if typeof(sc) != TYPE_DICTIONARY:
			_pf_rej(fname, "?", str(sc).substr(0, 50), "a scenario entry must be an object", "PF02")
			continue
		_pf_scenario(fname, sc)
		_pf_player_namespace(fname, str((sc as Dictionary).get("name", (sc as Dictionary).get("card", "?"))), sc as Dictionary)
		_pf_turn_steps(fname, str((sc as Dictionary).get("name", (sc as Dictionary).get("card", "?"))), sc as Dictionary)


## PF21: claims that cannot fail, and claims written for the wrong player.
##
## ONE namespace exists in this instrument and it is the scenario's: the expect reader maps it once (_rp, 1 - p on
## Joey) and every fixture writer does the same flip inline, so a cell cannot be authored in the engine namespace and
## be read as one - it can only name the wrong player. Two shapes follow, and only the first is decidable enough to
## refuse:
##
##   REFUSED - every player-keyed card assert in the cell is a NEGATIVE on a card the cell never places anywhere. No
##   board the cell can build makes it true, so the cell cannot fail whatever the card does. Measured 2026-12-06: four
##   cells read green this way (fd_optional_batch1_joey 2588/3139/2619, ss_tribute_full_field_joey "joey full 2627"),
##   and joey 3314 asserted p0.grave.has:2558 == true against a board that never held 2558.
##
##   WARNED, not refused - a player-keyed card assert naming a player the cell's own declarations did not give that
##   card. It cannot be a refusal: a card may legitimately MOVE to the other player (control switch, Lava Golem to the
##   opponent's field, a Mirage Token on the opponent's side), and three correct cells on this corpus would be refused
##   by that rule today (flip_sweep_b "Invader of the Throne", ss_tribute_full_field "lava golem",
##   ss_cards_c16_joey "2746 ... SS from deck"). A refusal that refuses correct cells blocks the corpus; the warning
##   names the cell, the key and the player the fixture actually drove, which is what a lane needs.
## Which reader a player-keyed claim belongs to, for the unattributable dump. The reader is the reason the extractor
## could not get an id: a count has no id in it, a stat has no id in it, and a zone read carries whatever value the
## fixture wrote.
func _pf_reader_of(rest: String) -> String:
	for r in ["hand.count", "grave.count", "deck.count", "banish.count", "decktop.count", "field.count", "lp", "atk.", "def.", "canatk.", "canattack.", "field.", "hand.", "grave.", "deck.", "banish.", "up.", "events."]:
		if rest.begins_with(r):
			return r.rstrip(".") + " (no card id in the claim)"
	# Named by its own head rather than "unclassified": a dump that says "unclassified" 208 times tells a reader
	# nothing about which reader is blind.
	var head := rest
	var dot := rest.find(".")
	if dot > 0:
		head = rest.substr(0, dot)
	return "%s (no card id in the claim, and not a reader this dump names)" % head


## Where the unattributable dump goes. A side file, not log noise: hundreds of lines in a census log bury the lines
## a reader is looking for. --pf-dump=<path> overrides, --pf-dump= (empty) turns it off.
## Distinct cell NAMES behind a list of "file::cell" pairs. Two numbers, never one: a pair count and a name count
## answer different questions and the corpus makes them differ.
func _pf_names_in(pairs: Array) -> int:
	var seen: Array = []
	for _p in pairs:
		var _s := str(_p)
		var _i := _s.find("::")
		var _n := _s.substr(_i + 2) if _i >= 0 else _s
		if not seen.has(_n):
			seen.append(_n)
	return seen.size()


func _pf_dump_path() -> String:
	return _arg("pf-dump", "/tmp/pf21_unattributable.txt").strip_edges()


func _pf_player_namespace(fname: String, sname: String, sc: Dictionary) -> void:
	var exp: Variant = sc.get("expect")
	if typeof(exp) != TYPE_DICTIONARY or (exp as Dictionary).is_empty():
		return
	var drv: Dictionary = _pf_driven_players(sc)
	var asserts: Array = []      # [key, value, id]
	for k in (exp as Dictionary):
		var ks := str(k)
		if not (ks.begins_with("p0.") or ks.begins_with("p1.")):
			continue
		var p: int = int(ks.substr(1, 1))
		var rest: String = ks.substr(3)
		var id: int = -1
		var hi: int = rest.find(".has:")
		if hi > 0:
			id = int(rest.substr(hi + 5))
		elif rest.begins_with("field."):
			var vv: Variant = (exp as Dictionary)[k]
			if typeof(vv) == TYPE_INT or typeof(vv) == TYPE_FLOAT:
				id = int(vv)
			elif typeof(vv) == TYPE_STRING and str(vv).is_valid_int():
				id = int(vv)
		elif rest.begins_with("cannormal.") or rest.begins_with("canspecial."):
			# The card id IS the key's second segment for the two summon-gate readers (pP.cannormal.<id>[.<tribute>]),
			# so the extractor has it in hand and only had to be told where to look. Before this, every gate assert
			# was counted UNATTRIBUTABLE: the wrong-player guard never compared it, and a guard that silently skips a
			# claim is the defect this whole pass exists to name.
			var gs: PackedStringArray = rest.split(".")
			if gs.size() >= 2 and str(gs[1]).is_valid_int():
				id = int(gs[1])
		if id <= 0:
			# ATTRIBUTABLE OR NOT: this claim names a player and the extractor found no card id in it. It is counted
			# here rather than skipped in silence, because a guard that reports only what it can attribute must also
			# report what it could not, or its silence is a claim.
			_pf21_unattr_keys += 1
			var _pair_u := "%s::%s" % [fname, sname]
			if not _pf21_unattr_pairs.has(_pair_u):
				_pf21_unattr_pairs.append(_pair_u)
			_pf21_unattr_rows.append("%s :: %s :: %s :: %s" % [fname, sname, ks, _pf_reader_of(rest)])
			continue
		asserts.append([ks, (exp as Dictionary)[k], id, p])
	if asserts.is_empty():
		return
	var all_negative := true
	var all_absent := true
	for a in asserts:
		# TYPE-BOOL ONLY: an int 0 compares equal to false in GDScript, and `pN.field.Z == 0` is a real claim about
		# an EMPTY ZONE, not a negative about a card. Counting it as one made this rule refuse a cell that declares
		# p0.field.0 == 0 alongside two true negatives (JOEY 3139, measured).
		if typeof(a[1]) != TYPE_BOOL or a[1] != false:
			all_negative = false
		if drv.has(int(a[2])):
			all_absent = false
	if all_negative and all_absent:
		var named: Array = []
		for a in asserts:
			named.append("%s (card %d is declared nowhere in this cell)" % [str(a[0]), int(a[2])])
		_pf_rej(fname, sname, ", ".join(named), "every claim in this cell is a NEGATIVE on a card the cell never places anywhere, so no board it can build makes one true and the cell cannot fail whatever the card does - pair each negative with a positive that proves the card exists, or delete the cell", "PF21")
		return
	# MOVES_TO: a cell that changes control declares the destination here, so this guard can tell a legitimate
	# switch from a wrong-player key. Without it the only way to silence the warning is to declare the card on both
	# sides, which is a false starting board - and a guard that can only be satisfied by lying cannot distinguish
	# anything (parent ruling 2026-12-07).
	var _moves_to := {}
	for _mv in sc.get("moves_to", []):
		if typeof(_mv) == TYPE_ARRAY and (_mv as Array).size() >= 2:
			_moves_to[int(_mv[0])] = int(_mv[1])
	for a in asserts:
		var id2: int = int(a[2])
		if not drv.has(id2):
			continue
		var drove: Array = drv[id2]
		if drove.has(int(a[3])) or int(_moves_to.get(id2, -1)) == int(a[3]):
			continue
		_pf21_warn_keys += 1
		var _pair_w := "%s::%s" % [fname, sname]
		if not _pf21_warn_pairs.has(_pair_w):
			_pf21_warn_pairs.append(_pair_w)
		print("  !! WRONG PLAYER (warning, not a refusal): '%s' asserts %s but this cell's own declarations gave card %d to player(s) %s - a card that legitimately moves to the other player makes this correct (control switch, Lava Golem, a Mirage Token), so read the act before repairing it" % [sname, str(a[0]), id2, str(drove)])


## Applies a cell's declared mutation to the duel's emulated memory: `mutant: {"mem": [[addr, width, value], ...]}`.
## width is 1, 2 or 4. A malformed or empty mutation is a FAILURE, not a skip: a control that mutates nothing cannot
## make a cell red, and a control that cannot go red is the exact thing the static-expect rule exists to stop.
func _apply_mutant(duel, sc: Dictionary, sname: String) -> void:
	var mu: Variant = sc.get("mutant")
	if typeof(mu) != TYPE_DICTIONARY:
		failures += 1
		print("  !! MUTANT DECLARED BUT NOT AN OBJECT in '%s': nothing was mutated" % sname)
		return
	var ops: Array = []
	var legacy: Variant = (mu as Dictionary).get("mem", [])
	if typeof(legacy) == TYPE_ARRAY:
		for w in (legacy as Array):
			if typeof(w) == TYPE_ARRAY and (w as Array).size() >= 3:
				ops.append([int(w[0]), int(w[1]), "set", int(w[2])])
			else:
				failures += 1
				print("  !! MUTANT WRITE MALFORMED in '%s': expected [addr, width, value]" % sname)
	var mops: Variant = (mu as Dictionary).get("mem_ops", [])
	if typeof(mops) == TYPE_ARRAY:
		for w in (mops as Array):
			if typeof(w) == TYPE_ARRAY and (w as Array).size() >= 4:
				ops.append([int(w[0]), int(w[1]), str(w[2]), int(w[3])])
			else:
				failures += 1
				print("  !! MUTANT OP MALFORMED in '%s': expected [addr, width, op, value]" % sname)
	if ops.is_empty():
		failures += 1
		print("  !! MUTANT WITH NO WRITES in '%s': a mutation that mutates nothing cannot make a cell red" % sname)
		return
	for w in ops:
		var addr: int = int(w[0])
		var width: int = int(w[1])
		var op: String = str(w[2])
		var val: int = int(w[3])
		if width != 1 and width != 2 and width != 4:
			failures += 1
			print("  !! MUTANT WIDTH %d unsupported in '%s': 1, 2 or 4" % [width, sname])
			continue
		var old: int = 0
		match width:
			1: old = duel.m.u8(addr)
			2: old = duel.m.u16(addr)
			4: old = duel.m.u32(addr)
		var bits: int = (1 << (width * 8)) - 1
		var nv: int = old
		match op:
			"set": nv = val & bits
			"or": nv = old | (val & bits)
			"and": nv = old & (val & bits)
			"clear": nv = old & (~(val & bits) & bits)
			_:
				failures += 1
				print("  !! MUTANT OP '%s' unknown in '%s': set, or, and, clear" % [op, sname])
				continue
		# A MUTATION THAT CHANGES NOTHING IS A FAILURE, not a skip: the read-modify-write form would otherwise be the
		# next way to write a mutant that mutates nothing, which is the hole the static-expect rule just closed.
		if nv == old:
			failures += 1
			print("  !! MUTANT CHANGED NOTHING in '%s': mem[0x%x] u%d was already 0x%x under op '%s' value 0x%x - a control that cannot move cannot make a cell red" % [sname, addr, width, old, op, val])
			continue
		print("  MUTANT '%s': mem[0x%x] u%d %s 0x%x -> 0x%x (was 0x%x)" % [sname, addr, width, op, val, nv, old])
		match width:
			1: duel.m.set_u8(addr, nv)
			2: duel.m.set_u16(addr, nv)
			4: duel.m.set_u32(addr, nv)


## PF24: every `turn` step in this cell that does NOT carry "tp". A turn step without "tp" writes the turn counter and
## leaves the turn-player byte alone, so a cell that reads "the opponent's Standby" has not made it the opponent's turn.
## Counted per step and per cell, named in the header, printed here; not a refusal, because a cell that only advances
## the counter on purpose (a delayed task gated by the counter alone) is a legitimate shape - it just has to be visible.
func _pf_turn_steps(fname: String, sname: String, sc: Dictionary) -> void:
	var act: Variant = sc.get("act")
	if typeof(act) != TYPE_DICTIONARY:
		return
	var steps: Variant = (act as Dictionary).get("steps")
	if typeof(steps) != TYPE_ARRAY:
		return
	var n := 0
	for st in (steps as Array):
		if typeof(st) != TYPE_DICTIONARY:
			continue
		var sd: Dictionary = st
		if str(sd.get("op", "")) != "turn":
			continue
		if sd.has("tp"):
			continue
		n += 1
	if n == 0:
		return
	_pf24_turn_no_tp_steps += n
	if not _pf24_turn_no_tp_cells.has(sname):
		_pf24_turn_no_tp_cells.append(sname)
	print("  !! TURN STEP WITHOUT tp (warning, not a refusal): '%s' :: %s :: %d turn step(s) with no \"tp\" - the step writes the turn COUNTER only, so the engine's turn-player byte keeps its old value and anything that reads whose turn it is (duel.gd:361/365 on_phase_tick, turn_player()) sees the OLD player. A cell that means to change whose turn it is must say so." % [fname, sname, n])


## card id -> the players this cell's OWN declarations give it, from every placement key the loader reads.
func _pf_driven_players(sc: Dictionary) -> Dictionary:
	var drv: Dictionary = {}
	for key in ["hand", "field", "grave", "banish", "deck_top", "deck_only", "deck_extra", "fusion", "summon_post", "gy_post", "bd_gy"]:
		var v: Variant = sc.get(key)
		if typeof(v) != TYPE_ARRAY:
			continue
		var arr: Array = v
		if arr.size() == 2 and typeof(arr[0]) == TYPE_ARRAY and typeof(arr[1]) == TYPE_ARRAY:
			for p in 2:
				for e in (arr[p] as Array):
					var cid: int = -1
					if typeof(e) == TYPE_DICTIONARY and (e as Dictionary).has("card"):
						cid = int((e as Dictionary)["card"])
					elif typeof(e) == TYPE_INT or typeof(e) == TYPE_FLOAT:
						cid = int(e)
					elif typeof(e) == TYPE_STRING and str(e).is_valid_int():
						cid = int(e)
					if cid < 0:
						continue
					if not drv.has(cid):
						drv[cid] = []
					if not (drv[cid] as Array).has(p):
						(drv[cid] as Array).append(p)
	for key in ["jfield", "jplace", "jgy", "jst", "jst_up"]:
		var v2: Variant = sc.get(key)
		if typeof(v2) != TYPE_ARRAY:
			continue
		for e2 in (v2 as Array):
			if typeof(e2) != TYPE_DICTIONARY or not (e2 as Dictionary).has("card"):
				continue
			var cid2: int = int((e2 as Dictionary)["card"])
			var p2: int = int((e2 as Dictionary).get("p", 0))
			if not drv.has(cid2):
				drv[cid2] = []
			if not (drv[cid2] as Array).has(p2):
				(drv[cid2] as Array).append(p2)
	var act: Variant = sc.get("act")
	if typeof(act) == TYPE_DICTIONARY and (act as Dictionary).has("card"):
		var ac: int = int((act as Dictionary)["card"])
		var ap: int = int((act as Dictionary).get("p", 0))
		if not drv.has(ac):
			drv[ac] = []
		if not (drv[ac] as Array).has(ap):
			(drv[ac] as Array).append(ap)
	return drv


## Validates every fixture in `dir_path` (the census) and/or the single file the run named, and reports.
## Returns the number of rejects; the caller decides whether that refuses the run or skips the cells.
func _preflight_fixtures(dir_path: String, also_file: String) -> int:
	_pf_load_catalogs()
	_pf_load_engine_table()
	_pf_load_pack_ids()
	if not _pf_engine_ids.is_empty():
		print("== PRE-FLIGHT CARD SOURCE engine tables (%s) union=%d ids - PF12 checks what the engine loads" % [_pf_engine_why, _pf_engine_ids.size()])
	elif _pf_cat_rows[0] > 0 and _pf_cat_rows[1] > 0:
		# THE CATALOG FALLBACK IS GONE (2026-12-08). extra_cards.json is the custom pack and arabic-cards.json is a
		# translation table keyed by index with a password field: neither is the card table. Treating them as one
		# rejected 29 cells on a pack whose base table was absent, every one of them measuring a card the catalogs
		# simply do not enumerate. PF12 is UNVERIFIED here; the pack-named count on the verdict line measures the gap.
		print("== PRE-FLIGHT CARD SOURCE catalogs, %d ids (engine tables not reachable: %s) - PF12 id-existence UNVERIFIED: the JSON catalogs are NOT the card table, so no cell is refused on them" % [_pf_cat.size(), _pf_engine_why])
		_pf_notes.append("PF12 id-existence UNVERIFIED: the engine's two card tables are not both reachable. The JSON catalogs are not a substitute (extra_cards.json is the custom pack; arabic-cards.json is a translation table). No cell is refused on PF12 from that source; the run-time UNKNOWN CARD guard still fires and the pack-named count measures the gap.")
	else:
		# PF31 (2026-12-10): THIS WAS A WARNING AND IT IS NOW A REFUSAL. With no complete id source PF12 checks
		# nothing, so a fixture naming a card this pack does not carry passes pre-flight, the deal drops the card,
		# and the cell measures a board nobody declared - a green that cannot be told from a correct one. The
		# catalogs branch above stays a warning on purpose (its sources exist and are named; this branch has none).
		_pf31_nosource = true
		print("== PRE-FLIGHT CARD SOURCE none (engine tables not reachable: %s; catalogs incomplete: pack=%d rows, base=%d rows) - PF31 REFUSES THIS RUN: PF12 id-existence would be UNVERIFIED, so every cell would be judged against a card table that does not exist" % [_pf_engine_why, _pf_cat_rows[0], _pf_cat_rows[1]])
		_pf_notes.append("PF31 REFUSED: no complete id source (the engine's two tables are not both reachable, and the two catalogs are not both loaded), so PF12 id-existence is UNVERIFIED and no cell can be certified against this pack. Fix the data pack or pass --data with one that has common/db/cards.json + assets/cards/extra_cards.json.")
	_pf_load_vocabulary()
	_pf_load_token_ids()
	if dir_path != "":
		var da := DirAccess.open(dir_path)
		if da == null:
			_pf_rej(dir_path, "-", "-", "the directory cannot be opened, so NOTHING was validated", "PF01")
			return _pf_rejects.size()
		var files: Array = []
		for fn in da.get_files():
			if str(fn).to_lower().ends_with(".json"):
				files.append(str(fn))
		files.sort()
		if files.is_empty():
			_pf_rej(dir_path, "-", "-", "no *.json in the directory, so NOTHING was validated", "PF01")
			return _pf_rejects.size()
		print("== PRE-FLIGHT %s: %d file(s)" % [dir_path, files.size()])
		for fn2 in files:
			_pf_file(dir_path.path_join(str(fn2)), str(fn2))
	if also_file != "":
		# ROUND 3, FIX 5: the documented SPEED form --scenarios=a.json,b.json was passed through raw, so the preflight
		# tried to open the literal string "a.json,b.json", failed PF01 and rejected the whole batch (rc=1 whatever the
		# cells did). The main loop already splits on commas; the preflight now splits the same way.
		for _af in also_file.split(","):
			var _afp: String = str(_af).strip_edges()
			if _afp != "":
				_pf_file(_afp, _afp.get_file())
	# A COUNTER THAT PRINTS ONLY WHEN NONZERO IS INDISTINGUISHABLE FROM A CHECK THAT DID NOT RUN (parent ruling
	# 2026-12-06). Every pre-flight counter below prints its zero, so "ran, found none" and "never ran" are different
	# lines in the log rather than the same silence.
	print("== PRE-FLIGHT SKIPPED %d file(s) (not fixtures: a `cases` list, named above with its consumer; counted here so a skip is never silent)" % _pf_skips.size())
	for n in _pf_notes:
		print("   pre-flight note: %s" % n)
	# PF21 HEADER: the count and EVERY warned cell, here rather than only in the body, so a sweep record reading the
	# header cannot miss a wrong-player assert (parent ruling 2026-12-06). The count is warnings ACROSS cells; the
	# second number is the cells, because "16 warnings" and "16 cells" are not the same statement.
	print("== PF21 UNATTRIBUTABLE claims=%d across %d file::cell pair(s) / %d cell name(s) (player-keyed claims this guard could not turn into a card id, so it never compared them; dump: %s)" % [_pf21_unattr_keys, _pf21_unattr_pairs.size(), _pf_names_in(_pf21_unattr_pairs), _pf_dump_path()])
	# WHAT THE NUMBER BESIDE IT MEANS, in the header, because 166 warnings read as 166 broken cells and they are not.
	# Three facts a reader needs on the same line: these are only the claims the guard could ATTRIBUTE (the ones it
	# could not are pf21_unattributable, printed just above, and are NOT in this number); a warning is not a refusal;
	# and most of these are correct by construction, because a Joey cell writes its expect in ENGINE player space and
	# its declarations in ADAPTER space, so the same card legitimately reads as one player and is declared as the other.
	print("== PF21 WRONG-PLAYER warnings=%d across %d file::cell pair(s) / %d cell name(s): only claims this guard could ATTRIBUTE to a card id (the %d it could not are counted as pf21_unattributable above and are NOT in this number). A warning, not a refusal - and most of these are CORRECT BY CONSTRUCTION: a Joey cell writes its expect in engine player space and its declarations in adapter space, so one card legitimately reads as one player and is declared as the other." % [_pf21_warn_keys, _pf21_warn_pairs.size(), _pf_names_in(_pf21_warn_pairs), _pf21_unattr_keys])
	for _wc in _pf21_warn_pairs:
		print("== PF21 warned pair (file::cell): %s" % str(_wc))
	# PF24 HEADER, same rule as PF21: the count AND every cell, in the header, because a sweep record that reads the
	# header must not be able to miss a turn step that never said whose turn it is. Steps and cells are two numbers.
	print("== PF24 TURN STEP WITHOUT tp steps=%d across %d cell(s) (a turn step without \"tp\" writes the turn counter only: whose turn it is stays whatever it was, and a cell that means to change it has not said so - counted, not refused)" % [_pf24_turn_no_tp_steps, _pf24_turn_no_tp_cells.size()])
	for _tc in _pf24_turn_no_tp_cells:
		print("== PF24 turn step without tp: %s" % str(_tc))
	# THE WALK SAYS IT FINISHED. A pre-flight that raises mid-walk used to look exactly like one that found nothing:
	# same verdict line, no error counted. This line prints only when the walk reached its end, so its ABSENCE is the
	# signal, and it carries the same three numbers the verdict does.
	var _dump := _pf_dump_path()
	if _dump != "":
		var df := FileAccess.open(_dump, FileAccess.WRITE)
		if df == null:
			printerr("!! PF21 UNATTRIBUTABLE DUMP: cannot write '%s' (err %s); the count above still stands" % [_dump, str(FileAccess.get_open_error())])
		else:
			df.store_line("# player-keyed claims the wrong-player guard could not attribute: file :: cell :: key :: reader")
			df.store_line("# duel_harness.gd pre-flight: %d claim(s) across %d file::cell pair(s) / %d cell name(s)" % [_pf21_unattr_keys, _pf21_unattr_pairs.size(), _pf_names_in(_pf21_unattr_pairs)])
			for _r in _pf21_unattr_rows:
				df.store_line(str(_r))
			df.close()
			print("== PF21 UNATTRIBUTABLE dump written to %s (%d line(s))" % [_dump, _pf21_unattr_rows.size()])
	print("== PRE-FLIGHT WALK complete files=%d cells=%d rejects=%d (printed only when the walk reached its end; its absence means the walk stopped early)" % [_pf_files_seen, _pf_cells_seen, _pf_rejects.size()])
	return _pf_rejects.size()

## Identity of the instrument that produced a verdict. Three lanes ran three different copies tonight and the only
## way to untangle it was a lane that happened to keep its md5 by hand; the trailer now prints it itself.
var _self_md5: String = ""
var _self_lines: int = 0
## PACK IDENTITY (2026-12-09): the md5 of the card_id.bin the engine actually loaded. Two lanes measured the same card
## id on different packs in the same hour and got opposite answers (2500 was not a monster on one of them), and nothing
## in either header would have said so. Printed with every cell, and a mismatch is UNMEASURED, never a green.
var _pack_md5: String = ""

func _self_identity() -> void:
	var src := _self_src()
	if src.is_empty():
		_self_md5 = "unavailable"
		failures += 1
		printerr("!! HARNESS IDENTITY UNAVAILABLE: this script's own source could not be read from its own resource_path ('" + _self_path() + "'), so the trailer cannot name the file that produced this verdict")
		return
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(src.to_utf8_buffer())
	_self_md5 = ctx.finish().hex_encode()
	_self_lines = src.count("\n") + (0 if src.ends_with("\n") else 1)


## ---------------------------------------------------------------- Godot-process guard
## A timing number taken while another Godot process is alive is a number about the machine, not about the
## harness: on the morning of 2026-12-06 timing conclusions were drawn while fourteen orphaned Godot processes
## were alive. So this instrument refuses to start beside another Godot, and a run that ends with a Godot it
## did not start stamps its timing numbers CONTENDED in the log and in the verdict line.
const GODOT_GUARD_REFUSE_RC: int = 3

var _gg_before: Array = []       # [pid, ppid, age_s, args] alive before the run; empty on every run that starts
var _gg_after: Array = []
var _gg_ps_unreadable: bool = false
var _timing_contended: bool = false
var _timing_contended_note: String = ""


func _godot_procs() -> Array:
	# Every live process whose command line names Godot, except this harness itself. ps is the source of truth:
	# /proc/<pid>/cmdline is not reachable through FileAccess on every platform, and a guard that cannot read the
	# table has to say so rather than report clean.
	var rows: Array = []
	var out: Array = []
	var rc: int = OS.execute("ps", ["-eo", "pid=,ppid=,etimes=,stat=,comm=,args="], out, false)
	if rc != 0 or out.is_empty():
		_gg_ps_unreadable = true
		return rows
	var self_pid: int = OS.get_process_id()
	for raw: String in str(out[0]).split("\n", false):
		var parts: PackedStringArray = raw.strip_edges().split(" ", false)
		if parts.size() < 6:
			continue
		if not parts[0].is_valid_int():
			continue
		var pid: int = int(parts[0])
		if pid == self_pid:
			continue
		# A defunct process is a corpse: it holds no CPU, so it cannot skew a timing, and it cannot be killed either,
		# so counting it blocks a clean box forever (measured: four zombies refused a run on the merged tree).
		var stat: String = parts[3]
		var comm: String = parts[4]
		if stat.begins_with("Z") or comm.findn("defunct") >= 0:
			continue
		# comm, not args: a shell whose command line merely mentions the binary path is not a Godot process, and
		# matching args made every wrapper and every lane's own command line look like one. comm is the executable.
		if comm.findn("godot") < 0:
			continue
		rows.append([pid, int(parts[1]), int(parts[2]), " ".join(parts.slice(5))])
	return rows


func _godot_guard_dump(label: String, rows: Array) -> void:
	if rows.is_empty():
		print("== GODOT-GUARD %s: no other Godot process alive" % label)
		return
	print("== GODOT-GUARD %s: %d other Godot process(es) alive" % [label, rows.size()])
	for r: Array in rows:
		print("   pid=%d ppid=%d age=%ss args=%s" % [int(r[0]), int(r[1]), int(r[2]), str(r[3])])


## True when the run may start. False means the caller quits with GODOT_GUARD_REFUSE_RC and produces no number.
func _godot_guard_preflight() -> bool:
	_gg_before = _godot_procs()
	_godot_guard_dump("before run", _gg_before)
	if _gg_ps_unreadable:
		printerr("!! HARNESS REFUSED: the process table could not be read, so this run cannot say whether another Godot was alive. Nothing ran, no number produced.")
		return false
	if not _gg_before.is_empty():
		printerr("!! HARNESS REFUSED: %d other Godot process(es) alive before the run (table above). Nothing ran, no number produced. A timing number taken beside a live Godot is a number about the machine, not about the harness: kill them and start again." % _gg_before.size())
		return false
	return true


## Marks this run's timing numbers contended when a Godot it did not start is alive at the end.
func _godot_guard_postflight() -> void:
	_gg_after = _godot_procs()
	_godot_guard_dump("after run", _gg_after)
	var before_pids: Array = []
	for b: Array in _gg_before:
		before_pids.append(int(b[0]))
	var new_rows: Array = []
	var survivors: Array = []
	for r: Array in _gg_after:
		if before_pids.has(int(r[0])):
			survivors.append(r)
		else:
			new_rows.append(r)
	if not _gg_ps_unreadable and new_rows.is_empty() and survivors.is_empty():
		print("== TIMING CLEAN: no other Godot appeared or survived during this run")
		return
	_timing_contended = true
	_timing_contended_note = "appeared=%d survived=%d ps_unreadable=%s" % [new_rows.size(), survivors.size(), str(_gg_ps_unreadable)]
	printerr("!! TIMING CONTENDED: %s. A Godot this run did not start was alive during it, so every timing number below (SPEED TOTAL, elapsed, the per-cell SPEED lines) is a number about the machine, not about the harness. The verdict stands; the timings do not." % _timing_contended_note)
	print("== TIMING CONTENDED %s :: this run's timing numbers are not usable" % _timing_contended_note)


func _run() -> void:
	_seed_key_sets()
	_seed_known_keys()
	await get_tree().process_frame
	_t_proc = Time.get_ticks_msec()
	# ARGUMENTS FIRST. A run whose invocation was not understood measures nothing, so it refuses (rc=2, no trailer)
	# instead of falling back to a default that looks exactly like a correct run.
	_argv_parse()
	if not _argv_problems.is_empty():
		for _ap in _argv_problems:
			printerr("!! HARNESS ARGUMENT REFUSED (nothing ran, no number produced): ", _ap)
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	# BEFORE ANY CELL: refuse to measure beside another Godot. The process table is printed either way, so a log
	# says what the machine looked like before the run as well as after it.
	if not _godot_guard_preflight():
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(GODOT_GUARD_REFUSE_RC)
		return
	_cell_budget_ms = int(_arg("cell-budget", "0")) * 1000
	if _cell_budget_ms > 0:
		print("== CELL BUDGET %dms per cell: a cell that never goes idle fails by name with its last state instead of eating the run timeout" % _cell_budget_ms)
	# An ABSENT --game= is not an error: corpus.sh and most invocations omit it, so it keeps the yugi default with a
	# loud banner. Only a PRESENT but unusable value refuses: `--game=` (empty) or an id Game.GAMES does not know.
	if _argv_seen.has("game") and not str(_arg("game", "")) in Game.GAMES:
		printerr("!! HARNESS: --game='%s' is not a known game id (known: %s); refused before any scenario ran. Omit --game= entirely for the yugi default." % [_arg("game", ""), str(Game.GAMES)])
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	if not _argv_seen.has("game"):
		# Absent --game= keeps the yugi default (corpus.sh and most invocations rely on it), but it can no longer be
		# silent: a lane that meant Kaiba or Joey sees the word DEFAULT on its own log line.
		print("== GAME yugi (DEFAULT: no --game= was passed; write --game=<id> to name it)")
	var data := _arg("data")
	var _pack_path: String = data.path_join("common/bin/card_id.bin") if data != "" else ""
	_pack_md5 = FileAccess.get_md5(_pack_path) if _pack_path != "" and FileAccess.file_exists(_pack_path) else "MISSING"
	var _pack_want_run: String = _arg("pack-md5", "")
	print("== PACK card_id.bin md5=%s path=%s%s" % [_pack_md5, _pack_path, "" if _pack_want_run == "" else " expected=%s %s" % [_pack_want_run, "MATCH" if _pack_want_run == _pack_md5 else "MISMATCH"]])
	var path := _arg("scenarios", "res://tests/duel_harness/redeyes.json")
	var only := _arg("only")
	# SPEED (patch 12c): --scenarios=a.json,b.json runs every file in ONE process, so the engine's own
	# start is paid once for the batch instead of once per file. Cell names are merged as they are; a
	# duplicate name across files collides in the report, so keep names unique per batch.
	var _paths: PackedStringArray = path.split(",", false)
	var parsed: Variant = null
	if _paths.size() <= 1:
		parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	else:
		var _merged: Dictionary = {"scenarios": []}
		var _all_ok := true
		for _p in _paths:
			var _one: Variant = JSON.parse_string(FileAccess.get_file_as_string(_p))
			if not (_one is Dictionary) or not ((_one as Dictionary).get("scenarios") is Array):
				printerr("!! FIXTURE REFUSED: %s has no scenarios array - expected the top-level key \"scenarios\", found %s" % [_p, str((_one as Dictionary).keys()) if _one is Dictionary else str(typeof(_one))])
				_all_ok = false
				break
			var _arr: Array = (_one as Dictionary)["scenarios"]
			for _s in _arr:
				(_merged["scenarios"] as Array).append(_s)
			print("== FILE %s scenarios=%d (merged: one engine start for %d file(s))" % [_p, _arr.size(), _paths.size()])
		parsed = _merged if _all_ok else null
	if not parsed is Dictionary:
		printerr("cannot read scenarios: ", path)
		# Clear the engine's prompt hook before ANY quit. A live Callable into this harness survives the scene
		# teardown and its lambda is freed after the allocator does: glibc then aborts with "corrupted size vs.
		# prev_size in fastbins" (rc=134) or the process hangs with no trailer (rc=124). A run that exits 134/124
		# is a void run, not a pass, so this line is part of the harness contract - do not drop it in a merge.
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	# A FIXTURE WITH THE WRONG TOP-LEVEL KEY IS REFUSED BY NAME. Before this, a fixture keyed "cases" reached a
	# later read of parsed["scenarios"], threw a SCRIPT ERROR, and then hung - rc=124, which is indistinguishable
	# from a real timeout, so a lane could spend an afternoon chasing a slow run that was a typo. Name the key it
	# wanted and the keys it found: "missing scenarios" is a puzzle, "expected scenarios, found cases" is a fix.
	if not ((parsed as Dictionary).get("scenarios") is Array):
		printerr("!! FIXTURE REFUSED (nothing ran): %s has no scenarios array - expected the top-level key \"scenarios\", found %s" % [path, str((parsed as Dictionary).keys())])
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	# A HEADLESS RUN CANNOT CERTIFY A CELL THAT NEEDS A PLAYER'S ANSWER. A custom ask_optional returns false with no
	# display (duel/core/custom_duel_ops.gd:4321), so a cell that declares answers/list_picks/declare_picks/prompt_pick
	# either takes the engine's automatic answer or charges a guard - and the trailer lists those cells under HEADLESS
	# PROMPT CELLS while the exit code at the end of the run ignores them. Detects, prints, does not act: the run
	# certifies a cell it has just called uncertifiable. Refuse the file by name instead - rc=2, nothing ran, and the
	# cells are in the refusal - so a headless sweep cannot produce a verdict for a cell it could not answer.
	if DisplayServer.get_name() == "headless":
		var _hl: Array = []
		for _s in (parsed["scenarios"] as Array):
			if not (_s is Dictionary):
				continue
			var _d: Dictionary = _s
			# --only-aware: with an explicit selection, refuse for the cells that were ASKED for, not for the rest of
			# the file. Without this a lane that names one answer-free cell is refused because of a neighbour it never
			# asked about, and a refusal people route around is worse than a warning they read. No --only still refuses
			# the whole file: a batch must never silently drop the cells it cannot run.
			if only != "" and str(_d.get("name", "")).find(only) < 0 and str(_d.get("card", "")).find(only) < 0:
				continue
			var _why: String = ""
			var _da: Variant = _d.get("act", null)
			if _d.has("answers"):
				_why = "answers"
			elif _d.has("list_picks"):
				_why = "list_picks"
			elif _d.has("declare_picks"):
				_why = "declare_picks"
			elif _d.has("prompt_pick"):
				_why = "prompt_pick"
			elif _da is Dictionary and ((_da as Dictionary).has("answers") or (_da as Dictionary).has("prompt_pick")):
				_why = "answers/prompt_pick inside act"
			if _why != "":
				_hl.append("%s [%s]" % [str(_d.get("name", "?")), _why])
		if not _hl.is_empty():
			for _h in _hl:
				printerr("!! HEADLESS PROMPT CELL (file refused, nothing ran): ", _h)
			printerr("!! FIXTURE REFUSED (nothing ran): %s declares %d cell(s) that need a player answer and this run has no display (DisplayServer=%s). Run under xvfb, or drop those cells from the batch." % [path, _hl.size(), DisplayServer.get_name()])
			CustomDuelOps.net_test_hook = Callable()
			get_tree().quit(2)
			return
	_index_names()
	# FILE START / FILE END: a run that is killed at an aggregate's per-file window leaves a START with no END, so
	# the sweep has a line to score instead of inventing a red out of silence. One pair per invocation.
	print("== FILE START path=%s scenarios=%d" % [path, (parsed["scenarios"] as Array).size()])
	_self_identity()
	# LOAD-TIME VOCABULARY CHECK. A malformed expect field used to crash inside a prompt hook at run time, and a
	# hook that dies disables the assertion while the effect under test runs anyway - a false green with extra
	# steps, in the one cell whose job is to fail. A null or wrongly typed expect now refuses the whole file
	# before a single scenario runs, naming the scenario and the key.
	var _bad_expect: Array = _validate_expect_fields(parsed)
	if not _bad_expect.is_empty():
		for _b in _bad_expect:
			printerr("!! EXPECT FIELD MALFORMED (file refused, nothing ran): ", _b)
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	# PRE-FLIGHT (scope 3). A fixture whose declared board cannot load used to reach a cell and print a
	# red that blamed nothing (field_terrain cell 3: "!! BOARD NOT LOADED ... declares cards under field"
	# with an empty field list). This is a static read of the fixture plus the two catalogs, so it runs
	# before Duel.create() and before any cell. With --preflight=<dir> it is the census and a reject
	# refuses the run (rc=2, no trailer); without it the file named by --scenarios is validated and its
	# rejected cells are skipped, never executed.
	var _pf_dir := _arg("preflight")
	var _pf_also := path if _argv_seen.has("scenarios") else ""
	var _pf_n: int = _preflight_fixtures(_pf_dir, _pf_also)
	# A CENSUS THAT PRINTS NOTHING IS NOT A MEASUREMENT (parent ruling 2026-12-06). This verdict used to be printed only
	# inside the reject branch, so zero rejects printed NOTHING - and a clean corpus, a census that skipped every file,
	# and a run capped before its trailer all looked identical. It now prints unconditionally and BEFORE any cell runs,
	# so a capped run still yields the number, and it names what was walked rather than only what was refused.
	# TWO reject counts, because they are not the same statement: events can outnumber pairs (one cell with several
	# rejects) and pairs can outnumber names (two files, one cell name).
	# THE VERDICT NAMES ITS INSTRUMENT (parent ruling 2026-12-06). _self_identity() has already run at this point, so the
	# md5 is in hand; before this it appeared only in the trailer, which a capped census never prints - so the one
	# artifact that carries rejected=0 could not be tied to the driver that produced it. The PF21 numbers ride here for
	# the same reason: the wrong-player warnings lived only in a header, and a capped run lost them. They print as PAIRS
	# and NAMES separately - the containers are keyed file::cell because 218 cell names in this corpus are carried by
	# two or more files, so a name-keyed number undercounts the cells it claims to count.
	# Counted, not trusted: a monster in an S/T zone is refused unless the CELL declares it, and every declaration is
	# named in the log as it is honoured. This line is printed after the walk, so it counts what was actually allowed.
	print("== PF08 S/T-ZONE DECLARED %d cell(s) allowed a monster in an S/T zone by allow_st_zone_monster (the rule still refuses every undeclared one)" % _pf_st_declared)
	print("== PRE-FLIGHT VERDICT rejected=%d event(s), %d file-cell pair(s), %d distinct cell name(s) | files=%d (validated) cells=%d skipped_files=%d no_declared_claim=%d record=%d pf21_pairs=%d pf21_names=%d pf21_unattributable_pairs=%d pf21_unattributable_names=%d | pack_ids=%d pack_unnamed_cells=%d pack_all_unnamed_cells=%d | harness=%s lines=%d (static, counted before any execution)" % [_pf_n, _pf_skip_pairs.size(), _pf_skip_names.size(), _pf_files_seen, _pf_cells_seen, _pf_skips.size(), _pf_noclaim_cells, _pf_record_cells, _pf21_warn_pairs.size(), _pf_names_in(_pf21_warn_pairs), _pf21_unattr_pairs.size(), _pf_names_in(_pf21_unattr_pairs), (_pf_pack_ids.size() if _pf_pack_ids_known else -1), _pf_pack_unnamed_cells, _pf_pack_all_unnamed_cells, _self_md5, _self_lines])
	# THE PACK NUMBER ON ITS OWN LINE, so it is quotable without the rest of the verdict line.
	if _pf_pack_ids_known:
		print("== PF-PACK NAMES ids=%d cells_unnamed=%d cells_all_unnamed=%d of %d cells that declare an id (%.1f%% of them deal at least one card this pack cannot name)" % [_pf_pack_ids.size(), _pf_pack_unnamed_cells, _pf_pack_all_unnamed_cells, _pf_pack_decl_cells, (100.0 * float(_pf_pack_unnamed_cells) / float(maxi(1, _pf_pack_decl_cells)))])
	else:
		print("== PF-PACK NAMES ids=-1 cells_unnamed=-1 cells_all_unnamed=-1 - UNVERIFIED: no card table on this data pack")
	if _pf_pack_ids_known:
		var _pack_pairs: Array = []
		for _pk in _pf_pack_unnamed_ids.keys():
			_pack_pairs.append([int(_pf_pack_unnamed_ids[_pk]), int(_pk)])
		_pack_pairs.sort_custom(func(a, b): return (a[0] > b[0]) if a[0] != b[0] else (a[1] < b[1]))
		var _pack_top: Array[String] = []
		for _pi in mini(20, _pack_pairs.size()):
			_pack_top.append("%d (%d cells)" % [_pack_pairs[_pi][1], _pack_pairs[_pi][0]])
		print("== PF-PACK UNNAMED IDS %d distinct, top %d by cell count (the checklist a rebuilt pack must resolve): %s" % [_pf_pack_unnamed_ids.size(), mini(20, _pack_pairs.size()), ", ".join(_pack_top)])
	else:
		print("== PF-PACK UNNAMED IDS not measured: no card table on this data pack")
	_pf_noclaim_report()
	# A CENSUS THAT WALKED NOTHING IS NOT A CLEAN CENSUS. Two shapes reach here with rejected=0 and no refusal: an empty
	# --preflight= value (the realistic trigger is --preflight="$DIR" with DIR unset, not a typo), and a directory where
	# every file is a `cases` list. Both used to print a clean verdict and carry on. Both refuse now.
	# PF31: no card table, no measurement. This refuses in BOTH modes (census and single-file), because the reason
	# is the pack and not the walk: a single-file run on a pack with no table has exactly the same hole.
	if _pf31_nosource:
		printerr("!! PRE-FLIGHT REFUSED (PF31): this data pack has no complete card-id source, so PF12 id-existence is UNVERIFIED and a fixture naming a card the pack does not carry would pass pre-flight and measure another board. Nothing ran. Fix the pack (common/db/cards.json + assets/cards/extra_cards.json) or pass --data with one that has them.")
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	if _pf_dir == "" and _pf_also == "":
		print("== PRE-FLIGHT SKIPPED: no --preflight and no --scenarios, so no fixture was walked - this is not a census, and files=0 cells=0 above is the absence of a walk, not a clean one.")
	if _argv_seen.has("preflight") and _pf_dir == "":
		printerr("!! PRE-FLIGHT REFUSED: --preflight= was given an EMPTY value, so the census walked nothing. Pass a directory (--preflight=res://tests/duel_harness) or drop the flag: a clean verdict over zero files is not a measurement.")
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	if _pf_dir != "" and _pf_cells_seen == 0:
		printerr("!! PRE-FLIGHT REFUSED: the census validated 0 cell(s) in %s (%d file(s) validated, %d skipped). A clean verdict over zero cells proves nothing about the corpus." % [_pf_dir, _pf_files_seen, _pf_skips.size()])
		CustomDuelOps.net_test_hook = Callable()
		get_tree().quit(2)
		return
	if _pf_n > 0:
		for _pfr in _pf_rejects:
			printerr("!! FIXTURE REJECTED (nothing measured): ", _pfr)
		if _pf_dir != "":
			print("== PRE-FLIGHT REFUSED: the census found %d reject(s); nothing ran, no number produced" % _pf_n)
			CustomDuelOps.net_test_hook = Callable()
			get_tree().quit(2)
			return
		# A fixture fault is not a green: the skipped cell is counted as a guard and a failure.
		guard_failures += _pf_n
		failures += _pf_n
	_control = OS.get_cmdline_user_args().has("--control")
	_strict = not OS.get_cmdline_user_args().has("--lenient")
	_strict_decl = OS.get_cmdline_user_args().has("--strict-decl")
	# A chunk has to say what it ran: without these lines a run that dies on a timeout leaves no trace of
	# which scenarios never happened, and two runs of the same file cannot be diffed.
	var _declared_names: Array[String] = []
	for _dsc: Dictionary in parsed.get("scenarios", []):
		_declared_names.append(str(_dsc.get("name", _dsc.get("card", "?"))))
	var _declared: int = _declared_names.size()
	var _seen: Array[String] = []
	var _t_start: int = Time.get_ticks_msec()
	for sc: Dictionary in parsed.get("scenarios", []):
		if only != "" and str(sc.get("name", "")).find(only) < 0 and str(sc.get("card", "")).find(only) < 0:
			# Recorded, not just printed: a deliberate --only run must stay green, so the cells it filtered
			# out are counted separately from the cells that never ran at all.
			_filter_skipped.append(str(sc.get("name", sc.get("card", "?"))))
			print("== SKIP (--only filter) '%s'" % str(sc.get("name", sc.get("card", "?"))))
			continue
		_cur = null
		_sc_checks = 0
		_ran_keys.clear()
		_act_refused = false
		_sc_wrong_dialect = false
		var _sc_name := str(sc.get("name", sc.get("card", "?")))
		_sc_cur = _sc_name
		_cell_kinds[_sc_name] = str(sc.get("kind", ""))
		_count_declared(sc)
		_cell_record_reason = _record_reason_of(sc)
		_cell_weak_reason = str(sc.get("weak_claim", ""))
		_cell_role = str(sc.get("role", ""))
		_cov_by_cell[_sc_name] = _cov_declared
		_cov_control_by_cell[_sc_name] = bool(sc.get("expect_fail", false))
		_cov_seen_keys = {}
		_cov_seen_by_cell[_sc_name] = _cov_seen_keys
		_cov_forms_by_cell[_sc_name] = _cov_forms.duplicate()
		_cov_a0_by_cell[_sc_name] = _asserted_claim
		# NOT counted as executed here: a cell the pre-flight refuses never runs, and counting it in _seen
		# made the CELLS line read executed=1 for a cell that measured nothing. It is appended below, past
		# the pre-flight skip, and the rejected ones are counted on their own.
		# Precise when one file was named (the common case: the pair is "file :: scenario"). A MERGED run has no
		# per-scenario file identity, so it falls back to the name set - conservative, and now the only place that
		# can over-skip, which the two numbers in the verdict make visible.
		var _pf_pair_key: String = "%s :: %s" % [path.get_file(), _sc_name]
		if _pf_skip_pairs.has(_pf_pair_key) or (_paths.size() > 1 and _pf_skip_names.has(_sc_name)):
			print("== SKIP (fixture rejected by the pre-flight: its declaration cannot load, so this cell "
				+ "would print a red that blames nothing)")
			continue
		_seen.append(_sc_name)
		var _t_sc: int = Time.get_ticks_msec()
		print("== RUN %d/%d '%s' (t+%.1fs)" % [_seen.size(), _declared, _sc_name, (_t_sc - _t_start) / 1000.0])
		_sp = {"t0": _t_sc}
		_cell_over = false
		_budget_red_charged = false
		_cell_deadline = _t_sc + _cell_budget_ms
		_idle_calls = 0
		_idle_frames = 0
		# The charge for an unknown key lands BEFORE the per-cell baselines are taken below, so it used to be
		# counted on the run and never on the cell that declared the key: the validator bit, the run went red, and
		# the cell still read GREEN with guards+0 (measured 2026-12-09: a deliberately bogus key produced "one cell
		# green, run red"). The amounts charged here are subtracted from the baselines below, so the cell carries it.
		var _uk_fail := 0
		var _uk_guard := 0
		for _k in sc:
			if not _KNOWN_KEYS_ALL.has(str(_k)) and not str(_k).begins_with("expect_ids_dead") and not str(_k).begins_with("expect_baseline_atk"):
				_bad_keys.append("%s: key '%s'" % [_sc_name, str(_k)])
				print("  !! UNKNOWN SCENARIO KEY '%s' in '%s': no code reads it, so whatever it was meant to check is not checked" % [str(_k), _sc_name])
				guard_failures += 1
				_uk_guard += 1
				if _strict:
					failures += 1
					_uk_fail += 1
		# PRINT-ONLY (parent ruling 2026-12-10): act{} and steps[] keys are checked against what this file reads.
		var _actd: Dictionary = sc.get("act", {}) if typeof(sc.get("act", {})) == TYPE_DICTIONARY else {}
		for _ak in _actd:
			if not _ACT_KEYS_ALL.has(str(_ak)):
				print("  !! UNKNOWN ACT KEY '%s' in '%s' (kind %s): no act.get/act[ ] in this file reads it, so whatever it was meant to set was never applied" % [str(_ak), _sc_name, str(_actd.get("kind", "activate"))])
		for _stp in (_actd.get("steps", []) if typeof(_actd.get("steps", [])) == TYPE_ARRAY else []):
			if typeof(_stp) == TYPE_DICTIONARY:
				for _sk in _stp:
					if not _STEP_KEYS_ALL.has(str(_sk)):
						print("  !! UNKNOWN STEP KEY '%s' in '%s' (op %s): no stp.get/stp[ ] in this file reads it" % [str(_sk), _sc_name, str((_stp as Dictionary).get("op", ""))])
		if str(sc.get("kind", "")) == "dna_net":
			var f0 := failures
			var a0 := _asserted
			_dna_net(data, sc)
			_native_net.append("%s [dna_net, own check, %s, asserted+%d]" % [_sc_name, "FAIL" if failures > f0 else "internal-pass", _asserted - a0])
			_cell_bucket(_sc_name, "rejected" if (failures > f0) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f0)
			continue
		if str(sc.get("kind", "")) == "core_resp":
			var fk_core_resp := failures
			_core_resp(data, sc)
			_own_checks.append("%s [core_resp, own check, %s]" % [_sc_name, "FAIL" if failures > fk_core_resp else "internal-pass"])
			_cell_bucket(_sc_name, "rejected" if (failures > fk_core_resp) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > fk_core_resp)
			continue
		if str(sc.get("kind", "")) == "core_link":
			var fk_core_link := failures
			_core_link(data, sc)
			_own_checks.append("%s [core_link, own check, %s]" % [_sc_name, "FAIL" if failures > fk_core_link else "internal-pass"])
			_cell_bucket(_sc_name, "rejected" if (failures > fk_core_link) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > fk_core_link)
			continue
		if str(sc.get("kind", "")) == "net_negate":
			var fk_net_negate := failures
			_net_negate(data, sc)
			_own_checks.append("%s [net_negate, own check, %s]" % [_sc_name, "FAIL" if failures > fk_net_negate else "internal-pass"])
			_cell_bucket(_sc_name, "rejected" if (failures > fk_net_negate) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > fk_net_negate)
			continue
		if str(sc.get("kind", "")) == "net_mrs":
			var f1 := failures
			var a1 := _asserted
			_net_mrs(data, sc)
			_native_net.append("%s [net_mrs, own check, %s, asserted+%d]" % [_sc_name, "FAIL" if failures > f1 else "internal-pass", _asserted - a1])
			_cell_bucket(_sc_name, "rejected" if (failures > f1) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f1)
			continue
		# Two-machine network rigs merged from the harness-r3-net lineage: core_net (two Core engines, one relay),
		# ct_net (two Joey presentation adapters), joey_net (Joey against the native transport). Own check, like
		# net_mrs: their verdict is the FAIL/PASS line they print, not the shared evaluator.
		if str(sc.get("kind", "")) == "core_net":
			var f2 := failures
			var a2 := _asserted
			_core_net(data, sc)
			_native_net.append("%s [core_net, own check, %s, asserted+%d]" % [_sc_name, "FAIL" if failures > f2 else "internal-pass", _asserted - a2])
			_cell_bucket(_sc_name, "rejected" if (failures > f2) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f2)
			continue
		# MEASUREMENT rig (not a check): the skip_draw_phases two-client cell. Prints a verdict line and asserts
		# nothing, because the thing it measures is whether a phase tick reaches both machines, not whether a value
		# is right. See _flag_tick_net for the reasoning and the exact line it logs.
		if str(sc.get("kind", "")) == "flag_tick":
			var f5 := failures
			_flag_tick_net(data, sc)
			_native_net.append("%s [flag_tick, measurement, %s]" % [_sc_name, "FAIL" if failures > f5 else "ran"])
			_cell_bucket(_sc_name, "rejected" if (failures > f5) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f5)
			continue
		# MEASUREMENT + ASSERTION rig: the turn-counter cell. Prints what turn_number() reads on both machines at
		# every phase boundary, and ASSERTS the two things the flag replication depends on: the offset between the
		# machines is constant inside a physical turn, and a *_turn flag written on one machine arrives on the other
		# in that machine's numbering. A failed assertion exits non-zero and names the line.
		if str(sc.get("kind", "")) == "turn_watch":
			var f6 := failures
			_turn_watch(data, sc)
			_native_net.append("%s [turn_watch, measurement+assert, %s]" % [_sc_name, "FAIL" if failures > f6 else "ran"])
			_cell_bucket(_sc_name, "rejected" if (failures > f6) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f6)
			continue
		# CARD-LEVEL demonstration of the same defect: Tribute Doll (2892) writes cannot_attack_turn on the monster it
		# summons, and can_attack() reads it with ==. Both engines answer for the same monster in the same turn.
		if str(sc.get("kind", "")) == "turn_card":
			var f7 := failures
			_turn_card(data, sc)
			_native_net.append("%s [turn_card, measurement+assert, %s]" % [_sc_name, "FAIL" if failures > f7 else "ran"])
			_cell_bucket(_sc_name, "rejected" if (failures > f7) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f7)
			continue
		# The fg9 echo shape: BOTH machines run the same effect and write the same key on the same monster. Each must
		# keep its own value; the peer's op-14 copy must not leave its numbering behind on either machine.
		if str(sc.get("kind", "")) == "turn_echo":
			var f8 := failures
			_turn_echo(data, sc)
			_native_net.append("%s [turn_echo, measurement+assert, %s]" % [_sc_name, "FAIL" if failures > f8 else "ran"])
			_cell_bucket(_sc_name, "rejected" if (failures > f8) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f8)
			continue
		if str(sc.get("kind", "")) == "ct_net":
			var f3 := failures
			var a3 := _asserted
			_ct_net(data, sc)
			_native_net.append("%s [ct_net, own check, %s, asserted+%d]" % [_sc_name, "FAIL" if failures > f3 else "internal-pass", _asserted - a3])
			_cell_bucket(_sc_name, "rejected" if (failures > f3) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f3)
			continue
		if str(sc.get("kind", "")) == "joey_net":
			var f4 := failures
			var a4 := _asserted
			_joey_net(data, sc)
			_native_net.append("%s [joey_net, own check, %s, asserted+%d]" % [_sc_name, "FAIL" if failures > f4 else "internal-pass", _asserted - a4])
			_cell_bucket(_sc_name, "rejected" if (failures > f4) else "passed")
			_sc_done(_sc_name, _seen.size(), _declared, _t_sc, failures > f4)
			continue
		for typo in ["expects", "acts", "action", "expected", "expect_cans", "feild", "preequips", "scenario"]:
			if sc.has(typo):
				print("  !! UNKNOWN KEY '%s' in scenario '%s' (typo of a real key; it would be ignored)" % [typo, _sc_name])
				guard_failures += 1
				failures += 1
		var fail_before := failures - _uk_fail
		_sc_unmeasured = ""
		_sc_unmeasured_instrument = false
		_auto_answered = 0
		_accuse_pending.clear()
		_decl_consumed_dlg = 0
		_decl_consumed_list = 0
		_credit_log.clear()
		_ans_declared = 0
		_ans_consumed = 0
		_cell_answers_declared = false
		_sc_allow_open = false
		_pre_expect.clear()
		_pre_step.clear()
		_step_moved = 0
		_no_delta_keys.clear()
		_sc_unmeasured_nodelta = false
		var guard_before := guard_failures - _uk_guard
		var _ga_before := guards_absorbed
		var _pg_before: int = _pump_gap_guards
		var _uh_before: int = _unhonoured_guards
		var _ua_before: int = _unasserted_guards
		var _ig_before: int = _instrument_guards
		_ctl_broken_this_cell = false
		_ctl_designed_red = false
		_ctl_designed_events = 0
		if _is_synthetic_question(sc):
			_synthetic_cells.append(_sc_name)
		if bool(sc.get("hook_only", false)):
			_hook_only_cells += 1
		var ran_before := ran
		_sc_ok = false
		_in_control = bool(sc.get("expect_fail", false))
		var _a_before: int = _asserted
		var _g_before: int = guard_failures
		_scenario(data, sc)
		# DECLARE_PICKS VERDICT, once per scenario and only here. A declaration nothing ever asked for is a cell that
		# cannot go red, so it must be reported - but only after the act and every pump have had their chance, or a
		# window that opens later (Legend of Heart's once-per-turn) is named unused before it exists. The pump used to
		# take this verdict per call, which made a correct cell read red (measured 5 Dec, lane report).
		if not _pick_ids.is_empty():
			# HARD FAILURE (parent ruling 2026-12-07): a cell that declares a pick and never gets one has measured
			# something other than what it says - on this path the engine resolves its own choice and no dialog
			# reaches the harness - so it must not be judged at all. A pump gap is a note; a note is not a verdict.
			print("  !! PICK_IDS UNUSED: %d declared pick_ids were never taken by any picker; the cell measured the engine's own choice, not the pick it names" % _pick_ids.size())
			failures += 1
		# BLOCK_SCREEN VERDICT, once per scenario, for the same reason: the pump runs several times and only the end of
		# the act knows whether a prompt ever opened. A declaration that found no window is UNJUDGED - the cell claims
		# the screen was blocked and the instrument never saw it blocked - so it is a PUMP GAP, never a pass.
		if _block_decl and not _block_held:
			_pump_gap(sc, "block_screen declared and no dialog or list window was ever open in front of the answer pass, so nothing was held: the cell's 'screen blocked' claim was not observed")
		if not _declare_picks.is_empty():
			_pump_gap(sc, "%d declared declare_picks were never used (no declare dialog took one)" % _declare_picks.size(), "decl_unused")
		# NO-EXPECTATION GUARD: an act that declares an expect and returns without registering one cannot go red, so
		# it must not pass. This is the flip_then_turn defect (it printed its state and returned): a cell whose right
		# numbers appear in the log with nothing asserting them reads green. The act kind is named so the fixture is
		# obvious, and the scenario is a failure, not a note.
		var _act_kind_g: String = str((sc.get("act", {}) as Dictionary).get("kind", "activate")) if typeof(sc.get("act")) == TYPE_DICTIONARY else "?"
		var _declares_expect: bool = sc.has("expect") or sc.has("expect_can") or sc.has("expect_prompt_options") or sc.has("expect_cancel_offered")
		if _declares_expect and _asserted == _a_before and not _all_blocked_cell:
			# A scenario that already stopped at setup (UNKNOWN CARD, card not in that pile, BOARD NOT LOADED) has been
			# counted once, by the guard that stopped it. Counting it again here named the wrong cause - it read as an
			# act that returned without asserting, when the act never ran. The guard line above is the one that names
			# the cause; this line says there is no verdict and does not add a second failure.
			# The old string is kept verbatim so a lane grepping an old log still finds it.
			if _act_refused or guard_failures > _g_before:
				print("  !! NO EXPECTATION REGISTERED: act kind '%s' - no verdict: the scenario stopped at setup, so this act never ran. The guard line above names the cause; not counted a second time." % _act_kind_g)
			else:
				print("  !! NO EXPECTATION REGISTERED: act kind '%s' declared an expect and returned without checking one, so this cell cannot go red" % _act_kind_g)
				failures += 1
		_in_control = false
		# META_SELFTEST_PATCH_0004
		# The DONE line is the PROGRESS line: it is printed here, before _finish_expect and before the guard accounting,
		# so a cell that turns red by UNASSERTED / LATE / ACT DID NOT ASSERT / an undeclared guard reads "ok" on it and
		# is missing from failed_scenarios. Keep what it decided; the real verdict is == CELL, at the end of the block.
		var _done_failed: bool = failures > fail_before or _cell_over
		_sc_done(_sc_name, _seen.size(), _declared, _t_sc, _done_failed, bool(sc.get("expect_fail", false)), false)
		# A GDScript runtime error (a missing act key, a bad index) does not stop the run: Godot aborts the handler and
		# _run carries on, so the scenario used to report "0 failed" with its act never performed. An aborted handler
		# never reaches a return, so _sc_ok stays false. Aborted is a FAILURE, reported apart from unasserted.
		var aborted_here: bool = not _sc_ok
		if aborted_here:
			_aborted.append(_sc_name)
			print("  !! ABORTED: the handler died before any return (a GDScript error aborted it), so the act may not have run at all - NOT a PASS")
		# A prompt still open when the scenario ends means the resolution stopped waiting for an answer, so whatever
		# came after it in the card's resolution never ran. Only the resolve path had this check (EFFECT STALLED);
		# every other act path could end with a dialog or a list left hanging and still read green.
		# PACK MISMATCH is UNMEASURED, not a card finding: a cell measured on the wrong pack measures a different card.
		if _sc_unmeasured == "" and failures == fail_before:
			var _pw_cell: String = str(sc.get("expect_pack_md5", ""))
			if _pw_cell != "" and _pw_cell != _pack_md5:
				_sc_unmeasured = "pack card_id.bin md5 %s is not the expected %s" % [_pack_md5, _pw_cell]
			elif _pack_want_run != "" and _pack_want_run != _pack_md5:
				_sc_unmeasured = "pack card_id.bin md5 %s is not the run's --pack-md5 %s" % [_pack_md5, _pack_want_run]
			if _sc_unmeasured != "":
				_sc_unmeasured_count += 1
				_unmeasured_cells.append(_sc_name)
				print("  == UNMEASURED '%s': %s. A cell measured on the wrong pack measures a different card, so it is not a card verdict." % [_sc_name, _sc_unmeasured])
		if _cur != null and not bool(sc.get("allow_open_prompt", false)):
			var oc := ""
			var oc_d = _cur.get("dialog_open")
			# msg 22 is the engine's own turn/phase dialog: it is open at the end of almost every cell and says nothing
			# about the card under test. Anything else left open is a resolution that stopped waiting for an answer.
			if oc_d != null and not oc_d.is_empty():
				var oc_msg: int = int(oc_d.get("msg", -1))
				if oc_msg == 22:
					# The ONLY exempted id: the engine's own turn/phase dialog. It is open at the end of almost every
					# cell and says nothing about the card under test. Recorded so the trailer shows every exemption.
					print("  OPEN-PROMPT EXEMPT: msg 22 (engine turn/phase dialog) left open at scenario end")
					_open_exempt.append(_sc_name)
				else:
					oc = "a dialog is still open: " + str(oc_d).substr(0, 120)
			var oc_l = _cur.get("list_open")
			if oc == "" and oc_l != null and not oc_l.is_empty():
				oc = "a list window is still open"
			var oc_u = _cur.get("ui_pending")
			if oc == "" and oc_u != null and not oc_u.is_empty():
				oc = "ui_pending is still set: " + str(oc_u).substr(0, 80)
			if oc != "":
				# UNMEASURED (2026-12-09): the engine asked and nobody answered, so nothing after that point in the cell
				# is evidence. When nothing ELSE in the cell failed, that is a third state - not a pass, not a card
				# finding - recorded with the prompt's own text. When the cell also failed on its own it stays RED and
				# the prompt is printed beside it: a red with an unanswered question behind it is still a red.
				print("  !! PROMPT LEFT OPEN at scenario end in '%s' (%s): the resolution stopped waiting for an answer, so anything after it never ran. Declare allow_open_prompt if the open prompt is the thing under test." % [_sc_name, oc])
				if failures == fail_before:
					_sc_unmeasured = oc
					_sc_unmeasured_count += 1
					_unmeasured_cells.append(_sc_name)
					print("  == UNMEASURED '%s': the engine asked and nobody answered (%s). Nothing after that point is evidence: this cell is not a pass and not a card finding." % [_sc_name, oc])
				else:
					guard_failures += 1
					# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
					_instrument_guards += 1
					failures += 1
		if bool(sc.get("characterization", false)):
			# Characterization: records observed behavior only. Never counted as a pass or a failure, and the trailer says so.
			var cfail := failures - fail_before
			failures = fail_before
			ran = ran_before
			characterized += 1
			print("  CHARACTERIZATION (not a PASS, excluded from the pass total): %s | observed-vs-recorded mismatches=%d" % [str(sc.get("name", "?")), cfail])
			_charge_budget_red()
			continue
		if aborted_here:
			failures += 1
		if _sc_wrong_dialect:
			# A wrong-dialect cell is neither judged nor counted: drop what its checks raised before the control
			# accounting reads them, so it cannot enter controls=, caught=, excluded= or failed=.
			failures = fail_before
		if bool(sc.get("expect_fail", false)) and not _sc_wrong_dialect:
			# Deliberate false-expect control: the scenario PASSES only if at least one check failed.
			var got_fail := failures - fail_before
			var got_guard := guard_failures - guard_before
			var got_check := maxi(0, got_fail - got_guard)
			if sc.has("mutant"):
				_cell_mutant_red[_sc_name] = got_check > 0
			# A control passes only on a failure of its OWN checks. Harness guards (mode mismatch,
			# unanswered dialog, unknown key, nothing asserted) are kept and fail the run: otherwise a
			# broken harness could satisfy the control and the cell would read green.
			failures = fail_before + got_guard
			_expect_fail_ran += 1
			if got_check <= 0:
				# A control that passes cannot detect anything: the behaviour it characterizes has changed and the
				# cell's premise is gone. It is its own RED (broken=), never folded into guards or assertion failures -
				# but it IS a failure event. META_SELFTEST_PATCH_0003: this branch used to bump only `broken`, so a file
				# whose control had silently broken printed broken=1 and still exited 0. A red that never reaches the
				# exit code is a green to every lane that reads rc.
				_broken += 1
				failures += 1
				_ctl_broken_this_cell = true
				print("  !! CONTROL BROKEN (RED, its own verdict - not an assertion failure, not a guard): no check of its own failed, so this control cannot detect a wrong result (guard failures kept: %d)" % got_guard)
			else:
				_excluded += got_check
				# The exclusion above is what makes a false-expect cell a pass: its own failing check is taken back
				# out of `failures`. For a cell that is ALSO role="control" that erasure is wrong in the other
				# direction: the designed red is exactly the red the role exists to show, and with the failures gone
				# `_cell_red` is false, so the role branch below read CONTROL BROKEN and the cell landed in no bucket
				# (census "-1 cell(s)"). Keep the count so the role accounting can see the designed red.
				_ctl_designed_events += got_check
				if _cell_role == "control":
					_ctl_designed_red = true
				print("  CONTROL OK: false expectation failed as intended (%d failed check(s) not counted, %d guard failure(s) kept)" % [got_check, got_guard])
		if _no_dialog and not _no_dialog_consulted:
			printerr("!! UNREAD DECLARATION: 'expect_no_dialog' is set but act kind '%s' never charges a dialog answer, so the declaration was never consulted and proved nothing" % str(sc.get("act", {}).get("kind", "?")))
			guard_failures += 1
			failures += 1
		_finish_expect(sc, _sc_name)
		# Guards are RED by default: a guard means the harness could not prove what the cell claims (mode mismatch, no
		# assert, a late check, an unanswered dialog, a dead handler). A cell that legitimately carries one declares how
		# many with "expect_guards": N and stays green; anything above the declaration fails the run, so the signal is
		# real without rewriting every fixture. A fixture that declares nothing gets no allowance.
		# A PUMP GAP already failed the cell inside _pump_gap, so it is taken out here: counting it again as an
		# undeclared guard made one gap two failure events. The trailer's guards= still counts it.
		var guards_here: int = (guard_failures - guard_before) - (_pump_gap_guards - _pg_before) - (_unhonoured_guards - _uh_before)
		# ROUND 3, FIX 3: an UNASSERTED is not a guard that could not prove a claim, it is a cell with NO claim. It sat
		# in the same bucket, so "expect_guards": 1 on an expect-less cell bought a GREEN with zero assertions - the
		# allowance covered the one thing it must never cover. It is charged here, outside the allowance.
		var _ua_here: int = _unasserted_guards - _ua_before
		var allowed_guards: int = int(sc.get("expect_guards", 0))
		if _ua_here > 0 and _sc_wrong_dialect:
			# A wrong-dialect cell that also carries no expect stays in not_judgeable only: this sweep is the wrong
			# instrument for it, so its missing claim is not yet a finding. Counting it twice made judged_passed go
			# negative (bth_controls_joey: 3 executed, 2 not_judgeable, 1 unasserted -> -1).
			print("  !! UNASSERTED under wrong dialect: not counted in unasserted=, the cell is already not_judgeable")
		elif _ua_here > 0:
			print("  !! UNASSERTED IS NOT ABSORBABLE: %d unasserted cell(s) stand regardless of expect_guards=%d (a cell with no claim has nothing for a guard allowance to cover)" % [_ua_here, allowed_guards])
			# ROUND 7: counted in the no_declared_claim bucket and nowhere else. It is already on the guards line and in the
			# UNASSERTED list; adding it to failures charged one fact twice and made a no-claim cell read as a rejected
			# claim, which is the number a lane uses to decide a card is broken. The run's non-zero exit carries it.
			pass  # counted by _cell_bucket(_sc_name, "no_declared_claim") at the verdict
		var _ig_here: int = _instrument_guards - _ig_before
		var _absorbable: int = maxi(0, guards_here - _ua_here - _ig_here)
		# A declared allowance never reduces guard_failures (that counter is increment-only), so the guards it covers are
		# counted here and printed: a cell that stays green under an allowance must still say how many guards it covered.
		var _absorbed_here: int = mini(_absorbable, allowed_guards)
		var _charged_here: int = _absorbable - _absorbed_here
		guards_absorbed += _absorbed_here
		guards_charged += _charged_here
		if _absorbed_here > 0:
			print("  .. %d guard(s) ABSORBED by expect_guards=%d: this cell is green with %d guard(s) it did not prove (counted as guards_absorbed)" % [_absorbed_here, allowed_guards, _absorbed_here])
		if _charged_here > 0:
			print("  !! UNDECLARED GUARD: %d guard(s) past the declared expect_guards=%d (a guard is a cell that could not prove its claim)" % [_charged_here, allowed_guards])
			failures += _charged_here
		# THE ALLOWANCE FLOOR, verdict half. A guard the instrument raises about ITSELF (an act kind with no handler, a
		# budget blowout, a refused zone read, a stalled effect, a partly blocked claim, an act that never asserted, a setup
		# step that did not apply) is subtracted above and can never be absorbed: an allowance is for the cell's own doubtful
		# guards, not for the tool's own doubt. When it is the ONLY thing wrong the cell is UNMEASURED - the harness knows
		# nothing was measured, and calling that RED would report a card finding the instrument never made.
		if _ig_here > 0:
			print("  !! INSTRUMENT GUARD: %d guard(s) where the HARNESS ITSELF says the thing did not happen; expect_guards cannot cover them (absorbed %d)" % [_ig_here, _absorbed_here])
		if _ig_here > 0 and failures == fail_before and _sc_unmeasured == "":
			_sc_unmeasured = "%d instrument guard(s): the harness itself says the thing did not happen, so there was nothing to measure" % _ig_here
			_sc_unmeasured_instrument = true
			_sc_unmeasured_count += 1
			_unmeasured_cells.append(_sc_name)
			print("  == UNMEASURED '%s': %s. An allowance cannot buy a measurement the instrument never made." % [_sc_name, _sc_unmeasured])
		# NO DELTA, second half. Every claim held, and every one of them already held before the act: the cell asserts
		# the board it set up. That is UNMEASURED unless the fixture declares the value static (allow_static_expect: true,
		# or a list of the keys that are meant to be unchanged) - the declaration is the whole mechanism, so a cell that
		# legitimately asserts something unchanged says so, and everything else stops passing by accident.
		var _ex_n: int = _pre_expect.size()
		# GAP A (2026-12-10): say WHY a cell that looks static is a measurement. A step-level expect whose value
		# changed during the act is a change the cell can point at, and it clears the NO DELTA guard below.
		if _step_moved > 0:
			print("  .. STEP DELTA: %d step-level expect(s) moved during the act, so this cell did produce a change%s" % [_step_moved, ("; the cell-level key(s) that coincide with the opening board are %s and are backed by that measurement" % ", ".join(_no_delta_keys)) if not _no_delta_keys.is_empty() else ""])
		if _ex_n > 0 and _no_delta_keys.size() == _ex_n and _step_moved == 0 and failures == fail_before and _sc_unmeasured == "":
			var _static_decl: Variant = sc.get("allow_static_expect", false)
			var _covered: bool = false
			if _static_decl is bool:
				_covered = bool(_static_decl)
			elif _static_decl is Array:
				_covered = true
				for _dk in _no_delta_keys:
					if not ((_static_decl as Array).has(_dk)):
						_covered = false
			var _mut_twin := str(sc.get("static_expect_mutant", ""))
			var _mut_ok: bool = _mut_twin != "" and bool(_cell_mutant_red.get(_mut_twin, false))
			if _covered and not _mut_ok:
				# NO MUTANT, NO GREEN. The declaration alone is not evidence: the twin it names has to have run in
				# this file, earlier, and its own checks have to have FAILED under the mutation. Missing twin, twin
				# that never ran, twin that passed (a mutation that changed nothing) - all three land here.
				_covered = false
				_sc_unmeasured = "allow_static_expect with no mutation control that went RED before it in this file (%s) - a static expectation is only a measurement when a mutation on the same board turns it red: no mutant, no green" % ("no static_expect_mutant named" if _mut_twin == "" else "twin '%s' did not run red earlier in this file" % _mut_twin)
				_sc_unmeasured_nodelta = true
				_sc_unmeasured_count += 1
				_unmeasured_cells.append(_sc_name)
				print("  == STATIC EXPECT UNWITNESSED '%s': %s." % [_sc_name, _sc_unmeasured])
			elif _covered:
				print("  .. NO DELTA, declared static by the fixture: %d of %d asserted key(s) already held their value before the act (%s); witnessed by mutation control '%s', which went RED on the same board" % [_no_delta_keys.size(), _ex_n, ", ".join(_no_delta_keys), _mut_twin])
			else:
				_sc_unmeasured = "every asserted key already held its expected value before the act (%d of %d: %s) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim" % [_no_delta_keys.size(), _ex_n, ", ".join(_no_delta_keys)]
				_sc_unmeasured_nodelta = true
				_sc_unmeasured_count += 1
				_unmeasured_cells.append(_sc_name)
				print("  == NO DELTA '%s': %s." % [_sc_name, _sc_unmeasured])
		# ONE QUESTION, N PENDING WINDOWS (parent ruling 2026-12-10). _ask_optional_ui appends a queue entry on every
		# caller frame while a question is unanswered, so one clause entry can queue 121 identical windows and each
		# declared answer spends itself on the next copy. Counted by signature and PRINT-ONLY: a second identical
		# question can be legitimate, and only the count tells the two apart.
		var _sig_n: Dictionary = {}
		for _acd in _accuse_pending:
			var _sg: String = str((_acd as Dictionary).get("sig", ""))
			_sig_n[_sg] = int(_sig_n.get(_sg, 0)) + 1
		for _sg in _sig_n.keys():
			if int(_sig_n[_sg]) > 2:
				print("  !! ONE QUESTION, %d PENDING WINDOWS in '%s': %s opened %d times in this cell; the caller re-issues its question while it is unanswered, and each declared answer spends itself on the next copy" % [int(_sig_n[_sg]), _sc_cur, _sg, int(_sig_n[_sg])])
		_resolve_accusations(_cur)
		if _ans_declared > 0 or _ans_consumed > 0:
			# `consumed` counts answers DELIVERED on any route; the verdict is decided by the credited counters below,
			# which _resolve_accusations reads. They disagree whenever a route delivers an answer without crediting it,
			# and the old line showed only the first - which made a live false notice look fixed for hours. Print both.
			print("  ANSWERS kind=%s declared=%d consumed=%d credited_dlg=%d credited_list=%d landed=%s%s" % [_sc_kind, _ans_declared, _ans_consumed, _decl_consumed_dlg, _decl_consumed_list, str(_credit_log.map(func(_r): return "%s->%s" % [_r["key"], _r["sig"]])), "" if _ans_consumed > 0 else "  <<< DECLARED AND NEVER READ"])
		# The flag set by the resolution loop only covers cells that go through it, so the audit reads the SCENARIO: a
		# cell that declares no answers/list_picks/declare_picks/pick_ids anywhere lets the port answer its windows,
		# whatever route it takes. Measured 2026-12-09: the route-local flag never fired on a st_native hand_activate
		# cell that declares dlg_ans only, which is exactly the class the spells-1 lane reported.
		var _ai_declared := false
		if sc.has("answers") or sc.has("list_picks") or sc.has("declare_picks") or sc.has("pick_ids"):
			_ai_declared = true
		var _ai_act: Variant = sc.get("act", null)
		if typeof(_ai_act) == TYPE_DICTIONARY:
			var _ai_ad: Dictionary = _ai_act
			if _ai_ad.has("answers") or _ai_ad.has("list_picks") or _ai_ad.has("declare_picks") or _ai_ad.has("pick_ids"):
				_ai_declared = true
			for _ai_st in (_ai_ad.get("steps", []) if typeof(_ai_ad.get("steps")) == TYPE_ARRAY else []):
				if typeof(_ai_st) == TYPE_DICTIONARY:
					var _ai_sd: Dictionary = _ai_st
					if _ai_sd.has("answers") or _ai_sd.has("list_picks") or _ai_sd.has("declare_picks") or _ai_sd.has("pick_ids") or _ai_sd.has("designate"):
						_ai_declared = true
		if not _ai_declared and _dlg_seen > 0:
			# The audit line: this cell declared no answers/list_picks, so auto_answer was 0 and the port answered every
			# window the card opened. Count-only, changes no verdict: the flip of the default is a corpus-wide decision,
			# and this line is what makes that decision possible instead of blind.
			var _ai_msgs := []
			for _ai_e in _prompt_log:
				if str(_ai_e.get("k", "")) == "dlg":
					_ai_msgs.append(str(_ai_e.get("msg", -1)))
			print("  !! AUTO_ANSWER 0 IMPLICIT in '%s': no answers/list_picks declared, so the port answered %d dialog(s) itself (msg %s). A green here may be the port's choice and not the card's: declare answers/list_picks to own the window. COUNT ONLY, nothing charged." % [_sc_cur, _dlg_seen, ", ".join(_ai_msgs)])
		# ---- COUNT ONLY, NOTHING CHARGED: a cell that declares an answer or a pick and whose run consumed none of
		# it. Only the 394 cells that declare anything can trip this, so the count is cheap to collect. It counts
		# the declaration and prints the act kind and whether the fixture carries a written reason, and it changes
		# no verdict - the refusal comes only after the number has been seen.
		var _uc_act: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
		var _uc_lp: Variant = sc.get("list_picks", _uc_act.get("list_picks", []))
		var _uc_dp: Variant = sc.get("declare_picks", _uc_act.get("declare_picks", []))
		var _uc_picks: int = (0 if typeof(_uc_lp) != TYPE_ARRAY else (_uc_lp as Array).size()) + (0 if typeof(_uc_dp) != TYPE_ARRAY else (_uc_dp as Array).size())
		# `_ans_consumed` is NOT the signal: it counts a supplied answer the pump popped even when no window ever
		# opened (measured: a special_summon cell with answers [1] and no prompt read consumed=1, credited=0/0). The
		# credited counters are the ones that mean a window was decided by the declaration.
		if (_ans_declared + _uc_picks) > 0 and (_decl_consumed_dlg + _decl_consumed_list) == 0:
			_unconsumed_decl_cells.append(_sc_name)
			print("  == UNCONSUMED DECLARATION (COUNT ONLY, nothing charged): act=%s declared_answers=%d declared_picks=%d reason=%s" % [_sc_kind, _ans_declared, _uc_picks, "yes" if str(sc.get("allow_unconsumed", "")).strip_edges() != "" else "no"])
	# THE CELL'S VERDICT, after every counter has had its say. This is the line to quote: it is computed from the
		# final counters, so a cell that _finish_expect or the guard accounting turned red cannot read green here, and
		# failed_scenarios below counts it.
		_charge_budget_red()
		var _cell_red: bool = failures > fail_before
		if _cell_red and not _done_failed:
			_sc_failed += 1
		if _cell_red and _cell_record_reason != "":
			_record_fail_events += failures - fail_before
		# (the unasserted/rejected overlap no longer exists: buckets are exclusive per cell)
		if _sc_wrong_dialect:
			_cell_bucket(_sc_name, "not_judgeable")
		elif _cell_record_reason != "":
			# RECORD, never GREEN. A record-only cell has no claim to pass, so the verdict says what it is; the failure
			# events it did raise stay on the same line and in failed=, and record_red counts how many cells did that.
			_cell_bucket(_sc_name, "record")
			_record_cells[_sc_name] = _cell_record_reason
			if _cell_red:
				_sc_record_red += 1
		elif _ua_here > 0:
			_cell_bucket(_sc_name, "no_declared_claim")
		elif _ctl_broken_this_cell:
			_cell_bucket(_sc_name, "controls_broken")
		elif _cell_role == "control" and (_cell_red or _ctl_designed_red):
			_cell_bucket(_sc_name, "control")
			# Only events still in `failures` are subtracted at the exit code; a designed red is already out of it.
			_role_control_fail_events += failures - fail_before
			_sc_role_control += 1
			_role_controls[_sc_name] = true
		elif _cell_role == "control":
			_cell_bucket(_sc_name, "controls_broken")
			_sc_role_control_broken += 1
		elif _sc_unmeasured != "":
			_cell_bucket(_sc_name, "unmeasured")
		elif _cell_red:
			_cell_bucket(_sc_name, "rejected")
		elif _cell_weak_reason != "":
			_cell_bucket(_sc_name, "weak_claim")
			_sc_weak += 1
			_weak_cells[_sc_name] = _cell_weak_reason
		else:
			_cell_bucket(_sc_name, "passed")
		var _cell_verdict: String = "GREEN"
		if _sc_wrong_dialect:
			_cell_verdict = "NOT JUDGEABLE (wrong dialect for this sweep)"
		elif _cell_record_reason != "":
			_cell_verdict = "RECORD (record-only: %s - never a pass, never a card finding%s)" % [_cell_record_reason, ("; %d failure event(s) inside it" % (failures - fail_before)) if _cell_red else ""]
		elif _ctl_broken_this_cell:
			# The mirror of the bug above: a broken control bumps `failures`, so it IS red here, and the control
			# branch below printed CONTROL on the CELL line while the diagnostic above said CONTROL BROKEN and the
			# bucket said controls_broken. The verdict line now agrees with both.
			_cell_verdict = "CONTROL BROKEN (a control that PASSES proves nothing: the claim it was built to falsify is passing for a reason the control cannot see)"
		elif _cell_role == "control" and (_cell_red or _ctl_designed_red):
			_cell_verdict = "CONTROL (goes RED as designed: this cell exists to prove the claim beside it can fail - %d failure event(s), not a card finding)" % ((failures - fail_before) + _ctl_designed_events)
		elif _cell_role == "control":
			_cell_verdict = "CONTROL BROKEN (a control that PASSES proves nothing: the claim it was built to falsify is passing for a reason the control cannot see)"
		elif _cell_weak_reason != "" and not _cell_red:
			_cell_verdict = "WEAK (asserted, but its own declaration says the claim cannot catch a defect: %s - not a pass, not a card finding)" % _cell_weak_reason
		elif _sc_unmeasured != "":
			_cell_verdict = ("UNMEASURED (%s - not a pass, not a card finding)" % _sc_unmeasured) if (_sc_unmeasured_instrument or _sc_unmeasured_nodelta) else ("UNMEASURED (the engine asked and nobody answered: %s - not a pass, not a card finding)" % _sc_unmeasured)
		elif _ua_here > 0:
			_cell_verdict = "NO_DECLARED_CLAIM (no claim declared: neither a pass nor a card finding)"
		elif _cell_red:
			_cell_verdict = "RED"
		_verdict_names[_sc_name] = true
		# controls_broken is counted by _cell_bucket at the verdict below
		# CLAIM NEVER RAN, on the verdict line itself: a cell whose every failure event was a harness guard measured
		# nothing - the guard stopped it before its own claim could be judged. Until now that was visible only in the
		# guard line above, one place away from where the verdict is read.
		var _own_fail_events: int = (failures - fail_before) - (guard_failures - guard_before)
		var _claim_field: String = ""
		if _cell_red and _own_fail_events <= 0 and (guard_failures - guard_before) > 0:
			_claim_field = " claim=never_ran"
		print("== CELL '%s' %s (failure_events+%d guards+%d guards_absorbed+%d asserted+%d setup_clears+%d%s)" % [_sc_name, _cell_verdict, failures - fail_before, guard_failures - guard_before, guards_absorbed - _ga_before, _asserted - _a_before, _setup_clears_here, _claim_field])
	# A run that executed nothing, or asserted nothing, must not read as green (an unknown top-level key, a wrong
	# --only filter or an expect-less sweep file all used to print "0 failed" and exit 0). Strict fails them;
	# --lenient keeps them runnable as observation-only reports.
	if ran == 0 and characterized == 0:
		print("  !! NOTHING RAN: 0 scenarios executed (wrong top-level key, wrong --only, or empty file)")
		guard_failures += 1
		if _strict:
			failures += 1
	elif _asserted == 0 and _controls == 0 and ran > 0 and _wrong_dialect.size() + _sc_unasserted_cells < ran:
		if _sc_record >= ran:
			# Every executed cell is record-only by its own marker, so there was nothing to assert: that is the
			# record-only family doing its job, not a file whose assertions went missing. Charging the guard here
			# made an all-record file exit 1 while the trailer said record=N record_red=0 - a red with no finding.
			print("  .. NO ASSERTIONS BY DESIGN: all %d executed cell(s) are record-only, so there was nothing to assert (not a NOTHING-ASSERTED failure)" % ran)
		else:
			print("  !! NOTHING ASSERTED: %d scenario(s) executed but not one expect/expect_can was checked" % ran)
			guard_failures += 1
			if _strict:
				failures += 1
	var _not_run: Array[String] = []
	for _n in _declared_names:
		if not (_n in _seen):
			_not_run.append(_n)
	# "failed" in these two lines is the number of FAILURE EVENTS, not of failed scenarios: one cell can raise several
	# (an expect, an undeclared guard, a late check). Read as a scenario count it invented "7 scenarios, 7 failed" out
	# of six ok cells and one red. Both numbers are printed now, and the old phrase is kept so a grep still matches.
	print("== CHUNK declared=%d executed=%d failure_events=%d failed_scenarios=%d not_run=%d%s" % [_declared, ran, failures, _sc_failed, _not_run.size(), ("" if _not_run.is_empty() else " " + str(_not_run))])
	print("== FILE END path=%s declared=%d executed=%d failed_scenarios=%d unmeasured=%d guards=%d" % [path, _declared, ran, _sc_failed, _sc_unmeasured_count, guard_failures])
	print("== %d scenarios, %d failed (failure_events=%d, failed_scenarios=%d: one cell can raise several events)" % [ran, _sc_failed, failures, _sc_failed])
	# THE FOUR BUCKETS, counted rather than added up from prose. executed = judged_passed + judged_rejected +
	# not_judgeable + unasserted, and the last two are listed by cell so a lane never has to diff two runs to find
	# them. unasserted is a cell that executed and made no claim: not a rejected claim (that number tells a lane a
	# card is broken) and not not_judgeable (a no-expect cell is broken under every instrument).
	# One bucket per cell: not_judgeable > no_declared_claim > rejected > passed. _sc_unasserted_red is the overlap that was
	# also counted in _sc_failed, subtracted so the four buckets always add up to executed.
	# no_verdict is deliberately NOT a bucket here: a cell can finish without printing a CELL line and still be green
	# (cn4's 'cn_coh' prints only DONE), so counting "executed minus verdict lines" turned an ordinary green file into a
	# false red. Until there is a per-cell signal that distinguishes "finished green without a CELL line" from "never
	# reached a verdict", a cell that lands nowhere is caught by the mismatch line below, which names the count.
	var _census_rejected: int = _sc_rejected
	# UNMEASURED is a bucket too (the third state): it was counted in _cell_bucket and left out of this sum, so a
	# run with one UNMEASURED cell printed CENSUS MISMATCH "1 cell landed in no bucket" - a counter that does not add up
	# is the defect this whole lane is about, so it is in the sum.
	var _census_sum: int = _sc_passed + _census_rejected + _wrong_dialect.size() + _sc_unasserted_cells + _sc_ctl_broken + _sc_record + _sc_weak + _sc_role_control + _sc_role_control_broken + _sc_unmeasured_count
	var _unbucketed: Array[String] = []
	for _bn in _seen:
		if not _cell_buckets.has(_bn):
			_unbucketed.append("%s[kind=%s]" % [_bn, str(_cell_kinds.get(_bn, "?"))])
	var _cov_bad: int = 0
	for _cn in _seen:
		var _cv = _cov_by_cell.get(_cn, 0)
		if typeof(_cv) != TYPE_ARRAY:
			continue
		var _cd: int = int(_cv[0])
		var _ce: int = int(_cv[1])
		# NAME THE CLAIM, NOT JUST THE COUNT. The declared side knows its keys; the asserted side now records the
		# keys it compared. Normalised to the key after the last "expect." so a top-level key and the same key
		# inside a step list compare equal.
		var _never: Array[String] = []
		var _extra: Array[String] = []
		if _cd != _ce:
			var _declared_keys: Dictionary = {}
			for _f in (_cov_forms_by_cell.get(_cn, []) as Array):
				var _fs: String = str(_f)
				var _i1: int = _fs.rfind("expect.")
				var _i2: int = _fs.rfind("expect_can")
				var _cut: int = maxi(_i1 + 7 if _i1 >= 0 else -1, _i2 + 10 if _i2 >= 0 else -1)
				_declared_keys[_fs.substr(_cut) if _cut > 0 else _fs] = int(_declared_keys.get(_fs.substr(_cut) if _cut > 0 else _fs, 0)) + 1
			var _seen_keys: Dictionary = _cov_seen_by_cell.get(_cn, {})
			for _k in _declared_keys.keys():
				var _dn: int = int(_declared_keys[_k]) - int(_seen_keys.get(_k, 0))
				for _r in maxi(_dn, 0):
					_never.append(str(_k))
			for _k2 in _seen_keys.keys():
				var _ex: int = int(_seen_keys[_k2]) - int(_declared_keys.get(_k2, 0))
				for _r2 in maxi(_ex, 0):
					_extra.append(str(_k2))
		var _never_s: String = (", ".join(_never) if not _never.is_empty() else "-")
		var _extra_s: String = (", ".join(_extra) if not _extra.is_empty() else "-")
		if _cd != _ce and _cd > _ce and bool(_cov_control_by_cell.get(_cn, false)):
			# A CONTROL THAT STOPPED EARLY IS NOT A COVERAGE HOLE. Counted on its own line so the total still means
			# what it says: a mismatched cell is one whose coverage cannot be read.
			_cov_ctl_early += 1
			print("== COVERAGE CONTROL STOPPED EARLY: '%s' reached %d of its %d declared claim(s); a must-fail control stops at its first failure, which is what it is for" % [_cn, _ce, _cd])
			continue
		if _cd != _ce:
			_cov_bad += 1
			if _cd - _ce < 0:
				# NOT A MEASUREMENT. More claim assertions ran than the declared counter knows about, which means
				# _count_declared is missing a key this cell uses. Naming it as a count disagreement keeps it from
				# reading as a verdict on the card.
				print("  !! COVERAGE DECLARED UNDERCOUNTED: '%s' asserts %d more claim(s) than its %d declared key(s) count - asserted but never declared: %s; the declared counter is missing a key, so this cell's coverage cannot be read" % [_cn, _ce - _cd, _cd, _extra_s])

			else:
				print("== COVERAGE '%s' declared=%d evaluated=%d NEVER RAN %d of %d claim(s); CLAIMS THAT NEVER RAN: %s" % [_cn, _cd, _ce, _cd - _ce, _cd, _never_s])
	print("== COVERAGE TOTAL cells=%d mismatched=%d controls_stopped_early=%d (print-only: a claim the instrument never evaluated; a control that stopped early is not one)" % [_seen.size(), _cov_bad, _cov_ctl_early])
	# THE THREE STATES, counted, so a wave of new unasserted cells is attributed rather than read as a regression:
	# 1 declared-and-evaluated, 2 own-check recorded, 3 neither. A cell is in exactly one.
	var _st1 := 0
	var _st2 := 0
	var _st3 := 0
	for _sn in _seen:
		var _sv = _cov_by_cell.get(_sn, 0)
		var _sd: int = int(_sv[0]) if typeof(_sv) == TYPE_ARRAY else (int(_sv) if typeof(_sv) == TYPE_INT else 0)
		if _sd > 0:
			_st1 += 1
			continue
		var _has_own := false
		for _oc in _own_checks:
			if str(_oc).begins_with(_sn + " "):
				_has_own = true
				break
		if not _has_own:
			for _nn in _native_net:
				if str(_nn).begins_with(_sn + " "):
					_has_own = true
					break
		if _has_own:
			_st2 += 1
		else:
			_st3 += 1
	print("== STATES declared_and_evaluated=%d own_check_recorded=%d neither=%d record_only=%d (own_check is NOT evidence: the core_net check cannot fail, measured 2026-12-06)" % [_st1, _st2, _st3, _record_cells.size()])
	print("== BUCKETS executed=%d bucketed=%d double=%d%s" % [ran, _cell_buckets.size(), _double_bucket, ("" if _unbucketed.is_empty() else " unbucketed=" + ", ".join(_unbucketed))])
	print("== CENSUS executed=%d judged_passed=%d judged_rejected=%d not_judgeable=%d no_declared_claim=%d record=%d record_red=%d controls_broken=%d weak=%d role_control=%d role_control_broken=%d unmeasured=%d" % [ran, _sc_passed, _census_rejected, _wrong_dialect.size(), _sc_unasserted_cells, _sc_record, _sc_record_red, _sc_ctl_broken, _sc_weak, _sc_role_control, _sc_role_control_broken, _sc_unmeasured_count])
	if _census_sum != ran:
		# The four buckets are counted, not derived, so they can disagree with executed - and that disagreement is the
		# finding: a cell that executed and reached no verdict at all (core_resp), or one whose failure was charged to a
		# counter the buckets do not read. Never paper over it by adjusting judged_passed.
		var _missing: Array[String] = []
		for _mn in _seen:
			if not _verdict_names.has(_mn):
				_missing.append("%s[kind=%s]" % [_mn, str(_cell_kinds.get(_mn, "?"))])
		print("  !! CENSUS MISMATCH: buckets sum to %d but executed=%d - %d cell(s) landed in no bucket. Cells that never reached the CELL verdict block: %s" % [_census_sum, ran, ran - _census_sum, (", ".join(_missing) if not _missing.is_empty() else "none named - a failure was charged outside these counters")])
	if not _wrong_dialect.is_empty():
		print("== NOT JUDGEABLE IN THIS SWEEP (wrong dialect: neither a pass nor a card finding - run these with --game=joey): %d cells :: %s" % [_wrong_dialect.size(), ", ".join(_wrong_dialect)])
	_godot_guard_postflight()
	print("== SPEED TOTAL cells=%d proc_boot=%dms create=%dms start=%dms apply=%dms setup_idle=%dms act=%dms total=%dms%s" % [int(_sp_tot["cells"]), _t_proc, int(_sp_tot["create"]), int(_sp_tot["start"]), int(_sp_tot["apply"]), int(_sp_tot["setup"]), int(_sp_tot["act"]), int(_sp_tot["total"]), (" | timing=CONTENDED" if _timing_contended else "")])
	print("== CELL BUDGET over_budget=%d idle_calls=%d idle_frames=%d" % [_cells_over, _idle_calls, _idle_frames])
	if _sc_unmeasured_count > 0:
		print("== UNMEASURED (not a pass, not a card finding; the per-cell line names the reason - an unanswered prompt, the instrument, the pack, or no delta): %d cell(s): %s" % [_sc_unmeasured_count, ", ".join(_unmeasured_cells)])
	print("== HARNESS md5=%s lines=%d elapsed=%.1fs%s (the instrument that produced this trailer; elapsed is wall time since process start, so a lane can size its budget instead of reading rc=124 as a hang)" % [_self_md5, _self_lines, Time.get_ticks_msec() / 1000.0, (" CONTENDED" if _timing_contended else "")])
	# A file whose cell certifies a HOOK rather than a card prints its scope at the TOP of the trailer. A limitation
	# that lives only in a comment or a fixture note gets cited as the real proof by the next person in a hurry.
	if _hook_only_cells > 0:
		print("== HOOK-ONLY %d cell(s): the flag/state these cells assert was written by the FIXTURE, not by a card. This certifies the hook, not the card." % _hook_only_cells)
	# Same reason as HOOK-ONLY: a limitation that lives only in a fixture note gets cited as card proof by the next
	# person in a hurry. These cells answered a question the fixture supplied; that is a claim about the client's
	# handling of an answer, never about the card asking.
	if not _synthetic_cells.is_empty():
		var _syn_shown: Array = _synthetic_cells.slice(0, 20)
		print("== SYNTHETIC QUESTION %d cell(s): the ANSWER came from the fixture (prompt_pick / prompt_picks / pile_picks / net_picks), so these prove what the client does with an answer and cannot prove the card asks: %s%s" % [_synthetic_cells.size(), ", ".join(_syn_shown), "" if _synthetic_cells.size() <= 20 else " (+%d more)" % (_synthetic_cells.size() - 20)])
	# PACK AND HARNESS IDENTITY, read from the files this run actually parsed. Godot's HashingContext has no MD5,
	# so the run prints a SHA-256 prefix and the manifests keep md5 as the human-facing id: the point is that a
	# report can be checked against the bytes that were loaded, not which hash family is used.
	for _pk in ["res://assets/cards/extra_cards.json"]:
		var _rows := -1
		var _bytes := -1
		var _sha := "MISSING"
		if FileAccess.file_exists(_pk):
			var _f := FileAccess.open(_pk, FileAccess.READ)
			if _f != null:
				var _buf := _f.get_buffer(_f.get_length())
				_bytes = _buf.size()
				var _hc := HashingContext.new()
				_hc.start(HashingContext.HASH_SHA256)
				_hc.update(_buf)
				_sha = _hc.finish().hex_encode().substr(0, 16)
				var _j = JSON.parse_string(_buf.get_string_from_utf8())
				if typeof(_j) == TYPE_DICTIONARY and (_j as Dictionary).has("cards"):
					var _c = (_j as Dictionary)["cards"]
					_rows = (_c as Array).size() if typeof(_c) == TYPE_ARRAY else (_c as Dictionary).size()
		print("== PACK %s rows=%d bytes=%d sha256=%s" % [_pk, _rows, _bytes, _sha])
	var _hsha := "MISSING"
	var _hlines := -1
	var _hsp := _self_path()
	if _hsp != "":
		var _hf := FileAccess.open(_hsp, FileAccess.READ)
		if _hf != null:
			var _hb := _hf.get_buffer(_hf.get_length())
			_hlines = _hb.get_string_from_utf8().count("\n")
			var _h2 := HashingContext.new()
			_h2.start(HashingContext.HASH_SHA256)
			_h2.update(_hb)
			_hsha = _h2.finish().hex_encode().substr(0, 16)
	print("== HARNESS sha256=%s lines=%d" % [_hsha, _hlines])
	# A lane that can see the list does not spend a run discovering an absence. "activate" is the DEFAULT kind and is
	# itself a kind: two cells were caught by the unknown-act-kind rule before it was added here.
	print("== ACT_KINDS n=%d default=activate :: %s" % [ACT_KINDS.size(), ", ".join(ACT_KINDS)])
	var _pf_suffix := ""
	if _pf_n > 0 or not _pf_skip_pairs.is_empty():
		_pf_suffix = " | pf_rejects=%d pf_reject_pairs=%d pf_reject_names=%d" % [_pf_n, _pf_skip_pairs.size(), _pf_skip_names.size()]
	var _turn_suffix := ""
	if _turn_no_tp_executed > 0 or _pf24_turn_no_tp_steps > 0:
		_turn_suffix = " | turn_no_tp=%d pf24_turn_no_tp=%d pf24_cells=%d" % [_turn_no_tp_executed, _pf24_turn_no_tp_steps, _pf24_turn_no_tp_cells.size()]
	print("== TRAILER display=%s headless_prompt_cells=%d executed=%d asserted=%d unasserted=%d late=%d aborted=%d open_prompt_exempt=%d | control=%s controls=%d caught=%d holes=%d | native_net_cells=%d | record=%d record_red=%d | stalled=%d | failed=%d guards=%d guards_absorbed=%d guards_charged=%d auto_answered=%d partial_blocked=%d | excluded=%d expect_fail_ran=%d broken=%d | handcount_warn=%d deckcount_warn=%d events_warn=%d | blocked_by_engine=%d | not_measurable=%d | not_judgeable=%d" % [DisplayServer.get_name(), _headless_prompt_cells.size(), ran, _asserted, _unasserted.size(), _late_checks, _aborted.size(), _open_exempt.size(), "on" if _control else "off", _controls, _control_caught, _control_holes, _native_net.size(), _sc_record, _sc_record_red, _stalled_cells.size(), failures, guard_failures, guards_absorbed, guards_charged, _auto_answered_total, _partial_blocked.size(), _excluded, _expect_fail_ran, _broken, _handcount_warns, _deckcount_warns, _events_warns, blocked_by_engine, not_measurable, _wrong_dialect.size()] + (" | pf21_warn=%d pf21_cells=%d" % [_pf21_warn_keys, _pf21_warn_pairs.size()]) + (" | dialog_injected=%d (SYNTHETIC, not engine-opened)" % dialog_injected) + (" | scripted_windows=%d" % _scripted_windows) + (" | preflight_skipped=%d file(s)" % _pf_skips.size()) + _pf_suffix + _turn_suffix + (" | unconsumed_decl=%d" % _unconsumed_decl_cells.size()) + (" | decl_unused=%d" % _decl_unused_total) + (" | pump_at_end=%d" % _pump_at_end_total) + (" | weak=%d" % _sc_weak) + (" | role_control=%d role_control_broken=%d" % [_sc_role_control, _sc_role_control_broken]) + (" | timing=CONTENDED" if _timing_contended else ""))
	if not _auto_answered_cells.is_empty():
		print("== AUTO-ANSWERED PROMPTS cells=%d prompts=%d: a prompt opened and the ENGINE answered it, so the choice these cells measure is not a player's: %s" % [_auto_answered_cells.size(), _auto_answered_total, ", ".join(_auto_answered_cells)])
	if not _headless_prompt_cells.is_empty():
		print("== HEADLESS PROMPT CELLS %d: a headless run cannot certify a cell that depends on a player choice (the effect takes its automatic option and the claim is measured on a board no player chose). Run these under xvfb-run, or drop them from the headless part." % _headless_prompt_cells.size())
		for _hc in _headless_prompt_cells:
			print("== headless prompt cell: %s" % str(_hc))
	print("== BLOCKED-BY-ENGINE capabilities=%s keys=%d" % [str(_blocked_caps) if not _blocked_caps.is_empty() else "none", _blocked_keys.size()])
	print("== MODE %s | unknown_keys=%d own_checks=%d" % ["strict" if _strict else "lenient (--lenient)", _bad_keys.size(), _own_checks.size()])
	for oc in _own_checks:
		print("== OWN-CHECK (not unified): ", oc)
	for nn in _native_net:
		print("== NATIVE-NET (own verdict path, no control; own-check assertions count in the trailer's asserted=): ", nn)
	for st in _stalled_cells:
		print("== STALLED (VOID: a prompt opened during resolution and nothing answered it - neither pass nor defect, counted as a guard failure): ", st)
	for pg in _pump_gaps:
		print("== PUMP GAP (declared choice not exercised, NOT a PASS under --strict): ", pg)
	for un in _unasserted:
		print("== UNASSERTED (executed, NOT a PASS): ", un)
	if not _refused_cells.is_empty():
		print("== REFUSED cells=%d (a third outcome: neither pass nor fail, nothing charged; reasons above)" % _refused_cells.size())
	var _rec_names: Array = _record_cells.keys()
	_rec_names.sort()
	for _rn in _rec_names:
		print("== RECORD (record-only, NOT a PASS): %s :: %s" % [str(_rn), str(_record_cells[_rn])])
	var _judged_fail_events: int = failures - _record_fail_events - _role_control_fail_events
	var _exit_code: int = 1 if ((failures - _role_control_fail_events) > 0 or _sc_unasserted_cells > 0 or _sc_ctl_broken > 0 or (_strict and not _headless_prompt_cells.is_empty())) else 0
	# A refusal is neither a defect nor a pass. It makes the exit non-zero only under the flag, which is the only way
	# _refused_cells can be non-empty, so a lane cannot read a refused cell as a clean run.
	if not _refused_cells.is_empty():
		_exit_code = 1
	# WHY THE EXIT IS NON-ZERO, in one line, next to the RECORD list. A record-only cell that raised events keeps the
	# non-zero exit (that is real information), but a lane reading the tail must be able to tell a card finding from an
	# unclaimed observation without re-reading the whole log. record_red counts CELLS; the claim counts are failure EVENTS.
	# A headless prompt cell that is itself record-only is not a second reason for the exit: it is the same cell. Only a
	# prompt cell that is NOT record-only makes "record-only cells only" untrue.
	var _prompt_nonrecord: int = 0
	for _hc2 in _headless_prompt_cells:
		if not _record_cells.has(String(_hc2)):
			_prompt_nonrecord += 1
	if _exit_code != 0:
		if not _refused_cells.is_empty():
			print("== EXIT NONZERO FROM REFUSED CELLS: refused=%d, judged claims failed=%d (a refusal is neither pass nor fail)" % [_refused_cells.size(), _judged_fail_events])
		if _judged_fail_events == 0 and _sc_record_red > 0 and _sc_unasserted_cells == 0 and _sc_ctl_broken == 0 and _prompt_nonrecord == 0:
			print("== EXIT NONZERO FROM RECORD-ONLY CELLS ONLY: record_red=%d, judged claims failed=0" % _sc_record_red)
		elif _judged_fail_events > 0:
			print("== EXIT NONZERO FROM JUDGED CLAIMS: judged claims failed=%d, record_red=%d" % [_judged_fail_events, _sc_record_red])
		else:
			print("== EXIT NONZERO FROM OTHER BUCKETS: judged claims failed=0 record_red=%d unasserted=%d controls_broken=%d prompt_cells_not_record_only=%d" % [_sc_record_red, _sc_unasserted_cells, _sc_ctl_broken, _prompt_nonrecord])
	for ab in _aborted:
		print("== ABORTED (handler died mid-way, NOT a PASS, counted in failed): ", ab)
	if characterized > 0:
		print("== %d characterization scenario(s) NOT counted above (observation only, not PASS)" % characterized)
	# Clear the engine's prompt hook before quitting (same reason as the quit(2) path above): a Callable that
	# outlives the harness makes the process abort (rc=134, "corrupted size vs. prev_size in fastbins") or hang
	# after a clean trailer (rc=124). Those exits void the run, so this line must survive every merge.
	CustomDuelOps.net_test_hook = Callable()
	# THE LAST LINE OF EVERY LOG IS THE EXIT CODE THIS RUN INTENDS. A trailer is what a sweep reads, so it must keep
	# printing (refusing to print deletes the evidence); but a trailer alone cannot tell a clean run from a clean run
	# that was then killed, and rc=124 after a clean trailer is exactly that shape. With this line a runner compares
	# two facts it already has - the last line and rc - and a disagreement is VOID by rule, not by judgement. A timeout
	# never becomes a bucket: a timeout is not a cell state, it is the absence of an ending.
	# THE PRE-FLIGHT REJECTIONS GET THEIR OWN EXIT REASON. A cell the pre-flight refused is not missing (it is
	# counted apart, see the CELLS line) and it is not a judged claim failure, so before this line a run whose
	# cells were all refused by the pre-flight could read like a run with nothing wrong in it. It charges and it
	# names itself, so a reader never has to infer it from the skip lines.
	if not _pf_rejects.is_empty():
		_exit_code = 1
		print("== EXIT NONZERO FROM PRE-FLIGHT REJECTIONS: pf_rejects=%d distinct_cells=%d - a cell whose declaration cannot load was never run, and that is not a pass" % [_pf_rejects.size(), _pf_skip_names.size()])
	# A RUN THAT EXECUTES FEWER CELLS THAN IT DECLARED IS NOT A PASS. This charge covers the 37-of-40 case, not
	# the zero case: a run in which nothing at all executed already exits 2 long before this block, so a run that
	# reaches here has executed something and is being charged for the rest. Applied after every other exit rule so
	# nothing downstream can zero it back out. A cell is only "missing" if the run neither executed it nor
	# filtered it out on purpose (--only) nor had it refused by the pre-flight; those three are counted apart.
	var _missing_cells: Array[String] = []
	for _dn in _declared_names:
		if _seen.has(_dn) or _filter_skipped.has(_dn) or _pf_skip_names.has(_dn) or _pf_skip_pairs.has("%s :: %s" % [path.get_file(), _dn]):
			continue
		_missing_cells.append(_dn)
	print("== CELLS declared=%d executed=%d filter_skipped=%d rejected=%d missing=%d" % [_declared, _seen.size(), _filter_skipped.size(), _pf_skip_names.size(), _missing_cells.size()])
	if not _missing_cells.is_empty():
		_exit_code = 1
		print("== EXIT NONZERO FROM CELLS NOT EXECUTED: missing=%d of declared=%d (executed=%d, filter_skipped=%d): %s" % [_missing_cells.size(), _declared, _seen.size(), _filter_skipped.size(), ", ".join(_missing_cells)])
	# EXIT 4: NO FAILURES, BUT SOMETHING WAS NOT MEASURED. (4, not 3: 3 is the process-guard refusal and has
	# meant that since it landed, so putting UNMEASURED on 3 would give one number two meanings.) 0 means every cell passed, 1 means at least one cell failed,
	# 3 means no failures and at least one cell was UNMEASURED. The distinct code is deliberate: if UNMEASURED returned 1,
	# a lane greping for red would see a red that is not a card finding and learn to ignore the exit code. rc=1 keeps
	# meaning exactly one thing, and rc=0 now means what it never meant before: everything asserted was actually measured.
	if _exit_code == 0 and _sc_unmeasured_count > 0:
		_exit_code = 4
		print("== EXIT 4 NOT MEASURED: failures=0 unmeasured=%d of executed=%d - nothing to fix in the card, something to fix in the cell: %s" % [_sc_unmeasured_count, ran, ", ".join(_unmeasured_cells)])
	# THE NUMBER AND ITS MEANING ON THE SAME LINE, so nobody has to consult a table to read the tail of a log.
	var _exit_meaning: String = {0: "every cell that ran was measured and passed", 1: "a judged claim failed, or a declared cell did not run, or a cell was refused", 3: "the process guard refused to start: another Godot was alive", 4: "no failures, and at least one cell was UNMEASURED"}.get(_exit_code, "see the EXIT line above")
	print("== EXIT code=%d (%s)" % [_exit_code, _exit_meaning])
	get_tree().quit(_exit_code)


func _index_names() -> void:
	var f: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cards/extra_cards.json"))
	for c: Dictionary in f.get("cards", []):
		_cards_by_name[str(c["names"]["eng"]).to_lower()] = int(c["internal_id"])


func _id(v: Variant) -> int:
	if v is float or v is int:
		return int(v)
	var s := str(v)
	if s.is_valid_int():
		return s.to_int()
	var k := s.to_lower()
	if _cards_by_name.has(k):
		return _cards_by_name[k]
	push_error("unknown card name: " + s)
	return -1


func _ids(list: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for v in list:
		out.append(_id(v))
	return out


func _filler() -> PackedInt32Array:
	# 40 filler Traps (Bottomless Trap Hole, Compulsory Evacuation Device): never a monster, so deck-search conditions are not satisfied by accident.
	var out := PackedInt32Array()
	for i in 40:
		out.append(2521 + (i % 2))
	return out


func _scenario(data: String, sc: Dictionary) -> void:
	ran += 1
	var name := str(sc.get("name", sc.get("card", "?")))
	# Las preguntas opcionales (ask_optional) NO se encolan con DisplayServer headless: el efecto ejecuta la
	# opcion automatica y el escenario "pasa" probando otra cosa. Un escenario que depende de una pregunta
	# tiene que fallar aqui, con su nombre, en vez de pasar en silencio.
	var sc_act_p: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	var sc_needs_prompt: bool = bool(sc.get("needs_prompt", false)) or sc_act_p.has("answers") or sc_act_p.has("expect_text") or sc_act_p.has("dlg_ans")
	# A HEADLESS RUN CANNOT CERTIFY A CELL THAT DEPENDS ON A PLAYER CHOICE. Optional and custom prompts are not queued
	# headless (the refusal below, and the "no screen" branches in custom_duel_ops.gd), so the effect takes its
	# automatic option and the cell's claim describes a board no player chose. sc_needs_prompt above only covers the
	# keys written INSIDE act; these are the top-level ones that also make a cell prompt-shaped.
	var sc_prompt_shaped: bool = sc_needs_prompt or sc.has("answers") or sc.has("list_picks") or sc.has("prompt_pick") or sc.has("prompt_picks") or sc.has("prompt_pick_any") or sc.has("confirm_answers") or sc.has("dlg_ans") or sc.has("expect_prompt_options") or sc.has("expect_cancel_offered") or sc.has("forbid_prompt_options")
	if sc_prompt_shaped and DisplayServer.get_name() == "headless" and not _headless_prompt_cells.has(name):
		_headless_prompt_cells.append(name)
	if sc_needs_prompt and DisplayServer.get_name() == "headless":
		print("=== %s" % name)
		print("  !! this scenario needs a prompt, but the display server is headless and optional prompts are never")
		guard_failures += 1
		print("  !! queued headless (the automatic option runs instead). Run it under: xvfb-run -a <godot> ...")
		failures += 1
		_sc_ok = true
		return
	if bool(sc.get("carddb", false)) and get_tree().root.get_node_or_null("CardDB") == null:
		# Stub minimo de CardDB para escenarios que comprueban TEXTO con el nombre de una carta: sin el,
		# display_name() devuelve "" en headless y la comprobacion no probaria nada. Solo se crea cuando el
		# escenario lo pide, para no cambiar el comportamiento de los demas.
		var gs_db := GDScript.new()
		gs_db.source_code = "extends Node\nvar names := {}\nfunc get_card_by_internal_id(cid: int) -> Dictionary:\n\tif not names.has(cid):\n\t\treturn {}\n\treturn {\"name\": names[cid]}\nfunc by_id(cid: int) -> Dictionary:\n\treturn get_card_by_internal_id(cid)\nfunc name_of(cid: int) -> String:\n\treturn str(names.get(cid, \"\"))\n"
		gs_db.reload()
		var db := Node.new()
		db.name = "CardDB"
		db.set_script(gs_db)
		var byid := {}
		for k in _cards_by_name:
			byid[int(_cards_by_name[k])] = k
		db.names = byid
		get_tree().root.add_child(db)
	# Test-only: record the engine version in the log so a result can never be attributed to the wrong mode.
	var _mgid: String = _arg("game", "yugi")
	var _mgimg: String = "common/duel/kaiba_image.bin" if _mgid == "kaiba" else "common/duel/yugi_image.bin"
	print("== GAME %s image=%s md5=%s" % [_mgid, _mgimg, _file_md5(data.path_join(_mgimg))])
	if _arg("game", "yugi") not in Game.GAMES:
		printerr("!! HARNESS: unknown game id '%s' (known: %s); the engine would silently run Yugi, so this cell is refused" % [_arg("game", "yugi"), str(Game.GAMES)])
		guard_failures += 1
		failures += 1
	print("== GAME %s" % _arg("game", "yugi"))
	# Test-only: the engine image this run actually loaded, by md5, so a result can never be attributed
	# to a different image than the one the run used.
	var _gid := str(_arg("game", "yugi"))
	var _img := "common/duel/joey_image.bin" if _gid == "joey" else ("common/duel/kaiba_image.bin" if _gid == "kaiba" else "common/duel/yugi_image.bin")
	var _ipath := data.path_join(_img)
	var _imd5 := _file_md5(_ipath)
	if _gid == "joey":
		# Joey's engine is native (JoeyPresentationAdapter) and its view loads yugi_image.bin: this md5 identifies a data file only.
		print("== joey_data_image=%s md5=%s (NOT the image the Joey engine loads; identity is the GAME_LOADED line)" % [_img, _imd5])
	else:
		print("== ENGINE IMAGE %s md5=%s" % [_img, _imd5])
	var duel: Duel = Duel.create(data, _arg("game", "yugi"))
	_sp["create"] = Time.get_ticks_msec()
	if duel != null:
		# Test-only: assert the mode the engine ACTUALLY got (rules_game / adapter), not the requested arg.
		var _egid: String = str(_arg("game", "yugi"))
		var _egot: String = "joey" if (duel is JoeyPresentationAdapter) else str(duel.rules_game)
		print("== ENGINE MODE requested=%s got=%s" % [_egid, _egot])
		if _egot != _egid:
			print("  !! ENGINE MODE MISMATCH requested=%s got=%s" % [_egid, _egot])
			failures += 1
	if duel == null:
		printerr("Duel.create failed (check --data)")
		failures += 1
		_sc_ok = true
		return
	_check_game_image(duel, _arg("game", "yugi"))
	_cur = duel
	# Test-only: md5 of the bytes the engine really loaded (not the flag echo above), so a mislabelled game id cannot pass as Kaiba.
	if not (duel is JoeyPresentationAdapter):
		var _hc := HashingContext.new()
		_hc.start(HashingContext.HASH_MD5)
		_hc.update(duel.m.bytes.slice(0, _file_size(data.path_join(_mgimg))))
		print("== ENGINE loaded_md5=%s rules_game=%s" % [_hc.finish().hex_encode(), duel.rules_game])
	# Audit guard (no vacuous green): a typo'd expect* key the harness never reads is a silently dead assertion,
	# and a Core-shaped "field" on the Joey engine is dropped by its scenario loader, so every expect on it is vacuous.
	for ek in sc.keys():
		# FOUR IMPLEMENTED KEYS WERE MISSING FROM THIS LIST and each has a live reader: expect_declare (read in the
		# tc branch), expect_pump (read there too), expect_a and expect_b (read by _tc_expect). _validate_expect_fields
		# blesses all four, so the validator accepted them and this guard called them typos - it stopped the assertion
		# and then reported that the assertion would never run. The guard prevented the thing it reported. Measured
		# 2026-12-06: zero corpus files and zero cells declare any of the four, so the defect was latent, not live.
		if str(ek).begins_with("expect") and not str(ek) in ["expect", "expect_can", "expect_cancel_offered", "expect_declare", "expect_fail", "expect_guards", "expect_list_closed", "expect_noclaim_class", "expect_no_dialog", "expect_pass", "expect_prompt_options", "expect_pump", "expect_refused", "expect_text", "expect_a", "expect_b"] and not str(ek).begins_with("expect_ids_dead") and not str(ek).begins_with("expect_baseline_atk"):
			printerr("!! HARNESS: scenario '%s' has unread key '%s' (assertion would never run)" % [name, ek])
			guard_failures += 1
			failures += 1
	for eak in sc_act_p.keys():
		if str(eak).begins_with("expect") and not str(eak) in ["expect_can", "expect_activate", "expect_list", "expect_text", "expect_state", "expect_turn", "expect_phases", "expect_dialogs", "expect_mask_has", "expect_mask_not", "expect_f850", "expect_cid"]:
			printerr("!! HARNESS: scenario '%s' act has unread key '%s' (assertion would never run)" % [name, eak])
			guard_failures += 1
			failures += 1
	var hands := [_ids(sc.get("hand", [[], []])[0]), _ids(sc.get("hand", [[], []])[1])]
	# "summon_post" / "gy_post": cards put on the field / in the GY after the deal through the
	# effect ops. Works on the Joey engine too, whose scenario loader ignores field and grave.
	var post_summon := [_ids(sc.get("summon_post", [[], []])[0]), _ids(sc.get("summon_post", [[], []])[1])]
	var post_gy := [_ids(sc.get("gy_post", [[], []])[0]), _ids(sc.get("gy_post", [[], []])[1])]
	for pp in 2:
		for id in post_summon[pp] + post_gy[pp]:
			hands[pp].append(id)
	var decks: Array[Dictionary] = []
	# SEED_DECK40: THE PLAYER PATH FOR A CARD THAT HAS TO BE IN THE HAND.
	#
	# Measured on the old path (2026-12-06, filler deck, yugi, --data): hand [[2530]] gives P0 hand=6 and
	# deck=35, so the pool is 41; two declared cards give 42, six give 46. The declared cards are APPENDED to
	# the 40 fillers, so every cell that needs a card in hand hands its player a deck no player can build.
	# Under this flag the declared cards come OUT of the 40 instead of being added on top: the declared cards
	# go in first and filler fills the deck back up to 40, so the pool is 40 and the hand is the 6 the deal
	# already produces (5 opening plus the turn-1 draw), measured as hand=6 deck=34 on the same filler deck.
	# Off by default: no existing cell changes. Cells migrate one at a time.
	var _deck40: bool = bool(sc.get("seed_deck40", false))
	if _deck40 and sc.has("deck_only"):
		print("  !! SEED_DECK40 WITH deck_only: seed_deck40 builds the 40-card pool and deck_only names it, so the two cannot both say what the deck is. Ignoring deck_only for player %s." % str(sc.get("name", "")))
		guard_failures += 1
		failures += 1
	for p in 2:
		var main := _filler()
		if _deck40:
			# A player's deck is 40 cards. Everything the cell needs must fit inside those 40.
			# A `field` entry is not a card the pool already holds. The 0xf4 placement (duel_port_a.gd:334
			# f403760) MANUFACTURES the handle from the id - "403760 crea la carta con 413f50 antes de escribir
			# la ranura logica" - instead of taking an entry out of a pile, so every field entry adds one card
			# to the pool. Measured 2026-12-06, applied copy: seed_deck40 + hand [[2530]] + field [{2531,z0}]
			# gives hand 6 field 1 deck 34 = pool 41, while the same cell with no field entry gives 40. So the
			# field cards stay out of the deck list and the deck is built one card smaller per entry, which is
			# what makes the pool 40 again (measured after the change: hand 6 field 1 deck 33).
			var field_p: Array = sc.get("field", [[], []])[p]
			var declared_p: Array = []
			declared_p.append_array(hands[p])
			declared_p.append_array(_ids(sc.get("grave", [[], []])[p]))
			declared_p.append_array(_ids(sc.get("deck_top", [[], []])[p]))
			declared_p.append_array(_ids(sc.get("banish", [[], []])[p]))
			if field_p.size() >= 40:
				printerr("!! SEED_DECK40: player %d declares %d field entr(ies); a 40-card pool cannot carry that many placed cards. Nothing was dropped; fix the cell or keep it on the old path." % [p, field_p.size()])
				guard_failures += 1
				failures += 1
			if declared_p.size() > 40:
				# Refuse, do not truncate: a 41st declared card cannot be in a 40-card deck, and dropping it
				# silently would leave the cell measuring a board it did not declare.
				printerr("!! SEED_DECK40: player %d declares %d card(s) and a player's deck is 40, so this cell cannot be seeded on the player path. Nothing was dropped; fix the cell or keep it on the old path." % [p, declared_p.size()])
				guard_failures += 1
				failures += 1
			main = PackedInt32Array()
			main.append_array(PackedInt32Array(declared_p))
			var fill_p := _filler()
			for fi in maxi(0, 40 - main.size() - field_p.size()):
				main.append(int(fill_p[fi]))
		elif sc.has("deck_only"):
			main = PackedInt32Array()
			for id in _ids(sc["deck_only"][p]):
				main.append(id)
			for id in hands[p] + _ids(sc.get("grave", [[], []])[p]) + _ids(sc.get("deck_top", [[], []])[p]):
				main.append(id)
			for e in sc.get("field", [[], []])[p]:
				main.append(_id(e["card"]))
			for id in _ids(sc.get("banish", [[], []])[p]):
				main.append(id)
		else:
			for id in hands[p] + _ids(sc.get("grave", [[], []])[p]) + _ids(sc.get("deck_top", [[], []])[p]):
				main.append(id)
			for e in sc.get("field", [[], []])[p]:
				main.append(_id(e["card"]))
			for id in _ids(sc.get("banish", [[], []])[p]):
				main.append(id)
		if main.size() > 80:
			var dropped_ids: Array = []
			while main.size() > 80:
				dropped_ids.append(int(main[0]))
				main.remove_at(0)
			var declared_here: Array = []
			for kd in ["hand", "grave", "field", "banish", "deck_top", "deck_only", "summon_post", "gy_post"]:
				if sc.has(kd):
					declared_here.append_array(_declared_ids(sc[kd]))
			var lost_ids: Array = []
			for dd in dropped_ids:
				if declared_here.has(int(dd)):
					lost_ids.append(int(dd))
			print("  deck overflow: %d card(s) dropped from the front of the deck list (first %s)" % [dropped_ids.size(), str(dropped_ids.slice(0, 6))])
			if not lost_ids.is_empty():
				print("  !! HARNESS: the 80-card deck cap dropped DECLARED card(s) %s before the deal, so this fixture's deck is not the one it declares and every expect on those cards measures nothing" % str(lost_ids))
				guard_failures += 1
				if _strict: failures += 1
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": _ids(sc.get("fusion", [[], []])[p])})
	var field := [[], []]
	for p in 2:
		for e in sc.get("field", [[], []])[p]:
			var fz_b: int = int(e.get("zone", 0))
			if fz_b < 0 or fz_b > 10:
				print("  !! HARNESS: field entry card %d declares zone %d; the valid zones are 0-4 (monsters), 5-9 (S/T) and 10 (field). The entry is dropped, so the board is missing that card." % [_id(e["card"]), fz_b])
				guard_failures += 1
				if _strict: failures += 1
				continue
			field[p].append({"card": _id(e["card"]), "zone": fz_b, "c": int(e.get("c", 0))})
	var graves := [_ids(sc.get("grave", [[], []])[0]), _ids(sc.get("grave", [[], []])[1])]
	duel.start_normal(decks, int(sc.get("first", 0)), int(sc.get("seed", 1234)))
	_sp["start"] = Time.get_ticks_msec()
	# On Joey, `duel` is the presentation adapter (no JoeyMem), so ask its engine, the harness's own idiom.
	var _core_field: Array = sc.get("field", [[], []])
	var _eng_probe: Variant = duel.engine if duel is JoeyPresentationAdapter else duel
	# FIELD -> JOEY translation. A Core-shaped `field` fixture is translated into Joey placement here, so a lane
	# keeps the one scenario key it already uses and never maps a player index by hand: the adapter's player p is
	# the engine's player 1-p, and this block does that flip itself. Monsters (zone 0-4) are summoned into the
	# requested zone; S/T (zone 5-9) are set from the hand and are NOT translated yet (named as a guard below).
	if CustomDuelOps.is_joey(_eng_probe) and _core_field.any(func(x): return (x as Array).size() > 0) \
			and not (sc.has("jfield") or sc.has("jst") or sc.has("jplace") or sc.has("jst_up")):
		var tr_m: Array = []
		var tr_s: Array = []
		for tp3 in 2:
			for fe3 in _core_field[tp3]:
				var fz3: int = int((fe3 as Dictionary).get("zone", 0))
				var fc3: int = int((fe3 as Dictionary).get("c", 0))
				if fc3 != 0:
					# jplace special-summons face-up in attack position and carries no position key, so a declared c=1
					# (defense) or c=11 (face-down) is dropped by this translation: the cell would measure a board it
					# did not declare. Use jfield with "down": true, or jplace plus your own position write.
					print("  !! HARNESS: '%s' field entry card=%d zone=%d declares c=%d (defense/face-down) and the Joey translation places every monster face-up in attack position - the fixture would measure a board it did not declare" % [name, _id((fe3 as Dictionary)["card"]), fz3, fc3])
					guard_failures += 1
					if _strict: failures += 1
				var rec3: Dictionary = {"p": tp3, "card": _id((fe3 as Dictionary)["card"]), "zone": fz3}
				if fz3 < 5:
					tr_m.append(rec3)
				else:
					tr_s.append(rec3)
		sc = sc.duplicate()
		sc["jplace"] = tr_m
		print("  FIELD->JOEY: %d monster(s) placed by zone (adapter p -> engine 1-p)" % tr_m.size())
		if not tr_s.is_empty():
			printerr("!! HARNESS: '%s' has %d S/T field entr(ies): Joey S/T placement is not translated from `field` yet, use jst/jst_up for those" % [name, tr_s.size()])
			guard_failures += 1
			failures += 1
	var warns := duel.apply_scenario({"hands": hands, "field": field, "grave": graves, "lp": sc.get("lp", [])})
	_sp["apply"] = Time.get_ticks_msec()
	for w in warns:
		print("  warn: ", w)
	_idle(duel, 4000)
	# HAND_EXACT: the deal hands every player six cards (five opening plus the turn-1 draw), so no fixture could
	# declare a small hand and no cell could ask what a card does when its cost cannot be paid. Under this key the
	# hand is TRIMMED to exactly the declared cards after the deal: every undeclared card goes to the BOTTOM of the
	# deck (move_pile_card's last argument is bottom), so deck_top and the deck count stay what the cell declared.
	# Off by default, like seed_deck40: no existing cell changes.
	if bool(sc.get("hand_exact", false)):
		var hx_hand: Array = [0, 0]
		var hx_deck: Array = [0, 0]
		var hx_removed: Array = [0, 0]
		for hp in 2:
			var hx_want: Array = []
			hx_want.append_array(hands[hp])
			var hx_slot := 0
			while hx_slot < CustomDuelOps.pile_count(duel, hp, CustomDuelOps.LOC_HAND):
				var hx_rid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, hp, CustomDuelOps.LOC_HAND, hx_slot))
				if hx_want.has(hx_rid):
					hx_want.erase(hx_rid)
					hx_slot += 1
				else:
					CustomDuelOps.move_pile_card(duel, hp, CustomDuelOps.LOC_HAND, hx_slot, hp, CustomDuelOps.LOC_DECK, true)
					hx_removed[hp] = int(hx_removed[hp]) + 1
			if not hx_want.is_empty():
				print("  !! HARNESS: hand_exact: declared card(s) %s are not in player %d's hand after the deal" % [str(hx_want), hp])
				guard_failures += 1
				failures += 1
			hx_hand[hp] = CustomDuelOps.pile_count(duel, hp, CustomDuelOps.LOC_HAND)
			hx_deck[hp] = CustomDuelOps.pile_count(duel, hp, CustomDuelOps.LOC_DECK)
		# Every player's hand size is printed, not only the one the cell declared: a cell that declares p0 and leaves
		# p1 at zero passes any response-window assertion vacuously, and a reader must be able to see that from the log.
		print("  HAND_EXACT hands=[p0=%d, p1=%d] decks=[p0=%d, p1=%d] removed=[p0=%d, p1=%d] (undeclared cards went to the bottom of the deck)" % [int(hx_hand[0]), int(hx_hand[1]), int(hx_deck[0]), int(hx_deck[1]), int(hx_removed[0]), int(hx_removed[1])])
	# The setup idle is where the engine raises its own opening-phase response message (type 1, msg 204,
	# response_prompt true) while the board is still being dealt. Every act then starts with that message
	# standing, and a cell that measures what the ACT does ends up reporting the setup's message as an open
	# prompt at cell end - seven Quick-Play cells in the sweep did exactly that, and none of them was a card.
	# Clearing it here is the same clear the per-cell clear_engine_dialog key does, once, for every act; a
	# dialog carrying custom_yes is a card's own prompt and is never cleared.
	# SETUP PHASE ONLY: this runs once per scenario, after the board is applied and before any act dispatches, so a
	# dialog still open after the act is the act's and is never touched here - that cell stays RED with PROMPT LEFT OPEN.
	# IDENTITY CHECKED: only the engine's own opening-phase response message is cleared (type 1, msg 204, response_prompt
	# true). A dialog the engine raised in response to something carries a different msg and is left standing, and a
	# dialog carrying custom_yes is a card's own prompt and is never cleared.
	_setup_clears_here = 0
	var _sd_v: Variant = duel.get("dialog_open") if duel != null else null
	if typeof(_sd_v) == TYPE_DICTIONARY and not (_sd_v as Dictionary).is_empty():
		var _sd: Dictionary = _sd_v
		if int(_sd.get("type", -1)) == 1 and int(_sd.get("msg", -1)) == 204 and bool(_sd.get("response_prompt", false)) and not _sd.has("custom_yes"):
			_setup_clears_here += 1
			_setup_clear_total += 1
			print("  HARNESS cleared the setup's engine response dialog (type 1 msg 204): ", str(_sd).substr(0, 120))
			duel.dialog_open = {}
	_sp["setup"] = Time.get_ticks_msec()
	# Banished cards: move from deck to banish after the deal.
	# Joey's scenario loader ignores grave, and its engine indexes players the other way round, so the
	# grave and banish piles are filled on the engine (scenario p -> engine 1 - p) from the deck.
	var pile_eng = duel.engine if duel is JoeyPresentationAdapter else duel
	# "bd_gy": cards the scenario declares as destroyed by battle. was_battle_destroyed reads
	# CustomDuelOps.state["bd_gy"], which only note_battle_destroyed fills (a real destroy_zone(by_battle) or
	# on_battle_end). No act could set it, so a card like Skyscraper 2's revive was unmeasurable.
	# The truer alternative is a real attack plus a custom activate in one act; this is the smaller shape.
	for bd_p in 2:
		# The mark is stored on the ENGINE player (CustomDuelOps.was_battle_destroyed reads it there), and every
		# other placement key flips for Joey - this one did not, so on joey a bd_gy mark landed on the opponent.
		var bd_e: int = bd_p if pile_eng == duel else 1 - bd_p
		for bd_id in _ids(sc.get("bd_gy", [[], []])[bd_p]):
			CustomDuelOps.note_battle_destroyed(pile_eng, bd_e, bd_id)
			print("  bd_gy: marked %d as destroyed by battle for scenario p%d (engine p%d)" % [bd_id, bd_p, bd_e])
	var pile_joey: bool = pile_eng != duel
	# SEED_DECK40 FIELD SPLIT: a card on the field did not come from nowhere. The 0xf4 placement creates the
	# field card, so under seed_deck40 the deck is already one card smaller per entry; what is still wrong is
	# the split, which reads 6 in hand with 1 on the field. Move one NON-declared hand card back into the deck
	# per field entry, so the deal that produced it reads 5 in hand and the pool stays 40.
	if _deck40:
		for fsp in 2:
			var f_entries: Array = sc.get("field", [[], []])[fsp]
			if f_entries.is_empty():
				continue
			var fsp_e: int = fsp if pile_eng == duel else 1 - fsp
			var declared_hand: Array = hands[fsp]
			for fk in f_entries.size():
				var moved := false
				for hs in CustomDuelOps.pile_count(pile_eng, fsp_e, 11):
					var hid: int = CustomDuelOps.raw_id(pile_eng, CustomDuelOps.pile_idx(pile_eng, fsp_e, 11, hs))
					if declared_hand.has(hid):
						continue
					if CustomDuelOps.move_pile_card(pile_eng, fsp_e, 11, hs, fsp_e, 13, true) > 0:
						moved = true
						print("  SEED_DECK40 FIELD SPLIT: field entry %d on scenario p%d takes its card out of the deal - hand card %d goes to the bottom of the deck" % [fk, fsp, hid])
						break
				if not moved:
					printerr("!! SEED_DECK40 FIELD SPLIT: scenario p%d declares a field entry but has no non-declared card in hand to give back, so the split stays 6+1. Nothing was dropped." % fsp)
					guard_failures += 1
					failures += 1
	# deck_top: the declared card must BE the top of the deck (pile index 0). The normal path only put the ids into
	# the deck contents (~line 668), so the card landed wherever the deal put it, and on Joey it was never applied at
	# all (census lane, 5 Dec: "joey field set: deck=37 decktop=2521" while the scenario asked for another card, which
	# left 3293's Deck branch unmeasurable on joey for an instrument reason). The swap exchanges two pile entries, so
	# the deck count and the cards in it are untouched.
	for p in 2:
		var pdt: int = 1 - p if pile_joey else p
		for dt_id in _ids(sc.get("deck_top", [[], []])[p]):
			var di: int = CustomDuelOps.find_pile_index_by_id(pile_eng, pdt, CustomDuelOps.LOC_DECK, dt_id)
			if di < 0:
				print("  !! deck_top: card %d is not in the deck of engine p%d" % [dt_id, pdt])
				guard_failures += 1
				if _strict: failures += 1
				continue
			elif di > 0:
				var a0: int = CustomDuelOps.pile_addr(pile_eng, pdt, CustomDuelOps.LOC_DECK, 0)
				var ai2: int = CustomDuelOps.pile_addr(pile_eng, pdt, CustomDuelOps.LOC_DECK, di)
				var e0: int = pile_eng.m.u32(a0)
				pile_eng.m.set_u32(a0, pile_eng.m.u32(ai2))
				pile_eng.m.set_u32(ai2, e0)
			# Only reached when the card was found: a refused deck_top used to print this line too, "(was -1)",
			# right under the "!!" line, which read as if the card had been placed.
			print("  deck_top engine p%d: card %d at deck index 0 (was %d)" % [pdt, dt_id, di])
	for p in 2:
		var pe: int = 1 - p if pile_joey else p
		if pile_joey:
			for gid in _ids(sc.get("grave", [[], []])[p]):
				var gl: int = CustomDuelOps.LOC_DECK
				var gi0: int = CustomDuelOps.find_pile_index_by_id(pile_eng, pe, gl, gid)
				if gi0 < 0:
					gl = CustomDuelOps.LOC_HAND
					gi0 = CustomDuelOps.find_pile_index_by_id(pile_eng, pe, gl, gid)
				if gi0 >= 0:
					CustomDuelOps.move_pile_card(pile_eng, pe, gl, gi0, pe, CustomDuelOps.LOC_GRAVE)
				else:
					print("  !! grave card ", gid, " not found in the deck")
					guard_failures += 1
					failures += 1
		for id in _ids(sc.get("banish", [[], []])[p]):
			var i: int = CustomDuelOps.find_pile_index_by_id(pile_eng, pe, CustomDuelOps.LOC_DECK, id)
			var src_loc: int = CustomDuelOps.LOC_DECK
			if i < 0:  # the opening deal draws from the deck, so the card may already be in the hand (Core AND Joey)
				src_loc = CustomDuelOps.LOC_HAND
				i = CustomDuelOps.find_pile_index_by_id(pile_eng, pe, src_loc, id)
			if i >= 0:
				CustomDuelOps.move_pile_card(pile_eng, pe, src_loc, i, pe, CustomDuelOps.LOC_BANISH)
				print("  banish engine p%d: card %d moved from %s" % [pe, id, "hand" if src_loc == CustomDuelOps.LOC_HAND else "deck"])
			else:
				print("  !! banish card %d is in neither the deck nor the hand of engine p%d, so the fixture's banish pile is empty and every banish expect below measures something else" % [id, pe])
				guard_failures += 1
				failures += 1
	for pp in 2:
		var ps_side: int = 1 - pp if pile_joey else pp
		for id in post_summon[pp]:
			var hi: int = CustomDuelOps.find_pile_index_by_id(pile_eng, ps_side, CustomDuelOps.LOC_HAND, id)
			var hi_side: int = ps_side
			if hi < 0 and ps_side != pp:
				hi = CustomDuelOps.find_pile_index_by_id(pile_eng, pp, CustomDuelOps.LOC_HAND, id)
				hi_side = pp
			if hi >= 0:
				CustomDuelOps.special_summon_from_pile(pile_eng, hi_side, CustomDuelOps.LOC_HAND, hi, hi_side, true, false)
				print("  summon_post scenario p%d (engine p%d): card %d summoned" % [pp, hi_side, id])
			else:
				print("  !! summon_post card %d is in neither engine player's hand, so it is never summoned and the board is missing it" % id)
				guard_failures += 1
				failures += 1
		for id in post_gy[pp]:
			var gi: int = CustomDuelOps.find_pile_index_by_id(pile_eng, ps_side, CustomDuelOps.LOC_HAND, id)
			var gi_side: int = ps_side
			if gi < 0 and ps_side != pp:
				gi = CustomDuelOps.find_pile_index_by_id(pile_eng, pp, CustomDuelOps.LOC_HAND, id)
				gi_side = pp
			if gi >= 0:
				CustomDuelOps.move_pile_card(pile_eng, gi_side, CustomDuelOps.LOC_HAND, gi, gi_side, CustomDuelOps.LOC_GRAVE)
				print("  gy_post scenario p%d (engine p%d): card %d to GY" % [pp, gi_side, id])
			else:
				print("  !! gy_post card %d is in neither engine player's hand, so the fixture's GY is missing it" % id)
				guard_failures += 1
				failures += 1
	_idle(duel, 4000)
	var _ph_decl: int = int(sc.get("phase", 2))
	_set_phase(duel, _ph_decl)
	if sc.has("phase") or _ph_decl != 2:
		print("  phase: report byte -> %d%s. No phase-ENTRY step ran (README: writing the phase byte does not enter a phase), so a phase-gated effect has not been entered - use st_native end_phase / auto_turn when the cell needs the entry." % [_ph_decl, "" if sc.has("phase") else " (DEFAULT, not declared)"])
	print("=== %s" % name)
	# THREE HASHES, every cell: the instrument, the pack, and (in the trailer) the tip. A result quoted without these is
	# not reproducible, and today two lanes quoted the same card id off two different packs.
	print("=== HASHES harness=%s pack_card_id=%s" % [_self_md5, _pack_md5])
	# The defaults a result is quoted with: first player, seed, and deck composition (filler40 = the 40-card deck any
	# undeclared deck gets, 2521 Bottomless Trap Hole and 2522 Brain Control alternating, so it is Traps AND Spells and
	# not "stand-in Traps"; deck_only = the scenario declared its deck).
	# THREE MODES, THREE VALUES. seed_deck40 is a declared 40-card pool and it is neither deck_only nor the filler
	# deck, so a two-value line named the wrong deck for it - on the line a reader is told to trust.
	print("  SETUP first=%d seed=%d decks=%s" % [int(sc.get("first", 0)), int(sc.get("seed", 1234)), "deck_only" if sc.has("deck_only") else ("seed_deck40" if _deck40 else "filler40")])
	var names := []
	for p2 in 2:
		for id in hands[p2] + graves[p2]:
			names.append("%d=%s" % [id, _name_of(id)])
	print("cards: ", names)
	var _eng_m = duel.engine if duel is JoeyPresentationAdapter else duel
	print("mode: game=", _arg("game", "yugi"), " rules_game=", str(_eng_m.rules_game) if "rules_game" in _eng_m else ("joey-engine(" + str(duel.get("rules_game")) + ")"), " class=", _eng_m.get_class())
	print("before: ", _state(duel))
	# A placed card can be gone before the act. The setup placement writes the card into its zone without checking
	# the card's own continuous requirement - a Toon with no Toon World, Malefic Cyber End with no field spell,
	# Gradius' Option with no Gradius - and the next enforce pass sends it to the Graveyard. The cell then reads an
	# empty zone and nothing in the run says why (measured 2026-12-09: 2667, 2602, 2706 all emptied this way).
	# The ids are not a list this harness can hold: they are whatever the enforce decides at that moment, so the
	# check compares every declared field entry to the board the cell actually has. This is a GUARD failure, not an
	# assertion: a cell cannot stay green by declaring the empty board it ends up with.
	var _lost_field := []
	var _unresolved_field := 0
	var _field_decl: Array = sc.get("field", [[], []])
	for _fp in mini(_field_decl.size(), 2):
		for _fe: Dictionary in _field_decl[_fp]:
			var _fz: int = int(_fe.get("zone", 0))
			# A field entry can be declared BY NAME, so it is resolved the way the rest of the harness resolves one
			# (_id at 2805: number, numeric string, then _cards_by_name). Reading it with int() turned a name into 0
			# and the guard then reported a loss that never happened - "declared 0, board now holds 3402" on a board
			# where the card was present (measured 2026-12-09 by the spell lane). A name that resolves to nothing is
			# a third state and gets its own line: the entry cannot be checked, which is not the same as lost.
			var _fraw: Variant = _fe["card"]
			var _fw: int = _id(_fraw)
			if _fw < 0:
				print("  !! FIELD ENTRY NAME NOT RESOLVED AT SETUP '%s': player %d zone %d declares %s, which no card name in this pack resolves, so this entry could not be checked against the board (NOT a lost card)" % [name, _fp, _fz, str(_fraw)])
				_unresolved_field += 1
				continue
			var _fg: int = CustomDuelOps.zone_id(duel, _fp, _fz) if _fz >= 0 and _fz < 11 else 0
			if _fg != _fw:
				print("  !! FIELD ENTRY LOST AT SETUP '%s': player %d zone %d declared %d (%s), board now holds %d" % [name, _fp, _fz, _fw, _name_of(_fw), _fg])
				_lost_field.append(_fw)
	if not _lost_field.is_empty():
		guard_failures += 1
		failures += 1
	if sc.has("deck_only") or _deck40:
		for pp in 2:
			var top := []
			for i in mini(8, CustomDuelOps.pile_count(duel, pp, 13)):
				top.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pp, 13, i)))
			print("deck top (P%d): %s" % [pp, top])
	for pe in sc.get("print_effect", []):
		print("effect id of card %d = 0x%x" % [int(pe), duel.cards.effect_id_of(int(pe))])
	var flow: Dictionary = sc.get("flow", {})
	if not flow.is_empty():
		_flow(duel, flow)
		_sc_ok = true
		return
	var eng = duel.engine if duel is JoeyPresentationAdapter else duel
	# UNKNOWN CARD: a declared id the engine's card table does not hold is dropped by the deal and the cell then fails
	# several steps later with a message that blames the field (measured: 3315 Wroughtweiler on the Joey image, which
	# predates the card). Say it at load, by id and by key, so nobody diagnoses the board for a missing card.
	if eng != null and eng.get("cards") != null:
		var declared := {}
		for kdecl in ["hand", "field", "grave", "deck_top", "banish", "fusion", "jfield", "jgy", "jplace", "jst", "jst_up", "gy_post", "summon_post"]:
			if not sc.has(kdecl):
				continue
			for idk in _declared_ids(sc[kdecl]):
				declared[int(idk)] = kdecl
		for cidk in declared.keys():
			if int(cidk) <= 0:
				continue
			if not (eng.cards.ids as PackedInt32Array).has(int(cidk)):
				print("  !! UNKNOWN CARD %d (declared in '%s'): not in this engine's card table, so the deal will drop it and every expect below measures something else. Check the 'cards:' line of this log." % [int(cidk), str(declared[cidk])])
				guard_failures += 1
				failures += 1
	var act: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	_sc_kind = str(act.get("kind", "activate"))
	# A key in the act or in a step that nothing in this file reads is a gate nobody set (see _check_dict_keys).
	if not act.is_empty():
		_check_dict_keys(act, "ACT", name)
		var _steps_v: Variant = act.get("steps", [])
		if typeof(_steps_v) == TYPE_ARRAY:
			var _si := 0
			for _sd in (_steps_v as Array):
				_si += 1
				if typeof(_sd) == TYPE_DICTIONARY:
					_check_dict_keys(_sd, "STEP #%d" % _si, name)
	if eng != duel:
		# Joey cannot load field/grave from the scenario: summon them from hand, then force
		# them face-up in attack position (see the f568610 argument-order bug).
		for jf in sc.get("jfield", []):
			var jp: int = 1 - int(jf.get("p", 0))
			var jloc: int = 11
			var ji: int = CustomDuelOps.find_pile_index_by_id(eng, jp, jloc, _id(jf["card"]))
			if ji < 0:
				# Los monstruos de fusion no se reparten en la mano: se buscan en su mazo.
				jloc = CustomDuelOps.LOC_FUSION
				ji = CustomDuelOps.find_pile_index_by_id(eng, jp, jloc, _id(jf["card"]))
			if ji < 0:
				print("  !! jfield card ", jf["card"], " not in hand or fusion pile")
				guard_failures += 1
				failures += 1
				continue
			var jz: int = CustomDuelOps.special_summon_from_pile(eng, jp, jloc, ji, jp, true, false)
			# The engine's own placement finishes on the frames that follow the summon. Writing +6 before them let
			# the engine overwrite the forced position ("down": true lost), and a failed summon wrote the position
			# byte at whatever zone_addr(jp, -1) computes - memory that belongs to no zone. jplace already pumped;
			# jfield did not.
			_idle(duel, 1000)
			if jz < 0 or CustomDuelOps.zone_id(eng, jp, jz) != _id(jf["card"]):
				print("  !! jfield card %s did not land: special_summon_from_pile -> zone %d, and that zone holds %d. No position byte is written; the fixture's board is missing this card." % [str(jf["card"]), jz, CustomDuelOps.zone_id(eng, jp, maxi(jz, 0))])
				guard_failures += 1
				failures += 1
				continue
			var ja: int = CustomDuelOps.zone_addr(eng, jp, jz)
			eng.m.set_u8(ja + 6, (eng.m.u8(ja + 6) & ~3) | 2)
			if jf.get("down", false):
				eng.m.set_u8(ja + 6, eng.m.u8(ja + 6) & ~2)  # "down": the Joey monster starts face-down (flip tests)
			print("  jfield %s -> engine p%d zone %d +6=0x%x +7=0x%x up=%s (declared down=%s)" % [str(jf["card"]), jp, jz, eng.m.u8(ja + 6), eng.m.u8(ja + 7), str(CustomDuelOps.is_face_up(eng, jp, jz)), str(bool(jf.get("down", false)))])
		for jp2 in sc.get("jplace", []):
			var pp2: int = 1 - int(jp2.get("p", 0))
			var zz2: int = CustomDuelOps.special_summon_by_id(eng, pp2, _id(jp2["card"]), -1, -1, true, false, int(jp2.get("zone", -1)))
			_idle(duel, 1000)
			print("  jplace %s -> zone %d" % [str(jp2["card"]), zz2])
			if zz2 < 0 or CustomDuelOps.zone_id(eng, pp2, zz2) != _id(jp2["card"]):
				print("  !! jplace card %s did not land (zone %d holds %d), so the fixture's board is missing it and every expect below measures an empty zone" % [str(jp2["card"]), zz2, CustomDuelOps.zone_id(eng, pp2, maxi(zz2, 0))])
				guard_failures += 1
				failures += 1
		for jg in sc.get("jgy", []):
			var gp: int = 1 - int(jg.get("p", 0))
			var gi2: int = CustomDuelOps.find_pile_index_by_id(eng, gp, 11, _id(jg["card"]))
			if gi2 < 0:
				print("  !! jgy card %s is not in engine p%d's hand - jgy summons from the hand and sends it to the GY, so the card must ALSO be declared in that player's hand. Nothing reaches the GY." % [str(jg["card"]), gp])
				guard_failures += 1
				failures += 1
				continue
			var gz2: int = CustomDuelOps.special_summon_from_pile(eng, gp, 11, gi2, gp, true, false)
			_idle(duel, 2000)
			if gz2 < 0:
				print("  !! jgy card %s did not summon (zone %d), so it never reaches the GY" % [str(jg["card"]), gz2])
				guard_failures += 1
				failures += 1
				continue
			var sent: bool = CustomDuelOps.send_zone_to_gy(eng, gp, gz2)
			_idle(duel, 2000)
			print("  jgy send ->", sent)
			if not sent:
				print("  !! jgy card %s did not reach the GY (send_zone_to_gy false), so a pN.grave.has:%d expect below measures nothing" % [str(jg["card"]), _id(jg["card"])])
				guard_failures += 1
				failures += 1
		for jt in sc.get("jst", []):
			var tp: int = 1 - int(jt.get("p", 0))
			print("  jst FLIP: scenario p=%d -> engine player %d (jst writes the ENGINE side on Joey)" % [int(jt.get("p", 0)), tp])
			var ti: int = CustomDuelOps.find_pile_index_by_id(eng, tp, 11, _id(jt["card"]))
			if ti < 0:
				print("  !! jst card %s is not in engine p%d's hand, so no S/T is set and the fixture's S/T zones are empty" % [str(jt["card"]), tp])
				guard_failures += 1
				failures += 1
				continue
			var tz2: int = CustomDuelOps.set_st_from_pile(eng, tp, 11, ti, tp, false)
			_idle(duel, 2000)
			if tz2 < 0:
				print("  !! jst card %s did not set (set_st_from_pile -> %d), so the fixture's S/T zone is empty" % [str(jt["card"]), tz2])
				guard_failures += 1
				failures += 1
				continue
			if bool(jt.get("ready", false)):
				var zfa: int = JoeyMem.zone(tp, tz2) + 6
				print("  jst flags before=0x%x" % eng.m.u16(zfa))
				eng.m.set_u16(zfa, eng.m.u16(zfa) | 0x400)
				print("  jst flags after=0x%x (native +6 bit 0x400 armed BY HAND)" % eng.m.u16(zfa))
				print("  NOTE: ready=true writes the S/T mask bit directly and runs NO turn start (command 0x01). A cell that uses it can claim 'the mask reads bit 0x400', never 'a turn passed': use joey_st_menu with arm=true for that.")
			print("  jst set %s -> zone %d" % [str(jt["card"]), tz2])
		# Test-only: place a S/T FACE-UP in Joey (jst sets face-down). Needed for continuous traps/spells
		# whose effect only applies while face-up (e.g. Fatal Abacus 2769).
		for ju in sc.get("jst_up", []):
			var up: int = 1 - int(ju.get("p", 0))
			var ui: int = CustomDuelOps.find_pile_index_by_id(eng, up, 11, _id(ju["card"]))
			if ui < 0:
				print("  !! jst_up card %s is not in engine p%d's hand, so no face-up S/T is placed" % [str(ju["card"]), up])
				guard_failures += 1
				failures += 1
				continue
			var uz2: int = CustomDuelOps.set_st_from_pile(eng, up, 11, ui, up, true)
			_idle(duel, 2000)
			if uz2 < 0:
				print("  !! jst_up card %s did not place (set_st_from_pile -> %d)" % [str(ju["card"]), uz2])
				guard_failures += 1
				failures += 1
				continue
			# A face-up S/T can open a prompt as it is PLACED (measured by the Dark Sanctuary lane), and nothing in setup
			# answered it, so the run hung there before the act ever started. Answer it here, print what was answered, and
			# refuse an undeclared answer instead of silently taking option 1: a fixture that did not expect the dialog has
			# to hear about it, because the prompt is part of what the cell measures.
			var _ju_guard: int = 0
			while not duel.dialog_open.is_empty() and _ju_guard < 8:
				_ju_guard += 1
				var _ju_ans: Variant = ju.get("answer", null)
				print("  jst_up dialog opened: %s -> answer %s" % [str(duel.dialog_open).substr(0, 160), str(_ju_ans)])
				if _ju_ans == null:
					_pump_gap(sc, "jst_up opened a dialog the fixture did not declare (add \"answer\" to the jst_up entry); answered 1")
					_ju_ans = 1
				_answer(duel, int(_ju_ans))
				_idle(duel, 2000)
			print("  jst_up place %s -> zone %d" % [str(ju["card"]), uz2])
		print("  joey field set: ", _state(eng))

	# Joey: the jfield/jst placement leaves the engine in MP1, and the scenario-level "phase" only writes the
	# Core global. Re-apply it on the Joey turn word so battle-phase gates see the scenario phase.
	if eng != duel and sc.has("phase"):
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | ((int(sc.get("phase", 2)) & 7) << 1))
	# "preequip": link an already placed Union/Equip card (spell zone eq) to a monster (tgt) of player p; "attacked" marks it as having attacked this turn.
	# Without it a Union/Equip fixture is never linked and reads as a production failure (ported from the 2384291 series onto b74).
	for pe in (sc.get("preequip", []) if typeof(sc.get("preequip")) == TYPE_ARRAY else []):
		var pep: int = int(pe.get("p", 0))
		if eng != duel:
			pep = 1 - pep
		# "eq" is the S/T ZONE INDEX the card sits in, not its card id. A fixture that passes the card id here used to
		# link a key like "0:3077" that matches no zone: the link silently did nothing and the cell stayed green for
		# the wrong reason (Battle-Scarred 3077 was exactly this). A card id is accepted too, resolved to the zone
		# that holds it; when neither fits, this is a guard, not a silent no-op.
		var pe_eq: int = int(pe.get("eq", -1))
		if pe_eq < 5 or pe_eq > 9:
			var pe_zone := -1
			for pz in range(5, 10):
				if CustomDuelOps.zone_id(eng, pep, pz) == pe_eq:
					pe_zone = pz
					break
			if pe_zone < 0:
				print("  !! preequip eq=%d is neither an S/T zone index (5-9) nor a card id placed on P%d: no link created" % [pe_eq, pep])
				guard_failures += 1
				failures += 1
				continue
			pe_eq = pe_zone
		CustomDuelOps.link_equip(eng, pep, pe_eq, pep, int(pe["tgt"]))
		# "union": true marks the linked card as an ACTIVATED Union monster. link_equip writes the link only; the
		# union_equipped zone flag is written by the Union's own activation resolution (custom_effects_monsters_2.gd:342),
		# so without this a preequip fixture models a link nothing will ever consult - the rule in
		# CustomDuelOps.union_substitute tests both. Printed, never silent.
		if bool(pe.get("union", false)):
			CustomDuelOps.set_zflag_net(eng, pep, pe_eq, "union_equipped", true)
			print("  preequip eq=%d linked to P%d z%d as an ACTIVATED Union (union_equipped set)" % [pe_eq, pep, int(pe["tgt"])])
		if bool(pe.get("attacked", false)):
			CustomDuelOps.note_attacked(eng, pep, int(pe["tgt"]))
			var pe_at: int = (JoeyMem.pl(pep) + 0x10) if CustomDuelOps.is_joey(eng) else (DuelMem.pl(pep) + 0x16)
			eng.m.set_u16(pe_at, eng.m.u16(pe_at) | (1 << int(pe["tgt"])))
		if sc.get("dbg_eng", false):
			print("  PE eq=", pe["eq"], " tgt=", pe["tgt"], " atk_t=", CustomDuelOps.eff_atk(eng, pep, int(pe["tgt"])), " hasatk_t=", CustomDuelOps.has_attacked(eng, pep, int(pe["tgt"])), " links=", _state(eng))
	if sc.has("preequip"):
		_idle(duel, 2000)
	if not _board_guard(eng, duel, sc):
		_act_refused = true
		_sc_ok = true
		return
	if act.is_empty():
		_sc_ok = true
		return
	# "pretm": pre-activate a trap monster through the real shared procedure (activate_trap_as_monster),
	# so battle/destroy scenarios start from the true post-activation state. Scenario p (flipped for Joey).
	for tme in sc.get("pretm", []):
		var tpp2: int = int(tme.get("p", 0))
		if eng != duel:
			tpp2 = 1 - tpp2
		var tmzz: int = CustomDuelOps.activate_trap_as_monster(eng, tpp2, int(tme.get("st", 5)), int(tme.get("atk", 0)), int(tme.get("def", 0)), int(tme.get("type", 15)), int(tme.get("attr", 0)), int(tme.get("lv", 4)), bool(tme.get("def_pos", false)))
		if tmzz < 0:
			print("  !! pretm p=%d st=%d did not activate (activate_trap_as_monster -> %d), so the fixture's trap monster is not on the board and every expect below measures an empty zone" % [tpp2, int(tme.get("st", 5)), tmzz])
			guard_failures += 1
			failures += 1
			continue
		if bool(tme.get("cannot_attack", false)):
			CustomDuelOps.zflags(eng, tpp2, tmzz)["cannot_attack"] = true
		# The engine arms the Dark Sanctuary mark itself in sanct_summon_from_pile; activate_trap_as_monster does
		# not, so a fixture that places the trap monster directly has to say so. Without this the record has no
		# "sanct" and CustomDuelOps.is_spirit_monster is false, which makes sanct_card_immune false, which makes
		# every protection cell fail by construction - measured: cells 8 and 10 were red on this tree for exactly
		# that reason and green once the mark is armed.
		if bool(tme.get("sanct", false)):
			CustomDuelOps.state(eng)["trap_monsters"]["%d:%d" % [tpp2, tmzz]]["sanct"] = true
			print("  pretm p=%d st=%d -> monster zone %d marked sanct (fixture arming)" % [tpp2, int(tme.get("st", 5)), tmzz])
		else:
			# Not an error: most trap monsters are not Spirit Messages. Said for every entry, so a protection cell
			# can see that no mark was armed instead of reading a false red as a card defect.
			print("  pretm p=%d st=%d -> monster zone %d (no sanct mark armed; add sanct:true for a Spirit Message)" % [tpp2, int(tme.get("st", 5)), tmzz])
		print("  pretm p=%d st=%d -> monster zone %d | %s" % [tpp2, int(tme.get("st", 5)), tmzz, _state(eng)])
	_idle(duel, 2000)
	if sc.get("dbg_eng", false):
		print("  eng class=", eng.get_script().resource_path, " is_joey=", CustomDuelOps.is_joey(eng), " hand_n=", CustomDuelOps.pile_count(eng, 0, 11), " deck_n=", CustomDuelOps.pile_count(eng, 0, 13))
		print("  eng state: ", _state(eng))
	CustomDuelOps.net_test_hook = Callable()  # a previous scenario's prompt hook must not leak into this one
	# The recording transport must not survive a scenario either: `_net_sink` is a member and the duel keeps it as
	# `net`, so a later cell in the same file counted the PREVIOUS cell's packets (measured 5 Dec: a control with
	# "net" absent read netop23 == 1 because scenario 1's sink was still installed). A netop assertion that depends
	# on the cell before it is the same class of false green as one that reads 0 and passes.
	_net_sink = null
	if duel.get("net") != null:
		duel.net = null
	duel.game_mode = 0  # DuelBase.GAME_NETWORK is 3; 0 is the local game the scenario starts in
	# "hot_seat": the second player is a human at this machine, so the four chooser helpers must open a window for p1
	# instead of taking the CPU shortcut. Set HERE, before the board and before the act, because chooser_for() reads
	# duel.hot_seat at the decision itself. NOT set by this key: the engine's own MODE_HOT_SEAT bit (0xa114b4 0x200) -
	# the only writer is f541850, called from f5418a0, and the harness never starts the duel through that path. A cell
	# that needs the mode bit must say so; this key sets the variable the gate reads.
	# "lang": pin the UI language for this cell ("e" English, "a" Arabic, "s" Spanish). Custom prompt text is the only
	# identity a msg -1 dialog has, and lang_text() switches it with Assets.lang, so a text assertion without a pinned
	# language is a coin toss: the same fixture read English on one tree and Arabic on another on 2026-12-07.
	if sc.has("lang"):
		Assets.lang = str(sc["lang"])
	duel.hot_seat = bool(sc.get("hot_seat", false))
	if duel.hot_seat:
		print("== HOT SEAT on: p1 decisions are answered on this machine (chooser_for(p1) = HOT_SEAT; engine mode bit not set)")
	_prompt_fired = false
	_list_prompt_fired = false
	_pick_seq_i = 0
	# Per scenario. It used to be zeroed only inside the act path (line ~2240), so a cell that stopped before its
	# act (headless refusal, a setup guard) left its confirm count for the next cell to read.
	_confirm_i = 0
	_all_blocked_cell = false   # per scenario: a previous cell's all-blocked verdict must not silence this one's guard
	_pile_i = 0
	_pile_decl = sc.get("pile_picks", [])
	_ans_used = 0
	_list_row_used = 0
	_pick_used = 0
	_opt_keys_counted.clear()
	# declare_picks: option indices for DECLARE dialogs, in order (see _answer). Reset here so a previous scenario's
	# unused pick cannot answer this one's dialog.
	var _dp_act: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	# A SUPPLIED ANSWER IS INVISIBLE IN THE OUTPUT. A prompt answered on the frame it opens leaves no window in the
	# log, so a reader cannot tell "the card never asked" from "the cell answered before anyone looked" - E - Emergency
	# Call 3155 was read as never asking for exactly that reason. One line per scenario that supplies answers, so the
	# question "did this cell answer a prompt, or was there none" is answerable without opening the fixture.
	# The same keys are read from the scenario AND from its act (act.answers is the commonest form), so both are checked.
	var _sup_act: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	var _sup_a: Array = sc.get("answers", _sup_act.get("answers", []))
	_ans_declared = _sup_a.size()
	var _sup_lp: Array = sc.get("list_picks", _sup_act.get("list_picks", []))
	var _sup_dp: Array = sc.get("declare_picks", _sup_act.get("declare_picks", []))
	var _sup_dlg: String = str(sc.get("dlg_ans", _sup_act.get("dlg_ans", "-")))
	var _sup_la: String = str(sc.get("list_ans", _sup_act.get("list_ans", "-")))
	# block_screen: true | N | {"frames": N} - the answer pass must HOLD the open window for N frames before answering.
	# Read from the scenario and from its act, the same two places answers/list_picks come from.
	var _bs_raw: Variant = sc.get("block_screen", _sup_act.get("block_screen", false))
	_block_decl = false
	_block_held = false
	_block_frames_held = 0
	_block_shape = ""
	_block_frames = 30
	if typeof(_bs_raw) == TYPE_BOOL:
		_block_decl = bool(_bs_raw)
	elif typeof(_bs_raw) == TYPE_DICTIONARY:
		_block_decl = true
		_block_frames = int((_bs_raw as Dictionary).get("frames", 30))
	elif typeof(_bs_raw) == TYPE_INT or typeof(_bs_raw) == TYPE_FLOAT:
		_block_decl = int(_bs_raw) > 0
		_block_frames = int(_bs_raw)
	if (not _sup_a.is_empty()) or (not _sup_lp.is_empty()) or (not _sup_dp.is_empty()) or _sup_dlg != "-" or _sup_la != "-" or _block_decl:
		print("== SUPPLIED answers=%s list_picks=%s declare_picks=%s dlg_ans=%s list_ans=%s block_screen=%s :: this cell ANSWERS a prompt; an empty window in the log below does not mean the card never asked" % [str(_sup_a), str(_sup_lp), str(_sup_dp), _sup_dlg, _sup_la, ("%d frames" % _block_frames) if _block_decl else "-"])
	_declare_picks = (sc.get("declare_picks", _dp_act.get("declare_picks", [])) as Array).duplicate()
	_pick_ids = (sc.get("pick_ids", _dp_act.get("pick_ids", [])) as Array).duplicate()
	# WHICH WINDOW THE CELL MEANS. pick_ids is one queue, and a cell can open several windows: without this a list
	# window earlier in the cell ate the id a later declare dialog was meant to get (measured on zz_2812_pickid).
	# A route the cell did NOT name leaves the id alone: no consume, no guard, because there it was never meant.
	_pick_id_routes.clear()
	for _rt in str(sc.get("pick_ids_route", _dp_act.get("pick_ids_route", ""))).split(",", false):
		_pick_id_routes.append(_rt.strip_edges())
	var _dp_raw = sc.get("discard_pick", _dp_act.get("discard_pick", 0))
	_discard_picks.clear()
	if _dp_raw is Array:
		# One pick per TYPE-8 window, in the order the windows open: a card that raises the window once per hand
		# (1071, 1256 in hot seat) needs a pick for each, and the two picks are from different hands.
		for _v in _dp_raw:
			_discard_picks.append(int(_v))
		_discard_pick = int(_discard_picks[0]) if not _discard_picks.is_empty() else 0
	else:
		_discard_pick = int(_dp_raw)
	# A cell that names its cards with pick_ids needs the same hook: before this the hook was installed only for a
	# prompt_pick label, so a pick_ids-only cell never reached the resolver and the route could not be measured.
	if (sc.has("prompt_pick") or _pick_route_on("list") or _pick_route_on("pile")) and not CustomDuelOps.is_joey(eng):
		# Core: answer ask_pick prompts through the two-machine test hook (network role "solo" for player 0, no second machine).
		var cp_label: String = str(sc.get("prompt_pick", ""))
		var cp_seq: Array = sc.get("prompt_picks", [])
		var cp_n: Array = [0]
		duel.game_mode = DuelBase.GAME_NETWORK
		CustomDuelOps.net_test_hook = func(kind: String, text: String, extra: Dictionary) -> Dictionary:
			print("  PROMPT ", kind, " ", text.substr(0, 50), " mode=", extra.get("declare_mode", ""))
			if kind == "pile" and bool(sc.get("prompt_cancel", false)):
				# Closing the pile list without a card (the declining Cancel where the site is cancelable): -1 reaches on_list(-1).
				_prompt_fired = true
				print("  PROMPT pile answered CANCEL")
				return {"yes": false, "val": -1}
			if kind == "pile":
				# A pile prompt needs a ROW the way a list window needs list_picks. Before this the hook answered row 0
				# whatever the cell said, so a cell could not name a row and a mutant that withheld it stayed green.
				if not _pick_ids.is_empty() and _pick_route_on("pile"):
					var pp_id: int = int(_pick_ids[0])
					var pp_id_row: int = _pick_id_row_in_pile(duel, int(_dp_act.get("p", 0)), int(extra.get("loc", -1)), pp_id, "PROMPT pile")
					if pp_id_row >= 0:
						_pick_ids.pop_front()
						_decl_consumed_list += 1
						_prompt_fired = true
						_list_prompt_fired = true
						print("   PICK_ID pile row %d for card %d (%s)" % [pp_id_row, pp_id, _name_of(pp_id)])
						return {"yes": true, "val": pp_id_row}
				var pp_row: int = 0
				if _pile_i < _pile_decl.size():
					pp_row = int(_pile_decl[_pile_i])
				elif not _pile_decl.is_empty():
					_pump_gap(sc, "pile prompt #%d opened with no declared pile_picks entry; row 0 answered by default" % (_pile_i + 1))
				_pile_i += 1
				_prompt_fired = true
				# A pile prompt IS a real picker window: it consumes a declared pile_picks row. It does not consume
				# a prompt_pick label, so it is counted here for the "a picker really opened" half of the guard
				# only - the label half is the list branch below, and pile_picks has its own unused check.
				_list_prompt_fired = true
				print("  PROMPT pile row=%d declared=%s" % [pp_row, str(_pile_decl)])
				return {"yes": true, "val": pp_row}
			if str(extra.get("declare_mode", "")) == "list":
				_prompt_fired = true
				_list_prompt_fired = true
				var cp_opts: Array = extra.get("declare_options", [])
				print("  PROMPT options: ", str(cp_opts))
				if cp_n[0] < cp_seq.size():
					cp_label = str(cp_seq[cp_n[0]])
				cp_n[0] += 1
				_pick_seq_i = cp_n[0]
				if not _pick_ids.is_empty() and _pick_route_on("list"):
					var cp_id_row: int = _pick_id_row_in_labels(cp_opts, int(_pick_ids[0]), "PROMPT options", "", duel)
					if cp_id_row >= 0:
						var cp_id_used: int = int(_pick_ids[0])
						_pick_ids.pop_front()
						_decl_consumed_list += 1
						print("   PICK_ID row %d for card %d (%s) of %d option(s)" % [cp_id_row, cp_id_used, _name_of(cp_id_used), cp_opts.size()])
						return {"yes": true, "val": cp_id_row}
				var cp_idx := -1
				for oi2 in cp_opts.size():
					if str(cp_opts[oi2]).find(cp_label) >= 0:
						cp_idx = oi2
						break
				if sc.has("expect_prompt_options"):
					# The window must offer every candidate the rule names, not just the one we pick.
					_count_prompt_option_assert("expect_prompt_options")
					var cp_miss: Array = []
					for want_o in sc["expect_prompt_options"]:
						var found_o := false
						for oo in cp_opts:
							if str(oo).find(str(want_o)) >= 0:
								found_o = true
								break
						if not found_o:
							cp_miss.append(str(want_o))
					if cp_miss.is_empty():
						print("  PROMPT OPTIONS OK: ", str(sc["expect_prompt_options"]))
					else:
						print("  !! PROMPT OPTIONS missing: ", str(cp_miss), " offered=", str(cp_opts))
						# A failed assertion, not a guard: this check ran and its claim is false.
						failures += 1
				if sc.has("expect_cancel_offered"):
					# The Cancel (declining) button is offered only where the printed text makes the effect optional.
					_count_prompt_option_assert("expect_cancel_offered")
					var offered_c: bool = bool(extra.get("declare_cancel", false))
					if offered_c != bool(sc["expect_cancel_offered"]):
						print("  !! CANCEL offered=%s expected=%s" % [str(offered_c), str(sc["expect_cancel_offered"])])
						failures += 1
					else:
						print("  CANCEL offered=%s as expected" % str(offered_c))
				if sc.has("forbid_prompt_options"):
					# A face-down card must not be named in the list (the player who does not own it must not learn it).
					_count_prompt_option_assert("forbid_prompt_options")
					for bad_o in sc["forbid_prompt_options"]:
						for oo2 in cp_opts:
							if str(oo2).find(str(bad_o)) >= 0:
								print("  !! PROMPT leaks '%s' in option '%s'" % [str(bad_o), str(oo2)])
								failures += 1
				if bool(sc.get("prompt_cancel", false)):
					# The Cancel button of the list window: the no callback runs.
					print("  PROMPT answered CANCEL")
					return {"yes": false, "val": 0}
				if cp_idx < 0 and not sc.has("prompt_pick_any"):
					print("  !! PROMPT option not found for pick '%s' in %s" % [cp_label, str(cp_opts)])
					guard_failures += 1
					failures += 1
				return {"yes": true, "val": maxi(cp_idx, 0)}
			if kind == "opt" and sc.has("confirm_answers"):
				# Per-prompt Yes/No answers in order (true = Yes), for effects with a menu gate before the optional pick.
				var ca: Array = sc["confirm_answers"]
				var cai: int = _confirm_i
				_confirm_i += 1
				var cay: bool = bool(ca[cai]) if cai < ca.size() else true
				print("  PROMPT confirm #", cai, " answered ", "YES" if cay else "NO")
				return {"yes": cay, "val": 0}
			if kind == "opt" and bool(sc.get("confirm_decline", false)):
				# The declining answer on an optional-effect Yes/No gate (printed "You can"): the effect does not start.
				print("  PROMPT optional gate answered NO")
				return {"yes": false, "val": 0}
			if bool(sc.get("cancel_confirms", false)):
				# A plain Yes/No confirm (the one-candidate optional pick): the No button.
				_prompt_fired = true
				print("  PROMPT confirm answered NO")
				return {"yes": false, "val": 0}
			if extra.has("declare_holder") or not (extra.get("declare_options", []) as Array).is_empty():
				# A declare prompt whose mode is not list (a zone/row pick) had no answer path here: it fell through
				# to the yes/row-0 return below, which is the engine's FIRST candidate, not the fixture's pick. That is
				# the silent scan README trap 3 describes, and it left no line in the log at all.
				# ROUND 6, F18: same rule as the Joey twin - charged in every mode, and the text names the mode, the option
				# count and the holder size (a name/type declare carries a real, empty holder, so "untouched" was not the story).
				# ROUND 6b: the charge is `failures += 1` ALONE - no _pump_gap call here. A gap charges once under --strict and
				# not at all under --lenient (it bumps guard_failures, and the verdict subtracts pump gaps back out of guards_here),
				# so gap plus explicit charge was 2 under --strict and 1 under --lenient: a count that changes with the mode.
				# One unhandled prompt, one failure event, the same number in every mode; the print above is the diagnostic.
				var _chl: int = (extra.get("declare_holder", []) as Array).size()
				print("  !! PROMPT declare prompt unhandled: kind=%s mode=%s options=%d holder_size=%d -> answered yes/row 0" % [kind, str(extra.get("declare_mode", "")), (extra.get("declare_options", []) as Array).size(), _chl])
				failures += 1
			if sc.has("log_confirm"):
				print("  PROMPT confirm answered YES")
			return {"yes": true, "val": 0}
	if sc.has("prompt_pick") and CustomDuelOps.is_joey(eng):
		# Joey only: answer the engine's custom prompts like a player. A "declare_mode: list" prompt (ask_pick) selects the option whose
		# label equals prompt_pick; other prompts answer yes. The core Duel has no prompt surface headless (it falls back to its automatic choice).
		var pp_label: String = str(sc["prompt_pick"])
		var pp_seq: Array = sc.get("prompt_picks", [])
		var pp_n: Array = [0]
		eng.custom_prompt = func(_pl: int, text: String, on_yes: Callable, _on_no: Callable, extra: Dictionary) -> bool:
			print("  PROMPT ", text.substr(0, 60), " mode=", extra.get("declare_mode", ""))
			if str(extra.get("declare_mode", "")) == "list":
				_prompt_fired = true
				_list_prompt_fired = true
				var opts: Array = extra.get("declare_options", [])
				var hld: Array = extra.get("declare_holder", [])
				print("  PROMPT options: ", str(opts))
				# Same list checks as the Core hook: every wanted label offered, no forbidden label (a set card's name) shown.
				if sc.has("expect_prompt_options"):
					_count_prompt_option_assert("expect_prompt_options")
				for want_j in sc.get("expect_prompt_options", []):
					var found_j := false
					for oo_j in opts:
						if str(oo_j).find(str(want_j)) >= 0:
							found_j = true
					if not found_j:
						print("  !! PROMPT OPTIONS missing: ", str(want_j), " offered=", str(opts))
						failures += 1
				if sc.has("expect_cancel_offered"):
					# The Cancel (declining) button is offered only where the printed text makes the effect optional.
					_count_prompt_option_assert("expect_cancel_offered")
					var offered_c: bool = bool(extra.get("declare_cancel", false))
					if offered_c != bool(sc["expect_cancel_offered"]):
						print("  !! CANCEL offered=%s expected=%s" % [str(offered_c), str(sc["expect_cancel_offered"])])
						failures += 1
					else:
						print("  CANCEL offered=%s as expected" % str(offered_c))
				if sc.has("forbid_prompt_options"):
					_count_prompt_option_assert("forbid_prompt_options")
				for bad_j in sc.get("forbid_prompt_options", []):
					for oo_j2 in opts:
						if str(oo_j2).find(str(bad_j)) >= 0:
							print("  !! PROMPT leaks '%s' in option '%s'" % [str(bad_j), str(oo_j2)])
							failures += 1
				if bool(sc.get("prompt_cancel", false)):
					print("  PROMPT answered CANCEL")
					if _on_no.is_valid():
						_on_no.call()
					return true
				if not _pick_ids.is_empty() and _pick_route_on("list"):
					var j_id_row: int = _pick_id_row_in_labels(opts, int(_pick_ids[0]), "PROMPT options", "", duel)
					if j_id_row >= 0:
						var j_id_used: int = int(_pick_ids[0])
						_pick_ids.pop_front()
						_decl_consumed_list += 1
						if hld.size() > 0:
							hld[0] = j_id_row
						print("   PICK_ID row %d for card %d (%s) of %d option(s)" % [j_id_row, j_id_used, _name_of(j_id_used), opts.size()])
						on_yes.call()
						return true
				if pp_n[0] < pp_seq.size():
					pp_label = str(pp_seq[pp_n[0]])
				pp_n[0] += 1
				_pick_seq_i = pp_n[0]
				var oi: int = -1
				for oj in opts.size():
					if str(opts[oj]).find(pp_label) >= 0:
						oi = oj
						break
				if oi < 0 and not sc.has("prompt_pick_any"):
					# prompt_pick_any IS THE CELL SAYING IT DOES NOT CARE WHICH OPTION. The Core twin reads the key this way
					# (its label check is `cp_idx < 0 and not sc.has("prompt_pick_any")`); this branch did not, so every Joey
					# cell written with the corpus idiom `prompt_pick: ""` + `prompt_pick_any: true` - 67 cells in 14 files -
					# was charged a pump gap for a pick it had explicitly left open. Under --strict a gap is not a pass, so
					# those cells were reading not-a-pass for a reason that was not the game. Measured on fd_armed_cancel_joey_2508.
					_pump_gap(sc, "Joey prompt_pick '%s' matched none of %s; option 0 was taken by default" % [pp_label, str(opts)])
				if hld.size() > 0:
					hld[0] = maxi(oi, 0)
				# ROUND 6, F19: the answer for a declare list is the holder write above PLUS on_yes. ask_declare builds the holder
				# as [-1] and its yes closure reads it (custom_duel_ops.gd:4602-4608), so the holder must be written first, and
				# on_yes must run or the effect never happens at all (ask_optional's Joey path delegates to this hook and returns
				# its bool). Without this exit the list branch fell out into the unhandled-declare guard below, so a correctly
				# answered prompt was scored as a failure and the log said the holder was untouched right after writing it.
				on_yes.call()
				return true
			if sc.has("confirm_answers") and str(extra.get("declare_mode", "")) != "list":
				# Per-prompt Yes/No answers in order (true = Yes), the Joey twin of the Core hook.
				var jca: Array = sc["confirm_answers"]
				var jcai: int = _confirm_i
				_confirm_i += 1
				var jcay: bool = bool(jca[jcai]) if jcai < jca.size() else true
				print("  PROMPT confirm #", jcai, " answered ", "YES" if jcay else "NO")
				_prompt_fired = true
				if jcay:
					on_yes.call()
				elif _on_no.is_valid():
					_on_no.call()
				return true
			if bool(sc.get("confirm_decline", false)) and str(extra.get("declare_mode", "")) != "list":
				print("  PROMPT optional gate answered NO")
				if _on_no.is_valid():
					_on_no.call()
				return true
			if bool(sc.get("prompt_cancel", false)):
				# The declining answer on a prompt that is not a list window (one-candidate confirm):
				# same as closing the list, the effect does not happen.
				_prompt_fired = true
				print("  PROMPT answered CANCEL")
				# CANCEL IS A REAL OPTION ON THIS WINDOW (parent ruling 2026-12-06): this branch IS the declining answer,
				# so expect_cancel_offered is a checkable claim here, not noise. Leaving it uncredited made every cancel
				# cell on a Yes/No window read GREEN beside a coverage mismatch that named nothing (2588, 2619).
				if sc.has("expect_cancel_offered"):
					_count_prompt_option_assert("expect_cancel_offered")
					if not bool(sc["expect_cancel_offered"]):
						print("  !! CANCEL offered=true expected=false (this window's declining branch answered it)")
						failures += 1
					else:
						print("  CANCEL offered=true as expected (non-list window)")
				if _on_no.is_valid():
					_on_no.call()
				return true
			if extra.has("declare_holder") or not (extra.get("declare_options", []) as Array).is_empty():
				# ROUND 6, F18: a path that did not measure what the cell claims is a hard red in every mode, the UNASSERTED
				# rule - not a note that only --strict turns into a failure. The text prints the mode, the option count and the
				# holder size, because "holder untouched" was false whenever the branch was reached from the list path.
				# ROUND 6b: the charge is `failures += 1` ALONE - no _pump_gap call here, same reason as the Core twin: a gap
				# charges once under --strict and not at all under --lenient, so gap plus charge counted 2 and then 1.
				var _jhl: int = (extra.get("declare_holder", []) as Array).size()
				print("  !! PROMPT declare prompt unhandled: mode=%s options=%d holder_size=%d -> on_yes" % [str(extra.get("declare_mode", "")), (extra.get("declare_options", []) as Array).size(), _jhl])
				failures += 1
			on_yes.call()
			return true
	if sc.has("set_pflags"):
		# [[{k: v}, ...p0], [...p1]]: engine-level per-player custom flags set before the act (e.g. reborn_ra_turn)
		# set_pflags was the ONE placement key that did not apply the adapter flip: it wrote pflags(eng, scenario_p)
		# while pflags keys by `p & 1`, so on Joey the scenario's p0 flag landed on engine player 0 = scenario p1 and
		# the cell read a false red (measured by the spell lane on 3276 cell B, trap_hand_turn). It now flips like
		# jplace/jgy/jst and the expect reader, and it PRINTS the mapping so a wrong side is visible in the log.
		for spf_p in 2:
			var spf_d: Dictionary = (sc["set_pflags"] as Array)[spf_p] if spf_p < (sc["set_pflags"] as Array).size() else {}
			var spf_e: int = spf_p if eng == duel else 1 - spf_p
			for spf_k in spf_d:
				CustomDuelOps.pflags(eng, spf_e)[str(spf_k)] = int(spf_d[spf_k])
			if not spf_d.is_empty():
				print("  set_pflags scenario p%d -> engine p%d: %s" % [spf_p, spf_e, str(spf_d.keys())])
	if sc.has("clear_hand"):
		var chp: int = int(sc["clear_hand"])
		var chp_e: int = chp if eng == duel else 1 - chp
		while CustomDuelOps.pile_count(eng, chp_e, 11) > 0:
			CustomDuelOps.discard_hand_slot(eng, chp_e, 0, 0)
		print("  CLEAR_HAND scenario p%d (engine p%d) -> %s" % [chp, chp_e, _state(eng).substr(0, 140)])
	var p: int = int(act.get("p", 0))
	if sc.has("rng_seed"):
		# Siembra el generador de efectos (custom_rand) para que la tirada de dado del escenario sea conocida.
		# No sustituye la tirada: dice_roll sigue siendo el unico camino, solo con la secuencia sembrada.
		var rr_s := MsvcRand.new()
		rr_s.srand(int(sc["rng_seed"]))
		CustomDuelOps.state(eng)["custom_rng"] = rr_s
	if sc.has("hopt_seed"):
		# HOPT_SEED: pre-set the once-per-turn store so a cell can make the clause REFUSE, not only assert it afterwards.
		# Entries are [p, cid] or [p, cid, slot] in the SCENARIO player space: they go through _rp with the same key
		# name the reader uses ("canhopt"), so a seed and a "pN.canhopt.<cid>[.<slot>]" assertion name the same player
		# on every engine. The write is the one mark_hopt does
		# (state(duel)["hopt"]["<p>:<cid>[:<slot>]"] = turn_number(duel)), and it is made on `duel` rather than `eng`
		# because state() keys its dictionaries by instance id while _query reads can_hopt through `duel`: seeding `eng`
		# on the Joey adapter would fill a dictionary nothing asserts on.
		var hs_v: Variant = sc.get("hopt_seed")
		if typeof(hs_v) != TYPE_ARRAY:
			print("  !! HOPT_SEED must be an array of [p, cid] or [p, cid, slot]; got %s. Nothing was seeded, so the clause cannot refuse." % str(typeof(hs_v)))
			failures += 1
		else:
			for hs_e in hs_v:
				if typeof(hs_e) != TYPE_ARRAY or (hs_e as Array).size() < 2:
					print("  !! HOPT_SEED entry %s is not [p, cid] or [p, cid, slot]; skipped." % str(hs_e))
					failures += 1
					continue
				var hs_p: int = _rp(duel, int(hs_e[0]), "canhopt")
				var hs_cid: int = int(hs_e[1])
				var hs_slot: int = int(hs_e[2]) if (hs_e as Array).size() > 2 else 0
				CustomDuelOps.mark_hopt(duel, hs_p, hs_cid, hs_slot)
				print("  HOPT_SEED p%d (engine p%d) card %d slot %d -> canhopt now %s" % [int(hs_e[0]), hs_p, hs_cid, hs_slot, str(CustomDuelOps.can_hopt(duel, hs_p, hs_cid, hs_slot))])
	if sc.has("opd_seed"):
		# OPD_SEED: pre-set the once-per-DUEL store so a cell can make a "you can only activate this once per Duel"
		# clause REFUSE instead of only asserting it afterwards. Entries are [p, cid] in the SCENARIO player space and
		# go through _rp with the reader's key name; the write is the one mark_opd makes (state(duel)["opd"]["<p>:<cid>"]).
		# It exists because that store lives in the duel state and no fixture key could reach it: the only way to spend
		# the once-per-Duel use was to activate the card twice, and a second Field Spell activation also leaves one card
		# in hand, so such a cell could not tell "refused" from "the first one was replaced".
		var os_v: Variant = sc.get("opd_seed")
		if typeof(os_v) != TYPE_ARRAY:
			print("  !! OPD_SEED must be an array of [p, cid]; got %s. Nothing was seeded, so the clause cannot refuse." % str(typeof(os_v)))
			failures += 1
		else:
			for os_e in os_v:
				if typeof(os_e) != TYPE_ARRAY or (os_e as Array).size() < 2:
					print("  !! OPD_SEED entry %s is not [p, cid]; skipped." % str(os_e))
					failures += 1
					continue
				var os_p: int = _rp(duel, int(os_e[0]), "canopd")
				var os_cid: int = int(os_e[1])
				CustomDuelOps.mark_opd(duel, os_p, os_cid)
				print("  OPD_SEED p%d (engine p%d) card %d -> canopd now %s" % [int(os_e[0]), os_p, os_cid, str(CustomDuelOps.can_opd(duel, os_p, os_cid))])
	if eng != duel:
		p = 1 - p  # the Joey rules engine indexes players the other way round from the adapter
	_sp["pre_act"] = Time.get_ticks_msec()
	# PHASE AS A PRECONDITION (2026-12-08). Eight act kinds already write the phase register inside their own drive
	# (fmenu, fmenu_zone, core_hand_action, set_activate_probe, menu_sweep, can_attack_target, can_attack_probe,
	# standby), so none of them can set the phase for a DIFFERENT act, and the ui_driver cannot leave MP1 at all
	# (measured 2026-12-07: the M1/BP/M2 plates take the click and change nothing, only EP responds and it ends the
	# turn). A cell that needs to act in MP2 declares it here instead of clicking it: "set_phase": 4 on the act (or on
	# the scenario). The register is 0xa133f2 bits 1-3 for Yugi/Kaiba and JoeyMem.TURN bits 1-3 on the Joey engine.
	var _pset_v: Variant = act.get("set_phase", sc.get("set_phase", null))
	if _pset_v != null:
		var _pset: int = int(_pset_v) & 7
		var _preg: int = JoeyMem.TURN if CustomDuelOps.is_joey(eng) else 0xa133f2
		var _pbefore: int = (eng.m.u8(_preg) >> 1) & 7
		eng.m.set_u8(_preg, (eng.m.u8(_preg) & ~0xe) | (_pset << 1))
		var _pafter: int = (eng.m.u8(_preg) >> 1) & 7
		print("  SET_PHASE precondition asked=%d before=%d after=%d reg=0x%x engine=%s" % [_pset, _pbefore, _pafter, _preg, "joey" if CustomDuelOps.is_joey(eng) else "core"])
		if _pafter != _pset:
			failures += 1
			print("  !! SET_PHASE the phase byte reads %d after asking for %d, so the act below would run in the wrong phase" % [_pafter, _pset])
	# NO DELTA, first half: what does every declared expect key read BEFORE the act? Taken here, after setup and
	# before the act dispatches, so the comparison at check time is "did the act change this", not "is this true".
	# A key the reader itself refuses (a guard is raised) is left out of the snapshot: its own guard already says it,
	# and snapshotting it would charge the same guard twice.
	# Does this cell declare an answer to the prompts its act can open? If it does not, any prompt that opens is answered
	# by the engine on the player's behalf, and the cell measures the engine's choice. auto_answer is NOT in this list:
	# it is the switch that lets the engine answer, not a declaration of what to answer.
	_cell_answers_declared = false
	_decl_dlg = false
	_decl_list = false
	_sc_allow_open = bool(sc.get("allow_open_prompt", false))
	var _akeys := ["answer", "answers", "list_picks", "declare_picks", "block_screen", "prompt_pick", "prompt_picks", "pile_picks", "confirm_answers", "dlg_ans", "dlg_answer", "list_ans", "net_picks", "pick_ids"]
	for _ak in _akeys:
		for _src in [sc, act]:
			if _src.has(_ak):
				var _av: Variant = _src[_ak]
				if _av != null and not (_av is String and str(_av) == "") and not (_av is Array and (_av as Array).is_empty()):
					_cell_answers_declared = true
					if _ak in DECL_DLG_KEYS:
						_decl_dlg = true
					if _ak in DECL_LIST_KEYS:
						_decl_list = true
	# A "steps" key that is not a list is legal on some act kinds (joey_hand_action reads act["steps"] as a switch),
	# and iterating it aborted _scenario before the act dispatched: three god-window cells died here with SCRIPT ERROR
	# "Unable to iterate on object of type 'bool'" and then failed four asserts against a board the act never touched.
	# Type-guarded, and named when it happens so a fixture that means a list and wrote a bool is told.
	var _steps_v: Variant = act.get("steps", [])
	if _steps_v != null and not (_steps_v is Array):
		print("  !! STEPS NOT A LIST: act kind '%s' carries \"steps\" as %s; the step scan below skips it (this is not a failure - some act kinds read steps as a switch)" % [str(act.get("kind", "?")), type_string(typeof(_steps_v))])
	for _st in (_steps_v if _steps_v is Array else []):
		if typeof(_st) != TYPE_DICTIONARY:
			continue
		for _ak in _akeys:
			if (_st as Dictionary).has(_ak):
				var _sv: Variant = (_st as Dictionary)[_ak]
				if _sv != null and not (_sv is String and str(_sv) == "") and not (_sv is Array and (_sv as Array).is_empty()):
					_cell_answers_declared = true
					if _ak in DECL_DLG_KEYS:
						_decl_dlg = true
					if _ak in DECL_LIST_KEYS:
						_decl_list = true
	# FIX 2026-12-10: the per-cell prompt counters are reset BEFORE the pre-act snapshot below. They used to be
	# cleared after it (after _check_act_kind_known), so p0.dlgseen / p0.listloc / p0.listcount read the PREVIOUS cell's
	# value in the "before" snapshot and a live key was reported as already holding its expected value (UNMEASURED).
	_dlg_seen = 0
	_prompt_log = []
	_pre_expect.clear()
	_pre_step.clear()
	_step_moved = 0
	_no_delta_keys.clear()
	var _ex_pre: Dictionary = sc.get("expect", {}) if typeof(sc.get("expect")) == TYPE_DICTIONARY else {}
	for _pk in _ex_pre:
		if _is_blocked_key(str(_pk)):
			continue
		var _gf0: int = guard_failures
		var _pv: Variant = _query(duel, str(_bound(str(_pk)).get("base", _pk)))
		if guard_failures != _gf0:
			continue
		_pre_expect[str(_pk)] = _pv
	# GAP A: the same snapshot for every STEP-level expect, so a step key that moves can be told from one that did not.
	for _stp0 in (act.get("steps", []) if typeof(act.get("steps")) == TYPE_ARRAY else []):
		if typeof(_stp0) != TYPE_DICTIONARY:
			continue
		var _se0: Variant = (_stp0 as Dictionary).get("expect", {})
		if typeof(_se0) != TYPE_DICTIONARY:
			continue
		for _sk0 in (_se0 as Dictionary):
			if _pre_step.has(str(_sk0)) or _is_blocked_key(str(_sk0)):
				continue
			var _gf1: int = guard_failures
			var _sv0: Variant = _query(duel, str(_sk0))
			if guard_failures != _gf1:
				continue
			_pre_step[str(_sk0)] = _sv0
	# MUTATION CONTROL (2026-12-09). allow_static_expect switches off the NO-DELTA guard, so a green on an unchanged
	# value is only a measurement when a mutation on the SAME board turns it red. A cell that declares `mutant` is that
	# mutation: the harness applies it here, after the before-snapshot and before the act, so the board is identical
	# except for the one thing under test. The cell declares expect_fail so its own red is absorbed, and the red is
	# recorded per cell for the static cells that name it. No mutant, no green.
	if sc.has("mutant"):
		_apply_mutant(duel, sc, _sc_cur)
	var act_kind: String = str(act.get("kind", "activate"))
	# AN ACT KIND THIS INSTRUMENT DOES NOT IMPLEMENT IS A FAILURE, NOT A GUARD. Unknown kinds used to fall through to
	# the generic path, so the cell ran no act and then checked its expects against the SETUP board - a setup assertion
	# wearing the word "ok" (measured: 12 of the 16 Dark Sanctuary cells, late=12 in the trailer, guards=26). The
	# unregistered-expectation rule covered expects and did not cover act kinds; this is that hole closed, with no
	# opt-out: a cell that cannot run its act can never report ok.
	# SYNTHETIC dialog: a cell may arm an engine dialog before its act, so a card's optional question can be raised
	# against a busy dialog. This is a STATE INJECTION - the harness writes duel.dialog_open itself, with the key the
	# engine's own response prompt sets (duel_port_b.gd:310) - and NOT a product flow: no engine prompt opened it, and
	# the card's own code cannot tell the difference, which is the point. Every act kind inherits it, so a resolution
	# act (ask_defer_2532) and a phase tick both take the same busy branch. Printed as SYNTHETIC and counted in the
	# trailer, because a reader who cannot tell an injected dialog from an engine one cannot judge what the cell proves.
	# NOTE FOR THE NEXT INJECTED CELL: the end-of-scenario pump answers a dialog with no custom_yes by consuming one
	# declared `answers` entry on it (measured: cell B of the 3230 pair logged "dialog:0:" with an empty literal). So a
	# cell that injects a dialog AND then needs a real answer from the card must declare one extra entry. That is this
	# instrument's artifact, not the product's.
	if sc.has("inject_dialog") or act.has("inject_dialog"):
		var idlg_in: Variant = sc.get("inject_dialog", act.get("inject_dialog"))
		var idlg: Dictionary = {"response_prompt": true}
		if idlg_in is Dictionary:
			for idlg_k in idlg_in:
				idlg[str(idlg_k)] = idlg_in[idlg_k]
		duel.dialog_open = idlg
		dialog_injected += 1
		print("  !! SYNTHETIC dialog_open armed before the act: %s - NOT opened by the engine; this cell measures a busy dialog, not a product flow" % str(idlg))
	if not ACT_KINDS.has(act_kind):
		print("  !! UNKNOWN ACT KIND '%s': this instrument has no handler for it, so the cell would assert its setup board instead of its act. Failing the cell by name." % act_kind)
		_act_refused = true
		failures += 1
		return
	_check_act_kind_known(act_kind)
	_auto_implicit = false
	_list_edge_logged = false
	_no_dialog = bool(act.get("expect_no_dialog", sc.get("expect_no_dialog", false)))
	_no_dialog_consulted = false
	_confirm_i = 0
	if act_kind == "gy_activate":
		# MINIMAL ACT for action 3 at loc 14: a Graveyard-activated cost. It writes the same four menu fields the
		# click path writes (0xa13408 action, 0xa1340f player+loc, 0xa13410 z, 0xa13404 pile index) and then calls
		# f53a400(), the one function that dispatches action 3 - so it reaches _m_gy_activate_slot through the real
		# branch, not a parallel call that only looks the same. Legality is still the engine's: _m_gy_act_slots
		# filters by GY_ACT_IDS and can_activate(..., LOC_GRAVE, {"pile_i": gi}), so an act on a card the engine
		# would not offer prints candidates=[] and does nothing - the act cannot make a card legal.
		var geng = duel.engine if duel is JoeyPresentationAdapter else duel
		var gp: int = int(act.get("p", 0)) & 1
		var gcard: int = _id(act.get("card", 0))
		var gn: int = CustomDuelOps.pile_count(geng, gp, CustomDuelOps.LOC_GRAVE)
		var gi_found: int = -1
		for gi in range(gn):
			if (geng.cards.id_of(CustomDuelOps.pile_idx(geng, gp, CustomDuelOps.LOC_GRAVE, gi)) & 0xffff) == gcard:
				gi_found = gi
				break
		if gi_found < 0:
			print("  !! gy_activate: card %d is not in p%d Graveyard (%d card(s) there)" % [gcard, gp, gn])
			guard_failures += 1
			failures += 1
		else:
			var gslots: Array = geng._m_gy_act_slots(gp)
			print("  GY_ACTIVATE card=%d pile_i=%d candidates=%s" % [gcard, gi_found, str(gslots)])
			geng.m.set_u32(0xa13408, (geng.m.u32(0xa13408) & 0xffffffc3) | (3 << 2))
			geng.m.set_u8(0xa1340f, ((14 & 0x7f) << 1) | gp)
			geng.m.set_u8(0xa13410, 0)
			geng.m.set_u16(0xa13404, CustomDuelOps.pile_idx(geng, gp, CustomDuelOps.LOC_GRAVE, gi_found) & 0xffff)
			var gret: int = geng.f53a400()
			print("  GY_ACTIVATE f53a400 ret=%d" % gret)
			for _gf in range(int(act.get("frames", 240))):
				geng.f53a400()
			# The resolution can open a pick (3504 Critias picks a Normal Trap from the Deck; 3405 Exxod asks which of
			# its two bullets), and a declared answer consumed after the act returns is not a measurement of the act -
			# the harness says so itself ("WINDOW ANSWERED AT CELL END"). Pump inside the act boundary, the same way
			# the summon_trigger act does, so a GY clause that asks a question can still be owned by its own cell.
			_pump_choices(duel, sc)
		_check_expect(geng, sc)
		_sc_ok = true
		return
	if act_kind == "wait_for":
		# WAIT ON A PREDICATE, NOT A FRAME COUNT (patch 12c). Replaces "run_until_idle(4000) and hope"
		# with a state condition, so a cell that resolves at frame 40 costs 40 frames and a cell that never
		# resolves hits max_frames with the condition printed. The predicate is the same _query() language
		# every expect uses; the check runs BEFORE the first step, so an already-true board costs 0 frames.
		#   {"kind":"wait_for","p":0,"wait":[{"query":"p0.field.0","value":2620}],"max_frames":2000,"chunk":50}
		var _w_list: Array = act.get("wait", [])
		var _w_max: int = int(act.get("max_frames", 2000))
		var _w_chunk: int = maxi(1, int(act.get("chunk", 50)))
		var _w_frames := 0
		var _w_met := false
		while _w_frames < _w_max:
			_w_met = true
			for _w in _w_list:
				if not _same(_query(eng, str(_w.get("query", ""))), _w.get("value", true)):
					_w_met = false
					break
			if _w_met:
				break
			_idle(duel, _w_chunk)
			_w_frames += _w_chunk
			if _budget_hit():
				break
		print("  WAIT_FOR %s met=%s after %d frame(s) (cap %d) | %s" % [str(_w_list), str(_w_met), _w_frames, _w_max, _state(eng)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	# "net": true arms the recording transport for EVERY act kind, not only ai_battle. Measured cause (spell lane,
	# cut 15): the arm sat inside the ai_battle branch, so an `activate` cell carrying "net": true ran with no
	# transport installed, recorded no packet, and every netop<NN> assertion read 0 - a cell that cannot fail,
	# passing for the wrong reason. Reproduced before this line existed: net_activate_2760 on yugi, `!! expected
	# p0.netop23 == 1.0, got 0`. ai_battle keeps its own arm because it also runs the drive's per-frame bookkeeping.
	if bool(act.get("net", false)) and act_kind != "ai_battle":
		_net_arm(duel, act)
	if str(act.get("kind", "activate")) == "pile_view":
		# NATIVE LIST WINDOW, opened the way the UI opens it. f571330(p, loc) is the engine's pile-view entry
		# (duel_port_m.gd:998), the call a player's tap on a pile reaches (port_m.gd:1037: loc in [12,13,14,15]).
		# It presents "pile_highlight" and opens list_open = {p, loc, mode} with NO custom_pick - the native kind,
		# which is what row_card's address read exists for and what no fixture could reach before this.
		# 0xa114a8 IS THE INPUT WORD (duel_base.gd:260-264): 0x200 left click, 0x100 right click, and f579890()
		# returns m.u32(0xa114a8) & 0x201, so the view opens only while a button is DOWN. A bare call opens nothing
		# (measured: kind=none, ret=0). The click is set, the call runs, the word is cleared - the UI's own press.
		# Mode 0 is the engine's view-only list: nothing is picked, so the board cannot move under the read.
		var pv_loc: int = int(act.get("loc", 14))
		if not eng.has_method("f571330"):
			print("  !! PILE_VIEW: the engine has no f571330, so no native list can be opened here")
			failures += 1
			_sc_ok = true
			return
		var pv_btn: int = int(act.get("btn", 0x200))
		eng.m.set_u32(0xa114a8, pv_btn)
		var pv_ret: int = int(eng.f571330(p, pv_loc))
		eng.m.set_u32(0xa114a8, 0)
		print("  PILE_VIEW loc=%d p=%d ret=%d btn=0x%x set before the call, cleared after" % [pv_loc, p, pv_ret, pv_btn])
		_idle(duel, 400)
		var pv_open: Dictionary = eng.list_open
		var pv_kind: String = "none" if pv_open.is_empty() else ("custom" if pv_open.has("custom_pick") else "native")
		print("  PILE_VIEW kind=%s open=%s" % [pv_kind, str(pv_open).substr(0, 160)])
		var pv_n: int = int(CustomDuelOps.pile_count(eng, p, pv_loc))
		print("  PILE_VIEW count loc=%d = %d" % [pv_loc, pv_n])
		for pv_i in pv_n:
			print("  PILE_VIEW row %d entry=0x%x idx=%d raw_id=%d row_card=%d" % [pv_i, CustomDuelOps.pile_entry(eng, p, pv_loc, pv_i), CustomDuelOps.pile_idx(eng, p, pv_loc, pv_i), CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, p, pv_loc, pv_i)), _list_row_card(eng, pv_i)])
		# THE KIND IS PART OF THE CLAIM. A native read measured on a custom board is the mistake this lane already
		# paid an hour for, so the cell fails here instead of passing quietly when the window is not native.
		if pv_kind != "native":
			print("  !! PILE_VIEW opened kind=%s, not a native list: this cell cannot claim a native read" % pv_kind)
			failures += 1
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) != "ai_battle":
		for zf0 in act.get("zflag", []):
			CustomDuelOps.zflags(eng, _rp(eng, int(zf0["p"]), "zflag"), int(zf0["z"]))[str(zf0["key"])] = zf0["value"]
		# SEED BEFORE THE ACT DISPATCH (moved 2026-12-08). This loop used to sit ~1700 lines below, after the
		# end_phase_tick branch had already returned, so a tick cell's act.zflag was silently dropped and its
		# expects read a board that was never seeded. Seeding earlier changes nothing for any cell that reached
		# the old site: same keys, same values, written before the act body instead of after it.
	if str(act.get("kind", "activate")) == "kh_chain":
		# END-TO-END Hermos: declare the attack that writes the copy, then activate the copied effect on the SAME zone
		# in the SAME run. Written 2026-12-08 because no existing kind chains a declaration to an activation, so the
		# card's two halves could only be proven separately (leg_kh_two_step step 1, step 2 plus its no-copy control).
		# The join is the thing this kind measures: on_attack_declare writes the copy, resolve_chain_link then has to
		# find it. A red here with both halves green is the join, not either half.
		var kc_p: int = int(act.get("p", 0))
		CustomCardEffects.on_attack_declare(eng, int(act.get("ap", 1)), int(act.get("az", 0)), int(act.get("dp", 0)), int(act.get("dz", 0)))
		_idle(duel, 400)
		# The copy prompt is raised INSIDE the battle hook, and that route's window is answered by _pump_live, not
		# _pump_choices (duel_harness.gd:11772-11811 owns the declare picker). Measured: with _pump_choices here the
		# log showed no LIVE_CHOICE line at all and the copy was never written.
		_pump_live(duel, act, sc, {})
		# Two windows, not one: the declaration asks Yes/No ("take the name of an Effect Monster in your GY?"), and
		# the pick of WHICH monster is a second window that only opens once the first is answered. Pump until no
		# window is left, bounded, and print the copy flag so a cell can tell "no copy written" from "copy written".
		for _kcp in 4:
			if duel.dialog_open.is_empty() and duel.list_open.is_empty():
				break
			_pump_live(duel, act, sc, {})
		print("  KH_CHAIN after declare: copy_cid=%d until=%d | %s" % [int(CustomDuelOps.zflags(eng, 0, int(act.get("z", 0))).get("hermos_copy_cid", 0)), int(CustomDuelOps.zflags(eng, 0, int(act.get("z", 0))).get("hermos_copy_until", -1)), _state(eng)])
		# PARITY WITH THE GENERIC ACTIVATE PATH (duel_harness.gd:8609-8655), which is what step 2 uses. Two things
		# there matter and neither is the resolve call itself:
		#  * auto_answer = -1 when the act declares answers/list_picks. Left at its default the copied effect's own ask
		#    takes the automatic branch, answers nothing, and the resolution looks like a no-op on the board.
		#  * the pump loop after the resolve, which answers prompts raised DURING resolution.
		var _kc_decl: bool = act.has("answers") or act.has("list_picks")
		if _kc_decl:
			duel.auto_answer = -1
		# LOC, not a hardcoded 5: LOC maps "field" to 0 and "st" to 5 (duel_harness.gd:12), so 5 here sent the
		# resolution to the S/T zone, where nothing carries the copy and the call returns true having done nothing.
		# Measured 2026-12-08: with 5 the seeded diagnostic was red; the location was the whole difference.
		var kc_loc: int = int(LOC.get(str(act.get("loc", "field")), 0))
		var kc_ok: bool = CustomCardEffects.resolve_chain_link(eng, kc_p, int(act.get("card", 3502)), kc_loc, int(act.get("z", 0)), {})
		var _kc_cnt := {"ai": 0, "li": 0}
		for _kcp2 in 60:
			_pump_live(duel, act, sc, _kc_cnt)
			if duel.dialog_open.is_empty() and duel.list_open.is_empty() and duel.ui_pending.is_empty():
				break
			_idle(duel, 400)
			duel.frame()
		print("  KH_CHAIN after activate ok=%s: %s" % [str(kc_ok), _state(eng)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "end_phase_tick":
		# A HANDLER TICK, NOT A PHASE TRANSITION, and the name says so. The engine never advances from M2 into the
		# End Phase under the frame pump (measured: engine_end printed phases_seen=[4], ep_entries=0, left_ep=false),
		# so no cell in this harness can prove an EP transition. What it can prove is that the product handler does
		# the right thing when the tick arrives, which is this call: CustomCardEffects.on_phase_tick with PHASE_EP,
		# the same entry the game calls on its own EP tick (custom_card_effects.gd:734). It writes no phase byte.
		var ep_p: int = int(act.get("turn_p", p))
		# The hook counter and the skip verdict are printed on every run: on_phase_tick bumps phase_hook and
		# _phase_hook_skip suppresses a remote owner's effect, so a cell that silently took the skip branch would
		# read green for the wrong reason.
		# phase_hook is a reentrancy DEPTH, not a hit count: custom_card_effects.gd:738 bumps it on entry and :740
		# drops it on exit, so a run that reads 0 afterwards means the hook closed cleanly, not that it never ran.
		# Read it as depth_before -> depth_after, and a leak is a failure here.
		var ep_depth_before: int = int(CustomDuelOps.state(eng).get("phase_hook", 0))
		print("  EP_TICK turn_p=%d depth_before=%d phase=%s lp=%s net_remote_owner=%s" % [ep_p, ep_depth_before, PHASE_FIELD_NAMES.get(int(CustomDuelOps.phase(duel)), "field %d" % int(CustomDuelOps.phase(duel))), str([CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1)]), str(CustomDuelOps.net_remote_owner(eng, ep_p))])
		CustomCardEffects.on_phase_tick(duel, ep_p, CustomDuelOps.PHASE_EP)
		_idle(duel, 400)
		# A question the tick raised is answered through the same pump every other act uses, so a cell can declare its
		# answer instead of ending on PROMPT LEFT OPEN. The queue size before and after is the trace: a busy dialog
		# means the card's ask returned false and NO question was ever raised, which looks identical on the board to a
		# question that was asked and answered. choices_seen is what separates them.
		var ep_q_before: int = (CustomDuelOps.state(eng).get("optional_prompts", []) as Array).size()
		_pump_choices(duel, sc)
		var ep_q_after: int = (CustomDuelOps.state(eng).get("optional_prompts", []) as Array).size()
		print("  EP_TICK callbacks: optional_prompts %d -> %d | yubel_own_destroy=%s | choices_seen=%s" % [ep_q_before, ep_q_after, str(CustomDuelOps.state(eng).get("yubel_own_destroy", null)), str(_choices_seen).substr(0, 160)])
		var ep_depth_after: int = int(CustomDuelOps.state(eng).get("phase_hook", 0))
		print("  EP_TICK after: depth_after=%d (depth, not a hit count) lp=%s skip_verdict_now=%s | %s" % [ep_depth_after, str([CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1)]), str(CustomDuelOps._phase_hook_skip(eng, ep_p)), _state(eng).substr(0, 160)])
		_check_expect(eng, sc)
		_sc_ok = true
		if ep_depth_after != ep_depth_before:
			print("  EP_TICK DEPTH_LEAK before=%d after=%d" % [ep_depth_before, ep_depth_after])
			_sc_ok = false
		return
	if str(act.get("kind", "activate")) == "sanct_place":
		# Dark Sanctuary / Destiny Board: run the engine's own Spirit Message placement n times for player p, Destiny
		# Board in S/T zone bz. answers (0 = no, 1 = yes) answer Dark Sanctuary's replacement prompt. Written from the
		# sanct lane's own harness block; the packet words are theirs, not mine.
		var sp_bz: int = int(act.get("bz", 5))
		for sp_i in int(act.get("n", 1)):
			var sp_e: int = eng.m.local(24)
			eng.m.clear(sp_e, 24)
			if CustomDuelOps.is_joey(eng):
				eng.m.set_u16(sp_e + 2, 0x3000 | ((sp_bz & 0x1f) << 1) | (p & 1))
				eng.m.set_u16(sp_e, CustomDuelOps.zone_idx(eng, p, sp_bz) & 0xfff)
				eng.f590d80(sp_e)
			else:
				eng.m.set_u16(sp_e + 2, 0x1000 | ((sp_bz & 0x3f) << 4) | (p & 1))
				eng.f562ec0(sp_e)
			_idle(duel, 2000)
		_pump_choices(duel, sc)
		_idle(duel, 2000)
		print("  SANCT_PLACE after: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "sanct_attack":
		# An attack declaration through the same hook the engine calls, no real attack driven.
		CustomCardEffects.on_attack_declare(eng, int(act.get("ap", 0)), int(act.get("az", 0)), int(act.get("dp", 1)), int(act.get("dz", -1)))
		_idle(duel, 2000)
		print("  SANCT_ATTACK last_coin=%s | %s" % [str(CustomDuelOps.state(eng).get("last_coin", "-")), _state(eng)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "sanct_final":
		# Arms nothing: the board comes from the fixture. Prints the engine's own FINAL answer (1 = complete, 0 = not).
		print("  SANCT_FINAL final(p%d)=%d" % [p, eng.f5bbfd0(p) if CustomDuelOps.is_joey(eng) else eng.f53d6c0(p)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "wmc_cell":
		# 2679 Wave-Motion Cannon: N Standby Phases of the owner (turn_p) pass while it is face-up at z, then can_activate + resolve.
		var wz: int = int(act.get("z", 5))
		print("  MODE rules_game=%s eng_class=%s same_engine_as_duel=%s" % [str(eng.rules_game) if "rules_game" in eng else "n/a", eng.get_class(), str(eng == duel)])
		print("  WMC baseline counters at start (fixture)=%d" % int(CustomDuelOps.zflags(eng, 0, wz).get("wmc_counters", 0)))
		if bool(act.get("activate_first", false)):
			# the activation itself (non-ST resolve branch, as when the card is played from hand): counters restart at 0
			CustomCardEffects.resolve_chain_link(eng, 0, 2679, 11, wz, {})
			_idle(duel, 2000)
		for wk in int(act.get("ticks_p0", 0)):
			CustomCardEffects.on_phase_tick(eng, 0, CustomDuelOps.PHASE_SP)
			_idle(duel, 2000)
		for wk in int(act.get("ticks_p1", 0)):
			CustomCardEffects.on_phase_tick(eng, 1, CustomDuelOps.PHASE_SP)
			_idle(duel, 2000)
		var wc: int = int(CustomDuelOps.zflags(eng, 0, wz).get("wmc_counters", 0))
		var wcan: bool = CustomCardEffects.can_activate(eng, 0, 2679, CustomDuelOps.LOC_FIELD_ST, wz, {})
		var lp0: int = CustomDuelOps.get_lp(eng, 1)
		if wcan:
			CustomCardEffects.resolve_chain_link(eng, 0, 2679, CustomDuelOps.LOC_FIELD_ST, wz, {})
			_idle(duel, 2000)
		print("  WMC opp_lp_before=%d ticks_p0=%d ticks_p1=%d counters=%d can_activate=%s | %s" % [lp0, int(act.get("ticks_p0", 0)), int(act.get("ticks_p1", 0)), wc, str(wcan), _state(eng)])
		# This branch used to return without reading the declared expect, so the claim fell to the LATE route and was
		# re-read at the end of the run against whatever board was left. Read it here, on the board this kind built.
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "can_attack_target":
		# Legalidad de un objetivo de ataque: cada entrada de "targets" se compara con su "expect".
		var cap: int = int(act.get("ap", 0))
		var caz: int = int(act.get("az", 0))
		for ct in act.get("targets", []):
			var cr: bool = CustomCardEffects.can_attack_target(eng, cap, caz, int(ct.get("p", 0)), int(ct.get("z", 0)))
			print("  ATKTGT p%d z%d -> %s" % [int(ct.get("p", 0)), int(ct.get("z", 0)), str(cr)])
			if ct.has("expect") and bool(ct["expect"]) != cr:
				print("  !! expected can_attack_target p", int(ct.get("p", 0)), " z", int(ct.get("z", 0)), " == ", str(ct["expect"]))
				failures += 1
		print("after:  ", _state(eng))
		# This branch used to fall through into the generic activation body, which runs with cid = -1 because this kind
		# carries no card: a top-level expect was then read against a board nothing touched, which is a false claim
		# rather than an unread one. Read it here, on the board this kind built, and return so the generic body never
		# runs for it.
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "flute_probe":
		var e: int = eng.m.local(24)
		eng.m.clear(e, 24)
		eng.m.set_u8(e + 2, p & 1)
		eng.m.set_u8(e + 4, 0)
		eng.m.set_u8(0xa15fe0, 0x80)
		eng.m.set_u8(0xa15fe1, 0)
		var pq: int = (p & 1) * 0xd54
		for it in 60:
			if duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
				var d: Dictionary = duel.dialog_open
				print("  FL DLG it%d %s" % [it, str(d)])
				duel.answer_dialog(0 if int(d.get("type", 1)) == 6 else 1)
				print("  FL  answered | " + _state(duel))
				continue
			var hi: int = -1
			for i in eng.m.u8(0xa11946 + pq):
				var ix: int = eng.m.u16(0xa11fb8 + pq + i * 4) & 0xfff
				if ix != 0 and eng.ctype(ix) == 1:
					hi = i
					break
			eng.m.set_u32(0xa161a4, p & 1)
			eng.m.set_u32(0xa161a8, 11)
			if hi >= 0:
				eng.m.set_u32(0xa161ac, hi)
			_hover_flag(eng, true)
			_hover_card(eng, 0xa11fb8 + pq + maxi(hi, 0) * 4)
			eng.m.set_u32(0xa114a8, 1)
			var r: int = eng.f5596c0(e)
			eng.m.set_u32(0xa114a8, 0)
			eng.m.set_u8(0xa15fe0, r & 0xff)
			print("  FL it%d r=0x%x hi=%d | %s" % [it, r, hi, _state(duel)])
			if r == 0:
				break
			_idle(duel, 1200)
		print("  FL END ", _state(duel), " unported=", str(duel.unported_calls))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "core_flute_summon":
		# Core only (Yugi/Kaiba): the Flute of Summoning Dragon (966) effect routine itself, the one
		# the effect table points at (FUN_005596c0), run with a real descriptor and every window
		# answered the way a player would: Yes/No dialogs with "yes", each "which Dragon" window by
		# hovering the first Dragon still in the hand. Prints the table row, every window, and the
		# field after each summon, so summons per activation and picks asked are measured.
		var cfi7: int = CustomDuelOps.find_pile_index_by_id(eng, p, 11, int(act["card"]))
		var cfix7: int = CustomDuelOps.pile_idx(eng, p, 11, cfi7)
		var at7: int = eng.f56e540(cfix7)
		var cols7: Array = []
		for off7 in [0x4, 0x8, 0xc, 0x10, 0x14]:
			cols7.append("0x%x" % eng.effect_column(at7, off7))
		var shared7: Array = []
		for row7 in 0x1ae:
			if eng.effect_column(row7, 0x4) == 0x5596c0:
				shared7.append("row%d id0x%x" % [row7, eng.m.u16(0x5aaa38 + row7 * 24)])
		print("  CFS rows_with_0x5596c0=%s" % str(shared7))
		print("  CFS card=%d table_row=0x%x cols=%s gate=%d ss_left=%d" % [CustomDuelOps.raw_id(eng, cfix7), at7, str(cols7), eng.f552bb0(eng.m.local(24)), eng.f543330(p)])
		var e7: int = eng.m.local(24)
		eng.m.clear(e7, 24)
		eng.m.set_u8(e7 + 2, p & 1)
		eng.m.set_u8(e7 + 4, 0)
		eng.m.set_u8(0xa15fe0, 0x80)
		eng.m.set_u8(0xa15fe1, 0)
		var pq7: int = (p & 1) * 0xd54
		var dlg7 := 0
		var picks7 := 0
		var first7: String = _state(eng)
		for it7 in int(act.get("iters", 40)):
			if not duel.dialog_open.is_empty():
				var d7: Dictionary = duel.dialog_open
				var ans7: int = 0 if int(d7.get("type", 1)) == 6 else int(act.get("dlg_ans", 1))
				# "decline_after_first": yes to the activation question, no to every later Yes/No.
				if bool(act.get("decline_after_first", false)) and int(d7.get("type", 1)) == 1 and dlg7 > 0:
					ans7 = 0
				print("   CFS dlg it%d type=%s -> %d | %s" % [it7, str(d7.get("type", 1)), ans7, _state(eng)])
				if int(d7.get("type", 1)) != 6 and act.has("dlg_ans"):
					_credit_declared("dlg_ans")
				duel.answer_dialog(ans7)
				dlg7 += 1
				continue
			var hi7: int = -1
			for i7 in eng.m.u8(0xa11946 + pq7):
				var ix7: int = eng.m.u16(0xa11fb8 + pq7 + i7 * 4) & 0xfff
				if ix7 != 0 and eng.ctype(ix7) == 1:
					hi7 = i7
					break
			eng.m.set_u32(0xa161a4, p & 1)
			eng.m.set_u32(0xa161a8, 11)
			if hi7 >= 0:
				eng.m.set_u32(0xa161ac, hi7)
			_hover_flag(eng, true)
			_hover_card(eng, 0xa11fb8 + pq7 + maxi(hi7, 0) * 4)
			eng.m.set_u32(0xa114a8, 1)
			var r7: int = eng.f5596c0(e7)
			eng.m.set_u32(0xa114a8, 0)
			# The routine returns the next state; the caller stores it (0x7c/0x7e/0x7d are not written by it).
			eng.m.set_u16(0xa15fe0, r7 & 0xffff)
			if r7 == 0x7e:
				picks7 += 1
			print("   CFS it%d ret=0x%x pick_used=%d counter=%d ans=%d | %s" % [it7, r7, hi7, eng.m.u8(0xa15fe1), eng.m.u16(0xa16178), _state(eng)])
			if r7 == 0:
				break
			_idle(duel, 1200)
		var mon7 := 0
		for zf7 in 5:
			if CustomDuelOps.zone_id(eng, p, zf7) != 0:
				mon7 += 1
		print("  CFS END dialogs=%d picks=%d counter=%d field_monsters=%d" % [dlg7, picks7, eng.m.u8(0xa15fe1), mon7])
		print("  CFS BEFORE ", first7)
		print("  CFS AFTER  ", _state(eng))
		_check_expect(eng, sc)
		# CUT 7 sets _sc_ok on every normal return; a block ported from a driver without the flag
		# returns cleanly and still reads as a dead handler. Required on every cut that has the flag.
		_sc_ok = true
		return
	if act_kind == "lord_probe":
		# Probe: Lord of D. (740) rules on the Core engine. Flute activation gate (f552bb0),
		# monster target eligibility (f54f910 via f545c40 effective type) and the Flute's
		# selectable list (f56ba50 for card 966).
		var pe: int = eng.m.local(20)
		eng.m.clear(pe, 20)
		eng.m.set_u8(pe + 2, p & 1)
		print("  LP gate f552bb0(p=%d)=%d" % [p, eng.f552bb0(pe)])
		for pp in 2:
			for z in 5:
				var zraw: int = eng.m.u16(CustomDuelOps.zone_addr(eng, pp, z)) & 0xfff
				print("  LPRAW p=%d z=%d index=%d id=%d" % [pp, z, zraw, CustomDuelOps.raw_id(eng, zraw)])
				var zid: int = CustomDuelOps.zone_id(eng, pp, z)
				if zid != 0:
					print("  LP zone p=%d z=%d id=%d up=%s efftype=%d targetable=%d" % [pp, z, zid, str(CustomDuelOps.is_face_up(eng, pp, z)), eng.f545c40(pp, z), eng.f54f910(0, pp, z)])
		var ln: int = eng.f56ba50(p, 966, 0)
		var lst: Array = []
		for i in eng.m.u16(0xa11924):
			lst.append(CustomDuelOps.raw_id(eng, eng.m.u16(0xa11624 + i * 4) & 0xfff))
		print("  LP f56ba50(966) n=%d count=%d list=%s" % [ln, eng.m.u16(0xa11924), str(lst)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "pay_lp" or act_kind == "damage_step_pay_lp":
		# Brain Controller (2523) tests: paga LP directamente por la capa custom; la variante
		# damage_step simula estar dentro de la Damage Step (el efecto 2 no debe dispararse).
		var amt: int = int(act.get("amount", 0))
		for _t in int(act.get("times", 1)):
			if act_kind == "damage_step_pay_lp":
				var st_ds: Dictionary = CustomDuelOps.state(eng)
				var prev_ds: bool = bool(st_ds.get("in_damage_step", false))
				st_ds["in_damage_step"] = true
				CustomDuelOps.pay_lp(eng, p, amt)
				st_ds["in_damage_step"] = prev_ds
			else:
				CustomDuelOps.pay_lp(eng, p, amt)
		_idle(duel, 4000)
		print("after:  ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "net_draw_counter":
		# Core, one engine posing as the machine that RESOLVES an effect draw online (draw_replicated). A recording transport
		# stands in for the wire. Queries: "p0.netop15" = number of counter packets (op 15) sent, "p0.counter.<z>" = spell counters.
		var sink := GDScript.new()
		sink.source_code = "extends RefCounted\nvar sent: Array = []\nfunc send(pk) -> void:\n\tsent.append(pk)\n"
		sink.reload()
		_net_sink = sink.new()
		duel.game_mode = DuelBase.GAME_NETWORK
		duel.net = _net_sink
		if act.get("engine", false):
			eng.f54f470(int(act.get("drawer", 1)), int(act.get("n", 1)))
		else:
			CustomDuelOps.draw_replicated(eng, int(act.get("drawer", 1)), int(act.get("n", 1)))
		_idle(duel, 4000)
		duel.net = null
		print("NET_DRAW_COUNTER op15=", _net_op15(), " after=", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "attack_declare":
		_attack_declare_unread(act, sc)
		# Core: the engine's own attack-declaration dispatch (CustomCardEffects.on_attack_declare, custom_card_effects.gd:837),
		# which runs battle_now bookkeeping, the can_attack gate, Monsters1.on_attack_declare, Monsters2.on_attack_declare
		# and the Blaze Cannon follow-up. This op used to call Monsters1 directly, so the nine cards whose trigger sits in
		# the Monsters2 layer (2811, 2813, 2822, 2966, 3157, 3182, 3215, 3263, 3657) could not be measured here at all.
		# That list is the nine that sit in the layer today, not a closed set: a card whose trigger is added to that
		# layer later appends its own branch in its own commit.
		CustomCardEffects.on_attack_declare(eng, int(act.get("p", 0)), int(act.get("z", 0)), 1 - int(act.get("p", 0)), int(act.get("dz", -1)))
		_idle(duel, 4000)
		for _kf in 30: duel.frame()
		print("  AFTER ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "net_spell":
		# Core, one engine posing as the machine that RESOLVES a spell online: runs CustomEffectsSpells.resolve through a recording
		# transport and counts what it sends. Queries "p0.netop13" / "p0.netop14" = zone / player flag packets.
		# act: {"p":0,"card":3162,"loc":11,"z":0}
		var ssink := GDScript.new()
		ssink.source_code = "extends RefCounted\nvar sent: Array = []\nfunc send(pk) -> bool:\n\tsent.append(pk)\n\treturn true\n"
		ssink.reload()
		_net_sink = ssink.new()
		duel.game_mode = DuelBase.GAME_NETWORK
		duel.net = _net_sink
		CustomDuelOps.net_test_hook = func(_kind: String, _text: String, _extra: Dictionary) -> Dictionary:
			return {"yes": true, "val": 0}
		var nsr: bool = CustomEffectsSpells.resolve(eng, p, int(act.get("card", 0)), int(act.get("loc", 11)), int(act.get("z", 0)), {})
		_idle(duel, 4000)
		CustomDuelOps.net_test_hook = Callable()
		duel.net = null
		print("NET_SPELL resolved=", nsr, " op13=", _net_op15(13), " op14=", _net_op15(14), " after=", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "ctx_gate":
		# Core posing as the LOCAL machine (player 0) of an online duel, player 1 is the remote owner. Checks the resolve_for_remote key:
		# bit0 remote owner without key -> gate off, bit1 remote owner with key -> gate on, bit2 local owner -> gate on, bit3 strip removes
		# the key from the copy and leaves the caller's dict alone, bit4 ctx without the key passes through unchanged, bit5 a real
		# resolve_chain_link call for the remote owner leaves owner_resolve at 0 afterwards and sends no packet.
		duel.game_mode = DuelBase.GAME_NETWORK
		var cg_sink := GDScript.new()
		cg_sink.source_code = "extends RefCounted\nvar sent: Array = []\nfunc send(pk) -> bool:\n\tsent.append(pk)\n\treturn true\n"
		cg_sink.reload()
		_net_sink = cg_sink.new()
		duel.net = _net_sink
		CustomDuelOps.net_test_hook = func(_kind: String, _text: String, _extra: Dictionary) -> Dictionary:
			return {"yes": true, "val": 0}
		var cg_bits := 0
		if not CustomCardEffects.resolve_gate(eng, 1, {}): cg_bits |= 1
		if CustomCardEffects.resolve_gate(eng, 1, {"resolve_for_remote": true}): cg_bits |= 2
		if CustomCardEffects.resolve_gate(eng, 0, {}): cg_bits |= 4
		var cg_in := {"resolve_for_remote": true, "x": 1}
		var cg_out: Dictionary = CustomCardEffects.strip_local_ctx(cg_in)
		if not cg_out.has("resolve_for_remote") and cg_out.get("x", 0) == 1 and cg_in.has("resolve_for_remote"): cg_bits |= 8
		var cg_plain := {"x": 2}
		if CustomCardEffects.strip_local_ctx(cg_plain) == cg_plain: cg_bits |= 16
		CustomCardEffects.resolve_chain_link(eng, 1, 9999, CustomDuelOps.LOC_GRAVE, -1, {"resolve_for_remote": true})
		if int(CustomDuelOps.state(eng).get("owner_resolve", 0)) == 0 and _net_sink.sent.size() == 0: cg_bits |= 32
		print("CTX_GATE bits=", cg_bits)
		_validated = cg_bits
		_check_expect(eng, sc)
		# the static hook holds a lambda; leaving it set at process exit aborts the engine (rc=134, heap corruption)
		CustomDuelOps.net_test_hook = Callable()
		_sc_ok = true
		return
	if act_kind == "net_flag_hopt":
		# Core: a by-name flag (non-whitelisted key, op 23 flag-by-name) and HOPT markers (op 23 marker) in the SAME duel. Packets are fed back.
		var fsink := GDScript.new()
		fsink.source_code = "extends RefCounted\nvar sent: Array = []\nfunc send(pk) -> bool:\n\tsent.append(pk)\n\treturn true\n"
		fsink.reload()
		_net_sink = fsink.new()
		duel.game_mode = DuelBase.GAME_NETWORK
		duel.net = _net_sink
		CustomDuelOps.mark_hopt(eng, 1, 2534)
		CustomDuelOps.set_zflag_net(eng, 1, 0, "gradius_link", 3)
		CustomDuelOps.set_zflag_net(eng, 1, 0, "knight_bonus", 700)
		CustomDuelOps.mark_hopt(eng, 1, 2588, 2)
		var fpk: Array = _net_sink.sent.duplicate()
		duel.net = null
		for fp0 in fpk:
			CustomDuelOps._net_rep_apply(eng, fp0)
		print("NET_FLAG_HOPT sent=", fpk.size(), " op23=", _net_op15(23), " gradius=", CustomDuelOps.zflags(eng, 0, 0).get("gradius_link", "ABSENT"), " knight=", CustomDuelOps.zflags(eng, 0, 0).get("knight_bonus", "ABSENT"), " canhopt2534=", CustomDuelOps.can_hopt(eng, 0, 2534), " canhopt2588.2=", CustomDuelOps.can_hopt(eng, 0, 2588, 2))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "net_hopt":
		# Core: once-per-turn markers written by an effect resolving here must reach the peer. The recording transport's packets are
		# fed back into this engine (players flip on receive), so p0's markers show what the peer would hold. Queries: netop23,
		# "p0.canhopt.<cid>", "p0.canopt.<cid>.<slot>", "p0.canopd.<cid>".
		var hsink := GDScript.new()
		hsink.source_code = "extends RefCounted\nvar sent: Array = []\nfunc send(pk) -> bool:\n\tsent.append(pk)\n\treturn true\n"
		hsink.reload()
		_net_sink = hsink.new()
		duel.game_mode = DuelBase.GAME_NETWORK
		duel.net = _net_sink
		CustomDuelOps.mark_hopt(eng, 1, 2534)
		CustomDuelOps.mark_hopt(eng, 1, 2588, 2)
		CustomDuelOps.mark_opt(eng, 1, 2726, 0)
		CustomDuelOps.mark_opd(eng, 1, 2739)
		var hpk: Array = _net_sink.sent.duplicate()
		duel.net = null
		for hp in hpk:
			CustomDuelOps._net_rep_apply(eng, hp)
		print("NET_HOPT sent=", hpk.size(), " op24=", _net_op15(24))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "net_destroyed":
		# Core, one engine posing as the LOCAL machine (player 0) of an online duel while player act.p (1) is the REMOTE owner.
		# Runs on_destroyed(by_battle) for the owner's card. The owner's machine replicates its own summon, so this machine must
		# not move any card itself. act: {"p":1,"card":2870,"zone":0}
		duel.game_mode = DuelBase.GAME_NETWORK
		if act.get("sink", false):
			var rsink := GDScript.new()
			rsink.source_code = "extends RefCounted\nvar sent: Array = []\nvar terminated := false\nfunc send(pk) -> bool:\n\tsent.append(pk)\n\treturn true\nfunc active() -> bool:\n\treturn true\nfunc take_custom(_seq: int) -> Array:\n\treturn [1, 0]\n"
			rsink.reload()
			_net_sink = rsink.new()
			duel.net = _net_sink
		# This hook used to answer row 0 unconditionally, which is the engine's FIRST candidate and not the fixture's
		# pick - the same silent-pick shape as the p1 declare finding, in a third place (parent ruling 2026-12-07).
		# A declared numeric answer is honoured. A declared card-id pick cannot be resolved here (the hook gets no
		# candidate list), so it is a loud failure instead of a silent row 0.
		var _nd_ans: int = int(act.get("answer", -1))
		var _nd_arr: Variant = act.get("answers", null)
		_ans_consumed += 1
		if _nd_ans < 0 and typeof(_nd_arr) == TYPE_ARRAY and not (_nd_arr as Array).is_empty():
			_nd_ans = int((_nd_arr as Array)[0])
		var _nd_ids: Array = act.get("pick_ids", sc.get("pick_ids", []))
		if _nd_ans < 0 and not _nd_ids.is_empty():
			print("  !! NET_DESTROYED pick unresolvable: the cell declares pick_ids %s and this hook has no candidate list to resolve them; it will NOT answer row 0" % str(_nd_ids))
			failures += 1
		var _nd_row: int = maxi(_nd_ans, 0)
		CustomDuelOps.net_test_hook = func(_kind: String, _text: String, _extra: Dictionary) -> Dictionary:
			return {"yes": true, "val": _nd_row}
		if str(act.get("hook", "")) == "gy":
			CustomCardEffects.on_sent_to_gy(eng, p, int(act.get("card", 0)), int(act.get("from_loc", 0)), true)
		elif str(act.get("hook", "")) == "destroyed":
			# META_SELFTEST_PATCH_0002
			# The fifth argument of on_destroyed is the opp_effect gate (custom_card_effects.gd:994). It was a literal
			# `true` here, so a fixture could not express "destroyed by its own effect": a cell that wrote
			# opp_effect:false was credited for a branch it never reached. Read from the act, and print it, so the gate
			# is visible in the log instead of assumed.
			var nd_opp: bool = bool(act.get("opp_effect", true))
			print("  NET_DESTROYED gate by_battle=%s opp_effect=%s" % [str(bool(act.get("by_battle", false))), str(nd_opp)])
			CustomCardEffects.on_destroyed(eng, p, int(act.get("card", 0)), bool(act.get("by_battle", false)), nd_opp)
		elif int(act.get("mod", 2)) == 1:
			CustomEffectsMonsters1.on_destroyed(eng, p, int(act.get("card", 0)), true, false, -1)
		else:
			CustomEffectsMonsters2.on_destroyed(eng, p, int(act.get("card", 0)), true, false, -1)
		_idle(duel, 4000)
		CustomDuelOps.net_test_hook = Callable()
		duel.net = null
		print("NET_DESTROYED after=", _state(eng), " requests=", _net_req())
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if false:
		print("NET_DESTROYED after=", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "joey_flip":
		# Joey only: flip the face-down monster in zone z through the Joey engine's own position/flip primitive
		# f575210 (the dispatcher that reaches CustomCardEffects.on_summon_or_flip "flipped"). act: {"p":..,"z":..}
		var jfz: int = int(act.get("z", 0))
		var jfb: String = _state(eng)
		_dlg_map = act.get("dlg_map", {})
		_dlg_seq = act.get("dlg_seq", {}).duplicate(true)
		_rclick_pick = act.get("rclick_pick", false)
		var jfr: int = eng.f575210(p, jfz, 1, 1, 0)
		if act.get("auto_dlg", false):
			_drive_auto(duel, int(act.get("frames", 400)), _dlg_answer_for(act, act_kind), int(act.get("ui_ans", 0)), act.get("pick", null), true)
		else:
			_idle(duel, 4000)
		print("JOEY_FLIP rc=%d before=%s" % [jfr, jfb])
		print("JOEY_FLIP after=", _state(eng))
		if not eng.unported_calls.is_empty():
			print("  JOEY_FLIP unported(eng): ", eng.unported_calls)
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "hold":
		# Pump the engine without touching anything, then assert. Used to read the state a scenario
		# fixture left behind (for example the zone bytes of a card the fixture placed).
		for _hf in int(act.get("frames", 3)):
			if _budget_hit():
				break
			_idle(duel, 400)
			duel.frame()
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "card_action":
		# Field card-menu dispatch, ported from the flip-census-b88 line (their card_action act kind,
		# 62951c4 / 6f389d0): set the menu fields the way the UI does and call f53a400, the game's own
		# card-action entry. action 1 with the field location is the position change / flip (f56ffe0).
		var cz: int = int(act.get("z", 0))
		var ca: int = int(act.get("action", 1))
		var czb: int = DuelMem.zone(p & 1, cz)
		var _tgt_done := false
		# The zone word holds the card INDEX, not the id: printing it as "id" made a correctly seated card read as the
		# wrong card and sent a lane chasing a fixture defect that did not exist. Print both, labelled.
		print("CARDACT before action=%d p=%d z=%d +6=0x%x +7=0x%x idx=%d id=%d" % [ca, p & 1, cz, eng.m.u8(czb + 6), eng.m.u8(czb + 7), eng.m.u16(czb) & 0xfff, CustomDuelOps.zone_id(eng, p & 1, cz)])
		eng.m.set_u8(0xa1340f, (p & 1) | (0 << 1))
		eng.m.set_u8(0xa13410, cz & 0xff)
		eng.m.set_u16(0xa13404, eng.m.u16(czb) & 0xfff)
		eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | ((ca & 0xf) << 2))
		eng.f53a400()
		for _ck in int(act.get("frames", 40)):
			_idle(duel, 400)
			duel.frame()
			if _answer_open_picker(duel, eng, sc, act, "CARDACT"):
				pass
			elif not duel.dialog_open.is_empty():
				print("   CARDACT dlg f%d %s" % [_ck, str(duel.dialog_open).substr(0, 140)])
				# A declared `answers` ARRAY is consumed here in order (cumulative _ans_used, so the pump at the end of
				# the act does not reuse an entry). Before, this loop answered EVERY dialog with the scalar `answer`
				# and the array was then reported unused. Without `answers` the scalar behaves exactly as before.
				var ca_decl: Array = sc.get("answers", act.get("answers", []))
				_ans_consumed += 1
				var ca_val: int = int(act.get("answer", 1))
				if typeof(ca_decl) == TYPE_ARRAY and not ca_decl.is_empty():
					if _ans_used < ca_decl.size():
						ca_val = int(ca_decl[_ans_used])
					else:
						_pump_gap(sc, "card_action dialog #%d opened with no declared answer; answered %d (the scalar) by default" % [_ans_used + 1, ca_val])
					_ans_used += 1
					print("   CARDACT answers[%d] -> %d" % [_ans_used - 1, ca_val])
				_answer(duel, ca_val)
			# Zone/target selection, ported from the FLIP lane's card_action (patch card_action_zone_click, md5
			# 3ec519049902d4c5bf6502bb70fbc7e7, proven there on 09ab135e oc_g1_arr: CUT 7 rc=1 with the dialog answered
			# and nothing following, CUT 7 + this rc=0 asserted=11). An effect whose dialog answer opens a board or hand
			# selection completes it with a hover+press+release on the highlighted card, the way the UI does. Without it a
			# cell can answer every dialog and still leave the effect unresolved: 1059 Share the Pain answers msg 18 and
			# the tribute never happens. `targets` is a list of {p, loc, i} in selection order, consumed one per pick.
			if int(duel.ui_target_selection_mask) != 0 and act.has("targets") and not _tgt_done:
				var tl: Array = act["targets"]
				if not tl.is_empty():
					var t: Dictionary = tl[0]
					var tp: int = int(t.get("p", 0))
					var tloc: int = int(t.get("loc", 0))
					var ti: int = int(t.get("i", 0))
					var hov := {"p": tp, "loc": tloc, "i": ti, "card": duel.f5419b0(tp, tloc, ti)}
					print("   CARDACT zone click %s (mask before=%d)" % [str(hov), int(duel.ui_target_selection_mask)])
					duel.set_frame_input(0x200, 0, hov, -1)
					duel.frame()
					duel.set_frame_input(0, 0, hov, -1)
					for _zf in 6:
						duel.frame()
					print("   CARDACT zone click done mask=%d" % int(duel.ui_target_selection_mask))
					tl.pop_front()
					if tl.is_empty():
						_tgt_done = true
		print("CARDACT after action=%d +6=0x%x +7=0x%x idx=%d id=%d" % [ca, eng.m.u8(czb + 6), eng.m.u8(czb + 7), eng.m.u16(czb) & 0xfff, CustomDuelOps.zone_id(eng, p & 1, cz)])
		if sc.get("dump_cmds", false) or act.get("dump_cmds", false):
			# `dump_cmds` was read only in the two-engine mirror path (~line 9099), so a card_action that set it got no
			# output and unknown_keys=0: it looked like a trace had been requested and nothing came back. Print the
			# recorded commands here, plus the engine's own running-command state, so a stalled effect can be NAMED
			# instead of guessed (FLIP lane, 5 Dec: issue() enqueues four words, and a 0xc0 whose cmd_b is 0 returns
			# without next_step or finish at duel_port_d.gd:585, so nothing behind it runs either).
			var rcmds: Array = duel.recorded
			var rtail: Array = rcmds.slice(maxi(0, rcmds.size() - 12))
			print("  CARDACT CMDS n=%d tail=%s" % [rcmds.size(), str(rtail)])
			if CustomDuelOps.is_joey(duel):
				print("  CARDACT ENGINE running=%s (joey: the a15fe0/QUEUE line is Core-addressed and skipped here)" % str(duel.is_running()))
			else:
				var qn2: int = eng.m.u16(DuelMem.QUEUE_COUNT)
				var q0 := ""
				if qn2 > 0:
					q0 = "0x%x %d %d %d" % [eng.m.u16(DuelMem.QUEUE), eng.m.u16(DuelMem.QUEUE + 2), eng.m.u16(DuelMem.QUEUE + 4), eng.m.u16(DuelMem.QUEUE + 6)]
				print("  CARDACT ENGINE a15fe0=0x%x running=%s queue=%d first=[%s]" % [eng.m.u8(0xa15fe0), str(duel.is_running()), qn2, q0])
		for bz in act.get("bytes", []):
			var bzp: int = int(bz.get("p", 0))
			var bzz: int = int(bz.get("z", 0))
			var bza: int = DuelMem.zone(bzp, bzz)
			print("  ZONEBYTES p%d z%d +6=0x%x +7=0x%x id=%d" % [bzp, bzz, eng.m.u8(bza + 6), eng.m.u8(bza + 7), eng.m.u16(bza) & 0xfff])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "native_flip":
		# Drives the engine's own flip primitive f54d420 (the same one the position-change and
		# flip-summon paths reach) so the real flip dispatch runs: the native chain entry plus the
		# CustomCardEffects hook. act: {"p":..,"z":..,"position":1,"flip":1}
		var fz: int = int(act.get("z", 0))
		var fbefore: String = _state(eng)
		_dlg_map = act.get("dlg_map", {})
		_dlg_seq = act.get("dlg_seq", {}).duplicate(true)
		_rclick_pick = act.get("rclick_pick", false)
		eng.f54d420(p, fz, int(act.get("position", 1)), int(act.get("flip", 1)), 0)
		# Test-only control hook: answer one dialog the flip opened through a route that is NOT the
		# auto_dlg driver, so a cell can prove the driver is not the only counted answer route.
		if act.has("answer_now") and not duel.dialog_open.is_empty():
			print("   ANSWER_NOW %s -> %d" % [str(duel.dialog_open).substr(0, 120), int(act["answer_now"])])
			_answer(duel, int(act["answer_now"]))
		if act.get("auto_dlg", false):
			_drive_auto(duel, int(act.get("frames", 400)), _dlg_answer_for(act, act_kind), int(act.get("ui_ans", 0)), act.get("pick", null), true)
		else:
			_idle(duel, 4000)
		if act.has("bytes"):
			# Print the raw zone bytes a real flip produces, so a fixture-placed face-up card can be compared with
			# one that was actually flipped: z+6 (position/flip state) and z+7 (flags, bit 0x10 = "not flipped").
			for bz in act["bytes"]:
				var bzp: int = int(bz.get("p", 0))
				var bzz: int = int(bz.get("z", 0))
				var bza: int = DuelMem.zone(bzp, bzz)
				print("  ZONEBYTES p%d z%d +6=0x%x +7=0x%x id=%d" % [bzp, bzz, eng.m.u8(bza + 6), eng.m.u8(bza + 7), eng.m.u16(bza) & 0xfff])
		print("NATIVE_FLIP before=", fbefore)
		print("NATIVE_FLIP after=", _state(eng))
		print("  NATIVE_FLIP ui_pending=", str(duel.ui_pending), " dialog=", str(duel.get("dialog_open")), " sel=", str(duel.get("selection")), " running=", str(duel.is_running()))
		if not eng.unported_calls.is_empty():
			print("  NATIVE_FLIP unported(eng): ", eng.unported_calls)
		if not duel.unported_calls.is_empty():
			print("  NATIVE_FLIP unported(duel): ", duel.unported_calls)
		_check_expect(eng, sc)
		_sc_ok = true
		return

	if act_kind == "jplay":
		# Route (a), approved 5 Dec: activate a card FROM THE HAND through joey's own hand-play primitive
		# (f57edd0 builds the descriptor and calls f57e650, the perform half of f5a02a0), instead of writing zone
		# memory. A placed card is NOT an activated card - the engine clears a fixture-placed S/T before main 1
		# (online rig: 1547 placed, then active=0x0 z10_0=0 on every frame) - and that is what left the joey column
		# at zero cells across three lanes. `answers` feed the card's own dialogs in order; a dialog the fixture did
		# not declare is a PUMP GAP, not a silent 1.
		var jpp: int = int(act.get("engine_p", 1 - int(act.get("p", 0))))   # joey writes the engine side; engine_p overrides it for a probe
		var jid3: int = _id(act["card"])
		var jidx: int = CustomDuelOps.find_pile_index_by_id(eng, jpp, 11, jid3)
		if jidx < 0:
			print("  !! JPLAY card %d is not in the joey hand (p%d); nothing activated" % [jid3, jpp])
			guard_failures += 1
			if _strict: failures += 1
			_sc_ok = true
			return
		print("  jplay hand_i=%d card=%d | %s" % [jidx, jid3, _state(eng)])
		# f57edd0/f5a02a0 take the card's HANDLE (the hand slot entry), not its raw id: f4025d0/f4026c0 and
		# CustomCardEffects.handles all read a handle, and a raw id there reads the wrong kind (measured: 2760 came
		# back as kind 0x15 instead of 0x16 and the placement was refused at _jy_windows).
		var jentry: int = eng.m.u32(JoeyMem.pl(jpp) + 0x6d4 + jidx * 4)
		var jcard: int = jentry & 0xffff
		print("  jplay entry=0x%x handle=%d raw_id=%d" % [jentry, jcard, jid3])
		var jacts: int = eng.f5a02a0(jcard, jpp, jidx)
		print("  jplay f5a02a0 actions=0x%x (bit 8 = the play is allowed)" % jacts)
		print("  jplay pre: TURN=0x%x MODE=0x%x f56a430=%d kind=0x%x handled=%s zone10_free=%s" % [eng.m.u16(JoeyMem.TURN), eng.m.u8(JoeyMem.MODE), eng.f56a430(jpp, jcard), eng.f4025d0(jcard) & 0xffff, str(CustomCardEffects.handles(jid3)), str(CustomDuelOps.zone_id(eng, jpp, 10) == 0)])
		eng.m.set_u32(0x5ebee4, 0)  # the engine's refusal-message slot (f45e240); cleared so a stale code cannot be read
		var jret3: int = eng.f57edd0(jpp, jidx, jcard)
		print("  jplay f57edd0 -> %d msg=0x%x unported=%s" % [jret3, eng.m.u32(0x5ebee4), str(eng.unported_calls)])
		if jret3 == 0 and (eng.m.u16(JoeyMem.TURN) & 1) != (jpp & 1):
			# f57e650's hand branch refuses when (descriptor_player ^ TURN) & 1 is set (joey_port_y.gd:537), i.e. when
			# the turn word still names the other player. It IS this player's turn in the cell, so align the word and
			# retry once - printed, because a fixture that silently rewrites the turn word hides the reason it works.
			print("  jplay retry: TURN low bit was %d, setting it to the engine player %d" % [eng.m.u16(JoeyMem.TURN) & 1, jpp & 1])
			eng.m.set_u16(JoeyMem.TURN, (eng.m.u16(JoeyMem.TURN) & ~1) | (jpp & 1))
			jret3 = eng.f57edd0(jpp, jidx, jcard)
			print("  jplay f57edd0 retry -> %d" % jret3)
		_idle(duel, 4000)
		var jan: Array = (act.get("answers", []) as Array).duplicate()
		_ans_consumed += 1
		for _jg in int(act.get("frames", 60)):
			duel.frame()
			if not duel.dialog_open.is_empty():
				var jv3: int = 1
				if not jan.is_empty():
					jv3 = int(jan.pop_front())
				else:
					_pump_gap(sc, "jplay opened a dialog the fixture did not declare (add it to act.answers); answered 1")
				print("  jplay dialog %s -> %d" % [str(duel.dialog_open).substr(0, 120), jv3])
				_answer(duel, jv3)
				_idle(duel, 2000)
			if not duel.list_open.is_empty() and act.has("list_ans"):
				_close_list_like_window(duel, act)
				duel.list_gone()
				_idle(duel, 2000)
		print("  jplay after: %s" % _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return

	if act_kind == "jigen_standby":
		# Core: Jigen Bakudan (731). Flip it through the engine's own flip primitive, then run the owner's real Standby Phase
		# handler f577670 (the engine's own 0x2db standby pass) with dialogs answered. act: {"p":1,"z":0,"flip_first":true,"standby_turn_p":1}
		var jz: int = int(act.get("z", 0))
		if act.get("flip_first", true):
			eng.f54d420(p, jz, 1, 1, 0)
			_idle(duel, 4000)
		print("JIGEN after flip: ", _state(eng))
		var jtp: int = int(act.get("standby_turn_p", p))
		if act.get("next_turn_first", false):
			eng.m.set_u16(0xa133f0, eng.m.u16(0xa133f0) + int(act.get("turns", 2)))
		eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xf) | (jtp & 1) | (1 << 1))
		eng.m.set_u8(0xa133fc, int(act.get("start_state", 0)))
		var jret := 0
		var jit_n := 0
		for jit in int(act.get("iters", 40)):
			jit_n = jit
			jret = eng.f577670()
			_drive_auto(duel, int(act.get("frames", 8)), int(act.get("jdlg", 1)), int(act.get("ui_ans", 0)), null)
			var jst: String = _state(eng)
			if act.get("trace", false): print("  JT it=%d st=%d ret=%d %s" % [jit, eng.m.u8(0xa133fc), jret, jst.replace("hand=", "h=").substr(0, 330)])
			if not act.get("trace", false) and (jst.substr(jst.find("P1")).find("gy=[]") < 0 or jst.substr(0, jst.find("P1")).find("lp=8000") < 0):
				break
			if jret != 0 and not act.get("run_all", false):
				break
		print("JIGEN standby ret=", jret, " iters=", jit_n, " state=", eng.m.u8(0xa133fc), " after: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "native_flip_summon":
		# Flip Summon. Two routes, and the route decides the face state:
		#   via "ui" (default) - the route the player takes: the field card menu's action 1, the position
		#                        change / flip entry f56ffe0. Measured 7 Dec 2026: this raises the card
		#                        (zone +6 bit 1) for 540 and 601 and still resolves the flip effect.
		#   via "descriptor"   - the raw handler f57b6e0, case 8 (desc bit0 = player, bits 1-5 = zone). Case 8
		#                        issues only command 0x92, and 0x92 writes the zone's u32 flag word (bits 14-17),
		#                        never the position byte at zone + 6, so on this route the card cannot come up.
		#                        No engine caller in this port dispatches case 8, so the old act measured a route
		#                        the game never takes and reported a face-down card the player never sees.
		var sz2: int = int(act.get("z", 0))
		var sp2: int = p & 1
		var svia: String = str(act.get("via", "ui"))
		if svia == "ui":
			var szb: int = DuelMem.zone(sp2, sz2)
			print("NATIVE_FLIP_SUMMON via=ui before +6=0x%x +7=0x%x idx=%d id=%d" % [eng.m.u8(szb + 6), eng.m.u8(szb + 7), eng.m.u16(szb) & 0xfff, CustomDuelOps.zone_id(eng, sp2, sz2)])
			eng.m.set_u8(0xa1340f, sp2 | (0 << 1))
			eng.m.set_u8(0xa13410, sz2 & 0xff)
			eng.m.set_u16(0xa13404, eng.m.u16(szb) & 0xfff)
			eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (1 << 2))
			eng.f53a400()
			if act.get("auto_dlg", false):
				# The same auto drive the descriptor route uses, so a cell written for auto answers keeps its meaning.
				_drive_auto(duel, int(act.get("frames", 400)), _dlg_answer_for(act, act_kind), int(act.get("ui_ans", 0)), null, true)
			var _nfs_tgt := false
			# The pump gets its own budget. Reusing the act's "frames" made every auto_dlg cell (frames 400) run 400
			# pump passes of 400 frames each: p20_native_drive went from a 60s file to a timeout. `pump_frames` names
			# the budget, and an auto_dlg cell pumps nothing here because the auto drive already ran.
			for _ck in int(act.get("pump_frames", 0 if act.get("auto_dlg", false) else 40)):
				_idle(duel, 400)
				duel.frame()
				if not duel.dialog_open.is_empty():
					var nf_decl: Array = sc.get("answers", act.get("answers", []))
					_ans_consumed += 1
					var nf_val: int = int(act.get("answer", 1))
					if typeof(nf_decl) == TYPE_ARRAY and not nf_decl.is_empty():
						if _ans_used < nf_decl.size():
							nf_val = int(nf_decl[_ans_used])
						else:
							_pump_gap(sc, "native_flip_summon (ui) dialog #%d opened with no declared answer; answered %d (the scalar) by default" % [_ans_used + 1, nf_val])
						_ans_used += 1
						print("   NFS answers[%d] -> %d" % [_ans_used - 1, nf_val])
					_answer(duel, nf_val)
				if int(duel.ui_target_selection_mask) != 0 and act.has("targets") and not _nfs_tgt:
					var ntl: Array = act["targets"]
					if not ntl.is_empty():
						var nt: Dictionary = ntl[0]
						var ntp: int = int(nt.get("p", 0))
						var ntloc: int = int(nt.get("loc", 0))
						var nti: int = int(nt.get("i", 0))
						var nhov := {"p": ntp, "loc": ntloc, "i": nti, "card": duel.f5419b0(ntp, ntloc, nti)}
						duel.set_frame_input(0x200, 0, nhov, -1)
						duel.frame()
						duel.set_frame_input(0, 0, nhov, -1)
						for _zf in 6:
							duel.frame()
						ntl.pop_front()
						if ntl.is_empty():
							_nfs_tgt = true
			print("NATIVE_FLIP_SUMMON via=ui after +6=0x%x +7=0x%x idx=%d id=%d %s" % [eng.m.u8(szb + 6), eng.m.u8(szb + 7), eng.m.u16(szb) & 0xfff, CustomDuelOps.zone_id(eng, sp2, sz2), _state(eng)])
			if not eng.unported_calls.is_empty():
				print("  NATIVE_FLIP_SUMMON unported(eng): ", eng.unported_calls)
			_check_expect(eng, sc)
			_sc_ok = true
			return
		var sdesc: int = ((sz2 & 0x1f) << 1) | sp2
		var sidx: int = eng.m.u16(DuelMem.zone(sp2, sz2)) & 0xfff
		var sbefore: String = _state(eng)
		eng.m.set_u32(0xa15be0, sdesc)
		eng.m.set_u16(0xa15be4, sidx)
		eng.m.set_u16(0xa15bee, (eng.m.u16(0xa15bee) & ~0xfe0) | (8 << 5))
		# The position-flags word 0xa15bec is what case 8 hands to command 0x92, and every engine descriptor
		# preparer sets it (f57cad0/f57c800: 3). This act never wrote it, so 0x92 ran with whatever was left in
		# memory. `pos_flags` lets a cell name the word; -1 leaves memory untouched (the old behaviour).
		var sflags: int = int(act.get("pos_flags", -1))
		if sflags >= 0:
			eng.m.set_u16(0xa15bec, sflags)
		print("NATIVE_FLIP_SUMMON before=", sbefore, " desc=%x idx=%d flags=%d +6=0x%x" % [sdesc, sidx, eng.m.u16(0xa15bec), eng.m.u8(DuelMem.zone(sp2, sz2) + 6)])
		var sret: int = eng.f57b6e0()
		print("NATIVE_FLIP_SUMMON queued=%d state=0x%x cmds=%s" % [eng.m.u16(DuelMem.QUEUE_COUNT), eng.m.u32(DuelMem.CMD_STATE), str(duel.recorded.slice(maxi(0, duel.recorded.size() - 6)))])
		if act.get("auto_dlg", false):
			_drive_auto(duel, int(act.get("frames", 400)), _dlg_answer_for(act, act_kind), int(act.get("ui_ans", 0)), null, true)
		else:
			_idle(duel, 4000)
		print("NATIVE_FLIP_SUMMON ret=", sret, " +6=0x%x" % eng.m.u8(DuelMem.zone(sp2, sz2) + 6), " after=", _state(eng))
		if act.get("frames_after", 0) > 0:
			# The engine's own menu route drains the command queue by running duel frames; a direct handler call
			# that only idles leaves every issued command unexecuted. This runs the frames so a cell can tell
			# "the handler did not issue the face-up" from "the rig never let the command run".
			for _sf in int(act.get("frames_after", 0)):
				duel.frame()
			print("NATIVE_FLIP_SUMMON after frames=%d queued=%d +6=0x%x %s" % [int(act.get("frames_after", 0)), eng.m.u16(DuelMem.QUEUE_COUNT), eng.m.u8(DuelMem.zone(sp2, sz2) + 6), _state(eng)])
		if act.get("drain", 0) > 0:
			var dn: int = 0
			while eng.m.u16(DuelMem.QUEUE_COUNT) > 0 and dn < int(act.get("drain", 0)):
				eng.exec_commands()
				dn += 1
			print("NATIVE_FLIP_SUMMON drained=%d queued=%d +6=0x%x %s" % [dn, eng.m.u16(DuelMem.QUEUE_COUNT), eng.m.u8(DuelMem.zone(sp2, sz2) + 6), _state(eng)])
		print("  NFS dbg dlg=", eng.dialog_open.size(), " list=", eng.list_open.size(), " ui=", eng.ui_pending, " st133f4=", eng.m.u8(0xa133f4), " 133fc=%x" % eng.m.u16(0xa133fc), " 133f2=%x" % eng.m.u16(0xa133f2), " unported=", eng.unported_calls)
		if not eng.unported_calls.is_empty():
			print("  NATIVE_FLIP_SUMMON unported(eng): ", eng.unported_calls)
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "direct_flip_body":
		# Calls the custom flip hook directly, with no engine dispatch in between, to tell a broken
		# effect body from a broken dispatch path. act: {"p":..,"z":..,"id":..,"how":"flipped"}
		var dbz: int = int(act.get("z", 0))
		var dbp: int = p & 1
		var dbid: int = int(act.get("id", 0))
		print("DIRECT_FLIP before=", _state(eng))
		CustomCardEffects.on_summon_or_flip(eng, dbp, dbz, dbid, str(act.get("how", "flipped")))
		_idle(duel, 4000)
		print("DIRECT_FLIP after=", _state(eng))
		if not eng.unported_calls.is_empty():
			print("  DIRECT_FLIP unported(eng): ", eng.unported_calls)
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "probe_pile":
		# Prints the automatic pile pick and then moves it by hand, to split a broken helper from a
		# broken caller. act: {"p":..,"loc":..}
		var ppz: int = p & 1
		var ploc: int = int(act.get("loc", 14))
		var auto: int = CustomDuelOps.choose_pile_card(eng, ppz, ploc, func(_d, _i, _s): return true, true)
		print("PROBE_PILE before=", _state(eng), " auto=", auto, " n=", CustomDuelOps.pile_count(eng, ppz, ploc))
		if auto >= 0:
			CustomDuelOps.move_pile_card(eng, ppz, ploc, auto, ppz, CustomDuelOps.LOC_DECK)
		_idle(duel, 2000)
		print("PROBE_PILE after=", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	# Kinds handled further down (p16_steps, st_native, p15_native_effect, ...) carry no "card" of their own. This
	# prelude dereferenced act["card"] unconditionally, so such a handler died HERE - before its own branch ran and
	# before its own check - and the cell reported LATE with the engine untouched (the steps never executed at all).
	# Only the generic activate path needs a card; without one, skip the pile lookup and let the kind's branch run.
	var cid: int = _id(act["card"]) if act.has("card") else -1
	var loc: int = int(LOC.get(str(act.get("loc", "hand")), 11))
	var z: int = int(act.get("z", -1))
	var ctx: Dictionary = (act.get("ctx", {}) as Dictionary).duplicate()
	if act.has("card") and loc != 0 and loc != 5 and loc != 10:
		var pi: int = CustomDuelOps.find_pile_index_by_id(eng, p, loc, cid)
		ctx["pile_i"] = pi
		if pi < 0:
			print("  !! card %d is not in that pile" % cid)
			guard_failures += 1
			failures += 1
			_sc_ok = true
			return
	else:
		if z < 0:
			for zz in 11:
				if CustomDuelOps.zone_id(eng, p, zz) == cid:
					z = zz
					break
		# The pile branch above names a card it cannot find. This one did not: an act whose loc is
		# field/st/fspell and whose card sits in no zone kept z=-1 and ran against zone -1, so its red
		# named the card instead of the fixture. Same class as field_terrain cell 3.
		if act.has("card") and z < 0:
			print("  !! card %d is declared at loc '%s' but sits in no zone of P%d and no act.z names one: the act would run against zone -1 and its red would blame the card" % [cid, str(act.get("loc", "hand")), p])
			guard_failures += 1
			failures += 1
			_sc_ok = true
			return
	if str(act.get("kind", "activate")) == "ds_seq":
		# Joey only: sequence of resolve / summon / menu steps for Double Summon tests (ep = engine summoner).
		var epd: int = 1 - p
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (2 << 1))
		var mode0: int = eng.m.u32(JoeyMem.MODE)
		for stp in act["steps"]:
			var cdo: String = str(stp["do"]); var cc: int = int(stp["card"])
			var hidx := -1; var hpi := -1
			for pj in CustomDuelOps.pile_count(eng, epd, 11):
				var ei: int = CustomDuelOps.pile_idx(eng, epd, 11, pj)
				if ei != 0 and CustomDuelOps.raw_id(eng, ei) == cc:
					hidx = ei; hpi = pj; break
			if cdo == "resolve":
				print("  DS resolve %d -> %s" % [cc, str(CustomCardEffects.resolve_chain_link(eng, epd, cc, 11, 0, {}))])
			elif cdo == "menu":
				if hidx == 0: print("  DS menu %d: not in hand" % cc); continue
				var am: int = eng.f5a02a0(hidx, epd, hpi)
				print("  DS menu %d f5a02a0=0x%x normal/set=0x%x used_flag=%s" % [cc, am, eng.f5aab90(epd, hidx), str(CustomDuelOps.normal_summon_used(eng, epd))])
			elif cdo == "summon":
				if hidx == 0: print("  DS summon %d: not in hand" % cc); continue
				eng.m.set_u16(0xa57802, hidx)
				eng.m.set_u8(0xa5780c, hpi)
				eng.m.set_u8(0xa5780b, (11 << 1) | (epd & 1))
				eng.m.set_u16(0xa57804, (eng.m.u16(0xa57804) & 0xff87) | (8 << 3))
				eng.m.set_u8(0xa57809, 0)
				var sset: int = int(stp.get("set", 0))
				var rr5 := 0
				eng.m.set_u32(JoeyMem.MODE, mode0 | 0x6)
				for it in 8:
					rr5 = eng.f59df40(1, sset, 0)
					if rr5 != 0: break
				eng.m.set_u32(JoeyMem.MODE, mode0)
				_idle(duel, 60)
				for _kk in 10: duel.frame()
				print("  DS summon %d set=%d ret=%d | %s" % [cc, sset, rr5, _state(eng)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "fgate":
		# Core: Fusion Gate (0x60b) activation trace: material list f563e50 per fusion monster, then f5703c0 steps.
		for fi2 in CustomDuelOps.pile_count(eng, p, 12):
			var fidx: int = CustomDuelOps.pile_idx(eng, p, 12, fi2)
			var outa: int = eng.m.local(40)
			var okk: int = eng.f563e50(p, fidx, outa)
			print("  FG fusion pile[%d] idx=%d raw=%d f563e50=%d out=0x%x/0x%x" % [fi2, fidx, CustomDuelOps.raw_id(eng, fidx), okk, eng.m.u32(outa), eng.m.u32(outa + 4)])
		print("  FG dbg eff=0x%x ctype=%d f541950=%d" % [eng.effect_card_id(CustomDuelOps.pile_idx(eng, p, 12, 0)), eng.ctype(CustomDuelOps.pile_idx(eng, p, 12, 0)), eng.f541950(CustomDuelOps.pile_idx(eng, p, 12, 0)) & 0xffff])
		print("  FG hand: ", _pile(eng, p, 11), " fusion: ", _pile(eng, p, 12), " eff_card_0x60b=", eng.f401ad0(0x60b))
		eng.m.set_u8(0xa1340d, 0)
		for st3 in 6:
			var r3: int = eng.f5703c0()
			print("  FG f5703c0 step %d ret=%d a1340d=%d a15fe0=0x%x ui_pending=%s" % [st3, r3, eng.m.u8(0xa1340d), eng.m.u8(0xa15fe0), str(duel.ui_pending).substr(0, 100)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "fusion_list":
		var tot: int = CustomDuelOps.pile_count(eng, p, 12)
		for fi3 in tot:
			var fidx3: int = CustomDuelOps.pile_idx(eng, p, 12, fi3)
			var out3: int = eng.m.local(40)
			for q in 4: eng.m.set_u16(out3 + q * 2, 0)
			var ok3: int = eng.f591d10(p, fidx3, out3) if CustomDuelOps.is_joey(eng) else eng.f563e50(p, fidx3, out3)
			print("  FL target=%d result=%d out=%04x %04x %04x | hand=%s field=%s fusionpile=%s" % [CustomDuelOps.raw_id(eng, fidx3), ok3, eng.m.u16(out3), eng.m.u16(out3 + 2), eng.m.u16(out3 + 4), str(_pile(eng, p, 11)), str(_state(eng).substr(0, 0)), str(_pile(eng, p, 12))])
		if tot == 0: print("  FL no fusion pile")
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "bom":
		var tp5: int = int(act.get("tp", 1 - p if CustomDuelOps.is_joey(eng) else 1))
		var tz5: int = int(act.get("tz", 0))
		var rd := func(tag: String) -> void:
			print("  BOM %s: tp=%d z=%d id=%d faceup=%s atkpos=%s flagbyte=0x%x phase=%d turn=%d" % [tag, tp5, tz5, CustomDuelOps.zone_id(eng, tp5, tz5), str(CustomDuelOps.is_face_up(eng, tp5, tz5)), str(CustomDuelOps.is_atk_pos(eng, tp5, tz5)), eng.m.u8(CustomDuelOps.zone_addr(eng, tp5, tz5) + 6), CustomDuelOps.phase(eng), CustomDuelOps.turn_number(eng)])
		rd.call("before")
		for sc5 in act.get("seq", [2520]):
			var rb: bool = CustomCardEffects.resolve_chain_link(eng, p, int(sc5), 11, 0, {})
			print("  BOM resolve(%d)=%s ui_pending=%s" % [int(sc5), str(rb), str(duel.ui_pending).substr(0, 80)])
			rd.call("right_after_resolve_%d" % int(sc5))
			for st6 in 12:
				_idle(duel, 1)
				duel.frame()
			rd.call("after_12_steps_%d" % int(sc5))
		for st5 in 40:
			_idle(duel, 1)
			duel.frame()
			if st5 < 6 or st5 % 8 == 0: rd.call("step%d" % st5)
		_idle(duel, 4000)
		for _k9 in 100: duel.frame()
		rd.call("after_idle_and_100_frames")
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "fgate2":
		# Core: drive Fusion Gate (f5703c0) through the pick: taps = list of hand card ids to tap in order.
		var dumpf := func(tag: String) -> void:
			print("  FG2 %s: a15fe0=0x%x a1340d=%d a16104=0x%x a16106=0x%x mats(a16108)=%04x,%04x,%04x loc=%d/%d hand=%s fusion=%s gy=%s | %s" % [tag, eng.m.u8(0xa15fe0), eng.m.u8(0xa1340d), eng.m.u32(0xa16104), eng.m.u8(0xa16106), eng.m.u16(0xa16108), eng.m.u16(0xa1610a), eng.m.u16(0xa1610c), eng.m.u32(0xa161a8), eng.m.u32(0xa161ac), str(_pile(eng, p, 11)), str(_pile(eng, p, 12)), str(_pile(eng, p, 14)), _state(eng).substr(0, 0)])
		eng.m.set_u8(0xa1340d, 0)
		var fidxs: int = CustomDuelOps.pile_idx(eng, p, 12, 0)
		for st4 in 3:
			var r4: int = eng.f5703c0()
			dumpf.call("start%d" % st4)
		for tap in act.get("taps", []):
			var found := false
			for pj in CustomDuelOps.pile_count(eng, p, 11):
				var ei: int = CustomDuelOps.pile_idx(eng, p, 11, pj)
				if CustomDuelOps.raw_id(eng, ei) == int(tap):
					eng.m.set_u32(0xa161a8, 11); eng.m.set_u32(0xa161ac, pj)
					found = true; break
			if not found:
				for zz in 5:
					if CustomDuelOps.zone_id(eng, p, zz) == int(tap):
						eng.m.set_u32(0xa161a8, 0); eng.m.set_u32(0xa161ac, zz); found = true; break
			print("  FG2 TAP card %d found=%s" % [int(tap), str(found)])
			eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) | 0x201)
			_hover_flag(eng, true)
			print("  FG2 conds: f5407e0=%d f579630=%d f579890=%d a161a4=%d a114a8=0x%x" % [eng.f5407e0(), eng.f579630(eng.m.u32(0xa161a4), eng.m.u32(0xa161a8), eng.m.u32(0xa161ac), 0xf1), eng.f579890(), eng.m.u32(0xa161a4), eng.m.u32(0xa114a8)])
			var rt: int = eng.f5703c0()
			eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~0x201)
			dumpf.call("after_tap_%d" % int(tap))
		for st4 in 10:
			var r5: int = eng.f5703c0()
			_idle(duel, 50)
			for _k in 5: duel.frame()
			dumpf.call("settle%d" % st4)
		var sm := func(tag: String) -> void:
			print("  FG2T %s: a15be0=0x%x a15be4=0x%x a15bec=0x%x a15bee=0x%x state=%d a16178=%d" % [tag, eng.m.u32(0xa15be0), eng.m.u16(0xa15be4), eng.m.u16(0xa15bec), eng.m.u16(0xa15bee), (eng.m.u16(0xa15bee) & 0xfe0) >> 5, eng.m.u16(0xa16178)])
		sm.call("pre")
		for i4 in 8:
			var rr4: int = eng.f57c440()
			sm.call("c440_%d ret=%d" % [i4, rr4])
			_idle(duel, 200)
			for _k in 5: duel.frame()
			if i4 == int(act.get("answer_at", 2)):
				eng.m.set_u16(0xa16178, int(act.get("pos", 0)))
				print("  FG2T answered pos=", int(act.get("pos", 0)))
		print("   STATE_after_trace ", _state(eng))
		print("   STATE_before_extra ", _state(eng))
		_idle(duel, 4000)
		for _k in 200: duel.frame()
		_idle(duel, 4000)
		print("   STATE ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "soul_crossing":
		# Soul Crossing (2649): resolve it, then probe the 1-activation lock across turns.
		# Probes: {"lock":true} | {"set_turn":N} | {"can_custom":cid,"loc":"hand"}
		#         {"auto_validate":true} | {"auto_append":true} (native engine paths, Core/Joey)
		if CustomDuelOps.is_joey(eng):
			eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
		# Real play appends the activation to the effect list (f53b960/f5ba310), which counts it.
		CustomDuelOps.note_activation(eng, p, 2649)
		var rr: bool = CustomCardEffects.resolve_chain_link(eng, p, 2649, 11, 0, ctx)
		print("  SC resolve=%s | %s" % [str(rr), _state(eng)])
		_idle(duel, 4000)
		print("  SC settled | %s" % _state(eng))
		for probe in act.get("probes", []):
			_sc_probe(eng, p, probe)
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "lock_check":
		# Direct-call: resolve the card's chain link, then print summon locks and the attack gate.
		var lcid: int = int(act["card"])
		var rr: bool = CustomCardEffects.resolve_chain_link(eng, p, lcid, 11 if str(act.get("loc", "hand")) == "hand" else 5, int(act.get("z", 0)), {})
		print("  LOCK resolve(%d)=%s" % [lcid, str(rr)])
		for lp in [0, 1]:
			print("  LOCK p=%d normal_locked=%s special_locked=%s" % [lp, str(CustomCardEffects.normal_locked(eng, lp)), str(CustomCardEffects.special_locked(eng, lp))])
		if act.has("attackers"):
			var az: Array = act["attackers"]
			for a_z in az:
				print("  ATK zone %d: can_attack=%s on_attack_declare=%s" % [int(a_z), str(CustomCardEffects.can_attack(eng, p, int(a_z))), str(CustomCardEffects.on_attack_declare(eng, p, int(a_z), 1 - p, 0))])
			for a_z in az:
				print("  ATK again zone %d: can_attack=%s" % [int(a_z), str(CustomCardEffects.can_attack(eng, p, int(a_z)))])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "field_banish":
		# Field -> banished through CustomDuelOps.banish_zone (custom_duel_ops.gd:2928), the helper the engine's own
		# banish paths use: it notes the banish, runs the on_left_field hooks, then the primitive f5443a0 notifies
		# the cards that care (CustomCardEffects.on_banished). f543610 is the lower field-removal call and bypasses
		# those helpers, so a cell driven through it measures a route no engine path takes.
		# ADDITIVE 2026-12-09 (Drei row): "turn_after" and "then_destroy" exist so ONE act can express both halves a
		# turn-scoped grant needs - the destroy that must FAIL this turn and the same destroy that must SUCCEED once
		# the turn counter moves. Both default off; with neither, this act is only the banish.
		# ROUTE matters for this act: "custom" (default) is CustomDuelOps.banish_zone, which does the custom bookkeeping
		# (note_banished, clear_zone_state, on_left_field hooks); "engine" is the engine's own field removal f54e340,
		# which reaches f5443a0 with none of it. A cell that only ever drives the custom route cannot see a card whose
		# trigger reads a record only the custom route fills - measured 2026-12-09 on 3090 D.D. Scout Plane.
		var bz: int = int(act.get("z", 0))
		CustomCardEffects.on_continuous_enforce(eng)
		var b_route: String = str(act.get("route", "custom"))
		var b_ok: bool = true
		if b_route == "engine":
			# THE DESTINATION IS A FIELD, NOT A SECOND ROUTE NAME, and the field says what the CALLER asked for.
			# "banish" is a caller that meant the banished pile (3090 D.D. Scout Plane, 2533 Drei: both print
			# banish, so their cells must ask for it); "grave" is a caller that meant the Graveyard; OMITTED is a
			# caller with no intent at all, which passes three arguments and inherits the primitive's default.
			# The omitted case is the only place the no-intent default is visible, so it has its own cell
			# (zz_removal_dest arm 0) instead of being folded into a cell that means something else.
			var b_dest: String = str(act.get("dest", ""))
			if b_dest == "banish":
				eng.f54e340(p, bz, int(bool(act.get("face_down", false))), DuelMem.REMOVE_BANISH)
			elif b_dest == "grave":
				eng.f54e340(p, bz, int(bool(act.get("face_down", false))), DuelMem.REMOVE_GRAVE)
			elif b_dest == "":
				eng.f54e340(p, bz, int(bool(act.get("face_down", false))))
			else:
				push_error("field_banish: dest must be \"banish\", \"grave\" or omitted; got '%s'" % b_dest)
				b_ok = false
		else:
			b_ok = CustomDuelOps.banish_zone(eng, p, bz, bool(act.get("face_down", false)))
		_idle(duel, 2000)
		print("  FBANISH p=%d z=%d ok=%s turn=%d | %s" % [p, bz, str(b_ok), CustomDuelOps.turn_number(eng), _state(eng)])
		for _fz in 5:
			print("  FBANISH flags p%d z%d = %s" % [p, _fz, str(CustomDuelOps.zflags(eng, p, _fz))])
		if act.has("turn_after"):
			# The turn counter the engine reads (turn_number): Core 0xa133f0, Joey 0xa577f8. The turn-player byte is
			# printed and NOT written, so a cell that means to change whose turn it is has to say so.
			var _ta: int = 0xa577f8 if CustomDuelOps.is_joey(eng) else 0xa133f0
			var _tp: int = JoeyMem.TURN if CustomDuelOps.is_joey(eng) else 0xa133f2
			eng.m.set_u16(_ta, int(act["turn_after"]))
			print("  FBANISH turn_after: turn counter -> %d (turn player byte left at %d)" % [int(act["turn_after"]), eng.m.u8(_tp) & 1])
		if act.has("then_destroy"):
			# One destroy, or a LIST of them: a claim cell carries a plain Gaia 37 that must die beside the protected
			# card, and a cell whose every key already held its value before the act is UNMEASURED, not green.
			var _tdl: Array = act["then_destroy"] if typeof(act["then_destroy"]) == TYPE_ARRAY else [act["then_destroy"]]
			for _tdv in _tdl:
				var td: Dictionary = _tdv
				var tdp: int = int(td.get("p", p))
				var tdz: int = int(td.get("z", 0))
				var tdb: bool = bool(td.get("by_battle", false))
				CustomDuelOps.destroy_zone(eng, tdp, tdz, tdb)
				_idle(duel, 2000)
				print("  FBANISH then_destroy p=%d z=%d by_battle=%s -> zone id=%d | %s" % [tdp, tdz, str(tdb), CustomDuelOps.zone_id(eng, tdp, tdz), _state(eng)])
		if act.has("then_end_phase"):
			# The End Phase hook by name: CustomCardEffects.on_end_phase(duel, turn_p). Cards that return from banish
			# (3090 D.D. Scout Plane) live there, and no step op reaches it.
			var te_tp: int = int(act.get("then_end_phase", p))
			CustomEffectsMonsters2.on_end_phase(eng, te_tp)
			_idle(duel, 2000)
			print("  FBANISH then_end_phase turn_p=%d | %s" % [te_tp, _state(eng)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "native_destroy":
		# Core: run the native destroy primitive f54e250 (what native Spell/Trap effects call) on (p, z) after enforcing flags.
		var nz: int = int(act.get("z", 0))
		if act.has("pre_resolve"):
			# Resolve this card first (through the real effect resolver), then destroy on (p, z). Used for Ojama Trio tokens.
			var pre: Dictionary = act["pre_resolve"]
			var pre_p: int = int(pre.get("p", 0))
			var pre_c: int = _id(pre["card"])
			var pre_loc: int = int(LOC.get(str(pre.get("loc", "st")), 5))
			var pre_ok: bool = CustomCardEffects.can_activate(eng, pre_p, pre_c, pre_loc, int(pre.get("z", 5)), {})
			print("  PRE can_activate(%d): %s" % [pre_c, str(pre_ok)])
			_check_bool("pre can_activate", pre.get("expect_can", null), pre_ok)
			if pre_ok:
				CustomCardEffects.resolve_chain_link(eng, pre_p, pre_c, pre_loc, int(pre.get("z", 5)), {})
				_idle(duel, 2000)
			print("  PRE after=", _state(eng))
			print("  PRE set_atk=", str(CustomDuelOps.state(eng)["set_atk"]), " set_def=", str(CustomDuelOps.state(eng)["set_def"]), " flags1:0=", str(CustomDuelOps.zflags(eng, 1, 0)))
			if pre.has("expect"):
				var pe: Dictionary = pre["expect"]
				_asserted += pe.size()
				_sc_checks += 1  # scope2: a pre_resolve.expect evaluation IS a check of this scenario; without it the cell could read LATE/UNASSERTED although it asserted
				failures += _eval_expect(eng, pe, true)
		CustomCardEffects.on_continuous_enforce(eng)
		if bool(act.get("custom_destroy", false)):
			CustomDuelOps.destroy_zone(eng, p, nz, bool(act.get("by_battle", false)))
		elif bool(act.get("empty_only", false)) and not CustomDuelOps.is_joey(eng):
			var ez: int = DuelMem.zone(p, nz)
			eng.m.set_u16(ez, eng.m.u16(ez) & 0xf000) # the zone is already empty when the battle hook is told (Core duel_port_m)
		else:
			eng.f54e250(p, nz, 1)
		if bool(act.get("empty_only", false)) and act.has("then_on_destroyed"):
			# same call, no frame in between: the engine's battle code tells the hook right after emptying the zone
			var od0: Dictionary = act["then_on_destroyed"]
			# opp_effect was a literal `false` here: a card whose gate is `opp_effect and not by_battle` (2678) could
			# not be reached through this key at all, and a cell written against it measured nothing. Read and print it.
			print("  NDESTROY then_on_destroyed cid=%d by_battle=%s opp_effect=%s" % [int(od0.get("cid", 0)), str(bool(od0.get("by_battle", true))), str(bool(od0.get("opp_effect", false)))])
			CustomCardEffects.on_destroyed(eng, p, int(od0.get("cid", 0)), bool(od0.get("by_battle", true)), bool(od0.get("opp_effect", false)))
			act = act.duplicate()
			act.erase("then_on_destroyed")
		_idle(duel, 2000)
		if act.has("then_on_destroyed"):
			# The engine's battle path: the zone is already empty when the hook is told (Core duel_port_m, Joey joey_port_t).
			var od: Dictionary = act["then_on_destroyed"]
			print("  NDESTROY then_on_destroyed cid=%d by_battle=%s opp_effect=%s" % [int(od.get("cid", 0)), str(bool(od.get("by_battle", true))), str(bool(od.get("opp_effect", false)))])
			CustomCardEffects.on_destroyed(eng, p, int(od.get("cid", 0)), bool(od.get("by_battle", true)), bool(od.get("opp_effect", false)))
			_idle(duel, 2000)
		print("  NDESTROY p=%d z=%d now id=%d | %s" % [p, nz, CustomDuelOps.zone_id(eng, p, nz), _state(eng)])
		if act.has("then_summon"):
			var tsid: int = _id(act["then_summon"])
			var tdi: int = CustomDuelOps.find_pile_index_by_id(eng, p, 13, tsid)
			if tdi >= 0:
				CustomDuelOps.move_pile_card(eng, p, 13, tdi, p, 11)
			var thi: int = CustomDuelOps.find_pile_index_by_id(eng, p, 11, tsid)
			if thi >= 0:
				var tsz: int = CustomDuelOps.special_summon_from_pile(eng, p, 11, thi, p, true, false)
				_idle(duel, 2000)
				print("  then_summon %d -> zone %d atk=%d def=%d can_attack=%s" % [tsid, tsz, CustomDuelOps.eff_atk(eng, p, tsz), CustomDuelOps.eff_def(eng, p, tsz), str(CustomCardEffects.can_attack(eng, p, tsz))])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "terrain_check":
		# Core only: run the continuous pass (refresh_field_terrain) and read the terrain nibble of 0xa133ec.
		CustomCardEffects.on_continuous_enforce(eng)
		var t_first: int = eng.m.u8(0xa133ec) & 15
		var t_events: Array = []
		for ev in eng.events: t_events.append(str(ev.get("kind", "")) + ":" + str(ev.get("a", "")))
		print("  TERRAIN after enforce=%d events=%s" % [t_first, str(t_events)])
		if bool(act.get("then_remove", false)):
			CustomDuelOps.destroy_zone(eng, p, 10)
			_idle(duel, 2000)
			CustomCardEffects.on_continuous_enforce(eng)
			print("  TERRAIN after removing the field spell=%d" % (eng.m.u8(0xa133ec) & 15))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "draw_standby":
		# Real draw path (Core f54f470 / Joey f578b60, both call CustomCardEffects.on_draw) by player act.p, `n` times,
		# then optional turn := act.turn and a real Standby pass for engine player act.standby_p.
		for _di in int(act.get("n", 1)):
			if eng != duel:
				eng.f578b60(p, 1)
			else:
				eng.f54f470(p, 1)
			_idle(duel, 2000)
		print("  DRAW p=%d n=%d | %s" % [p, int(act.get("n", 1)), _state(eng)])
		if act.has("turn"):
			if CustomDuelOps.is_joey(eng):
				eng.m.set_u16(0xa577f8, int(act["turn"]))
			else:
				eng.m.set_u16(0xa133f0, int(act["turn"]))
		if act.has("standby_p"):
			CustomCardEffects.on_continuous_enforce(eng)
			CustomCardEffects.on_phase_tick(eng, int(act["standby_p"]), CustomDuelOps.PHASE_SP)
			_idle(duel, 2000)
			print("  STANDBY | %s" % _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "ids_census":
		# Static census, no duel needed: every passcode with a dispatch case in a custom_effects_*.gd file must
		# appear in that file's IDS array. A case without an IDS entry is a silently dead card - handles() returns
		# false, so the router never reaches the case at all (the Ojama lane lost hours to a card missing from IDS; the Ojama ids were renumbered to 3252-3255, so do not
		# read an old 3247-3249 in this comment as the card's current id - see docs/CARD_ID_ALLOCATION.md).
		# The reverse (an IDS entry with no case) is printed as a note, not a red: it only means handles() says yes.
		var census_files: Array = act.get("files", ["spells"])
		var dead_total: int = 0
		for fkey in census_files:
			var cpath := "res://duel/core/custom_effects_%s.gd" % str(fkey)
			var csrc := FileAccess.get_file_as_string(cpath)
			if csrc == "":
				print("  !! IDS CENSUS: cannot read ", cpath)
				guard_failures += 1
				failures += 1
				continue
			# The router gate is handles(); these are the functions that only run for a card it accepted.
			var router_funcs: Array = act.get("router_funcs", ["resolve", "resolve_chain_link", "can_activate"])
			var ids: Array = []
			var cases: Array = []          # every case label, with its enclosing function
			var routed_cases: Array = []   # only cases inside a router function
			var outside_funcs: Array = []  # functions whose cases are NOT router-gated
			var cur_func := ""
			var in_ids := false
			var match_indent := -1
			for raw in csrc.split("\n"):
				var cl := str(raw)
				var cs := cl.strip_edges()
				var ind: int = cl.length() - cl.lstrip("\t").length()
				if cs.begins_with("const IDS"):
					in_ids = true
					continue
				if in_ids:
					if cs.begins_with("]"):
						in_ids = false
						continue
					for tok in cs.replace("[", " ").replace("]", " ").replace(",", " ").split(" ", false):
						if str(tok).is_valid_int():
							ids.append(int(tok))
					continue
				if cs.begins_with("func ") or cs.begins_with("static func "):
					var fn := cs.replace("static ", "").replace("func ", "").split("(")[0].strip_edges()
					cur_func = fn
					continue
				if cs.begins_with("match cid:"):
					match_indent = ind
					continue
				if match_indent >= 0:
					if cs == "" or cs.begins_with("#"):
						continue
					if ind <= match_indent:
						match_indent = -1
						continue
					var head: String = str(cs.split(":", true, 1)[0])
					var all_int := true
					var got: Array = []
					for tok2 in head.split(",", false):
						var t2 := str(tok2).strip_edges()
						if t2.is_valid_int():
							got.append(int(t2))
						else:
							all_int = false
							break
					if all_int and got.size() > 0:
						var routed: bool = str(cur_func) in router_funcs
						if not routed and not (str(cur_func) in outside_funcs):
							outside_funcs.append(str(cur_func))
						for g in got:
							if not (g in cases):
								cases.append(g)
							if routed and not (g in routed_cases):
								routed_cases.append(g)
			# This file dispatches two ways: match cid: case labels, and `if cid == N:` guards. Both are dispatch.
			var guard_re := RegEx.new()
			guard_re.compile("cid\\s*==\\s*(\\d+)")
			var guarded: Array = []
			for m in guard_re.search_all(csrc):
				var gid2 := int(m.get_string(1))
				if not (gid2 in guarded):
					guarded.append(gid2)
			# handles() itself may allow an id outside IDS (e.g. 1532); those are handled, not dead.
			var specials: Array = []
			var hbody: String = csrc
			var hi: int = hbody.find("func handles(cid")
			if hi >= 0:
				var hnext: int = hbody.find("\nfunc ", hi + 5)
				hbody = hbody.substr(hi, (hnext - hi) if hnext > hi else 400)
				for m2 in guard_re.search_all(hbody):
					specials.append(int(m2.get_string(1)))
			var dispatch: Array = cases.duplicate()
			for g2 in guarded:
				if not (g2 in dispatch):
					dispatch.append(g2)
			var dead: Array = []
			var sentinels: Array = []
			for c in dispatch:
				if not (c in ids) and not (c in specials):
					# 0, 1 and 2 are placeholder case labels, not cards: keep them out of the dead list so
					# nobody reads them as three dead cards.
					if int(c) < 3:
						sentinels.append(c)
					elif c in routed_cases:
						dead.append(c)
			dead.sort()
			sentinels.sort()
			var orphan: Array = []
			for i2 in ids:
				if not (i2 in dispatch):
					orphan.append(i2)
			print("  IDS CENSUS %s: ids=%d cases=%d routed=%d guards=%d specials=%d dead=%d orphan=%d sentinel_labels=%s" % [cpath.get_file(), ids.size(), cases.size(), routed_cases.size(), guarded.size(), specials.size(), dead.size(), orphan.size(), str(sentinels)])
			if not outside_funcs.is_empty():
				print("  IDS CENSUS %s: case outside the router (functions %s) - IDS is not the gate there, not counted as dead" % [cpath.get_file(), str(outside_funcs)])
			if not dead.is_empty():
				print("  !! IDS CENSUS DEAD CARDS in %s: a dispatch case with no IDS entry, so handles() is false and the router never reaches it: %s" % [cpath.get_file(), str(dead)])
				failures += 1
			if not orphan.is_empty():
				print("  IDS CENSUS note %s: IDS entry with no dispatch case (handles() says yes, no case): %s" % [cpath.get_file(), str(orphan)])
			dead_total += dead.size()
			_check_bool("ids_census.dead.%s" % str(fkey), sc.get("expect_ids_dead_" + str(fkey), null), dead.size())
			print("  IDS CENSUS %s: %s" % [cpath.get_file(), "PASS (no dead cards)" if dead.is_empty() else "FAIL (%d dead)" % dead.size()])
		# The census is one assertion of its own, so the cell is never an empty expect: declare
		# "expect_ids_dead": 0 in the fixture and the number is checked like any other.
		_check_bool("ids_census.dead", sc.get("expect_ids_dead", null), dead_total)
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "engine_standby":
		# Decisive test for the standby double-run: NO forced phase register and no standby_tick. Pump the
		# engine's own frames and let IT enter and leave the Standby Phase; the engine's per-frame hook
		# (duel.gd:321/325) is the only thing that ticks a phase. Exodia Necross (2573) gains +500 ATK in its
		# owner's Standby Phase, so the final ATK says how many times the GAME runs the pass: 2300 = once
		# (correct, and the double is the harness's standby_tick + run_until_idle), 2800 = twice (engine defect).
		var es_p: int = int(act.get("turn_p", p))
		var es_z: int = int(act.get("z", 0))
		if act.has("from_phase"):
			# Enter the phase BEFORE the Standby Phase and let the engine ADVANCE into it, instead of forcing SP.
			_set_phase(duel, int(act["from_phase"]))
			print("  ENGP forced from_phase=%d" % int(act["from_phase"]))
		print("  ENGP entry phase=%d a133f2=0x%x atk=%d" % [(duel.m.u16(0xa133f2) >> 1) & 7, duel.m.u16(0xa133f2), CustomDuelOps.eff_atk(eng, es_p, es_z)])
		var es_last_ph: int = -1
		var es_seen: Array = []
		var es_sp_hits: int = 0
		for es_f in int(act.get("frames", 900)):
			_idle(duel, 200)
			duel.frame()
			var es_ph: int = (duel.m.u16(0xa133f2) >> 1) & 7
			if es_ph != es_last_ph:
				es_last_ph = es_ph
				es_seen.append(es_ph)
				if es_ph == CustomDuelOps.PHASE_SP:
					es_sp_hits += 1
				print("  ENGP f%d phase=%d turn=%d a133f2=0x%x atk=%d | %s" % [es_f, es_ph, CustomDuelOps.turn_number(eng), duel.m.u16(0xa133f2), CustomDuelOps.eff_atk(eng, es_p, es_z), _state(eng).substr(0, 120)])
			if act.get("dlg", true) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
				_answer(duel, int(act.get("dlg_ans", 1)), "dlg_ans")
		print("  ENGP phases_seen=%s sp_entries=%d atk=%d" % [str(es_seen), es_sp_hits, CustomDuelOps.eff_atk(eng, es_p, es_z)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "standby_tick":
		# Both engines: run the real Standby Phase pass (CustomCardEffects.on_phase_tick, PHASE_SP) for turn_p.
		# MEASURED, and NOT a double: this act adds exactly ONE pass. The extra +500 that made Exodia Necross read
		# 2800 comes from the SCENARIO SETUP, which already runs one Standby pass before the act: act
		# "engine_standby" prints the ATK on entry with no act action at all and reads 2300 (1800 base + 500).
		# So a standby cell's expected value is (base + setup pass) + one pass per standby_tick. The engine is
		# correct; the harness setup is what adds the first one. Cells must say which of the two they mean.
		var stp: int = int(act.get("turn_p", p))
		var st_z: int = int(act.get("z", 0))
		# Baseline first: the board already carries the setup pass (see the note above). A cell asserts this
		# number with "expect_baseline_atk" and states its total as base + setup + N ticks.
		var st_base: int = CustomDuelOps.eff_atk(eng, stp, st_z)
		print("  STANDBY baseline turn_p=%d z=%d atk=%d (base + the setup pass)" % [stp, st_z, st_base])
		_check_num("standby.baseline_atk", sc.get("expect_baseline_atk", null), st_base)
		CustomCardEffects.on_continuous_enforce(eng)
		CustomCardEffects.on_phase_tick(eng, stp, CustomDuelOps.PHASE_SP)
		_idle(duel, 2000)
		print("  STANDBY turn_p=%d z=%d id=%d atk=%d | %s" % [stp, int(act.get("z", 0)), CustomDuelOps.zone_id(eng, stp, int(act.get("z", 0))), CustomDuelOps.eff_atk(eng, stp, int(act.get("z", 0))), _state(eng)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_native_destroy":
		# Joey: run the native destroy primitive f576360 with a Spell/Trap cause (cause = a card id of that type).
		var jz2: int = int(act.get("z", 0))
		var cause_id: int = int(act.get("cause", 335))
		if act.has("pre_resolve"):
			# Same pre_resolve as native_destroy (Core), with the Joey player flip applied to pre.p.
			var jpre: Dictionary = act["pre_resolve"]
			var jpre_p: int = 1 - int(jpre.get("p", 0))
			var jpre_c: int = _id(jpre["card"])
			var jpre_loc: int = int(LOC.get(str(jpre.get("loc", "st")), 5))
			var jpre_ok: bool = CustomCardEffects.can_activate(eng, jpre_p, jpre_c, jpre_loc, int(jpre.get("z", 5)), {})
			print("  PRE can_activate(%d): %s" % [jpre_c, str(jpre_ok)])
			_check_bool("pre can_activate", jpre.get("expect_can", null), jpre_ok)
			if jpre_ok:
				CustomCardEffects.resolve_chain_link(eng, jpre_p, jpre_c, jpre_loc, int(jpre.get("z", 5)), {})
				_idle(duel, 2000)
			print("  PRE after=", _state(eng))
			if jpre.has("expect"):
				var jpe: Dictionary = jpre["expect"]
				_asserted += jpe.size()
				_sc_checks += 1  # scope2: same registration as the Core pre_resolve above
				failures += _eval_expect(eng, jpe, true)
		var cidx2: int = int(duel.cards.index_of(cause_id)) & 0xfff
		# info points to {u16 cause card index, u16 side} (joey_port_o.gd:19). `side` is the CAUSE card's controller,
		# NOT the target's: f576960 turns it into "the cause came from the other side" (flags & 1), which reaches
		# CustomCardEffects.on_destroyed / on_sent_to_gy as opp_effect and is read by f576200's rival-Spell protection.
		# Until CUT 12 both halves came from act.p, so a Joey cell could only express an OWN-cause destroy and the
		# opponent-cause leg (the one that decides protection) could not be written at all.
		# cause_p is a FIXTURE player, the same dialect as act.p, and defaults to it, so every existing cell is unchanged.
		var jcause_p: int = int(act.get("cause_p", int(act.get("p", 0))))
		if eng != duel:
			jcause_p = 1 - jcause_p  # the engine indexes players the other way round, as the p flip above does
		CustomCardEffects.on_continuous_enforce(eng)
		var jinfo: int = eng.m.local(4)
		eng.m.set_u16(jinfo, cidx2)
		eng.m.set_u16(jinfo + 2, jcause_p & 1)
		var jmask: int = 1 << (((p & 1) << 4) + jz2)
		var rj: int = eng.f576960(jinfo, jmask, 0xe, 2)
		_idle(duel, 2000)
		print("  JNDESTROY p=%d z=%d cause=%d(idx=%d) cause_p=%d(engine %d) ret=%d now=%d | %s" % [p, jz2, cause_id, cidx2, int(act.get("cause_p", int(act.get("p", 0)))), jcause_p, rj, CustomDuelOps.zone_id(eng, p, jz2), _state(eng)])
		if act.has("then_summon"):
			var jts: int = _id(act["then_summon"])
			var jtd: int = CustomDuelOps.find_pile_index_by_id(eng, p, 13, jts)
			if jtd >= 0:
				CustomDuelOps.move_pile_card(eng, p, 13, jtd, p, 11)
			var jth: int = CustomDuelOps.find_pile_index_by_id(eng, p, 11, jts)
			if jth >= 0:
				var jtz: int = CustomDuelOps.special_summon_from_pile(eng, p, 11, jth, p, true, false)
				_idle(duel, 2000)
				print("  then_summon %d -> zone %d atk=%d def=%d can_attack=%s" % [jts, jtz, CustomDuelOps.eff_atk(eng, p, jtz), CustomDuelOps.eff_def(eng, p, jtz), str(CustomCardEffects.can_attack(eng, p, jtz))])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "set_activate_probe":
		# Core only: real native Set of act.card from the hand (f53a400 action 4, which stamps the set
		# turn), then the native validated activation append (f53b960) on every face-down S/T, at the
		# current turn and the next. Compares a just-set trap with a deal-placed (old) one.
		if CustomDuelOps.is_joey(eng):
			# An unsupported engine must never read as a pass: guard, so the run is red unless declared.
			print("  !! NOT MEASURABLE ON THIS ENGINE: SETPROBE has no native S/T set entry on Joey - the cell fails here and this is not a card finding")
			not_measurable += 1
			guard_failures += 1
			failures += 1
			_check_expect(eng, sc)
			_sc_ok = true
			return
		eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | (int(act.get("phase", 2)) << 1))
		var psi9: int = CustomDuelOps.find_pile_index_by_id(eng, p, 11, cid)
		if psi9 >= 0:
			var pxi9: int = CustomDuelOps.pile_idx(eng, p, 11, psi9)
			eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (4 << 2))
			eng.m.set_u8(0xa1340f, (11 << 1) | (p & 1))
			eng.m.set_u8(0xa13410, psi9)
			eng.m.set_u16(0xa13404, pxi9)
			eng.m.set_u8(0xa1340d, 0)
			var srt9: int = eng.f53a400()
			_idle(duel, 2000)
			print("  SETPROBE native set ret=%d | %s" % [srt9, _state(eng)])
		for tt2 in 2:
			if tt2 == 1:
				eng.m.set_u16(0xa133f0, eng.m.u16(0xa133f0) + 1)
			for zz3 in range(5, 10):
				var zid3: int = CustomDuelOps.zone_id(eng, p, zz3)
				if zid3 == 0 or CustomDuelOps.is_face_up(eng, p, zz3):
					continue
				var sidx3: int = CustomDuelOps.zone_idx(eng, p, zz3)
				var before3: int = eng.m.u16(0xa15fc2)
				var ra3: int = eng.f53b960(0, (p << 31) | (5 << 16) | sidx3, 0)
				var app3: bool = eng.m.u16(0xa15fc2) != before3
				eng.m.set_u16(0xa15fc2, before3)
				print("  SETPROBE zone=%d id=%d turn=%d append ret=%d appended=%s" % [zz3, zid3, CustomDuelOps.turn_number(eng), ra3, str(app3)])
		# "resolve": append the activation for one face-down S/T and then PUMP, so the reading is the zone AFTER the
		# resolution rather than after the append. The probe above resets the queue after each append; this arm does
		# not, because the whole point is to let the engine run it. rz = the zone to read (default 5).
		if int(act.get("resolve", 0)) > 0:
			var rz9: int = int(act.get("rz", 5))
			var rzid9: int = CustomDuelOps.zone_id(eng, p, rz9)
			var rfl0: int = eng.m.u8(DuelMem.zone(p, rz9) + 6)
			var ratk0: int = CustomDuelOps.eff_atk(eng, p, 0)
			var ridx9: int = CustomDuelOps.zone_idx(eng, p, rz9)
			var rr9: int = eng.f53b960(0, (p << 31) | (5 << 16) | ridx9, 0)
			print("  RESOLVE append zone=%d id=%d ret=%d flags+6=0x%x atk0=%d" % [rz9, rzid9, rr9, rfl0, ratk0])
			for rf9 in int(act["resolve"]):
				_idle(duel, 200)
				duel.frame()
			print("  RESOLVE after %d frames zone=%d id=%d flags+6=0x%x->0x%x face_up=%s atk0=%d->%d" % [int(act["resolve"]), rz9, CustomDuelOps.zone_id(eng, p, rz9), rfl0, eng.m.u8(DuelMem.zone(p, rz9) + 6), str(CustomDuelOps.is_face_up(eng, p, rz9)), ratk0, CustomDuelOps.eff_atk(eng, p, 0)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "ss_prims":
		# Special Summon audit: run every primitive and report the presented events (engine numbering).
		var cases: Array = act.get("cases", [])
		for cs: Dictionary in cases:
			var kind_c := str(cs["do"])
			var before_c := _ss_zones(eng)
			eng.events.clear()
			if duel != eng: duel.events.clear()
			var ret_c := -9
			var cp: int = int(cs.get("p", p))
			var ccid: int = _id(cs.get("card", 0))
			match kind_c:
				"pile":
					var cl: int = int(LOC.get(str(cs.get("loc", "hand")), 11))
					if cl == 12: cl = CustomDuelOps.LOC_FUSION
					var ci: int = CustomDuelOps.find_pile_index_by_id(eng, cp, cl, ccid)
					ret_c = CustomDuelOps.special_summon_from_pile(eng, cp, cl, ci, cp, bool(cs.get("up", true)), bool(cs.get("def", false))) if ci >= 0 else -5
				"by_id":
					ret_c = CustomDuelOps.special_summon_by_id(eng, cp, ccid, int(cs.get("atk", -1)), int(cs.get("def_v", -1)), bool(cs.get("up", true)), bool(cs.get("def", false)))
				"token":
					ret_c = CustomDuelOps.spawn_token(eng, cp, int(cs.get("type", 0)), bool(cs.get("def", false)))
				"st":
					ret_c = CustomDuelOps.special_summon_from_st(eng, cp, int(cs.get("z", 5)), bool(cs.get("up", true)))
				"trap_monster":
					ret_c = CustomDuelOps.activate_trap_as_monster(eng, cp, int(cs.get("z", 5)), 1000, 1000, 15, 0, 4, false)
			var snap_c: Array = eng.events.duplicate(true)
			_idle(duel, 1000)
			for _f in 5: duel.frame()
			print("  SSPRIM %s %s ret=%d" % [kind_c, str(cs.get("card", cs.get("type", ""))), ret_c])
			_ss_report(eng, duel, before_c, snap_c)
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "ss_st_events":
		# Special Summon from a Spell/Trap zone must present move + special (animation) and leave the card face-up in a monster zone.
		eng.events.clear(); duel.events.clear()
		var sz_ret: int = CustomDuelOps.special_summon_from_st(eng, p, int(act.get("z", 5)))
		var ev_k := []
		for e in eng.events: ev_k.append(str(e.get("kind", e)))
		var ev_a := []
		for e in duel.events: ev_a.append(str(e.get("kind", e)))
		var ev_ok: bool = sz_ret >= 0 and CustomDuelOps.zone_id(eng, p, sz_ret) == int(act["card"]) and CustomDuelOps.is_face_up(eng, p, sz_ret) and "special" in ev_k + ev_a and "move" in ev_k + ev_a
		print("  SSST ret=%d id=%d faceup=%s eng.events=%s adapter.events=%s -> %s" % [sz_ret, CustomDuelOps.zone_id(eng, p, sz_ret) if sz_ret >= 0 else -1, str(CustomDuelOps.is_face_up(eng, p, sz_ret)) if sz_ret >= 0 else "-", str(ev_k), str(ev_a), "OK" if ev_ok else "FAIL"])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "zone_probe":
		# Core/Joey: after the scenario setup, enforce continuous effects and print protection flags of a field zone.
		var zq: int = int(act.get("z", 0))
		CustomCardEffects.on_continuous_enforce(eng)
		_idle(duel, 2000)
		print("  ZPROBE p=%d z=%d id=%d flags=%s battle_indestructible=%s | %s" % [p, zq, CustomDuelOps.zone_id(eng, p, zq), str(CustomDuelOps.zflags(eng, p, zq)), str(CustomDuelOps.battle_indestructible(eng, p, zq)), _state(eng)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "bounce":
		var bz: int = int(act.get("z", 0))
		var br: bool = CustomDuelOps.bounce_zone(eng, p, bz)
		print("  BOUNCE p%d z%d -> %s" % [p, bz, str(br)])
		_idle(duel, 2000)
		print("  BOUNCE after: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_st_menu":
		# Joey only: native on-field S/T menu mask (f5975c0, kind 5 = Spell/Trap zone) for each occupied zone of scenario
		# player p, as the local viewer (MODE bit 0 = engine player). bit 0x8 = Activate. "turn_p" / "turns" optionally
		# advance Joey's turn counter first (jturn op), see "expect_mask_has" / "expect_mask_not".
		var jep: int = 1 - int(act.get("p", 0))
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
		eng.m.set_u8(JoeyMem.MODE, (eng.m.u8(JoeyMem.MODE) & ~1) | jep)
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~1) | int(act.get("turn_engine_p", jep)))
		for jzf in act.get("zflag", []):
			# Zone flags are keyed by ENGINE player (zflags keys "p:z"), so the scenario p is flipped here, the same
			# adapter flip set_pflags got in CUT 15. "value": "turn" writes CustomDuelOps.turn_number(eng).
			var jzp: int = 1 - int(jzf.get("p", 0))
			var jzv: Variant = jzf.get("value", 0)
			if str(jzv) == "turn":
				jzv = CustomDuelOps.turn_number(eng)
			CustomDuelOps.zflags(eng, jzp, int(jzf["z"]))[str(jzf["key"])] = jzv
			print("  JOEY_ST_MENU zflag engine p%d z%d %s=%s" % [jzp, int(jzf["z"]), str(jzf["key"]), str(jzv)])
		if act.get("arm", false):
			# the engine's own turn-start command (opcode 1, f5b9470 case 0): arms face-down S/T activation (zone +7 bit 2)
			eng.m.set_u32(JoeyMem.CMD, (int(act.get("turn_engine_p", jep)) << 15) | 1)
			eng.f5b9470()
			print("  JOEY_ST_MENU turn-start command run (turn_engine_p=%d)" % int(act.get("turn_engine_p", jep)))
		for jz in range(5, 10):
			var jidx: int = CustomDuelOps.zone_idx(eng, jep, jz)
			if jidx == 0:
				continue
			var jat: int = eng.m.local(20)
			eng.m.clear(jat, 20)
			var jm: int = eng.f5975c0(jat, jep, 5, jz - 5)
			var jfl: int = eng.m.u16(JoeyMem.zone(jep, jz) + 6)
			print("  JOEY_ST_MENU z=%d id=%d name=%s face_up=%s zflags=0x%x turn=0x%x mask=0x%x activate=%s" % [jz, CustomDuelOps.zone_id(eng, jep, jz), _name_of(CustomDuelOps.zone_id(eng, jep, jz)), str(CustomDuelOps.is_face_up(eng, jep, jz)), jfl, eng.m.u8(JoeyMem.TURN), jm, str((jm & 8) != 0)])
			if act.get("dbg", false):
				var jd: int = eng.m.local(20)
				eng.m.clear(jd, 20)
				eng.f57e160(jd, jep, jep, jz)
				print("  JOEY_DBG idx=%d f57e0c0=%d f402690=%d f4025d0=%d bits=0x%x f57e880=%d f57eac0=%d" % [jidx, eng.f57e0c0(jidx), eng.f402690(jidx), eng.f4025d0(jidx), eng.m.u16(jd + 2), eng.f57e880(jd, 0), eng.f57eac0(jd, 0)])
			var jwant: Dictionary = act.get("expect_activate", {})
			if jwant.has(str(jz)) and bool(jwant[str(jz)]) != ((jm & 8) != 0):
				print("  !! JOEY_ST_MENU z=%d activate expected %s" % [jz, str(jwant[str(jz)])])
				failures += 1
		if act.has("activate_z"):
			# native Activate on the set card: the menu action handler (f5b8c60 action 3, kind 5) flips it face-up and
			# queues the chain entry through f5ba860, then the real Joey frames resolve the chain.
			var azz: int = int(act["activate_z"])
			var aidx: int = CustomDuelOps.zone_idx(eng, jep, azz)
			var amask: int = eng.f5975c0(eng.m.local(20), jep, 5, azz - 5)
			print("  JOEY_ACT before: z=%d id=%d mask=0x%x | %s" % [azz, CustomDuelOps.zone_id(eng, jep, azz), amask, _state(eng)])
			eng.m.set_u16(0xa57804, (eng.m.u16(0xa57804) & ~0x78) | (3 << 3))
			eng.m.set_u16(0xa5780a, (jep << 8) | (5 << 9))
			eng.m.set_u16(0xa57802, aidx)
			eng.m.set_u8(0xa5780c, azz - 5)
			eng.m.set_u8(0xa5780e, 0)
			eng.f5b8c60()
			print("  JOEY_ACT queued: chain_n=%d | %s" % [eng.m.u16(0xa55c84), _state(eng)])
			for jf2 in int(act.get("frames", 300)):
				duel.set_frame_input(0, 0, {}, -1)
				duel.frame()
				if jf2 < 40 or jf2 % 50 == 0:
					print("  JOEY_ACT f%d chain_n=%d chain2=%d dlg=%s list=%s ui=%s unp=%s | %s" % [jf2, eng.m.u16(0xa55c84), eng.m.u16(0xa55c80), str(duel.dialog_open).substr(0, 60), str(duel.list_open).substr(0, 40), str(duel.ui_pending).substr(0, 40), str(eng.unported_calls).substr(0, 80), _state(eng).substr(0, 200)])
				if not duel.dialog_open.is_empty():
					print("  JOEY_ACT dialog f", jf2, " ", str(duel.dialog_open), " answered ", act.get("jdlg", 1))
					_answer(duel, int(act.get("jdlg", 1)))
			_idle(duel, 2000)
			print("  JOEY_ACT after: chain_n=%d | %s" % [eng.m.u16(0xa55c84), _state(eng)])
			_check_expect(eng, sc)
		else:
			_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_st_menu":
		# Joey only: native on-field S/T menu mask (f5975c0, kind 5 = Spell/Trap zone) for each occupied zone of scenario
		# player p, as the local viewer (MODE bit 0 = engine player). bit 0x8 = Activate. "turn_p" / "turns" optionally
		# advance Joey's turn counter first (jturn op), see "expect_mask_has" / "expect_mask_not".
		var jep: int = 1 - int(act.get("p", 0))
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
		eng.m.set_u8(JoeyMem.MODE, (eng.m.u8(JoeyMem.MODE) & ~1) | jep)
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~1) | int(act.get("turn_engine_p", jep)))
		for jzf in act.get("zflag", []):
			# Zone flags are keyed by ENGINE player (zflags keys "p:z"), so the scenario p is flipped here, the same
			# adapter flip set_pflags got in CUT 15. "value": "turn" writes CustomDuelOps.turn_number(eng).
			var jzp: int = 1 - int(jzf.get("p", 0))
			var jzv: Variant = jzf.get("value", 0)
			if str(jzv) == "turn":
				jzv = CustomDuelOps.turn_number(eng)
			CustomDuelOps.zflags(eng, jzp, int(jzf["z"]))[str(jzf["key"])] = jzv
			print("  JOEY_ST_MENU zflag engine p%d z%d %s=%s" % [jzp, int(jzf["z"]), str(jzf["key"]), str(jzv)])
		if act.get("arm", false):
			# the engine's own turn-start command (opcode 1, f5b9470 case 0): arms face-down S/T activation (zone +7 bit 2)
			eng.m.set_u32(JoeyMem.CMD, (int(act.get("turn_engine_p", jep)) << 15) | 1)
			eng.f5b9470()
			print("  JOEY_ST_MENU turn-start command run (turn_engine_p=%d)" % int(act.get("turn_engine_p", jep)))
		for jz in range(5, 10):
			var jidx: int = CustomDuelOps.zone_idx(eng, jep, jz)
			if jidx == 0:
				continue
			var jat: int = eng.m.local(20)
			eng.m.clear(jat, 20)
			var jm: int = eng.f5975c0(jat, jep, 5, jz - 5)
			var jfl: int = eng.m.u16(JoeyMem.zone(jep, jz) + 6)
			print("  JOEY_ST_MENU z=%d id=%d name=%s face_up=%s zflags=0x%x turn=0x%x mask=0x%x activate=%s" % [jz, CustomDuelOps.zone_id(eng, jep, jz), _name_of(CustomDuelOps.zone_id(eng, jep, jz)), str(CustomDuelOps.is_face_up(eng, jep, jz)), jfl, eng.m.u8(JoeyMem.TURN), jm, str((jm & 8) != 0)])
			if act.get("dbg", false):
				var jd: int = eng.m.local(20)
				eng.m.clear(jd, 20)
				eng.f57e160(jd, jep, jep, jz)
				print("  JOEY_DBG idx=%d f57e0c0=%d f402690=%d f4025d0=%d bits=0x%x f57e880=%d f57eac0=%d" % [jidx, eng.f57e0c0(jidx), eng.f402690(jidx), eng.f4025d0(jidx), eng.m.u16(jd + 2), eng.f57e880(jd, 0), eng.f57eac0(jd, 0)])
			var jwant: Dictionary = act.get("expect_activate", {})
			if jwant.has(str(jz)) and bool(jwant[str(jz)]) != ((jm & 8) != 0):
				print("  !! JOEY_ST_MENU z=%d activate expected %s" % [jz, str(jwant[str(jz)])])
				failures += 1
		if act.has("activate_z"):
			# native Activate on the set card: the menu action handler (f5b8c60 action 3, kind 5) flips it face-up and
			# queues the chain entry through f5ba860, then the real Joey frames resolve the chain.
			var azz: int = int(act["activate_z"])
			var aidx: int = CustomDuelOps.zone_idx(eng, jep, azz)
			var amask: int = eng.f5975c0(eng.m.local(20), jep, 5, azz - 5)
			print("  JOEY_ACT before: z=%d id=%d mask=0x%x | %s" % [azz, CustomDuelOps.zone_id(eng, jep, azz), amask, _state(eng)])
			eng.m.set_u16(0xa57804, (eng.m.u16(0xa57804) & ~0x78) | (3 << 3))
			eng.m.set_u16(0xa5780a, (jep << 8) | (5 << 9))
			eng.m.set_u16(0xa57802, aidx)
			eng.m.set_u8(0xa5780c, azz - 5)
			eng.m.set_u8(0xa5780e, 0)
			eng.f5b8c60()
			print("  JOEY_ACT queued: chain_n=%d | %s" % [eng.m.u16(0xa55c84), _state(eng)])
			for jf2 in int(act.get("frames", 300)):
				duel.set_frame_input(0, 0, {}, -1)
				duel.frame()
				if jf2 < 40 or jf2 % 50 == 0:
					print("  JOEY_ACT f%d chain_n=%d chain2=%d dlg=%s list=%s ui=%s unp=%s | %s" % [jf2, eng.m.u16(0xa55c84), eng.m.u16(0xa55c80), str(duel.dialog_open).substr(0, 60), str(duel.list_open).substr(0, 40), str(duel.ui_pending).substr(0, 40), str(eng.unported_calls).substr(0, 80), _state(eng).substr(0, 200)])
				if not duel.dialog_open.is_empty():
					print("  JOEY_ACT dialog f", jf2, " ", str(duel.dialog_open), " answered ", act.get("jdlg", 1))
					_answer(duel, int(act.get("jdlg", 1)))
			_idle(duel, 2000)
			print("  JOEY_ACT after: chain_n=%d | %s" % [eng.m.u16(0xa55c84), _state(eng)])
			_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_native_cast":
		# Joey only: the same native activation as joey_st_menu, but the frames are pumped through the PRESENTATION
		# ADAPTER (duel.recording_owner), which is what advances the engine in the real game
		# (scenes/duel/joey_presentation_adapter.gd frame(), called from joey_native_normal.gd _process).
		# joey_st_menu pumps duel.frame() - the engine itself - and there the chain entry queues and never advances
		# (chain2 stays 1 for the whole pump), so every engine-resolved card looks inert.
		var ncp: int = 1 - int(act.get("p", 0))
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
		eng.m.set_u8(JoeyMem.MODE, (eng.m.u8(JoeyMem.MODE) & ~1) | ncp)
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~1) | int(act.get("turn_engine_p", ncp)))
		if act.get("arm", false):
			eng.m.set_u32(JoeyMem.CMD, (int(act.get("turn_engine_p", ncp)) << 15) | 1)
			eng.f5b9470()
			print("  JNC turn-start command run")
		var ui2 = _ui_owner(duel)
		if ui2 == duel:
			# This path builds no adapter, so recording_owner is null and _ui_owner hands back the engine. Wire an
			# adapter around the EXISTING engine the way JoeyPresentationAdapter.create_native does, without building
			# a second engine (that one would not hold the scenario's seeded state).
			var ad = JoeyPresentationAdapter.new(eng.cards)
			ad.engine = eng
			eng.recording_owner = weakref(ad)
			eng.custom_prompt = Callable(ad, "open_custom_prompt")
			ad.rules_game = "joey"
			ad.joey_zone_counters.resize(24)
			ad.joey_zone_status.resize(24)
			ui2 = ad
			print("  JNC adapter wired around the existing engine")
		print("  JNC pump=%s" % ("adapter" if ui2 != duel else "duel"))
		if act.has("activate_z"):
			var nz: int = int(act["activate_z"])
			var nidx: int = CustomDuelOps.zone_idx(eng, ncp, nz)
			var nmask: int = eng.f5975c0(eng.m.local(20), ncp, 5, nz - 5)
			print("  JNC before: z=%d id=%d mask=0x%x | %s" % [nz, CustomDuelOps.zone_id(eng, ncp, nz), nmask, _state(eng)])
			eng.m.set_u16(0xa57804, (eng.m.u16(0xa57804) & ~0x78) | (3 << 3))
			eng.m.set_u16(0xa5780a, (ncp << 8) | (5 << 9))
			eng.m.set_u16(0xa57802, nidx)
			eng.m.set_u8(0xa5780c, nz - 5)
			eng.m.set_u8(0xa5780e, 0)
			eng.f5b8c60()
			print("  JNC queued: chain_n=%d" % eng.m.u16(0xa55c84))
			for nf in int(act.get("frames", 300)):
				if ui2 != duel and ui2.has_method("set_frame_input"):
					ui2.set_frame_input(0, 0, {}, -1)
				else:
					duel.set_frame_input(0, 0, {}, -1)
				if ui2 != duel and ui2.has_method("frame"):
					ui2.frame()
				else:
					duel.frame()
				if act.get("native_loop", false):
					# the paused-branch driver of joey_native_normal._process: the engine's own loop entry
					eng.f5bd2d0()
					if ui2 != duel and ui2.has_method("_collect_native_events"):
						ui2._collect_native_events()
				if nf % 25 == 0:
					print("  JNC f%d chain_n=%d chain2=%d | %s" % [nf, eng.m.u16(0xa55c84), eng.m.u16(0xa55c80), _state(eng).substr(0, 160)])
				if ui2.get("dialog_open") != null and not ui2.dialog_open.is_empty():
					print("  JNC dialog f", nf, " answered ", act.get("jdlg", 1))
					ui2.answer_dialog(int(act.get("jdlg", 1)))
			_idle(duel, 2000)
			print("  JNC after: chain_n=%d | %s" % [eng.m.u16(0xa55c84), _state(eng)])
			_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "menu_sweep":
		# Both engines: for each id, move the card from the deck to the hand and print the hand action mask
		# (bit 0x1 Normal Summon, 0x10 Set, 0xc00 Special Summon). `ep` = engine player (Joey: 1 - scenario p).
		var sep: int = int(act.get("ep", p))
		var is_joey: bool = eng != duel
		if is_joey:
			eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (2 << 1))
		else:
			eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | (2 << 1))
		for sid in act.get("ids", []):
			var sidv: int = _id(sid)
			var di: int = CustomDuelOps.find_pile_index_by_id(eng, sep, 13, sidv)
			if di < 0:
				print("SWEEPM %d NOT_IN_DECK" % sidv)
				continue
			CustomDuelOps.move_pile_card(eng, sep, 13, di, sep, 11)
			var hi2: int = CustomDuelOps.find_pile_index_by_id(eng, sep, 11, sidv)
			var hx: int = CustomDuelOps.pile_idx(eng, sep, 11, hi2)
			var mk: int = 0
			if is_joey:
				mk = eng.f5a02a0(hx, sep, hi2)
			else:
				mk = eng.f570450(sep, hi2, hx)
			print("SWEEPM %d %s mask=0x%x normal=%s set=%s ss=%s" % [sidv, _name_of(sidv), mk, str((mk & 1) != 0), str((mk & 0x10) != 0), str((mk & 0xc00) != 0)])
			var hi3: int = CustomDuelOps.find_pile_index_by_id(eng, sep, 11, sidv)
			CustomDuelOps.move_pile_card(eng, sep, 11, hi3, sep, 13)
		_sc_ok = true
		return
	for cn0 in act.get("counters", []):
		CustomDuelOps.state(eng)["counters"]["%d:%d:%s" % [int(cn0["p"]), int(cn0["z"]), str(cn0.get("kind", "spell"))]] = int(cn0["n"])
	if str(act.get("kind", "activate")) == "core_menu" or str(act.get("kind", "activate")) == "core_hand_action":
		# Core only (Yugi/Kaiba): hand action mask f570450 and, for core_hand_action, the card action handler f53a400
		# (action 0 = Normal Summon, 4 = Set, 10/11 = Special Summon ATK/DEF) like the UI after the menu pick.
		# `pile_loc` (default 11, the hand) and `pile_card` let this act address a pile other than the hand: the
		# contact fusions are Special Summoned from the fusion pile (loc 12) by this same card-action handler.
		# With neither key set the act does exactly what it did before: hand pile 11, index from ctx["pile_i"].
		var _ploc: int = int(act.get("pile_loc", 11))
		# pile_i IS READ ONLY WHEN pile_card IS ABSENT (2026-12-10). The read used to be unconditional, so a pile_loc
		# cell that names its card threw `Invalid access to property or key 'pile_i'` before pile_card was consulted and
		# died with no CMENU and no CACT (probe_lane12b, three cells). Neither key at all is a cell that cannot address a
		# card: it is refused by name, because a guessed index would measure another card and come back green.
		var cpi: int = -1
		if act.has("pile_card"):
			cpi = CustomDuelOps.find_pile_index_by_id(eng, p, _ploc, int(act["pile_card"]))
		elif ctx.has("pile_i"):
			cpi = int(ctx["pile_i"])
		else:
			failures += 1
			print("  !! core_hand_action REFUSED: the act declares neither pile_card nor a pile_i context, so it cannot address a card in pile %d - a guessed index would measure another card" % _ploc)
			return
		var cidx: int = CustomDuelOps.pile_idx(eng, p, _ploc, cpi)
		# `turn_p` names the turn player the act runs in. Without it the act inherited whatever side the setup left as
		# turn player, so a cell that summons FOR player 1 ran the summon in player 0's turn - the response pass then
		# never offered the defender's Trap and the cell read "no window" for a reason that had nothing to do with a card.
		var _hact_tp: int = int(act.get("turn_p", eng.m.u8(0xa133f2) & 1)) & 1
		eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xf) | _hact_tp | (int(act.get("phase", 2)) << 1))
		var cmask: int = eng.f570450(p, cpi, cidx)
		print("  CMENU p=%d idx=%d id=%d lvl=%d skind=%d mask=0x%x normal=%s set=%s ss=%s" % [p, cidx, CustomDuelOps.raw_id(eng, cidx), (eng.f401a20(cidx) >> 25) & 0xf, eng.f541950(cidx), cmask, str((cmask & 1) != 0), str((cmask & 0x10) != 0), str((cmask & 0xc00) != 0)])
		# expect_mask_has / expect_mask_not on the HAND menu (same keys and counting as the zone menu below). The mask
		# bit 1 is Normal Summon, 0x10 Set, 0xc00 Special Summon; a cell about "can this card be summoned at all"
		# needs to assert the bit, because core_hand_action calls f53a400 directly and never reads this mask.
		for cb2 in act.get("expect_mask_has", []):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if (cmask & int(cb2)) == 0:
				failures += 1
				print("  !! CMENU mask 0x%x is missing bit 0x%x, expected it present" % [cmask, int(cb2)])
		for cb3 in act.get("expect_mask_not", []):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if (cmask & int(cb3)) != 0:
				failures += 1
				print("  !! CMENU mask 0x%x carries bit 0x%x, expected it absent" % [cmask, int(cb3)])
		if str(act.get("kind", "activate")) == "core_menu":
			# core_menu used to print the mask and fall through without checking a declared expect, which the run
			# reported as NO EXPECTATION REGISTERED (a guard, not a verdict). A menu cell's claim is read here.
			_check_expect(eng, sc)
			_sc_ok = true
			return
		if str(act.get("kind", "activate")) == "core_hand_action":
			eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (int(act.get("action", 0)) << 2))
			eng.m.set_u8(0xa1340f, (_ploc << 1) | (p & 1))
			eng.m.set_u8(0xa13410, cpi)
			eng.m.set_u16(0xa13404, cidx)
			eng.m.set_u8(0xa1340d, 0)
			var cret: int = eng.f53a400()
			print("  CACT action=%d ret=%d ui_pending=%s" % [int(act.get("action", 0)), cret, str(duel.ui_pending).substr(0, 160)])
			_idle(duel, 3000)
			# TICK AFTER (2026-12-10): a resolution queued with CustomDuelOps.after_queue is drained by exactly one
			# thing - CustomCardEffects.on_phase_tick -> _on_phase_tick_inner -> run_after_queue (custom_duel_ops.gd:314,
			# two call sites in the tree, custom_card_effects.gd:851 and joey_port_zh.gd:194). Idling frames cannot
			# reach it, which is why a card's queued optional prompt is still closed when this act returns no matter how
			# many idle budgets a lane retries. `tick_after` drives the phase advance the player makes next, so the
			# window opens inside the act boundary and a cell can answer it.
			if bool(act.get("tick_after", false)):
				var tap: int = int(act.get("tick_p", p))
				var taph: int = int(act.get("tick_phase", CustomDuelOps.PHASE_EP))
				print("  CACT TICK before phase=%d ui_pending=%s" % [taph, str(duel.ui_pending).substr(0, 160)])
				CustomCardEffects.on_phase_tick(eng, tap, taph)
				_idle(duel, 3000)
				print("  CACT TICK after  ui_pending=%s dialog_open=%s" % [str(duel.ui_pending).substr(0, 160), str(duel.dialog_open).substr(0, 160)])
				# The window that opens at the tick is the card's own optional trigger. Answer it here, inside the
				# boundary, from the same declared answers the rest of the act uses - otherwise the cell ends with the
				# prompt open and the harness answers it at cell end, which is the reading the corpus lane could not
				# get past.
				for _tk in 6:
					if duel.dialog_open.is_empty() and duel.list_open.is_empty() and duel.ui_pending.is_empty():
						break
					if _answer_open_picker(duel, eng, sc, act, "CACT TICK"):
						_idle(duel, 1500)
						continue
					var tdecl: Array = sc.get("answers", act.get("answers", []))
					var ta: int = int(act.get("answer", 1))
					if typeof(tdecl) == TYPE_ARRAY and not tdecl.is_empty():
						if _ans_used < tdecl.size():
							ta = int(tdecl[_ans_used])
						else:
							ta = int(tdecl[tdecl.size() - 1])
					_ans_used += 1
					print("  CACT TICK answer #%d -> %d" % [_tk + 1, ta])
					_answer(duel, ta)
					_idle(duel, 2500)
					print("  CACT TICK answered ui_pending=%s dialog_open=%s" % [str(duel.ui_pending).substr(0, 120), str(duel.dialog_open).substr(0, 120)])
			for bz in act.get("bytes", []):
				var bzp: int = int(bz.get("p", 0))
				var bzz: int = int(bz.get("z", 0))
				var bza: int = DuelMem.zone(bzp, bzz)
				print("  ZONEBYTES p%d z%d +6=0x%x +7=0x%x id=%d" % [bzp, bzz, eng.m.u8(bza + 6), eng.m.u8(bza + 7), eng.m.u16(bza) & 0xfff])
			# Core pick injection: answer the native Tribute question (answer lands in 0xa16178 like FUN_00540d80), then
			# point at each Tribute and click, re-entering f53a400 (state machine f56e6e0, step 0xa1340d) once per frame.
			if act.has("picks") or act.has("dlg_answer"):
				var answered := false
				var pi := 0
				var hold_left := 0
				for fr in int(act.get("post_frames", 300)):
					if not answered:
						duel.frame()
					if act.has("dlg_answer") and not answered and not duel.dialog_open.is_empty():
						print("   DIALOG ", str(duel.dialog_open).substr(0, 160))
						eng.m.set_u16(0xa16178, int(act["dlg_answer"]))
						_answer(duel, int(act["dlg_answer"]), "dlg_answer")
						eng.m.set_u16(0xa16178, int(act["dlg_answer"]))
						eng.m.set_u32(0xa13408, eng.m.u32(0xa13408) | 2)
						answered = true
						print("   answered st=%d a13408=%x a16178=%d custom=%s keys=%s" % [eng.m.u8(0xa1340d), eng.m.u32(0xa13408), eng.m.u16(0xa16178), str(duel.dialog_open.has("custom_yes") if duel.dialog_open != null else false), str(duel.dialog_open.keys() if duel.dialog_open != null else [])])
						# The prompt can come from the native chain (a set trap held by the defender), not from the
						# f53a400 state machine: after the answer let the queue run, and answer any follow-up prompt.
						_idle(duel, 4000)
						var extra := 0
						while extra < 3 and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
							print("   DIALOG2 ", str(duel.dialog_open).substr(0, 160))
							_answer(duel, int(act["dlg_answer"]), "dlg_answer")
							_idle(duel, 4000)
							extra += 1
						print("   post-answer st=%d %s" % [eng.m.u8(0xa1340d), _state(eng)])
					var picks: Array = act.get("picks", [])
					if answered and fr < 6:
						print("   pre fr=%d st=%d a114a8=%x a13408=%x" % [fr, eng.m.u8(0xa1340d), eng.m.u32(0xa114a8), eng.m.u32(0xa13408)])
					if answered and pi < picks.size():
						var pk: Dictionary = picks[pi]
						eng.m.set_u32(0xa161a4, int(pk.get("p", 0)))
						eng.m.set_u32(0xa161a8, int(pk.get("loc", 0)))
						eng.m.set_u32(0xa161ac, int(pk.get("z", 0)))
						_hover_flag(eng, true)
						_hover_card(eng, CustomDuelOps.zone_idx(eng, int(pk.get("p", 0)), int(pk.get("z", 0))))
						eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) | 0x201)
						var st0: int = eng.m.u8(0xa1340d)
						eng.f53a400()
						var st1: int = eng.m.u8(0xa1340d)
						print("   PICK %d fr=%d st %d -> %d a114a8=%x a13408=%x a13406=%x" % [pi, fr, st0, st1, eng.m.u32(0xa114a8), eng.m.u32(0xa13408), eng.m.u16(0xa13406)])
						eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~0x201)
						# A PICK IS CONSUMED ONLY WHEN THE STEP MOVED BECAUSE OF IT. State 6 detects a three-Tribute
						# requirement and moves to 0x60 (the THIRD Tribute) WITHOUT taking the click that got it there,
						# so advancing on any change spent the third pick on the pass-through and left the cell stalled at
						# 0x60 with two tributes paid and the third never named - which reads exactly like a rules wall.
						# Measured 2026-12-10 on 2500 (Obelisk), picks z0/z1/z2: `PICK 2 fr=2 st 6 -> 96` and then nothing.
						var pass_through: bool = (st0 == 6 and st1 == 0x60)
						if (st1 != st0 and not pass_through) or st1 == 0:
							pi += 1
							pk["_n"] = 1
					elif answered and pi >= picks.size():
						# A WINDOW THAT OPENS AFTER THE SUMMON IS ANSWERED HERE, inside the act boundary. The response
						# pass runs after the last pick, so a set Trap's window appears 20+ frames after the tribute
						# question, not on the frame the question is answered. Left open, it was answered at CELL END,
						# which is AFTER this act's _check_expect - so a cell asserting "no window opened" read green on
						# a tree where the window had opened and simply had not been answered yet. That is the exact
						# false green this act shape has to be able to fail on.
						if duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
							print("   DIALOG3 fr=%d %s -> %d" % [fr, str(duel.dialog_open).substr(0, 160), int(act.get("dlg_answer", 1))])
							_decl_consumed_dlg += 1
							_answer(duel, int(act.get("dlg_answer", 1)))
							_idle(duel, 4000)
						# Only re-enter the hand-action state machine while it is actually mid-action (step != 0).
						# A prompt issued by the native chain (a set trap held by the defender) leaves step 0, and
						# re-entering f53a400 there re-ran the hand slot with a stale index and dropped the NEXT
						# hand card into a monster zone (Brain Control 2522 at zone 1).
						if (eng.m.u32(0xa13408) & 2) != 0 and eng.m.u8(0xa1340d) != 0:
							eng.f53a400()
							print("   POST fr=%d st=%d a13408=%x" % [fr, eng.m.u8(0xa1340d), eng.m.u32(0xa13408)])
						else:
							duel.frame()
					if fr % 25 == 24:
						print("   f%d st=%d %s" % [fr, eng.m.u8(0xa1340d), _state(eng)])
			print("   AFTER ", _state(eng))
			print("   recorded cmds: ", eng.recorded.size())
			for c4 in eng.recorded.slice(0, 16): print("    cmd op=0x%x a=0x%x b=0x%x c=0x%x" % [c4[0], c4[1], c4[2], c4[3]])
			# ALWAYS check. This was gated on act.check_in_handler, so every cell without that key declared an expect,
			# returned here, and was recorded as "NO EXPECTATION REGISTERED" - the card got no verdict at all
			# (3248 Ojama Red, 3247 Blue cells 3-4). A declared expect that is never checked is now impossible here.
			_check_expect(eng, sc)  # in-handler assert, never LATE
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "set_phase":
		# A cell whose SUBJECT is the phase: write it and read it back. For a cell that merely needs a phase in order
		# to do something else, use the "set_phase" precondition key above and let the real act run instead.
		var sp_want: int = int(act.get("phase", 2)) & 7
		var sp_joey: bool = CustomDuelOps.is_joey(eng)
		var sp_reg: int = JoeyMem.TURN if sp_joey else 0xa133f2
		var sp_before: int = (eng.m.u8(sp_reg) >> 1) & 7
		eng.m.set_u8(sp_reg, (eng.m.u8(sp_reg) & ~0xe) | (sp_want << 1))
		var sp_got: int = (eng.m.u8(sp_reg) >> 1) & 7
		_validated = sp_got
		print("  SETPHASE engine=%s reg=0x%x before=%d asked=%d read_back=%d" % ["joey" if sp_joey else "core", sp_reg, sp_before, sp_want, sp_got])
		_asserted += 1
		_asserted_claim += 1
		_sc_checks += 1
		if sp_got != sp_want:
			failures += 1
			print("  !! SETPHASE the register reads %d after asking for %d" % [sp_got, sp_want])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "fmenu_zone":
		# Core: the menu a MONSTER zone offers, read the way the menu reads it, with the hover given as INPUT.
		# There is no synthesized pointer anywhere in this harness: set_frame_input (duel_base.gd:263-275) writes
		# 0xa161a4/a8/ac and ui_hover_object exactly as the attack path does, so this is the same register write a
		# player's hover produces. The phase is DECLARED (the register write fmenu uses, 0xa133f2 bits 1-3), because
		# the question is what the menu offers in a given phase, not how the phase was reached.
		#   {"kind":"fmenu_zone","p":0,"z":0,"phase":2,"hover":true,
		#    "expect_mask_has":[8],"expect_mask_not":[],"expect_f850":true}
		# f570cb0(index, p) (duel_port_m.gd:1111) is the monster-zone action mask; it takes the zone from the hover
		# register 0xa161ac. Bit 0x8 is the ignition bit and is set only when f570850(index, z, p) is non-zero
		# (:1130, inside the phase 2/4 branch that opens at :1119). The Battle branch (:1132-1140) returns 4 and
		# never consults it, which is why the control cell asserts the bit ABSENT at phase 3.
		var zp: int = int(act.get("p", p))
		var zz2: int = int(act.get("z", 0))
		# A cell may set the phase with the set_phase PRECONDITION instead of this key; when it does, that write wins
		# and this act only reads the phase back, so the two cannot disagree silently.
		var zphase: int = int(act.get("phase", int(act.get("set_phase", 2))))
		if not act.has("set_phase"):
			eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | ((zphase & 7) << 1))
		var zidx2: int = CustomDuelOps.zone_idx(eng, zp, zz2)
		if zidx2 == 0:
			print("  !! ZMENU p=%d z=%d holds no card: there is no zone menu to read, so this cell measured nothing" % [zp, zz2])
			failures += 1
			_sc_ok = true
			return
		if bool(act.get("hover", true)):
			# the hover, as input: one frame with the pointer on the zone and no button
			duel.set_frame_input(0, 0, {"p": zp, "loc": 0, "i": zz2, "card": eng.f541a90(zp, 0, zz2)}, -1)
			duel.frame()
		else:
			_hover_flag(eng, true)
			_hover_card(eng, zidx2)
			eng.m.set_u32(0xa161a4, zp & 1)
			eng.m.set_u32(0xa161a8, 0)
			eng.m.set_u32(0xa161ac, zz2)
		var zmask: int = eng.f570cb0(zidx2, zp)
		var zf850: int = eng.f570850(zidx2, zz2, zp)
		_validated = zmask
		print("  ZMENU p=%d z=%d phase=%d id=%d hover=%s flags=0x%x mask=0x%x bit8=%s f570850=%d" % [zp, zz2, zphase, CustomDuelOps.raw_id(eng, zidx2), str(eng.ui_hover_object), eng.m.u16(DuelMem.zone(zp & 1, zz2) + 6), zmask, str((zmask & 8) != 0), zf850])
		for zb2 in act.get("expect_mask_has", []):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if (zmask & int(zb2)) == 0:
				failures += 1
				print("  !! ZMENU mask 0x%x is missing bit 0x%x, expected it present" % [zmask, int(zb2)])
		for zb3 in act.get("expect_mask_not", []):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if (zmask & int(zb3)) != 0:
				failures += 1
				print("  !! ZMENU mask 0x%x carries bit 0x%x, expected it absent" % [zmask, int(zb3)])
		if act.has("expect_f850"):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if (zf850 != 0) != bool(act["expect_f850"]):
				failures += 1
				print("  !! ZMENU f570850=%d, expected %s" % [zf850, str(bool(act["expect_f850"]))])
		_check_expect(eng, sc)
		_sc_ok = true
		return

	if str(act.get("kind", "activate")) == "fmenu":
		# Core: field-card / fusion-deck menu masks for Fusion Gate (f5710d0, f570e50, f5712b0).
		eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | (int(act.get("phase", 2)) << 1))
		var fz: int = eng.m.u16(DuelMem.zone(p, 10)) & 0xfff
		print("  FMENU field-spell zone idx=%d raw=%d flags=0x%x f543fc0=0x%x mode=0x%x" % [fz, CustomDuelOps.raw_id(eng, fz), eng.m.u8(DuelMem.zone(p, 10) + 6), eng.f543fc0(), eng.m.u32(0xa114b4)])
		for lc in [10, 12]:
			eng.m.set_u32(0xa161a4, p)
			eng.m.set_u32(0xa161a8, lc)
			eng.m.set_u32(0xa161ac, 0 if lc == 10 else 0)
			var hi: int = eng._m_hover_index()
			var ee: int = eng.m.local(20)
			eng.m.clear(ee, 20)
			eng.m.set_u16(ee, eng.f401ad0(0x60b))
			var tt: int = eng.m.local(8)
			print("  FMENU dbg f56e660=%d f552e00=%d f563e50(fusion)=%d fusn=%d" % [eng.f56e660(0), eng.f552e00(ee), eng.f563e50(0, hi, tt), eng.m.u8(0xa11949)])
			eng.m.set_u16(0xa1340a, 0)
			var r13: int = eng.f5713b0()
			print("  FMENU f5713b0 loc=%d ret=%d a1340a=0x%x" % [lc, r13, eng.m.u16(0xa1340a)])
			print("  FMENU loc=%d hover=%d f5710d0(0)=0x%x f5710d0(1)=0x%x f5712b0=0x%x" % [lc, hi, eng.f5710d0(0, 0, hi), eng.f5710d0(1, 0, hi), eng.f5712b0()])
			# Queries for expect: "validated" = action mask offered on the Fusion deck pile (loc 12), "nsummon" = mask on the Gate itself (loc 10).
			if lc == 12:
				_validated = eng.f5710d0(0, 0, hi)
			else:
				_nsummon = eng.f5710d0(0, 0, hi)
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "dialog_text":
		# Composes one dialog message through the same function the duel dialog box uses (DuelDialogText.format), in the
		# language the cell pins with "lang", and asserts substrings of the result. It exists because a dialog sentence's
		# text lives in the data pack (common/db/dlg_<lang>.json) and the Arabic is produced at composition time by
		# ArabicDialogs, so running the composer is the only way to read what a player actually sees.
		var dgt: Variant = Assets.dialog_texts()
		var dgd := {"msg": int(act.get("msg", 2))}
		if act.has("tribs"):
			dgd["tribs"] = int(act["tribs"])
		var dgtxt: String = preload("res://scenes/duel/duel_dialog_text.gd").format(dgt if dgt != null else [], dgd, bool(act.get("keep_marks", false)))
		_ran_keys["expect_text"] = true
		print("  DIALOG_RAW :: %s" % str(preload("res://scenes/duel/duel_dialog_text.gd")._compose(dgt if dgt != null else [], dgd)))
		print("  DIALOG_TEXT lang=%s msg=%d tribs=%s marks=%s :: %s" % [Assets.lang, int(act.get("msg", 2)), str(act.get("tribs", "-")), str(bool(act.get("keep_marks", false))), dgtxt])
		for wt in (act.get("expect_text", sc.get("expect_text", [])) as Array):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if dgtxt.find(str(wt)) < 0:
				failures += 1
				print("  !! DIALOG_TEXT does not contain '%s'" % str(wt))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_menu":
		# Joey only: hand action bitmask for the hand card (f5a02a0) and its parts.
		var pi3: int = int(ctx["pile_i"])
		# loc may be written as "hand" (what the fixtures say) or as the pile number 11; int("hand") is 0, which is why
		# this branch printed no MENU line at all until 2026-12-09: pile_idx read pile 0, found nothing, and continued.
		var jloc: int = 11 if str(act.get("loc", 11)) == "hand" else int(act.get("loc", 11))
		for ep in [p, 1 - p]:
			var eidx2: int = CustomDuelOps.pile_idx(eng, ep, jloc, pi3)
			if eidx2 == 0:
				continue
			eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
			eng.recorded.clear()
			var a_menu: int = eng.f5a02a0(eidx2, ep, pi3)
			var a_norm: int = eng.f5aab90(ep, eidx2)
			var a_spec: int = eng.f5aae00(ep, eidx2)
			print("  MENU ep=%d idx=%d id=%d MODE=0x%x f5a02a0=0x%x f5aab90(normal/set)=0x%x f5aae00(special)=0x%x lvl=%d" % [ep, eidx2, CustomDuelOps.raw_id(eng, eidx2), eng.m.u8(JoeyMem.MODE), a_menu, a_norm, a_spec, eng.f4026c0(eidx2) & 0xffff])
			print("    custom: handles=%s can_normal(false)=%s can_normal(true)=%s can_ss(hand)=%s" % [str(CustomCardEffects.handles(CustomDuelOps.raw_id(eng, eidx2))), str(CustomCardEffects.can_normal_summon(eng, ep, CustomDuelOps.raw_id(eng, eidx2), false)), str(CustomCardEffects.can_normal_summon(eng, ep, CustomDuelOps.raw_id(eng, eidx2), true)), str(CustomCardEffects.can_special_summon(eng, ep, CustomDuelOps.raw_id(eng, eidx2), 11, pi3))])
			# expect_mask_has / expect_mask_not on f5aab90 (bit 1 Normal Summon, 0x10 Set), charged on the iteration
			# that actually holds the declared card: the loop runs the engine player and its mirror, and an assertion
			# charged twice would hide which side it measured.
			if CustomDuelOps.raw_id(eng, eidx2) == int(act.get("card", -1)):
				for jb2 in act.get("expect_mask_has", []):
					_asserted += 1
					_asserted_claim += 1
					_sc_checks += 1
					if (a_norm & int(jb2)) == 0:
						failures += 1
						print("  !! MENU f5aab90=0x%x is missing bit 0x%x, expected it present" % [a_norm, int(jb2)])
				for jb3 in act.get("expect_mask_not", []):
					_asserted += 1
					_asserted_claim += 1
					_sc_checks += 1
					if (a_norm & int(jb3)) != 0:
						failures += 1
						print("  !! MENU f5aab90=0x%x carries bit 0x%x, expected it absent" % [a_norm, int(jb3)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_zone_menu":
		# Joey only: S/T zone action mask (f5a08f0) for the card in zone z (5..9, 10 = field spell) of engine player ep.
		var epz: int = int(act.get("ep", 1 - p))
		var zz: int = int(act.get("z", 10))
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
		var zidx: int = eng.m.u32(JoeyMem.zone(epz, zz)) & 0xfff
		_validated = eng.f5a08f0(zidx, epz, zz - 5) if zidx != 0 else -1
		print("  JZMENU ep=%d z=%d idx=%d id=%d mask=0x%x flags=0x%x" % [epz, zz, zidx, CustomDuelOps.raw_id(eng, zidx), _validated, eng.m.u16(JoeyMem.zone(epz, zz) + 6)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_gate_drive":
		# Joey only: drive the native Fusion Gate effect resolver (f5916e0 -> f5921c0, a state machine) for the face-up Gate in zone z.
		var epg: int = int(act.get("ep", 1 - p))
		var zg: int = int(act.get("z", 10))
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
		var gidx: int = eng.m.u32(JoeyMem.zone(epg, zg)) & 0xfff
		var eg: int = eng.m.local(20)
		eng.m.clear(eg, 20)
		eng.m.set_u16(eg, gidx)
		eng.m.set_u16(eg + 2, (epg & 1) | ((zg & 31) << 1) | 0x1000)
		eng.m.set_u16(eg + 4, eng._zi_identity(epg, zg) * 32)
		eng.m.set_u8(0xa55c8a, 0x80)  # resolver state byte (f5921c0 dispatch): 0x80 = start
		for itg in int(act.get("iters", 8)):
			var rg: int = eng.f5916e0(eg, 0)
			_idle(duel, 500)
			print("  JGATE it=%d ret=%d st=0x%x ui=%s | %s" % [itg, rg, eng.m.u32(0xa55d3c), str(duel.ui_pending).substr(0, 100), _state(eng)])
			if rg == 0: break
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_hand_action":
		# Joey only: run the hand action handler f59df40 (summon/set/special) like the UI would after the menu pick.
		for zf4 in act.get("zflag", []):
			# test-only: preset a zone flag on ENGINE player zf4.p (e.g. an Ojama Knight lock mask) before the hand action
			CustomDuelOps.zflags(eng, _rp(eng, int(zf4["p"]), "zflag"), int(zf4["z"]))[str(zf4["key"])] = zf4["value"]
		var pi4: int = int(ctx["pile_i"])
		var ep4: int = int(act.get("ep", p))
		var eidx4: int = CustomDuelOps.pile_idx(eng, ep4, 11, pi4)
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (2 << 1))
		if act.has("turn_ep"):
			# Normal Summon needs the acting engine player to be the turn player.
			eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~1) | (int(act["turn_ep"]) & 1))
		eng.m.set_u16(0xa57802, eidx4)
		eng.m.set_u8(0xa5780c, pi4)
		eng.m.set_u8(0xa5780b, (11 << 1) | (ep4 & 1))
		eng.m.set_u16(0xa57804, (eng.m.u16(0xa57804) & 0xff87) | (int(act.get("kind_code", 10)) << 3))
		if act.has("kind_loc"):
			eng.m.set_u16(0xa5780a, (int(act["kind_loc"]) << 9) | (eng.m.u16(0xa5780a) & 0x1ff))
		eng.m.set_u8(0xa57809, 0)
		if bool(act.get("cpu", false)):
			eng.m.set_u8(JoeyMem.MODE, eng.m.u8(JoeyMem.MODE) | 0x6)
		eng.recorded.clear()
		print("  HANDACT ep=%d idx=%d id=%d lvl=%d kind_code=%d" % [ep4, eidx4, CustomDuelOps.raw_id(eng, eidx4), eng.f4026c0(eidx4) & 0xffff, int(act.get("kind_code", 10))])
		for it in 8:
			var rr4: int = eng.f59df40(int(act.get("face", 1)), int(act.get("set", 1)), 0)
			print("   iter %d ret=%d state=%d ui_pending=%s a558b4=%d" % [it, rr4, eng.m.u8(0xa57809), str(duel.ui_pending).substr(0, 120), eng.m.u16(0xa558b4)])
			if rr4 != 0: break
		print("   IMMEDIATE ", _state(eng))
		if act.get("steps") is Array and not (act.get("steps") as Array).is_empty():
			for st in 40:
				_idle(duel, 1)
				duel.frame()
				print("   STEP %d dlg=%s cmds=%d " % [st, str(duel.dialog_open).substr(0, 60) if not duel.dialog_open.is_empty() else "-", eng.recorded.size()], _state(eng))
		if bool(act.get("probe", false)):
			print("   PROBE turn_p=%d f56b440=%d f570a10=%d f567a00=%d f570a70=%d f5aab90=0x%x f402690=%d" % [CustomDuelOps.turn_player(eng), eng.f56b440(CustomDuelOps.raw_id(eng, eidx4) if false else (eidx4 & 0xffff), 0xffffffff), eng.f570a10(ep4, eidx4 & 0xffff), eng.f567a00(eidx4), eng.f570a70(ep4), eng.f5aab90(ep4, eidx4), eng.f402690(eidx4)])
		var menu6: int = eng.f5a02a0(eidx4, ep4, pi4)
		print("   menu_before=0x%x" % menu6)
		_idle(duel, 4000)
		if eng.has_method("_ju_god_ns_active"):
			print("   GATE god_ns=%s a57802=%d a57804=0x%x id_of=%d" % [str(eng._ju_god_ns_active()), eng.m.u16(0xa57802), eng.m.u32(0xa57804), eng.cards.id_of(eng.m.u16(0xa57802) & 0xfff) & 0xffff])
		for _k6 in 60:
			duel.frame()
			if act.has("answer") and duel.get("dialog_open") != null and not duel.dialog_open.is_empty() and not duel.dialog_open.get("closing", false):
				print("   DIALOG ", str(duel.dialog_open).substr(0, 300), " -> answer ", int(act["answer"]))
				_answer(duel, int(act["answer"]))
				_idle(duel, 4000)
		for _k6b in 200:
			duel.frame()
			if act.has("answer") and duel.get("dialog_open") != null and not duel.dialog_open.is_empty() and not duel.dialog_open.get("closing", false):
				print("   DIALOG2 ", str(duel.dialog_open).substr(0, 300), " -> answer ", int(act["answer"]))
				_answer(duel, int(act["answer"]))
				_idle(duel, 4000)
		# dlg_answer: answer native Yes/No dialogs the way a player would (1 = Yes), then let the queue run again.
		if act.has("dlg_answer"):
			for _dk in 4:
				if duel.get("dialog_open") == null or duel.dialog_open.is_empty():
					break
				print("   DIALOG ", str(duel.dialog_open).substr(0, 200), " -> answer ", int(act["dlg_answer"]))
				_answer(duel, int(act["dlg_answer"]), "dlg_answer")
				print("   ANS_SLOT written a558b4=%d" % eng.m.u16(0xa558b4))
				_idle(duel, 4000)
				print("   ANS_SLOT after_run a558b4=%d" % eng.m.u16(0xa558b4))
				for _k7 in 60: duel.frame()
				print("   ANS_SLOT after_frames a558b4=%d" % eng.m.u16(0xa558b4))
		if bool(act.get("answer_all", false)):
			for _qa in 400:
				_idle(duel, 1)
				duel.frame()
				if duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
					print("   DIALOG ", str(duel.dialog_open).substr(0, 80))
					_credit_declared("dlg_ans")
					duel.answer_dialog(int(act.get("dlg_ans", 1)))
			print("   ANSWERED ", _state(eng))
		print("   AFTER ", _state(eng))
		if bool(act.get("zflags", false)):
			for zp in 2:
				for zz in 5:
					if CustomDuelOps.zone_idx(eng, zp, zz) != 0:
						print("   ZFLAGS p%d z%d id=%d %s" % [zp, zz, CustomDuelOps.zone_id(eng, zp, zz), str(CustomDuelOps.zflags(eng, zp, zz))])
		print("   recorded cmds: ", eng.recorded.size())
		for c4 in eng.recorded.slice(0, 8): print("    cmd op=0x%x a=0x%x b=0x%x c=0x%x" % [c4[0], c4[1], c4[2], c4[3]])
		print("   unported: ", eng.unported_calls)
		_check_expect(eng, sc)
		var tm: int = int(act.get("then_menu_card", 0))
		if tm != 0:
			for ep5 in [0, 1]:
				for pj in CustomDuelOps.pile_count(eng, ep5, 11):
					var ei5: int = CustomDuelOps.pile_idx(eng, ep5, 11, pj)
					if ei5 != 0 and CustomDuelOps.raw_id(eng, ei5) == tm:
						print("   THEN_MENU ep=%d id=%d f5a02a0=0x%x normal/set=0x%x special=0x%x normal_locked=%s special_locked=%s" % [ep5, tm, eng.f5a02a0(ei5, ep5, pj), eng.f5aab90(ep5, ei5), eng.f5aae00(ep5, ei5), str(CustomCardEffects.normal_locked(eng, ep5)), str(CustomCardEffects.special_locked(eng, ep5))])
						break
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "p_jst":
		# Joey, PLAYER ROUTE: the same board as jst, with the Set coming from the INPUT instead of from a pile write.
		# jst (duel_harness.gd:2488) calls CustomDuelOps.set_st_from_pile, which moves hand -> S/T zone through the
		# engine's own placement primitive with no menu action, no action cost and no turn; a cell that goes green
		# beside it has proved the zone, not the route a player takes to put a card there.
		# p_jst writes none of 0xa57802 / 0xa5780b / 0xa5780c / 0xa5780e and never writes bits 3-6 of 0xa57804:
		# it turns on JoeyPortZJ's own human-input layer (ui_enabled, ui_set_cursor, ui_press through the adapter's
		# set_frame_input), puts the cursor on the hand card and presses, and lets the engine's own hand menu
		# (f5b8910 over the 0x5dd980 action table) offer and take the action. The Set is READ BACK from the engine
		# (the card's S/T zone and its face-up flag), never assumed. jst stays beside it as the negative control.
		if not CustomDuelOps.is_joey(eng):
			print("  !! NOT MEASURABLE ON THIS ENGINE: p_jst drives the Joey hand menu and has no Core arm")
			not_measurable += 1
			guard_failures += 1
			failures += 1
			_sc_ok = true
			return
		var pjn: int = p
		var pjid: int = _id(act["card"])
		var pjslot: int = -1
		var pjhn: int = CustomDuelOps.pile_count(eng, pjn, 11)
		for pji in pjhn:
			var pjx: int = CustomDuelOps.pile_idx(eng, pjn, 11, pji)
			if pjx != 0 and CustomDuelOps.raw_id(eng, pjx) == pjid:
				pjslot = pji
				break
		if pjslot < 0:
			for pjd in 2:
				var pjids: Array = []
				for pjq in CustomDuelOps.pile_count(eng, pjd, 11):
					pjids.append(CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, pjd, 11, pjq)))
				print("  PJST debug engine p%d hand=%s" % [pjd, str(pjids)])
			print("  !! p_jst card %d is not in engine p%d's hand, so there is nothing to press" % [pjid, pjn])
			guard_failures += 1
			failures += 1
			_sc_ok = true
			return
		eng.ui_enabled = true
		eng.m.set_u8(JoeyMem.MODE, (eng.m.u8(JoeyMem.MODE) & ~1) | pjn)
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(act.get("phase", 2)) << 1))
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~1) | pjn)
		# 4 is the code the engine offers for a hand S/T under mask bit 0x10 (f5a02a0 actions |= 16, table 0x5dd980):
		# 11 is "place in defence" for a MONSTER. The fixture declares the code it expects the engine to offer.
		var pjwant: int = int(act.get("action", 4))
		# set_frame_input takes the SCENARIO player and the adapter flips it; `p` here is already the engine index.
		var pjhover: Dictionary = {"p": 1 - p, "loc": 11, "i": pjslot}
		var pjseen: Array = []
		var pjset: int = -1
		var pjlast: String = ""
		print("  PJST entry id=%d engine_p=%d hand_slot=%d hand_n=%d want_action=%d menu=0x%x action=%d turn=0x%x | %s" % [pjid, pjn, pjslot, pjhn, pjwant, eng.m.u16(0xa57806), (eng.m.u16(0xa57804) >> 3) & 15, eng.m.u8(JoeyMem.TURN), _state(eng).substr(0, 160)])
		for pjf in int(act.get("frames", 240)):
			var pjmask: int = 0
			var pjav: int = eng.m.u16(0xa57806)
			if pjav == 0:
				pjmask = 0x201
			else:
				var pja: int = (eng.m.u16(0xa57804) >> 3) & 15
				if pja == pjwant:
					pjmask = 0x200
				else:
					pjmask = 0x400
			duel.set_frame_input(pjmask, 0, pjhover, -1)
			duel.frame()
			if duel.get("dialog_open") != null and not duel.dialog_open.is_empty() and not duel.dialog_open.get("closing", false):
				var pjans: Variant = act.get("answer", null)
				print("  PJST f%d dialog: %s -> answer %s" % [pjf, str(duel.dialog_open).substr(0, 140), str(pjans)])
				if pjans == null:
					_pump_gap(sc, "p_jst opened a dialog the fixture did not declare (add answer to the act); answered 1")
					pjans = 1
				_answer(duel, int(pjans))
			var pja2: int = (eng.m.u16(0xa57804) >> 3) & 15
			if not pjseen.has(pja2):
				pjseen.append(pja2)
			var pjnow: String = "menu=0x%x action=%d hand_n=%d" % [eng.m.u16(0xa57806), pja2, CustomDuelOps.pile_count(eng, pjn, 11)]
			if pjnow != pjlast:
				pjlast = pjnow
				print("  PJST f%d press=0x%x %s | %s" % [pjf, pjmask, pjnow, _state(eng).substr(0, 140)])
			if pjset < 0:
				for pjz in range(5, 10):
					if CustomDuelOps.zone_id(eng, pjn, pjz) == pjid:
						pjset = pjz
						print("  PJST f%d SET BY INPUT zone=%d face_up=%s press=0x%x" % [pjf, pjz, str(CustomDuelOps.is_face_up(eng, pjn, pjz)), pjmask])
						break
			if pjset >= 0 and pjf > 4:
				break
		for pjk in int(act.get("settle", 120)):
			duel.set_frame_input(0, 0, {}, -1)
			duel.frame()
		print("  PJST result zone=%d face_up=%s hand_n=%d actions_seen=%s | %s" % [pjset, str(CustomDuelOps.is_face_up(eng, pjn, pjset)) if pjset >= 0 else "-", CustomDuelOps.pile_count(eng, pjn, 11), str(pjseen), _state(eng).substr(0, 220)])
		if pjset < 0:
			print("  !! p_jst: the engine never accepted a Set from the press (card %d still in hand after %d frames, actions offered %s)" % [pjid, int(act.get("frames", 240)), str(pjseen)])
			guard_failures += 1
			failures += 1
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_sweep":
		var ep5: int = p
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (2 << 1))
		for cid5 in range(int(act.get("lo", 2500)), int(act.get("hi", 3143))):
			var ix5: int = eng.cards.index_of(cid5)
			if ix5 <= 0 or not CustomCardEffects.handles(cid5):
				continue
			if (eng.f4025d0(ix5) & 0xffff) > 20:
				continue
			var cn: bool = CustomCardEffects.can_normal_summon(eng, ep5, cid5, false)
			var cs: bool = CustomCardEffects.can_normal_summon(eng, ep5, cid5, true)
			var css: bool = CustomCardEffects.can_special_summon(eng, ep5, cid5, 11, 0)
			var a_n: int = eng.f5aab90(ep5, ix5)
			var a_s: int = eng.f5aae00(ep5, ix5)
			var a_m: int = eng.f5a02a0(ix5, ep5, 0)
			var lvl5: int = eng.f4026c0(ix5) & 0xffff
			var verdict := ""
			if a_s & 0xc00:
				verdict = "SS_OFFERED" + (" TRIBUTE_PROMPT_UNPATCHED(lvl>=5)" if lvl5 >= 5 else "")
			print("SWEEP %d lvl=%d can_normal=%s can_set=%s can_ss=%s f5aab90=0x%x f5aae00=0x%x menu=0x%x %s" % [cid5, lvl5, str(cn), str(cs), str(css), a_n, a_s, a_m, verdict])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_evolve":
		var fz: int = int(act.get("z", 0))
		var fid: int = int(act["from"]); var tid: int = int(act["to"])
		var tp: int = p  # engine index of the owner
		var dump := func(tag: String) -> void:
			var za: int = CustomDuelOps.zone_addr(eng, tp, fz)
			print("  [%s] zone%d entry=0x%x id=%d flags=0x%x faceup=%s atk_pos=%s gy=%s" % [tag, fz, eng.m.u32(za), CustomDuelOps.zone_id(eng, tp, fz), eng.m.u8(za + 6), str(CustomDuelOps.is_face_up(eng, tp, fz)), str(CustomDuelOps.is_atk_pos(eng, tp, fz)), str(_gy_ids(eng, tp))])
			var zs := []
			for zz in 5:
				var zaa: int = CustomDuelOps.zone_addr(eng, tp, zz)
				zs.append("z%d:id=%d,fl=0x%x" % [zz, CustomDuelOps.zone_id(eng, tp, zz), eng.m.u8(zaa + 6)])
			print("      zones: ", " ".join(zs))
			var ek := []
			for e in eng.events: ek.append(str(e.get("kind", e)))
			var dk := []
			for e in duel.events: dk.append(str(e.get("kind", e)))
			print("      eng.events(%d)=%s | adapter.events(%d)=%s | eng.recorded=%d" % [eng.events.size(), str(ek), duel.events.size(), str(dk), eng.recorded.size()])
		print("  same_obj(duel,eng)=", duel == eng)
		dump.call("start")
		eng.events.clear(); duel.events.clear(); eng.recorded.clear()
		var sk: int = int(act.get("mode", 0))
		if sk == 0:
			# step by step like _evolve_optional
			CustomDuelOps.send_zone_to_gy(eng, tp, fz)
			dump.call("after_send_zone_to_gy")
			var si: int = CustomDuelOps.find_pile_index_by_id(eng, tp, CustomDuelOps.LOC_DECK, tid)
			var sl: int = CustomDuelOps.LOC_DECK
			if si < 0:
				si = CustomDuelOps.find_pile_index_by_id(eng, tp, CustomDuelOps.LOC_HAND, tid); sl = CustomDuelOps.LOC_HAND
			print("  src loc=%d idx=%d" % [sl, si])
			var zr: int = CustomDuelOps.special_summon_from_pile(eng, tp, sl, si, tp, true, false)
			print("  special_summon_from_pile -> zone ", zr)
			dump.call("after_special_summon")
		if sk == 1:
			CustomEffectsMonsters1._evolve_optional(eng, tp, fz, fid, tid)
			dump.call("after__evolve_optional")
		_idle(duel, 4000)
		dump.call("after_idle")
		for _k7 in 30: duel.frame()
		dump.call("after_30_frames")
		_idle(duel, 4000)
		for _k8 in 120: duel.frame()
		_idle(duel, 4000)
		dump.call("after_150_frames_more_idle")
		print("   STATE ", _state(eng))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "dna_ui":
		eng.f5bcfa0(int(act.get("p", 0)), 0x479)
		for _k in 20:
			_idle(duel, 200)
			duel.frame()
		print("  DNA dialog_open=", str(duel.dialog_open).substr(0, 300))
		if duel.dialog_open.is_empty():
			print("  DNA: engine did not open the dialog headless; using synthetic dialog_open type=4")
			duel.dialog_open = {"type": 4, "icon_arg": 0}
		var gs := GDScript.new()
		gs.source_code = "extends Node\nvar duel\nvar answers := []\nvar _pointer_pos := Vector2.ZERO\nfunc _answer_dialog(v: int) -> void:\n\tanswers.append(v)\n\tduel.dialog_close(v)\nfunc _refresh_cursor(_a = false) -> void:\n\tpass\n"
		gs.reload()
		var stub := Node.new()
		stub.set_script(gs)
		stub.duel = duel
		get_tree().root.add_child(stub)
		var win = load("res://scenes/duel/duel_dialog_window.gd").new()
		get_tree().root.add_child(win)
		win.setup(stub, duel, "joey", "DNA Surgery: choose a Type")
		print("  DNA step1: type=", win.type, " _icons null=", win._icons == null, " items=", win._items.size(), " atlas=", (win._items[0].get("atlas") != null) if win._items.size() > 0 else "n/a")
		if win._items.size() >= 20:
			print("  DNA item0 rect=", win._items[0]["rect"], " item19 rect=", win._items[19]["rect"], " item5 rect=", win._items[5]["rect"], " pos=", win.position)
		for _k in 40:
			win._process(1.0 / 60.0)
		print("  DNA after open: _t=", win._t, " feedback=", win._feedback, " has_active_root_dialog=", Game.has_active_root_dialog())
		for mode in ["plain", "touch"]:
			if win._items.size() < 6: break
			if act.has("only_mode") and str(act["only_mode"]) != mode: continue
			var c: Vector2 = win._items[5]["rect"].get_center() + win.position
			for pr in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = pr
				ev.position = c
				ev.global_position = c
				if mode == "touch":
					ev.set_meta("platform_touch", true)
				win._input(ev)
				win._process(1.0 / 60.0)
			print("  DNA ", mode, " click item5: icons.complete=", win._icons.complete if win._icons != null else "n/a", " icons.answer=", win._icons.answer if win._icons != null else "n/a", " stub.answers=", stub.answers, " a558b4=", eng.m.u16(0xa558b4), " a57822=", eng.m.u16(0xa57822), " dialog_open=", str(duel.dialog_open).substr(0, 80))
		for _k in 40:
			win._process(1.0 / 60.0)
			_idle(duel, 200)
			duel.frame()
		print("  DNA end: answers=", stub.answers, " a558b4=", eng.m.u16(0xa558b4), " a57822=", eng.m.u16(0xa57822), " dialog_open=", str(duel.dialog_open).substr(0, 80))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_resolve":
		# Joey only. Runs the effect-table resolve handler (f59de30 -> table 0x5ed0a8 slot +0x10) for the card at hand.
		for gz in act.get("gy_zones", []):
			CustomDuelOps.send_zone_to_gy(eng, p, int(gz))
			_idle(duel, 2000)
		var pi2: int = int(ctx["pile_i"])
		var eidx: int = CustomDuelOps.pile_idx(eng, p, 11, pi2)
		var at: int = eng.m.local(20)
		eng.m.set_u16(at, eidx)
		eng.m.set_u16(at + 2, (p & 1) | (11 << 1) | (pi2 << 6))
		eng.m.set_u16(at + 4, 0)
		print("effect idx=", eidx, " effect_id=0x%x" % (eng.effect_card_id(eidx) & 0xffff), " row=", eng.f59dbe0(eidx))
		if act.get("human", false):
			eng.m.set_u8(JoeyMem.MODE, eng.m.u8(JoeyMem.MODE) | (1 << (1 + p)))
		if act.get("clear_a54e5c", false):
			eng.m.set_u32(0xa54e5c, eng.m.u32(0xa54e5c) & ~6)
		print("MODE byte=0x%x human_bit_for_p=%d" % [eng.m.u8(JoeyMem.MODE), (eng.m.u8(JoeyMem.MODE) >> (1 + p)) & 1])
		print("BEFORE ", _state(eng))
		eng.recorded.clear()
		for it in int(act.get("iters", 12)):
			if act.has("force_a558b4"): eng.m.set_u16(0xa558b4, int(act["force_a558b4"]))
			var rr: int = eng.f59de30(at, 0)
			print("  iter %d ret=%d step=%d/%d list=0x%x n=%d choice=%d" % [it, rr, eng.m.u8(0xa55c8c), eng.m.u8(0xa55c8d), eng.m.u16(0xa582a0), eng.m.u16(0xa585a4), eng.m.u16(0xa582a2)])
			print("     f40cae0=%d list_hdr=0x%x mode=0x%x a55044=0x%x a5504c=0x%x a558b4=0x%x a54e5c=0x%x" % [eng.f40cae0(), eng.m.u16(0xa582a0), eng.m.u8(JoeyMem.MODE), eng.m.u32(0xa55044), eng.m.u32(0xa5504c), eng.m.u16(0xa558b4), eng.m.u32(0xa54e5c)])
			if rr != 0: break
			if eng.m.u16(0xa582a0) != 0 and act.get("pick_mark", false):
				eng.m.set_u16(0xa585a4, 1)
				eng.m.set_u16(0xa584a4, 0x0100)
				print("     a55c8f=%d" % eng.m.u8(0xa55c8f))
			if act.has("set_target"):
				eng.m.set_u32(0xa55044, int(act["set_target"][0]))
				eng.m.set_u32(0xa5504c, int(act["set_target"][1]))
			if eng.m.u16(0xa582a0) != 0 and act.has("choice"):
				eng.m.set_u16(0xa582a2, int(act["choice"]))
			if not act.get("no_idle", false): _idle(duel, 2000)
		if act.get("no_idle", false):
			for c in eng.recorded.slice(0, 40): print("  cmd op=0x%x a=0x%x b=0x%x c=0x%x" % [c[0], c[1], c[2], c[3]])
			var st0: int = eng.recorded.size()
			for _f in 300: duel.frame()
			print("  after 300 frames, cmds recorded: ", eng.recorded.size() - st0)
		for c in eng.recorded.slice(0, 40): print("  cmd op=0x%x a=0x%x b=0x%x c=0x%x" % [c[0], c[1], c[2], c[3]])
		if act.get("dump_row", false):
			var rw: int = eng.f59dbe0(eidx)
			for k in 8:
				var ad: int = eng.m.u32(0x5ed0a8 + rw * 24 + k * 4)
				print("  ROW%d u32[%d] @0x%x = 0x%x ported=%s" % [rw, k, 0x5ed0a8 + rw * 24 + k * 4, ad, str(eng.has_method(StringName("f%06x" % ad))) if ad > 0x400000 else "-"])
			for sl in act.get("call_slots", []):
				var ad2: int = eng.m.u32(0x5ed0a8 + eng.f59dbe0(eidx) * 24 + int(sl) * 4)
				eng.recorded.clear()
				var r2: int = eng._jy_effect(ad2, [at, (0 << 8) | (p ^ 1)])
				print("  CALL slot+%d addr=0x%x ret=%d a55044=0x%x a5504c=0x%x cmds=%d" % [int(sl), ad2, r2, eng.m.u32(0xa55044), eng.m.u32(0xa5504c), eng.recorded.size()])
				for c in eng.recorded.slice(0, 10): print("    cmd op=0x%x a=0x%x b=0x%x c=0x%x" % [c[0], c[1], c[2], c[3]])
			print("AFTER2 ", _state(eng))
		print("AFTER  ", _state(eng))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "attr_list":
		for k in CustomDuelOps.pile_count(eng, p, 11):
			var ix: int = CustomDuelOps.pile_idx(eng, p, 11, k)
			print("  hand[%d] id=%d attr=%d level=%d" % [k, CustomDuelOps.raw_id(eng, ix), CustomDuelOps.monster_attr(eng, ix), CustomDuelOps.monster_level(eng, ix)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "can_normal":
		print("can_normal_summon(%d)=%s tribute_req=%d level_f=%s" % [cid, str(CustomCardEffects.can_normal_summon(eng, p, cid, false)), CustomCardEffects.normal_tribute_requirement(cid), "n/a"])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "scan_u32":
		if act.has("dump_from"):
			var da: int = int(act["dump_from"])
			var line := ""
			for q in int(act.get("dump_n", 40)):
				line += "%x " % eng.m.u32(da + q * 4)
				if q % 8 == 7:
					print("  @0x%x: %s" % [da + (q - 7) * 4, line]); line = ""
			_check_expect(eng, sc)
			_sc_ok = true
			return
		var want: int = int(act["value"])
		var hits := []
		var a: int = JoeyMem.BASE
		while a < JoeyMem.END - 4:
			if eng.m.u32(a) == want: hits.append("0x%x" % a)
			a += 4
		print("scan hits for 0x%x: %s" % [want, str(hits.slice(0, 20))])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_endphase_link":
		# Joey only. Puts a type-3 link (ref = linker card index) on the zone of act.target_card, then runs the
		# end phase step 6 of f5a5120 for engine player p. Logs f5b9170 commands and the zone memory before/after.
		var jp0: int = p
		var tz := -1
		var tc: int = _id(act["target_card"])
		for zz in 5:
			if CustomDuelOps.zone_id(eng, jp0, zz) == tc: tz = zz
		var lz := -1
		for zz in 5:
			if CustomDuelOps.zone_id(eng, jp0, zz) == cid: lz = zz
		print("linker zone=", lz, " target zone=", tz)
		var lidx: int = CustomDuelOps.zone_idx(eng, jp0, lz)
		var off: int = jp0 * JoeyMem.PLAYER_SIZE + tz * JoeyMem.ZONE_SIZE
		var n: int = eng.m.u16(0xa55d7e + off)
		eng.m.set_u16(0xa55d80 + off + n * 2, lidx)
		eng.m.set_u8(0xa55dc0 + off + n * 2, 3)
		eng.m.set_u16(0xa55d7e + off, n + 1)
		print("link added: count=", n + 1, " ref=idx ", lidx, " effect_id(ref)=0x%x" % (eng.effect_card_id(lidx) & 0xffff))
		var dump := func(tag: String) -> void:
			print(tag, " ", _state(eng))
			print("   zone mem t=%d: %s" % [tz, str(eng.m.slice(JoeyMem.zone(jp0, tz), JoeyMem.ZONE_SIZE) if eng.m.has_method("slice") else eng.m.u32(JoeyMem.zone(jp0, tz)))])
		dump.call("BEFORE")
		eng.recorded.clear()
		eng.m.set_u16(JoeyMem.TURN, (eng.m.u16(JoeyMem.TURN) & 0xfffe) | jp0)
		eng.m.set_u16(0xa577fe, 6 << 8)
		var r: int = eng.f5a5120()
		print("f5a5120 ret=", r, " phase now=", eng.m.u16(0xa577fe) >> 8)
		for c in eng.recorded: print("  cmd op=0x%x a=0x%x b=0x%x c=0x%x" % [c[0], c[1], c[2], c[3]])
		_idle(duel, 4000)
		dump.call("AFTER")
		print("linker still on field: ", CustomDuelOps.zone_id(eng, jp0, lz), " target zone id: ", CustomDuelOps.zone_id(eng, jp0, tz))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "m2_phase":
		if str(act.get("which", "ep")) == "ep":
			CustomEffectsMonsters2.on_end_phase(eng, p)
		else:
			CustomEffectsMonsters2.on_standby_tick(eng, p)
		_idle(duel, 4000)
		for _k in 100: duel.frame()
		print("  M2PHASE state: ", _state(eng))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "summon_source_probe":
		# READER ONLY for CustomDuelOps.summon_source: prints the tri-state for one zone so "unknown" is visible
		# instead of collapsing into "none". It mutates nothing - no state key written, no zone touched, no
		# resolution driven - so a cell that declares it is reading the board the fixture (or a previous step) built.
		#   {"kind":"summon_source_probe","p":0,"z":1,"expect_state":"none","expect_cid":0}
		# The three states are printed by name, never as "an id or nothing": that is the whole point of the helper.
		var ss_p: int = int(act.get("p", p))
		var ss_z: int = int(act.get("z", 0))
		var ss: Dictionary = CustomDuelOps.summon_source(eng, ss_p, ss_z)
		var ss_state: String = str(ss.get("state", ""))
		var ss_cid: int = int(ss.get("cid", 0))
		_validated = 0  # a String has no place in this int register; the state is printed and asserted below
		print("  SUMMON_SOURCE p=%d z=%d state=%s cid=%d zone_id=%d" % [ss_p, ss_z, ss_state, ss_cid, CustomDuelOps.zone_id(eng, ss_p, ss_z)])
		if act.has("expect_state"):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if ss_state != str(act["expect_state"]):
				failures += 1
				print("  !! SUMMON_SOURCE state=%s, expected %s" % [ss_state, str(act["expect_state"])])
		if act.has("expect_cid"):
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			if ss_cid != int(act["expect_cid"]):
				failures += 1
				print("  !! SUMMON_SOURCE cid=%d, expected %d" % [ss_cid, int(act["expect_cid"])])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "ctx_probe":
		var stt: Dictionary = CustomDuelOps.state(eng)
		CustomDuelOps.state(eng).erase("last_destroyed_id")
		var rd: bool = CustomDuelOps.destroy_zone(eng, int(act.get("tp", 0)), int(act.get("tz", 0)), bool(act.get("by_battle", true)))
		print("  CTX destroyed=%s last_id=%s last_p=%s last_battle=%s" % [str(rd), str(stt.get("last_destroyed_id", "unset")), str(stt.get("last_destroyed_p", "unset")), str(stt.get("last_destroyed_battle", "unset"))])
		_idle(duel, 4000)
		print("  CTX after idle last_id=%s last_p=%s last_battle=%s | %s" % [str(stt.get("last_destroyed_id", "unset")), str(stt.get("last_destroyed_p", "unset")), str(stt.get("last_destroyed_battle", "unset")), _state(eng)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "card_event":
		# Dispara el gancho que el motor llama para un suceso de carta, sin motor de duelo real:
		#   event "flip" / "flip_summon" / "summon" -> on_summon_or_flip (los dos modulos)
		#   event "tribute"                         -> on_summon_or_flip con kind tribute (Precious Cards)
		#   event "sent_gy"                         -> on_sent_to_gy (from_loc + opp_effect)
		#   event "spell"                           -> resolve_chain_link de una Magia
		var ev: String = str(act.get("event", "flip"))
		var ez: int = int(act.get("z", 0))
		match ev:
			"spell":
				print("  EVENT spell resolve=", CustomCardEffects.resolve_chain_link(eng, p, cid, loc, ez, {}))
			"sent_gy":
				# loc dice donde esta la carta (la pila que resuelve el despacho), from_loc de donde se envio.
				var floc: int = int(LOC.get(str(act.get("from_loc", "hand")), 11))
				CustomEffectsMonsters2.on_sent_to_gy(eng, p, cid, floc, bool(act.get("opp_effect", true)))
			_:
				CustomEffectsMonsters1.on_summon_or_flip(eng, p, ez, cid, ev)
				CustomEffectsMonsters2.on_summon_or_flip(eng, p, ez, cid, ev)
		_idle(duel, 4000)
		print("  EVENT ", ev, " -> ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "ritual_census":
		# A CENSUS, not a cell: it reads and prints, it asserts nothing, and it prints how many ids it walked so a
		# partial walk cannot look complete. Two directions in one pass:
		#   - which card indexes the engine's own class word calls a Ritual Monster (f541950 low word == 3);
		#   - what the native Ritual table at 0x5aa9f0 maps each Ritual Spell to (row word: monster id low 13 bits,
		#     spell effect id in bits 13-25).
		# Neither is readable from the files: the class word lives in the duel image and the table is engine state.
		var rc_max: int = int(act.get("max", 0xffe))  # ceiling copy: CardTables.MAX_INDEX
		var walked: int = 0
		var ritual_mons: Array = []
		for rc_i in range(1, rc_max + 1):
			walked += 1
			var rc_raw: int = eng.cards.id_of(rc_i) & 0xffff
			if rc_raw == 0:
				continue
			if (eng.f541950(rc_i) & 0xffff) == 3:
				ritual_mons.append([rc_raw, CustomDuelOps.monster_level(eng, rc_i)])
		print("  RITUAL_CENSUS walked=%d ritual_monsters=%d" % [walked, ritual_mons.size()])
		for rc_m in ritual_mons:
			print("  RITUAL_MONSTER id=%d level=%d" % [int(rc_m[0]), int(rc_m[1])])
		var rows: int = 0
		var r: int = 0
		while rows < 64:
			var w: int = eng.m.u32(0x5aa9f0 + r * 4)
			if (w & 0x3ffe000) == 0:
				break
			rows += 1
			print("  RITUAL_ROW %d spell_effect=0x%x monster_id=%d" % [r, (w >> 13) & 0x1fff, w & 0x1fff])
			r += 1
		print("  RITUAL_CENSUS rows=%d" % rows)
		# THE JOIN, both directions in one pass. The table's first field is a SPELL EFFECT ID (bits 13-25) and the
		# pool gives CARD IDS, so the two cannot be joined without asking the engine for each Spell card's effect
		# id - the files carry no reliable ritual marker (221 Spell rows, kind_bits only 0 or 2, no description
		# says Ritual). For every Spell card index: does any row point at its effect id? A Spell WITH a row is a
		# ritual Spell the native table knows; a monster with no row is unreachable by the native table.
		var row_effects: Dictionary = {}
		var row_monsters: Dictionary = {}
		var rj: int = 0
		while rj < 64:
			var wj: int = eng.m.u32(0x5aa9f0 + rj * 4)
			if (wj & 0x3ffe000) == 0:
				break
			row_effects[int((wj >> 13) & 0x1fff)] = int(wj & 0x1fff)
			row_monsters[int(wj & 0x1fff)] = int((wj >> 13) & 0x1fff)
			rj += 1
		var spells_with_row: int = 0
		var spells_seen: int = 0
		for rj_i in range(1, rc_max + 1):
			var rj_raw: int = eng.cards.id_of(rj_i) & 0xffff
			if rj_raw == 0:
				continue
			if ((eng.f401a20(rj_i) >> 20) & 31) != 21:
				continue
			spells_seen += 1
			var rj_eff: int = eng.effect_card_id(rj_i)
			if row_effects.has(rj_eff):
				spells_with_row += 1
				print("  RITUAL_SPELL_JOIN id=%d effect=0x%x row=yes monster=%d" % [rj_raw, rj_eff, int(row_effects[rj_eff])])
		# PROBE: one known ritual Spell, asked the way the engine asks it. f56ac20 syncs the table for that index
		# first (ExtraCardEffects.sync_ritual_table_core), so a row it returns that was NOT in the 16 read above
		# proves the table is built on demand and the walk needs a sync pass. -1 means the Spell has no row.
		if act.has("probe_spell"):
			var pb_card: int = int(act["probe_spell"])
			var pb_idx: int = -1
			if eng.cards.extra_id_to_index.has(pb_card):
				pb_idx = int(eng.cards.extra_id_to_index[pb_card])
			elif pb_card <= 3999:
				pb_idx = eng.cards.index_of(pb_card)
			if pb_idx < 0:
				print("  RITUAL_PROBE card=%d NOT IN THE CARD TABLE" % pb_card)
			else:
				var pb_eff: int = eng.effect_card_id(pb_idx)
				var pb_row: int = eng.f56ac20(pb_idx)
				var pb_word: int = eng.m.u32(0x5aa9f0 + pb_row * 4) if pb_row >= 0 else 0
				print("  RITUAL_PROBE card=%d index=%d effect=0x%x f56ac20_row=%d row_word=0x%x row_effect=0x%x row_monster=%d was_in_16=%s" % [pb_card, pb_idx, pb_eff, pb_row, pb_word, (pb_word >> 13) & 0x1fff, pb_word & 0x1fff, str(row_effects.has(pb_eff))])
		# SECOND PASS, after the probe. If effect_card_id is lazily populated (the same on-demand shape as the
		# ritual table), the first walk read zeros and matched nothing; this pass says whether one sync is enough.
		var pass2: int = 0
		var seen2: int = 0
		var spell_idx_list: Array = []
		for p2_i in range(1, rc_max + 1):
			var p2_raw: int = eng.cards.id_of(p2_i) & 0xffff
			if p2_raw == 0:
				continue
			# NO TYPE FILTER: f401a20 answers 0 for the extra cards (all 22 ritual Spells are extra), so the
			# first walk's "type == 21" skipped exactly the cards it was looking for. Match on the effect id
			# the engine itself compares, and print the type it reports so a zero type is visible, not hidden.
			seen2 += 1
			var p2_eff: int = eng.effect_card_id(p2_i)
			if row_effects.has(p2_eff):
				pass2 += 1
				spell_idx_list.append(p2_i)
				print("  RITUAL_SPELL_JOIN2 id=%d index=%d effect=0x%x type=%d monster=%d" % [p2_raw, p2_i, p2_eff, (eng.f401a20(p2_i) >> 20) & 31, int(row_effects[p2_eff])])
		# PASS A, MONSTERS AFTER THEIR OWN SYNC. The table is REWRITTEN per sync (measured: row 13 read effect
		# 0x2d0 -> monster 721 before the 3611 probe and 0x2d0 -> monster 2526 after it), so the row a monster gets
		# is only meaningful when f56ac20 has been asked about THAT monster. One call per monster, print what it got.
		var sync_ok_m: int = 0
		var sync_no_m: int = 0
		for rc_m3 in ritual_mons:
			var m3_card: int = int(rc_m3[0])
			var m3_idx: int = -1
			if eng.cards.extra_id_to_index.has(m3_card):
				m3_idx = int(eng.cards.extra_id_to_index[m3_card])
			elif m3_card <= 3999:
				m3_idx = eng.cards.index_of(m3_card)
			if m3_idx < 0:
				print("  RITUAL_SYNC_MONSTER id=%d NOT IN THE CARD TABLE" % m3_card)
				continue
			var m3_row: int = eng.f56ac20(m3_idx)
			if m3_row < 0:
				sync_no_m += 1
				print("  RITUAL_SYNC_MONSTER id=%d row=none" % m3_card)
			else:
				var m3_w: int = eng.m.u32(0x5aa9f0 + m3_row * 4)
				sync_ok_m += 1
				print("  RITUAL_SYNC_MONSTER id=%d row=%d effect=0x%x spell_row_says_monster=%d" % [m3_card, m3_row, (m3_w >> 13) & 0x1fff, m3_w & 0x1fff])
		print("  RITUAL_SYNC_MONSTERS with_row=%d without_row=%d of=%d" % [sync_ok_m, sync_no_m, ritual_mons.size()])
		print("  RITUAL_JOIN2 spells_seen=%d spells_with_row=%d" % [seen2, pass2])
		# PASS B, SPELL-KEYED, which is the direction f56ac20 actually answers. Measured on the shipped harness:
		# f56ac20 returns -1 for all 23 ritual MONSTERS (a monster's effect_card_id is never a row's spell field),
		# so the row a monster "has" can only be read through the Spell that summons it. One f56ac20 call per
		# ritual Spell, print the monster it points at, then diff that set against the 23 monsters.
		var reachable: Dictionary = {}
		var sync_ok_s: int = 0
		var sync_no_s: int = 0
		for sp_i in spell_idx_list:
			var sp_raw: int = eng.cards.id_of(int(sp_i)) & 0xffff
			var sp_row: int = eng.f56ac20(int(sp_i))
			if sp_row < 0:
				sync_no_s += 1
				print("  RITUAL_SYNC_SPELL id=%d row=none" % sp_raw)
			else:
				var sp_w: int = eng.m.u32(0x5aa9f0 + sp_row * 4)
				sync_ok_s += 1
				reachable[int(sp_w & 0x1fff)] = sp_raw
				print("  RITUAL_SYNC_SPELL id=%d row=%d effect=0x%x summons=%d" % [sp_raw, sp_row, (sp_w >> 13) & 0x1fff, sp_w & 0x1fff])
		print("  RITUAL_SYNC_SPELLS with_row=%d without_row=%d of=%d reachable_monsters=%d" % [sync_ok_s, sync_no_s, spell_idx_list.size(), reachable.size()])
		for rc_m4 in ritual_mons:
			if not reachable.has(int(rc_m4[0])):
				print("  RITUAL_MONSTER_UNREACHED id=%d" % int(rc_m4[0]))
		print("  RITUAL_JOIN spells_seen=%d spells_with_row=%d rows=%d monsters_with_row=%d ritual_monsters=%d" % [spells_seen, spells_with_row, row_effects.size(), row_monsters.size(), ritual_mons.size()])
		for rc_m2 in ritual_mons:
			if not row_monsters.has(int(rc_m2[0])):
				print("  RITUAL_MONSTER_NO_ROW id=%d" % int(rc_m2[0]))
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "ritual_row":
		# ONE RITUAL SPELL'S ROW, ASSERTED. f56ac20 is spell-keyed: it syncs the table for this Spell and returns
		# the row whose effect id equals the Spell's, so the monster in that row is what the engine would summon.
		# This is the cell shape for a row that points at the wrong card: assert the monster the card's own text
		# names, and the cell is RED while the row disagrees and GREEN only when it agrees.
		var rr_card: int = int(act["card"])
		var rr_idx: int = -1
		if eng.cards.extra_id_to_index.has(rr_card):
			rr_idx = int(eng.cards.extra_id_to_index[rr_card])
		elif rr_card <= 3999:
			rr_idx = eng.cards.index_of(rr_card)
		print("  RITUAL_ROW card=%d index=%d" % [rr_card, rr_idx])
		# The card table itself, asked for the ids that matter, so "not a card" is measured and not assumed.
		var rr_ids: Array = act.get("probe_ids", [])
		for rr_raw in rr_ids:
			var rr_id: int = int(rr_raw)
			var rr_in_extra: bool = eng.cards.extra_id_to_index.has(rr_id)
			# index_of returns the 0xffff SENTINEL for an id with no row (card_tables.gd:114-124), so a bare
			# "> 0" calls every unknown id a card. Measured: the first version of this line reported id 719
			# base=true for an id that has no row in any card file - the sentinel was the "hit".
			var rr_ix: int = eng.cards.index_of(rr_id)
			var rr_in_base: bool = rr_ix != 0xffff and rr_ix != 0
			print("  RITUAL_CARD_EXISTS id=%d base=%s extra=%s index=%d" % [rr_id, str(rr_in_base), str(rr_in_extra), rr_ix])
			if act.has("expect_exists_%d" % rr_id):
				_check_bool("card %d exists" % rr_id, act["expect_exists_%d" % rr_id], rr_in_base or rr_in_extra)
		if rr_idx >= 0:
			var rr_row: int = eng.f56ac20(rr_idx)
			if rr_row < 0:
				print("  RITUAL_ROW row=none")
			else:
				var rr_w: int = eng.m.u32(0x5aa9f0 + rr_row * 4)
				print("  RITUAL_ROW row=%d effect=0x%x summons=%d" % [rr_row, (rr_w >> 13) & 0x1fff, rr_w & 0x1fff])
				_check_bool("summons", act.get("expect_summon", null), int(rr_w & 0x1fff))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "damage_calc":
		# Core damage-calculation window for one battle. Both monsters are already on the field from the fixture,
		# so this runs the same hook the engine runs at that point (CustomCardEffects.on_damage_calc) with the
		# attacker's and defender's zones, then checks the board and the LP. It adds an act kind and changes
		# nothing else.
		#   {"p":0,"kind":"damage_calc","ap":0,"az":0,"dp":1,"dz":0}
		var dc_ap: int = int(act.get("ap", p))
		var dc_az: int = int(act.get("az", 0))
		var dc_dp: int = int(act.get("dp", 1 - (dc_ap & 1)))
		var dc_dz: int = int(act.get("dz", 0))
		print("  DC before ", _state(eng))
		CustomCardEffects.on_damage_calc(eng, dc_ap, dc_az, dc_dp, dc_dz)
		_pump_choices(duel, sc)
		_idle(duel, 4000)
		for _kf in 30: duel.frame()
		print("  DC after ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "battle_damage":
		# Dispara el efecto de dano de batalla de la carta de la zona y muestra las preguntas que deja en cola.
		# expect_text: subcadenas que deben aparecer en alguna pregunta (una por entrada).
		var bd_z: int = int(act.get("z", 0))
		var bd_amt: int = int(act.get("amount", 100))
		CustomDuelOps.optional_queue(eng).clear()
		CustomEffectsMonsters2.on_battle_damage(eng, p, bd_z, 1 - p, bd_amt, bool(act.get("direct", false)))
		var bd_texts: Array = []
		for bq in CustomDuelOps.optional_queue(eng):
			bd_texts.append(str((bq as Dictionary).get("text", bq)))
		# Las preguntas y las listas que abra el efecto las contesta el bombeo comun (_pump_choices), que
		# maneja las dos cosas; antes este acto solo contestaba dialogos y dejaba la lista abierta.
		var bd_seen: Array = bd_texts.duplicate()
		_pump_choices(duel, sc)
		bd_seen.append_array(_choices_seen)
		print("  DMG prompts=", bd_seen.size(), " ", str(bd_seen))
		print("  DMG after: ", _state(eng))
		# The loop below was NOT inside this if: a battle_damage cell with no expect_text read sc["expect_text"]
		# anyway, GDScript raised "Invalid access to property or key 'expect_text'" at that line, the handler died
		# before _check_expect, and every cell after it in the file never ran (measured: vl3201, 3201 Voltic).
		# A cell that declares no expect_text has no text claim to check, so the entries list is empty and the
		# loop runs zero times; the cell's own expects are still read by _check_expect below.
		var _et_entries: Array = []
		if sc.has("expect_text"):
			_ran_keys["expect_text"] = true
			_et_entries = sc["expect_text"] if typeof(sc["expect_text"]) == TYPE_ARRAY else [sc["expect_text"]]
		for want in _et_entries:
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			var hit: bool = false
			for bt in bd_seen:
				if str(bt).find(str(want)) >= 0:
					hit = true
					break
			if not hit:
				print("  !! no prompt contains ", str(want), " | prompts were ", str(bd_seen))
				failures += 1
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "summon_hook":
		# Dispara on_summon_or_flip de la zona indicada con el tipo de invocacion de act.how ("tribute",
		# "normal", "special", "flipped"). Prueba el enganche de la carta, no la invocacion del motor: no se
		# paga tributo ni se mueve nada, solo corre lo que la carta hace al ser invocada.
		var sh_z: int = int(act.get("z", 0))
		var sh_how: String = str(act.get("how", "tribute"))
		var sh_cid: int = CustomDuelOps.zone_id(eng, p, sh_z)
		print("  SUMMONHOOK p=%d z=%d id=%d how=%s" % [p, sh_z, sh_cid, sh_how])
		# The PRODUCT's own choke point, not one module of it: CustomCardEffects.on_summon_or_flip sets the summon
		# bookkeeping (effect_source, the ss_idx / tribute_summoned zone flags, the sof_done dedup) and then dispatches
		# to BOTH CustomEffectsMonsters1 and CustomEffectsMonsters2 (custom_card_effects.gd:753-754). Calling Monsters1
		# alone made every card whose hook lives in Monsters2, or in CustomCardEffects itself, unmeasurable through
		# this act: measured 2026-12-09, 3695 Evil HERO Dead-End Prison ran here with how=special and its
		# dep_prison_turn flag (custom_effects_monsters_2.gd:2156) stayed unset.
		CustomCardEffects.on_summon_or_flip(eng, p, sh_z, sh_cid, sh_how)
		_idle(duel, 4000)
		# A "you can" summon trigger QUEUES its prompt; nothing answers it unless this act pumps, and the end-of-act
		# pump reported the declared answer as unused - so the cell went red while the effect never got a chance.
		_pump_choices(duel, sc)
		print("  SUMMONHOOK after: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "ns_check":
		var nsj := -1
		for pj in CustomDuelOps.pile_count(eng, p, 11):
			if CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, p, 11, pj)) == cid:
				nsj = CustomDuelOps.pile_idx(eng, p, 11, pj); break
		print("  NS can(f57a490)=", eng.f57a490(p, nsj), " free=", CustomCardEffects.necroshade_free(eng, p, nsj))
		if act.get("consume", false):
			CustomCardEffects.necroshade_consume(eng, p)
			print("  NS after consume: can(f57a490)=", eng.f57a490(p, nsj), " free=", CustomCardEffects.necroshade_free(eng, p, nsj))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "field_stats":
		var fr: bool = CustomCardEffects.resolve_chain_link(eng, p, cid, 5, z, {}) if act.get("resolve", false) else true
		for _k in 30: duel.frame()
		var fidx: int = CustomDuelOps.zone_idx(eng, p, z)
		print("  STATS id=%d atk=%d def=%d attr=%d resolved=%s" % [cid, CustomDuelOps.eff_atk(eng, p, z), CustomDuelOps.eff_def(eng, p, z), CustomDuelOps.monster_attr(eng, fidx), str(fr)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_ai":
		# Joey: make engine player p the AI attacker and let the real per-frame step (f5bc620) run its battle handler.
		for zf5 in act.get("zflag", []):
			CustomDuelOps.zflags(eng, _rp(eng, int(zf5["p"]), "zflag"), int(zf5["z"]))[str(zf5["key"])] = zf5["value"]
		var tb := ""
		for hi in 14: tb += "%d=0x%x " % [hi, eng.m.u32(0x5efb78 + hi * 4)]
		print("  JA AI handler table ", tb)
		var idx := -1
		for hi in 14:
			if eng.m.u32(0x5efb78 + hi * 4) == 0x5b7a50: idx = hi
		if act.has("ai_idx"): idx = int(act["ai_idx"])
		var mode: int = eng.m.u32(JoeyMem.MODE)
		eng.m.set_u32(JoeyMem.MODE, mode | (1 << (1 + p)))
		var tw0: int = eng.m.u16(JoeyMem.TURN)
		eng.m.set_u16(JoeyMem.TURN, (tw0 & 0xff00) | (p & 1) | (int(act.get("tphase", 4)) << 1))
		eng.m.set_u8(0xa577fe, idx)
		eng.m.set_u8(0xa579a2, 0)
		print("  JA idx=%d turn=0x%x mode=0x%x" % [idx, eng.m.u16(JoeyMem.TURN), eng.m.u32(JoeyMem.MODE)])
		var lastj := ""
		for fr in int(act.get("frames", 100)):
			if act.get("direct", false): eng.f5bc620()
			_idle(duel, 200)
			duel.frame()
			if duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
				print("  JA DLG f%d %s" % [fr, str(duel.dialog_open).substr(0, 200)])
				if act.has("dlg_ans"): _answer(duel, int(act["dlg_ans"]), "dlg_ans")
			if duel.ui_pending.size() > 0 and fr < 400:
				print("  JA f%d ui_pending=%s" % [fr, str(duel.ui_pending).substr(0, 200)])
			var lj := "turn=0x%x a577fe=%d a579a2=%d | %s" % [eng.m.u16(JoeyMem.TURN), eng.m.u8(0xa577fe), eng.m.u8(0xa579a2), _state(eng)]
			if lj != lastj:
				print("  JA f%d %s" % [fr, lj])
				lastj = lj
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_multi":
		# Joey: several battles in a row by one attacker (az) against defender zones act.dzs; prints the
		# "already attacked" mask (u16 at player+0x10) after each battle.
		var maz: int = int(act.get("az", 0))
		var mop: int = 1 - p
		var mpl: int = JoeyMem.pl(p)
		for bi2 in range(act.get("dzs", []).size()):
			var mdz: int = int(act["dzs"][bi2])
			eng.m.set_u32(0xa57840, (p & 1) | (mop << 1) | (maz << 8) | (mdz << 11))
			eng.m.set_u16(0xa57810, 0)
			eng.m.set_u16(0xa577fc, 0)
			eng.m.set_u16(0xa5799e, 0)
			var mask_before: int = eng.m.u16(mpl + 0x10)
			var okb := false
			for fr in int(act.get("frames", 60)):
				eng.f5a4090(p)
				_idle(duel, 200)
				duel.frame()
				if act.get("dlg", false) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
					_answer(duel, int(act.get("jdlg", 1)))
			for fr2 in 20:
				_idle(duel, 200)
				duel.frame()
			print("  JM battle %d (dz=%d): atk_mask_before=0x%x after=0x%x bit_az=%d | %s" % [bi2 + 1, mdz, mask_before, eng.m.u16(mpl + 0x10), (eng.m.u16(mpl + 0x10) >> maz) & 1, _state(eng)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_chain_ctx":
		# Joey: builds a real chain entry (0xa55b40) for chain_card from the opponent's hand, records its target with the
		# engine's own f5929f0 (tp = scenario player of the target, tz = its zone), then runs build_joey_ctx and can_activate
		# for the card in act.card (engine owner p, already mapped). Optional tp2/tz2 adds a second target (f5929f0 again).
		var opj: int = 1 - p
		var ccid: int = _id(act["chain_card"])
		var cpi: int = CustomDuelOps.find_pile_index_by_id(eng, opj, 11, ccid)
		if cpi < 0:
			print("  !! chain_card %d not in the opponent's hand" % ccid)
			guard_failures += 1
			failures += 1
			_sc_ok = true
			return
		var centry: int = 0xa55b40 + int(act.get("link", 0)) * 20
		for bi in 20: eng.m.set_u8(centry + bi, 0)
		eng.m.set_u16(centry, CustomDuelOps.pile_idx(eng, opj, 11, cpi))
		eng.m.set_u16(centry + 2, (opj & 1) | (11 << 1) | (cpi << 6))
		if act.has("tz"):
			eng.f5929f0(centry, 1 - int(act.get("tp", 0)), int(act["tz"]))
		if act.has("tz2"):
			eng.f5929f0(centry, 1 - int(act.get("tp2", 0)), int(act["tz2"]))
		if act.has("raw_refs"):
			# Raw refs as seen in a real online trace (Monster Reborn entry: count 2, refs 0x163c / 0x0d00).
			var rr_arr: Array = act["raw_refs"]
			eng.m.set_u16(centry + 4, (rr_arr.size() << 13) | (eng.m.u16(centry + 4) & 0x1fff))
			for ri in rr_arr.size():
				eng.m.set_u16(centry + 6 + ri * 2, int(rr_arr[ri]))
		var cef: int = eng.m.local(32)
		for bi in 32: eng.m.set_u8(cef + bi, 0)
		var czone: int = CustomDuelOps.zone_addr(eng, p, z)
		eng.m.set_u16(cef, eng.m.u16(czone) & 0xfff)
		eng.m.set_u16(cef + 2, (p & 1) | (z << 1))
		var cjc: Dictionary = CustomCardEffects.build_joey_ctx(eng, cef, centry, 0)
		var cca: bool = CustomCardEffects.can_activate(eng, p, cid, loc, z, cjc)
		print("  JCTX n=%d ev=%s chain_p=%s is_trap=%s is_spell=%s target_p=%s target_z=%s t1m=%s t1st=%s destroys_st=%s -> can_activate(%d)=%s" % [eng.m.u16(centry + 4) >> 13, str(cjc.get("event")), str(cjc.get("chain_p")), str(cjc.get("is_trap")), str(cjc.get("is_spell")), str(cjc.get("target_p")), str(cjc.get("target_z")), str(cjc.get("targets_1_monster")), str(cjc.get("targets_1_st")), str(cjc.get("destroys_st")), cid, str(cca)])
		_check_bool("can_activate(joey ctx)", act.get("expect_can", null), cca)
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_pbattle":
		# Joey, PLAYER ROUTE: the same battle as joey_battle, declared by the input instead of by the pair
		# register. joey_battle writes 0xa57840 (attacker player/zone and defender zone) and then calls the
		# battle table f5a4090; a cell that goes green through it has proved the table and nothing about how a
		# player reaches it. This branch writes none of 0xa57840 / 0xa57810 / 0xa577fc / 0xa5799e: it turns on
		# the joey engine's own human-input layer (JoeyPortZJ.ui_enabled, read by the gates f5bf180 on
		# 0xa54e54 & 0x201 and f5bf1a0 on 0x502), puts the cursor on the attacker's zone with the click held,
		# and lets f5a4090 walk its own declaration table. The declaration is then READ back: the engine writes
		# the pair itself when it accepts the attacker, so 0xa57840 turning non-zero is the engine's own word.
		# joey_battle stays beside it as the negative control.
		var paz: int = int(act.get("az", 0))
		var pdz: int = int(act.get("dz", 0))
		var pop: int = 1 - p
		eng.ui_enabled = true
		var pdecl := false
		var ptgt := false
		var plast := ""
		print("  JPB entry turn=0x%x step=%d pair=0x%x ans=%d" % [eng.m.u16(JoeyMem.TURN), eng.m.u16(JoeyMem.TURN) >> 8, eng.m.u32(0xa57840), eng.m.u16(0xa558b4)])
		# RED-BEFORE SWITCH: "no_input": true runs the identical board with the touch removed - the cursor is never set and
		# no button is ever pressed. A cell that stays green with it is a cell about the board, not about the route.
		var jp_touch: bool = not bool(act.get("no_input", false))
		if not jp_touch:
			print("  JPB RED-BEFORE: no cursor, no press - the engine gets no touch at all")
		for fr in int(act.get("frames", 200)):
			if jp_touch:
				if not pdecl:
					eng.ui_set_cursor(p, 0, paz)
				else:
					eng.ui_set_cursor(pop, 0, pdz)
				eng.ui_press(0x201)
			var prr: int = eng.f5a4090(p)
			# The engine's own confirm slot. Answering it is the player's answer, not a forced value: the
			# branch only writes it on a frame where the engine has opened it (0xa53774 != 0) and left it at 0.
			if eng.m.u16(0xa558b4) == 0 and eng.m.u8(0xa53774) != 0:
				eng.ui_answer(int(act.get("ans", 1)))
				print("  JPB f%d answered the engine's confirm with %d" % [fr, int(act.get("ans", 1))])
			_idle(duel, 200)
			duel.frame()
			# The pair register alone is NOT the declaration: measured 2026-12-06, a run with the cursor and the press removed
			# still reaches pair=0x1, because the engine writes the pair as its own frame bookkeeping. What only the touch
			# produces is the battle walking PAST step 1, so the declaration is read as "pair set AND the table has moved on".
			if not pdecl and eng.m.u32(0xa57840) != 0 and (eng.m.u16(JoeyMem.TURN) >> 8) >= 2:
				pdecl = true
				print("  JPB f%d DECLARED BY INPUT pair=0x%x step=%d rr=%d" % [fr, eng.m.u32(0xa57840), eng.m.u16(JoeyMem.TURN) >> 8, prr])
			var pl2 := "turn=0x%x step=%d pair=0x%x ans=%d" % [eng.m.u16(JoeyMem.TURN), eng.m.u16(JoeyMem.TURN) >> 8, eng.m.u32(0xa57840), eng.m.u16(0xa558b4)]
			if pl2 != plast:
				plast = pl2
				print("  JPB f%d %s | %s" % [fr, pl2, _state(eng).substr(0, 140)])
		print("  JPB result lp0=%d lp1=%d pair=0x%x | %s" % [CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1), eng.m.u32(0xa57840), _state(eng).substr(0, 200)])
		if not pdecl:
			print("  !! joey_pbattle: the input never moved the battle past step 1 (pair=0x%x, step=%d) - the pair register alone is the engine's own bookkeeping and is not evidence of a touch" % [eng.m.u32(0xa57840), eng.m.u16(JoeyMem.TURN) >> 8])
			guard_failures += 1
			failures += 1
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_battle":
		# Joey: run the real battle sub-phase table (f5a4090) for attacker zone az vs defender zone dz.
		# act.p is the JSON attacker player (engine index is 1 - p, already applied to p above).
		var az: int = int(act.get("az", 0))
		var dz2: int = int(act.get("dz", 0))
		var op: int = 1 - p
		# A joey_battle cell may pre-write zone flags - same shape as the joey_st_menu pre-write and the same adapter
		# flip. Without it a battle cell cannot put a flag in place for `menu_after` to read, and the only other route
		# was a card whose own effect writes it during the battle window (card 3501, absent from a 729-row pack).
		for jzf2 in act.get("zflag", []):
			var jzp2: int = 1 - int(jzf2.get("p", 0))
			var jzv2: Variant = jzf2.get("value", 0)
			if str(jzv2) == "turn":
				jzv2 = CustomDuelOps.turn_number(eng)
			CustomDuelOps.zflags(eng, jzp2, int(jzf2["z"]))[str(jzf2["key"])] = jzv2
			print("  JB zflag engine p%d z%d %s=%s" % [jzp2, int(jzf2["z"]), str(jzf2["key"]), str(jzv2)])
		eng.m.set_u32(0xa57840, (p & 1) | (op << 1) | (az << 8) | (dz2 << 11))
		eng.m.set_u16(0xa57810, 0)
		eng.m.set_u16(0xa577fc, 0)
		eng.m.set_u16(0xa5799e, 0)
		# turn_hi: start the battle table at this sub-phase index (TURN high byte), skipping the
		# UI-driven declaration step 1 that waits for f481a10 input (no UI in the harness).
		if act.has("turn_hi"):
			eng.m.set_u8(JoeyMem.TURN + 1, int(act["turn_hi"]))
		# force_ans: answer the native confirm-dialog slot 0xa558b4 whenever the engine cleared it.
		var force_ans: int = int(act.get("force_ans", -1))
		var tw: int = eng.m.u16(0xa57800)
		var tpa: int = 0
		var tbl2 := ""
		for hi in 12: tbl2 += "%d=0x%x " % [hi, eng.m.u32(0x5efa68 + hi * 4)]
		print("  JB table ", tbl2)
		var last := ""
		for fr in int(act.get("frames", 200)):
			if force_ans >= 0 and eng.m.u16(0xa558b4) == 0 and eng.m.u8(0xa53774) != 0:
				eng.m.set_u16(0xa558b4, force_ans)
			if act.get("ui_target", false):
				# Step 3 of the declaration table is the native target selector: it only advances when the
				# cursor sits on the defender and the confirm key is held (what the UI adapter feeds).
				if eng.m.u8(0xa577fc) == 3 and fr < 40:
					eng.ui_enabled = true
					eng.ui_set_cursor(op, 0, dz2)
					eng.ui_press(0x1)
			var rr: int = eng.f5a4090(p)
			var q0: int = (eng.m.u32(0xa55c94) >> 8) & 0x7f
			if q0 != 0 or eng.m.u32(0xa55c94) & 0x8000: print("  JB f%d POST-BATTLE-STEP queue=%d hold=0x%x ev0=0x%x" % [fr, q0, eng.m.u32(0xa55c94), eng.m.u8(0xa55c96)])
			if q0 != 0 and act.get("probe", false):
				var tpl: int = int(act.get("trap_engine_p", 1))
				for tz in range(5, 10):
					var za: int = CustomDuelOps.zone_addr(eng, tpl, tz)
					if eng.m.u16(za) & 0xfff == 0: continue
					var ef: int = eng.m.local(32)
					for bi in 32: eng.m.set_u8(ef + bi, 0)
					eng.m.set_u16(ef, eng.m.u16(za) & 0xfff)
					eng.m.set_u16(ef + 2, (tpl & 1) | (tz << 1))
					eng.m.set_u16(ef + 2, (tpl & 1) | (tz << 1) | ((eng.m.u8(0xa55c96) & 0x3f) << 6))
					var jc: Dictionary = CustomCardEffects.build_joey_ctx(eng, ef, 0, 0)
					var tcid: int = CustomDuelOps.zone_id(eng, tpl, tz)
					var ca: bool = CustomCardEffects.can_activate(eng, tpl, tcid, CustomDuelOps.LOC_FIELD_ST, tz, jc)
					print("  JB f%d CTXPROBE ev=%s dp=%s did=%s dbat=%s bnow=%s can_activate(%d)=%s" % [fr, str(jc.get("event")), str(jc.get("destroyed_p")), str(jc.get("destroyed_id")), str(jc.get("destroyed_battle")), str(jc.get("battle_destroyed_now")), tcid, str(ca)])
					var okp: int = 0
					print("  JB f%d PROBE ev=0x%x trap zone %d card %d -> can_respond=%d" % [fr, eng.m.u8(0xa55c96), tz, CustomDuelOps.zone_id(eng, tpl, tz), okp])
			if act.get("resp", false):
				var rb: int = 0
				if act.get("resp2", false):
					for gate in 6:
						var gr: int = [eng.f5bf9c0, eng.f5bc9b0, eng.f5ab820, eng.f5b8c00, eng.f5bbe40, eng.f5ba060][gate].call()
						if gr != 0:
							rb = gate * 10 + 1
							break
				else:
					rb = eng.f5bbe40()
				var q1: int = (eng.m.u32(0xa55c94) >> 8) & 0x7f
				if q0 != 0 or q1 != 0: print("  JB f%d f5bbe40 ret=%d queue %d->%d fce=0x%x c84=0x%x" % [fr, rb, q0, q1, eng.m.u32(0xa55ce8), eng.m.u32(0xa55c84)])
			_idle(duel, 200)
			var qn: int = (eng.m.u32(0xa55c94) >> 8) & 0x7f
			if qn != 0 or (act.get("resp", false) and duel.ui_pending.size() > 0):
				print("  JB f%d queue=%d ev0=0x%x hold=0x%x pending=%s" % [fr, qn, eng.m.u8(0xa55c96), eng.m.u32(0xa55c94), str(duel.ui_pending).substr(0, 160)])
			duel.frame()
			if act.get("dlg", false) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
				print("  JB DLG f%d %s" % [fr, str(duel.dialog_open).substr(0, 200)])
				if act.has("dlg_ans"):
					_answer(duel, int(act["dlg_ans"]), "dlg_ans")
			var ph := "turn=0x%x step=0x%x B=0x%x" % [eng.m.u16(0xa57800 if false else JoeyMem.TURN), eng.m.u16(0xa577fc), eng.m.u32(0xa57840)]
			var st: String = _state(eng)
			var line := ph + " | " + st
			if line != last:
				print("  JB f%d rr=%d %s" % [fr, rr, line])
				last = line
			if rr != 0 and fr > 2: pass
		if act.has("menu_after"):
			# Native S/T menu mask after the battle, so one cell can run the whole path: the card's own effect writes the
			# zone flag during the battle window, and this reads the gate the UI would read. MODE/TURN are set the way
			# joey_st_menu sets them (MODE bit 0 = engine viewer, TURN phase bits), the turn counter is NOT advanced.
			var ma: Dictionary = act["menu_after"]
			var map_p: int = 1 - int(ma.get("p", 0))
			eng.m.set_u8(JoeyMem.MODE, (eng.m.u8(JoeyMem.MODE) & ~1) | map_p)
			eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xe) | (int(ma.get("phase", 2)) << 1))
			eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~1) | int(ma.get("turn_engine_p", map_p)))
			for mz2 in range(5, 10):
				var midx2: int = CustomDuelOps.zone_idx(eng, map_p, mz2)
				if midx2 == 0: continue
				var mat: int = eng.m.local(20)
				eng.m.clear(mat, 20)
				var mm2: int = eng.f5975c0(mat, map_p, 5, mz2 - 5)
				print("  JB menu_after z=%d id=%d face_up=%s zflags=0x%x turn=0x%x mask=0x%x activate=%s" % [mz2, CustomDuelOps.zone_id(eng, map_p, mz2), str(CustomDuelOps.is_face_up(eng, map_p, mz2)), eng.m.u16(JoeyMem.zone(map_p, mz2) + 6), eng.m.u8(JoeyMem.TURN), mm2, str((mm2 & 8) != 0)])
				var want2: Dictionary = ma.get("expect_activate", {})
				if want2.has(str(mz2)) and bool(want2[str(mz2)]) != ((mm2 & 8) != 0):
					print("  !! JB menu_after z=%d activate expected %s" % [mz2, str(want2[str(mz2)])])
					failures += 1
		_check_expect(eng, sc)  # without this the joey_battle branch reported "0 failed" on a scenario that was red
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "ai_battle":
		# NETWORK DRIVE ("net": true): the same battle/summon drive, with the recording transport installed
		# (game_mode GAME_NETWORK, duel.net = sink), so the packets that battle, summon and attack-trigger code
		# send can be counted and asserted on with the existing queries (netreq, netop<NN>). Answers to a peer
		# request come from "net_answers" (one array per request; default [1, 0] = yes, option 0). A request the
		# drive does not answer stalls it, and the harness prints NET WAITING with the opcode and the count -
		# that print is the signal that the lane has to answer that request. Without "net" nothing changes.
		var net_mode: bool = bool(act.get("net", false))
		var net_last_st := ""
		var net_still := 0
		var net_wait_printed := false
		if net_mode:
			_net_arm(duel, act)
		for zf in act.get("zflag", []):
			CustomDuelOps.zflags(eng, _rp(eng, int(zf["p"]), "zflag"), int(zf["z"]))[str(zf["key"])] = zf["value"]
		if act.has("turn_p"):
			var v0 := duel.m.u16(0xa133f2)
			duel.m.set_u16(0xa133f2, (v0 & ~1) | (int(act["turn_p"]) & 1))
			duel.m.set_u8(0xa133f4, 0)
		var tbl := ""
		for hi in 12: tbl += "%d=0x%x " % [hi, eng.m.u32(eng.m.u32(0xa0faf8) + hi * 4)]
		print("  AIB handler table: ", tbl)
		if act.has("handler"):
			duel.m.set_u8(0xa16180, int(act["handler"]))
		if act.get("bp", false):
			duel.m.set_u8(0xa13402, duel.m.u8(0xa13402) & 0xfe)
			duel.m.set_u16(0xa133f2, duel.m.u16(0xa133f2) & 0x807f)
			duel.m.set_u8(0xa133fc, 0x15)
			duel.m.set_u8(0xa16180, 5)
		else:
			_set_phase(duel, int(act.get("phase", 3)))
		var stt2: Dictionary = CustomDuelOps.state(eng)
		print("  AIB start turn_p=", eng.m.u16(0xa133f2) & 1, " st=", eng.m.u8(0xa133f4), " phase=", (eng.m.u16(0xa133f2) >> 1) & 7, " turn=", CustomDuelOps.turn_number(eng), " | ", _state(eng))
		var lastst := ""
		for fr in int(act.get("frames", 600)):
			_idle(duel, 200)
			duel.frame()
			if net_mode:
				var nst: String = _state(eng)
				if nst == net_last_st:
					net_still += 1
				else:
					net_last_st = nst
					net_still = 0
				if _net_req() > 0 and net_still >= 60 and not net_wait_printed:
					net_wait_printed = true
					print("  NET WAITING requests=%d sent=%d frame=%d state=%s" % [_net_req(), _net_sink.sent.size(), fr, nst.substr(0, 120)])
			if bool(act.get("trace", false)):
				# Pick-window probe: one line per frame so the frame the battle damage lands on can be named,
				# together with the state byte and the registers the declaration leaves behind.
				print("  AIBTR f%d st=0x%x lp=%d/%d flags=0x%x a13408=0x%x a133fc=0x%x a16180=%d battle_aim=%d" % [fr, eng.m.u8(0xa133f4), CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1), eng.m.u32(0xa114c0), eng.m.u32(0xa13408), eng.m.u8(0xa133fc), eng.m.u8(0xa16180), eng.m.u8(0xa13402) & 1])
			if act.get("dlg", false) and (not duel.dialog_open.is_empty() or not duel.list_open.is_empty() or duel.ui_pending.size() > 0):
				print("  AIB DLG f%d dialog=%s list=%s pending=%d" % [fr, str(duel.dialog_open.keys()), str(duel.list_open.keys()), duel.ui_pending.size()])
				if act.has("dlg_ans") and not duel.dialog_open.is_empty():
					print("   dialog f%d content: %s -> answer %d" % [fr, str(duel.dialog_open).substr(0, 200), int(act["dlg_ans"])])
					_answer(duel, int(act["dlg_ans"]), "dlg_ans")
				elif not duel.dialog_open.is_empty() and fr < 3:
					print("   dialog content: ", str(duel.dialog_open).substr(0, 200))
				if act.has("list_ans") and not duel.list_open.is_empty() and not duel.list_open.get("closing", false):
					print("   LIST f%d body: %s -> answer %d" % [fr, str(duel.list_open).substr(0, 400), int(act["list_ans"])])
					_sc_list_text = str(duel.list_open)
					_credit_declared("list_ans")
					duel.list_close(int(act["list_ans"]))
					duel.list_gone()
			if act.has("picks"):
				# Ventanas de pick encoladas: cada entrada tiene sus propios frames y solo una esta armada a la vez.
				# La ultima ventana que ya empezo manda, asi que una ventana puede armarse mientras la anterior
				# sigue pendiente (el caso de Pyramid Turtle: un pick con otro pick todavia abierto).
				var wins: Array = act["picks"]
				var cur_w := -1
				for wi in wins.size():
					if fr < int((wins[wi] as Dictionary).get("start", 0)):
						continue
					if cur_w < 0:
						cur_w = wi
						continue
					# Una ventana nueva solo desplaza a la actual cuando la actual ya entrego su click:
					# asi una segunda ventana puede quedar armada mientras la primera sigue pendiente, sin
					# robarle el click (el caso Pyramid Turtle).
					var cw: Dictionary = wins[cur_w]
					var cw_click: int = int(cw.get("start", 0)) + int(cw.get("click_at", 3))
					if fr > cw_click:
						cur_w = wi
				if cur_w != _picks_cur:
					if cur_w >= 0:
						var nw: Dictionary = wins[cur_w]
						print("  PICKS window %d/%d f%d p=%d loc=%d idx=%d start=%d click_at=%d" % [cur_w, wins.size(), fr, int(nw.get("p", 0)), int(nw.get("loc", 0)), int(nw.get("idx", 0)), int(nw.get("start", 0)), int(nw.get("click_at", 3))])
					else:
						print("  PICKS no window armed f%d" % fr)
					_picks_cur = cur_w
				if cur_w >= 0:
					var w2: Dictionary = wins[cur_w]
					var w_start: int = int(w2.get("start", 0))
					var w_click: int = w_start + int(w2.get("click_at", 3))
					var w_hold: int = int(w2.get("hold", 2))
					_hover_flag(eng, true)
					eng.m.set_u32(0xa161a4, int(w2.get("p", 0)))
					eng.m.set_u32(0xa161a8, int(w2.get("loc", 0)))
					eng.m.set_u32(0xa161ac, int(w2.get("idx", 0)))
					eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~2)
					if bool(w2.get("natural", true)):
						_hover_card(eng, CustomDuelOps.zone_idx(eng, int(w2.get("p", 0)), int(w2.get("hz", 0))))
					if fr >= w_click and fr <= w_click + w_hold:
						eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) | 0x201)
					else:
						eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~0x201)
			if act.has("pick") and fr >= 1 and fr <= int(act["pick"].get("click_at", 3)) + int(act["pick"].get("len", 1)):
				var pk: Dictionary = act["pick"]
				_hover_flag(eng, true)
				eng.m.set_u32(0xa161a4, int(pk.get("p", 0))); eng.m.set_u32(0xa161a8, int(pk.get("loc", 5))); eng.m.set_u32(0xa161ac, int(pk.get("idx", 0)))
				eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~2)
				if pk.get("natural", false):
					_hover_card(eng, CustomDuelOps.zone_idx(eng, int(pk.get("p", 0)), int(pk["hz"])) if pk.has("hz") else int(pk.get("hover", 1)))
					if fr >= int(pk.get("click_at", 3)):
						eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) | 0x201)
				elif fr >= int(pk.get("click_at", 3)):
					eng.m.set_u32(0xa13408, eng.m.u32(0xa13408) | 2)
					eng.m.set_u16(0xa1340e, (int(pk.get("loc", 5)) << 9) | (int(pk.get("p", 0)) << 8))
					eng.m.set_u8(0xa13410, int(pk.get("z", 0)))
				if pk.get("natural", false) and fr >= int(pk.get("click_at", 3)) + 2: eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~0x201)
				print("  AIB pk f%d a16091=%d a13408=0x%x a1340a=0x%x q=%d chain=%d a16180=%d" % [fr, eng.m.u8(0xa16091), eng.m.u32(0xa13408), eng.m.u16(0xa1340a), eng.m.u16(0xa15fc2), eng.m.u16(0xa15fc0), eng.m.u8(0xa16180)])
			for p2 in (act.get("extra", []) + ([act["pick2"]] if act.has("pick2") else [])):
				if fr < int(p2.get("start", 10)) or fr > int(p2.get("start", 10)) + int(p2.get("len", 6)):
					continue
				_hover_flag(eng, true)
				eng.m.set_u32(0xa161a4, int(p2.get("p", 1))); eng.m.set_u32(0xa161a8, int(p2.get("loc", 0))); eng.m.set_u32(0xa161ac, int(p2.get("idx", 0)))
				eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~2)
				_hover_card(eng, CustomDuelOps.zone_idx(eng, int(p2.get("p", 1)), int(p2.get("hz", 0))))
				if fr >= int(p2.get("start", 10)) + 2 and fr <= int(p2.get("start", 10)) + 2 + int(p2.get("hold", 2)):
					eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) | 0x201)
				else:
					eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~0x201)
			if act.has("pick") and not act["pick"].get("natural", false) and fr == int(act["pick"].get("click_at", 3)) + 2:
				eng.m.set_u32(0xa13408, eng.m.u32(0xa13408) & ~3)
				_hover_flag(eng, false)
			if fr % int(act.get("every", 30)) == 0:
				var stn: String = _state(eng)
				if act.get("raw", false):
					print("  AIB raw f%d a133f2=0x%x a133f4=%d a114c0=0x%x a16180=%d handler=0x%x dlg=%d lst=%d q=%d chain=%d res=%d t80=0x%x t84=0x%x ent=0x%x" % [fr, eng.m.u16(0xa133f2), eng.m.u8(0xa133f4), eng.m.u32(0xa114c0), eng.m.u8(0xa16180), eng.m.u32(eng.m.u32(0xa0faf8) + eng.m.u8(0xa16180) * 4), duel.dialog_open.size(), duel.list_open.size(), eng.m.u16(0xa15fc2), eng.m.u16(0xa15fc0), eng.m.u16(0xa15fce), eng.m.u32(0xa16080), eng.m.u32(0xa16084), eng.m.u16(0xa15e80 + eng.m.u8(0xa15fcf) * 0x14)])
				if act.get("raw", false): print("  AIB zflags p0z0=", str(CustomDuelOps.zflags(eng, 0, 0)))
				if stn != lastst:
					print("  AIB f%d ph=%d turn=%d | %s | last_destroyed=%s/%s/%s" % [fr, (eng.m.u16(0xa133f2) >> 1) & 7, CustomDuelOps.turn_number(eng), stn, str(stt2.get("last_destroyed_id", "-")), str(stt2.get("last_destroyed_p", "-")), str(stt2.get("last_destroyed_battle", "-"))])
					lastst = stn
		print("  AIB FINAL ph=%d | %s | dlg=%s" % [(eng.m.u16(0xa133f2) >> 1) & 7, _state(eng), str(duel.dialog_open).substr(0, 120)])
		if net_mode:
			_net_disarm(duel)
		if not eng.unported_calls.is_empty(): print("  AIB unported(eng): ", eng.unported_calls)
		if act.has("expect_list"):
			# The player's choice window must have been offered, with every candidate in it.
			_asserted += 1
			_asserted_claim += 1
			_sc_checks += 1
			var want: Array = act["expect_list"]
			var missing: Array = []
			for w in want:
				if _sc_list_text.find(str(w)) < 0:
					missing.append(str(w))
			if missing.is_empty():
				print("  LIST OFFERED with all %d candidate(s): %s" % [want.size(), str(want)])
			else:
				print("  !! LIST PROMPT missing candidate(s): %s (offered body: %s)" % [str(missing), _sc_list_text.substr(0, 240)])
				failures += 1
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "direct_check":
		CustomCardEffects.on_continuous_enforce(eng)
		print("DIRECT can_direct_attack=", CustomEffectsMonsters2.can_direct_attack(eng, p, z, cid))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "battle_destroy":
		# Direct call of the engine battle-destroy handler: destroyed monster at (dp,dz) was
		# destroyed in battle by the attacker at (ap,az). Prints state after the handler.
		var bdp := int(act.get("dp", 1))
		var bdz := int(act.get("dz", 0))
		var bap := int(act.get("ap", 0))
		var baz := int(act.get("az", 0))
		var bdidx: int = CustomDuelOps.zone_idx(eng, bdp, bdz)
		var baidx: int = CustomDuelOps.zone_idx(eng, bap, baz)
		print("  BD destroyed id=%d attacker id=%d" % [CustomDuelOps.raw_id(eng, bdidx), CustomDuelOps.raw_id(eng, baidx)])
		eng._m_battle_destroy(bdp, bdz, CustomDuelOps.raw_id(eng, bdidx), bdidx, bap, baz, CustomDuelOps.raw_id(eng, baidx), 0xa1160c, 0xa1160e, 0)
		for _bf in 5: duel.frame()
		print("  BD after: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "battle_destroy_flow":
		# THE WHOLE BATTLE DEATH, not just the record. battle_destroy above calls the engine handler, which only
		# writes the doomed monster into the pending-destruction word (duel_port_m.gd:1330). The engine's own flow is
		# what consumes that word (duel_port_m.gd:1315-1322 -> f54cf50, duel_port_g.gd:425 "destruye una carta por
		# batalla y programa sus efectos al morir"), and that is what sends the card to the GY and schedules the
		# on-death work. This act records and then consumes, so a cell can assert the GY entry and the emptied zone.
		var fdp := int(act.get("dp", 1))
		var fdz := int(act.get("dz", 0))
		var fap := int(act.get("ap", 0))
		var faz := int(act.get("az", 0))
		var fdidx: int = CustomDuelOps.zone_idx(eng, fdp, fdz)
		var faidx: int = CustomDuelOps.zone_idx(eng, fap, faz)
		var fdid: int = CustomDuelOps.raw_id(eng, fdidx)
		var faid: int = CustomDuelOps.raw_id(eng, faidx)
		var fentry: int = DuelMem.zone(fdp & 1, fdz)
		eng.m.set_u16(0xa1160e, 0xffff)
		eng._m_battle_destroy(fdp, fdz, fdid, fdidx, fap, faz, faid, fentry, 0xa1160e, 0)
		print("  BDF record: destroyed id=%d attacker id=%d entry=0x%x pending 0xa1160e=0x%x (nothing moved yet)" % [fdid, faid, fentry, eng.m.u16(0xa1160e)])
		eng.f54cf50(fap, fdp, fdz, fentry)
		eng.m.set_u16(0xa1160e, 0xffff)
		# THE ZONE INDEX IS CLEARED BY 0x78, AND NOTHING ABOVE ISSUES IT (measured 2026-12-09). f54cf50 issues
		# 0x7a (the animation, whose step 3 clears bit18) and 0x7d (the GY card); it never touches the zone INDEX. The
		# index is cleared by 0x78 (duel_cmds.gd:96 -> f547fc0, duel_port_c.gd:1002: m.set_u32(at, m.u32(at) &
		# 0xfffff000)), and the engine issues 0x78 from the ATTACK machine's state 4, not from the destroy handler:
		# duel_port_m.gd:1519-1521 "for owner in range(2): var record := m.u16(0xa114c4 + owner*12); if record & 8:
		# issue(((attacker if owner == attacker else defender) << 15) | 0x78, record & 7, 0, 0)". Without it this act
		# left the destroyed monster in its zone while the GY held the same card: measured before this line,
		# p0 zone 0 raw=0x20c5cd index=1485 id=2870 with the summoned monster in zone 1 - a ghost the census lane
		# handed over. ISSUED AFTER THE CONSUME, because f54cf50 reads the LIVE zone entry (duel_port_g.gd:428 and the
		# issue(0x7d, m.u16(entry), ...) at :440) to build the GY card; a detach first would empty that entry and send
		# card 0 to the GY. What 0x78 leaves behind is bit18 (0x40000), which 0x7a's step 3 would clear; that step does
		# not run here (exec_commands abandons a command whose step does not set the running bit), so the zone reads
		# raw=0x20c000 - index 0, which is what every pN.field.Z reader tests.
		eng.issue(((fdp & 1) << 15) | 0x78, fdz, 0, 0)
		print("  BDF detach: issued 0x78 for p%d zone %d (duel_port_m.gd:1521, the attack machine's state 4)" % [fdp & 1, fdz])
		# The custom on-death hook is a SEPARATE call, and gated by the act: f54cf50 schedules the engine's own
		# trigger ids (its list does not contain a custom id like 2870), so a custom card's on_destroyed is reached
		# here only when the act says so. Named in the log, never silent.
		# THE ISSUE QUEUE IS WHAT CLEARS THE ZONE. A direct handler call leaves every issued command unexecuted - the
		# harness already says so on another act ("a direct handler call that only idles leaves every issued command
		# unexecuted"), and that sentence is the whole explanation of the old measurement: f54cf50 issues 0x7a (detach
		# the card from its zone: duel_port_c.gd:1001 f547fc0 ends with m.set_u32(at, ... & 0xfffff000)) and 0x7d
		# (create the card in the GY: f548000), and 14,000 idle frames never ran either of them, so the GY entry
		# MEASURED 2026-12-07: 0x7a is dispatched to f4054b0 (duel_cmds.gd:98), a SIX-STEP state machine that clears
		# bit 18 of the zone word at step 3 and moves the card to location 14 (GY). A command mid-flight is NOT in
		# QUEUE_COUNT: the loop below must also wait while the phase byte 0xa13412 says a command is being executed,
		# or it stops between two steps and the zone keeps the card. And the step it stops on WAITS: f4054b0 step 2
		# calls _a_wait_lo(0x700) (duel_port_a.gd:22), which increments a counter on CMD_STATE once per dispatch and
		# only advances past 0x700 - 1,792 dispatches - so the bound here must be in the thousands, not dozens. That is
		# why 14,000 idle frames did nothing: duel.frame() in GAME_NORMAL never calls exec_commands at all.
		# appeared from somewhere else while the zone kept holding the card. Drain the queue the way the engine's own
		# frame loop does (duel_base.gd:475 exec_commands), bounded and counted.
		# THE ENGINE'S OWN FRAME LOOP IS THE DRIVE (f53dbf0, duel_port_f.gd:902): it calls exec_commands() once per
		# frame and also runs the animation mailbox, which is what a multi-step command waits on. Driving it and
		# recording the frame each step completes on is the difference between "the command finished" and a green
		# nobody can audit: the act prints every change of phase byte and zone word WITH its frame number.
		var bd_frames := 0
		var bd_max: int = int(act.get("drive_frames", 2600))
		var bd_last_phase := -1
		var bd_last_zone := -1
		while bd_frames < bd_max:
			var bd_busy: bool = duel.frame()
			bd_frames += 1
			var bd_phase: int = eng.m.u8(0xa13412)
			var bd_zone: int = eng.m.u16(DuelMem.zone(0, 0)) & 0xfff
			if bd_phase != bd_last_phase or bd_zone != bd_last_zone:
				print("  BDF frame=%d phase=0x%x queued=%d zone0=%d running=%s" % [bd_frames, bd_phase, eng.m.u16(DuelMem.QUEUE_COUNT), bd_zone, str(eng.is_running())])
				bd_last_phase = bd_phase
				bd_last_zone = bd_zone
			if not bd_busy and eng.m.u16(DuelMem.QUEUE_COUNT) == 0 and bd_phase == 0:
				break
		var bd_drained := bd_frames
		print("  BDF drained=%d queued=%d" % [bd_drained, eng.m.u16(DuelMem.QUEUE_COUNT)])
		# WHAT THE DETACH WAS HANDED, and whether its handler ran: the recorded commands are the issue() calls in
		# order, and 0x7a is the one that clears the zone word (duel_port_c.gd:1001 f547fc0 ends with
		# m.set_u32(at, m.u32(at) & 0xfffff000)). If 0x7a is absent here the issue never happened; if it is present
		# and the zone still reads the card, the handler ran against a different zone or the write was undone after.
		for _rec in eng.recorded.slice(maxi(0, eng.recorded.size() - 12)):
			print("  BDF rec op=0x%x a=0x%x b=0x%x c=0x%x" % [_rec[0], _rec[1], _rec[2], _rec[3]])
		# ONE FIELD, TWO NAMES (measured 2026-12-07): the low 12 bits at DuelMem.zone(0,0) are the RECORD INDEX, not
		# the card id. zone_idx() is (entry & 0xfff) and zone_id() is cards.id_of(that index) (custom_duel_ops.gd:950-955),
		# so index 1485 and id 2870 are the same card and the harness field display was never disagreeing with the raw
		# word. Printing the index under the name "id" is what made two readings look like two fields.
		print("  BDF zone word p0 z0 raw=0x%x index=%d id=%d (zone_idx=entry&0xfff, zone_id=cards.id_of(index))" % [eng.m.u32(DuelMem.zone(0, 0)), eng.m.u16(DuelMem.zone(0, 0)) & 0xfff, CustomDuelOps.zone_id(eng, 0, 0)])
		# AND THE DETACH CANNOT COMPLETE FROM A QUEUE DRAIN. Measured: 21 exec_commands() calls empty the queue and
		# leave the zone holding the card. f4054b0 advances one step per DISPATCH and step 2 waits 1,792 dispatches
		# (_a_wait_lo(0x700), duel_port_a.gd:22), but exec_commands() treats a dispatch that does not set the running
		# bit as a finished command and pops the next one, so 0x7a is abandoned after one step. Raising the drain bound
		# changes nothing (measured). Completing it needs the engine's own frame state machine (f53dbf0), not this
		# loop; duel.frame() in GAME_NORMAL never calls exec_commands, which is why 14,000 idle frames did nothing.
		# THE CUSTOM ON-DEATH HOOK IS PART OF THE DEATH, not an option the caller remembers. f54cf50 schedules the
		# engine's own trigger ids and its list holds no custom id, so the custom layer's hook is reached here the way
		# the engine's battle handler reaches it (duel_port_m.gd:1446/1450). Printed every time, so a log reader can
		# see it ran even when the card has no custom effect.
		print("  BDF custom on-death hook: CustomCardEffects.on_destroyed(p=%d, card=%d, by_battle=true)" % [fdp, fdid])
		CustomCardEffects.on_destroyed(eng, fdp, fdid, true, false, -1)
		for _bf3 in 4: duel.frame()
		# THE ANSWER PASS: the hook queues its "you can" prompt, and nothing answers it unless this act pumps. A cell
		# that declares answers/list_picks gets them here; a cell that declares none still sees the prompt in the log
		# as LEFT OPEN rather than silently answered.
		_pump_choices(duel, sc)
		var bd_drained2 := 0
		while (eng.m.u16(DuelMem.QUEUE_COUNT) > 0 or eng.m.u8(0xa13412) != 0) and bd_drained2 < 64:
			eng.exec_commands()
			bd_drained2 += 1
		for _bf4 in 4: duel.frame()
		print("  BDF after answer pass: drained=%d queued=%d %s" % [bd_drained2, eng.m.u16(DuelMem.QUEUE_COUNT), _state(eng)])
		# WHICH FIELD SAYS A ZONE IS OCCUPIED. Two candidates were tested and neither fits a freshly summoned card, so
		# the raw words are printed for the reader to decide rather than guessed at: the zone word (low 12 = record
		# index, bit 18 = the flag 0x7a clears) and the flags byte at +6.
		for _bz in 3:
			print("  BDF zone p0 z%d raw=0x%x idx=%d bit18=%s +6=0x%x +7=0x%x" % [_bz, eng.m.u32(DuelMem.zone(0, _bz)), eng.m.u16(DuelMem.zone(0, _bz)) & 0xfff, str((eng.m.u32(DuelMem.zone(0, _bz)) & 0x40000) != 0), eng.m.u8(DuelMem.zone(0, _bz) + 6), eng.m.u8(DuelMem.zone(0, _bz) + 7)])
		_idle(duel, 2000)
		print("  BDF after: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return

	if str(act.get("kind", "activate")) == "battle_end":
		# Direct call of on_battle_end for the attacker at (p, z); act keys: dz (-1 = direct), def_destroyed, atk_destroyed, repeat.
		for _r in int(act.get("repeat", 1)):
			CustomEffectsMonsters1.on_battle_end(eng, p, z, 1 - p, int(act.get("dz", 0)), bool(act.get("atk_destroyed", false)), bool(act.get("def_destroyed", false)))
			CustomEffectsMonsters2.on_battle_end(eng, p, z, 1 - p, int(act.get("dz", 0)), bool(act.get("atk_destroyed", false)), bool(act.get("def_destroyed", false)))
			_idle(duel, 4000)
			print("  after battle_end: max_attacks=", CustomEffectsMonsters1.max_attacks(eng, p, z, cid)); print("  state: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "prot":
		CustomCardEffects.on_continuous_enforce(eng)
		var tp: int = int(act.get("tp", 1))
		var tz: int = int(act.get("tz", 0))
		if act.has("choose_owner"):
			var ch: Dictionary = CustomDuelOps.choose_zone(eng, int(act["choose_owner"]), func(_d, _pl, zz, _idx): return zz < 5, true, true)
			print("PROT choose_owner=", act["choose_owner"], " -> ", ch)
		if act.has("src"):
			CustomDuelOps.state(eng)["effect_source"] = str(act["src"])
			# tp is a SCENARIO player and destroy_zone takes the ENGINE player. Without the mapping the destroy
			# addressed the wrong side on Joey (which holds the scenario's player 0 as its player 1), so tp=0 hit an
			# empty zone, destroy_zone returned false, and the board was identical before and after: a cell that
			# read "the Trap did not destroy it" was measuring an address, not a protection. Measured on this build
			# by the lane that found it: same cell, joey only, tp=0 destroyed=false with an unchanged board, tp=1
			# destroyed=true with P0 field empty and P0 grave [2555]. Every other reader in this file maps with _rp;
			# this op was the one that did not.
			var tpe: int = _rp(eng, tp, "prot")
			var r: bool = CustomDuelOps.destroy_zone(eng, tpe, tz, bool(act.get("by_battle", false)))
			print("PROT destroy src='%s' battle=%s tp=%d engine_p=%d -> destroyed=%s" % [str(act["src"]), str(act.get("by_battle", false)), tp, tpe, r])
			CustomDuelOps.state(eng)["effect_source"] = ""
		if act.has("damage"):
			CustomDuelOps.damage(eng, int(act["damage"][0]), int(act["damage"][1]), false)
			_idle(duel, 4000)
		_idle(duel, 4000)
		print("after:  ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "cc":
		var nz: int = CustomDuelOps.change_control(eng, int(act.get("from_p", 1)), int(act.get("from_z", 0)), p, bool(act.get("temp", true)))
		# BYPASS, named. change_control is product code (twelve card effects call it), so a fixture that calls it here
		# has moved a monster between sides with no card, no chain and no player path. The line is printed so a reader
		# of the log can tell an injected control switch from one a resolved card produced; it is not a failure event,
		# because a fixture may legitimately set a board this way before it measures something else.
		print("  BYPASS change_control: act kind cc moved the monster p%d z%d -> p%d (temp=%s) with no card effect and no player path - a cell that claims 'the player took control' from this board is claiming the injection" % [int(act.get("from_p", 1)), int(act.get("from_z", 0)), p, str(bool(act.get("temp", true)))])
		print("cc nz=", nz, " pending=", duel.ui_pending.size())
		print("after0: ", _state(eng))
		for c in eng.recorded.slice(0, 10): print("  rec op=0x%x a=0x%x b=0x%x c=0x%x" % [c[0], c[1], c[2], c[3]])
		_idle(duel, 4000)
		print("after1: ", _state(eng))
		for _k in 200: duel.frame()
		print("after2: ", _state(eng))
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "control":
		# Direct call of the engine's control-change primitive: card at (p, z) goes to player `to`.
		var to: int = int(act.get("to", 1 - p))
		if eng != duel: to = 1 - to
		var fz := -1
		for k in 5:
			if CustomDuelOps.zone_id(eng, to, k) == 0:
				fz = k
				break
		print("control: src p%d z%d -> p%d z%d (engine indices)" % [p, z, to, fz])
		eng.f575750(p, ((z & 0xff) << 8) | (p & 1), ((fz & 0xff) << 8) | (to & 1))
		_idle(duel, 4000)
		for _k in int(sc.get("settle", 0)):
			duel.frame()
		print("after:  ", _state(eng))
		for q in 2:
			for k in 5:
				var zid: int = CustomDuelOps.zone_id(eng, q, k)
				if zid != 0:
					print("  engine p%d z%d id=%d atk_pos=%s face_up=%s" % [q, k, zid, CustomDuelOps.is_atk_pos(eng, q, k), CustomDuelOps.is_face_up(eng, q, k)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "summon_trigger":
		CustomCardEffects.on_summon_or_flip(eng, p, z, cid, str(act.get("how", "normal")))
		_idle(duel, 4000)
		# Same as summon_hook: the queued optional prompt needs a pump inside the act boundary, or the declared
		# answer is reported unused and a working card reads red.
		_pump_choices(duel, sc)
		print("after:  ", _state(eng))
		if act.get("then_ep", false):
			for _k in 120: duel.frame()
			print("after120f: ", _state(eng))
			_set_phase(duel, 5)
			CustomCardEffects.on_phase_tick(eng, int(CustomDuelOps.turn_number(eng)) & 1 if false else p, 5)
			_idle(duel, 4000)
			for _k in 60: duel.frame()
			print("afterEP: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "lv9_probe":
		# Simula `links` eslabones en la cadena del Core y dispara el hook de LV9 (2684).
		var n0: int = int(act.get("links", 2))
		for li in n0:
			var e2: int = 0xa15e80 + li * 0x14
			eng.m.set_u16(e2, 1)
			eng.m.set_u16(e2 + 2, li & 1)
		eng.m.set_u16(0xa15fc0, n0)
		CustomCardEffects.on_chain_link_added(eng)
		eng.m.set_u16(0xa15fc0, 0)
		_idle(duel, 4000)
		for _k in 60: duel.frame()
		print("after lv9_probe: ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "standby":
		if act.has("turn_p") and not CustomDuelOps.is_joey(eng):
			# opt-in: put the engine on this turn player (RAW engine index, not flipped) and in the Standby phase (1)
			eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xf) | (int(act["turn_p"]) & 1) | (1 << 1))
			print("  STANDBY act: turn_player set to raw engine %d, phase bits 1" % (int(act["turn_p"]) & 1))
		else:
			print("  STANDBY act: turn player/phase NOT set by this act (byte=0x%x), the tick runs on whatever the engine holds" % eng.m.u8(0xa133f2 if not CustomDuelOps.is_joey(eng) else JoeyMem.TURN))
		CustomEffectsMonsters1.on_standby_tick(eng, p)
		_idle(duel, 4000)
		print("after:  ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "p16_steps":
		# A STEP that declares answers/list_picks wants the question ASKED. With auto_answer left at 0 the engine
		# answers itself, the window never opens, and the pump that follows finds nothing to answer - the same
		# silent-auto-answer trap the st_native steps already guard. Only a step that declares answers sets it.
		if bool(sc.get("clear_engine_dialog", false)) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty() and not duel.dialog_open.has("custom_yes"):
			# Same clear the activate act does: the engine's opening-phase message is still open, and a custom
			# effect prompt cannot queue behind it - the pump would answer the engine's message instead of the card's.
			print("  HARNESS cleared a pre-existing engine dialog: ", str(duel.dialog_open).substr(0, 120))
			duel.dialog_open = {}
		if sc.has("auto_answer"):
			# ADDITIVE 2026-12-09: cells declared this key and no code read it, so the pre-flight printed
			# UNKNOWN SCENARIO KEY and the setting did nothing. Read here, before the step scan, so an
			# explicit step answer still wins.
			duel.auto_answer = int(sc["auto_answer"])
			print("  PUMP: scenario auto_answer=", duel.auto_answer)
		for _ps in (act.get("steps", []) if typeof(act.get("steps")) == TYPE_ARRAY else []):
			if _ps.has("answers") or _ps.has("list_picks"):
				duel.auto_answer = -1
				print("  PUMP: step declares answers/list_picks -> auto_answer=-1 so the prompt really opens")
				break
		for step in (act.get("steps", []) if typeof(act.get("steps")) == TYPE_ARRAY else []):
			var sp: int = int(step.get("p", p))
			var sz: int = int(step.get("z", 0))
			var typ: String = str(step["op"])
			if typ == "activate":
				var sid: int = int(step["card"])
				var sl: int = int(LOC.get(str(step.get("loc", "hand")), 11))
				var ct: Dictionary = step.get("ctx", {}).duplicate()
				ct["pile_i"] = CustomDuelOps.find_pile_index_by_id(eng, sp, sl, sid) if sl >= 11 else -1
				var ok: bool = CustomCardEffects.can_activate(eng, sp, sid, sl, sz, ct)
				print("STEP can ", sid, " = ", ok)
				if step.has("can"):
					# A step that declares "can" is a real check of can_activate, so it counts as an assertion.
					# Without this a cell whose only check is "can": true reports unasserted and is not evidence.
					_asserted += 1
					_asserted_claim += 1
					_sc_checks += 1
				if ok != bool(step.get("can", true)):
					failures += 1
					print(" !! STEP can mismatch")
				if ok and bool(step.get("resolve", true)):
					var handled: bool = CustomCardEffects.resolve_chain_link(eng, sp, sid, sl, sz, ct)
					if not handled:
						failures += 1
						print(" !! STEP unhandled")
			elif typ == "resolve_window":
				# RESOLVE, not offer. Builds the chain entry the way the "window" op does, builds the ctx with the
				# engine's own build_core_ctx (never a hand-written dict - a ctx the cell invents proves the cell),
				# runs the card's resolve_chain_link, then reads back the two things that say a negate landed:
				# the entry's flag byte (+4, bit 0x04 set by CustomDuelOps.negate_chain_entry) and the Spell
				# Counter total (2944 spends two). Prints ctx.target_link because 2944 negates THAT entry, and a
				# ctx without it would make the card pay and negate nothing.
				var rw_card: int = int(step["card"])
				var rw_owner: int = int(step.get("owner", 1 - sp))
				var rw_zone: int = int(step.get("zone", 11))
				var rw_idx: int = int(step.get("index", -1))
				if rw_idx < 0:
					rw_idx = rw_card
					if eng.cards.extra_id_to_index.has(rw_card):
						rw_idx = int(eng.cards.extra_id_to_index[rw_card])
					elif rw_card <= 3999:
						rw_idx = eng.cards.index_of(rw_card)
				var rw_entry: int = 0xa15e80
				eng.m.set_u16(rw_entry, rw_idx & 0xffff)
				eng.m.set_u16(rw_entry + 2, ((rw_zone & 0x3f) << 4) | (rw_owner & 1))
				eng.m.set_u8(rw_entry + 4, int(step.get("flags", 0)))
				eng.m.set_u16(0xa15fc0, 1)
				eng.m.set_u8(0xa15fcf, 0)
				var rw_card2: int = int(step["responder_card"])
				var rw_z2: int = int(step.get("responder_zone", 5))
				var rw_a2: int = DuelMem.zone(sp & 1, rw_z2)
				var rw_i2: int = eng.m.u16(rw_a2) & 0xfff
				var rwe: int = eng.m.local(20)
				eng.m.copy(rwe, rw_entry, 20)
				eng.m.set_u16(rwe, rw_i2)
				var rwv: int = eng.m.u16(rwe + 2)
				rwv = (rwv & 0xfc0e) | (sp & 1) | ((rw_z2 << 4) & 0x3f0)
				eng.m.set_u16(rwe + 2, rwv)
				var rw_ctx: Dictionary = CustomCardEffects.build_core_ctx(eng, rwe, rw_entry, 0)
				print("  STEP resolve_window entry_card=%d responder=%d ctx.event=%s ctx.target_link=%s ctx.is_spell=%s counters_before=%d" % [rw_card, rw_card2, str(rw_ctx.get("event")), str(rw_ctx.get("target_link", "MISSING")), str(rw_ctx.get("is_spell")), CustomDuelOps.total_spell_counters(eng, sp)])
				var rw_ok: bool = CustomCardEffects.resolve_chain_link(eng, sp, rw_card2, CustomDuelOps.LOC_FIELD_ST, rw_z2, rw_ctx)
				var rw_flag: int = eng.m.u8(rw_entry + 4)
				var rw_after: int = CustomDuelOps.total_spell_counters(eng, sp)
				print("  STEP resolve_window handled=%s entry_flag=0x%x negated=%s counters_after=%d" % [str(rw_ok), rw_flag, str((rw_flag & 0x04) != 0), rw_after])
				# The claim the pre-flight can see is step["expect"] (the same key the "window" op uses); it means
				# "the negate lands", and expect_negated is accepted as a synonym for older cells.
				var rw_want: Variant = step.get("expect_negated", step.get("expect", null))
				if rw_want != null:
					_asserted += 1
					_asserted_claim += 1
					_sc_checks += 1
					if ((rw_flag & 0x04) != 0) != bool(rw_want):
						failures += 1
						print(" !! STEP resolve_window: negated=%s, expected %s" % [str((rw_flag & 0x04) != 0), str(bool(rw_want))])
				if step.has("expect_counters_after"):
					_asserted += 1
					_asserted_claim += 1
					_sc_checks += 1
					if rw_after != int(step["expect_counters_after"]):
						failures += 1
						print(" !! STEP resolve_window: counters after %d, expected %d" % [rw_after, int(step["expect_counters_after"])])
			elif typ == "chainlink":
				# Write one chain entry the way the engine's own writer does (duel_port_b.gd f53b960):
				# counter to N, entry at (N-1)*stride, card in the low word, player+zone packed into +2
				# (bit 0 player, bits 4-9 zone), flag byte at +4. Lets a cell assert that a negate
				# actually landed instead of inferring it from a destroyed card.
				var cn: int = int(step.get("count", 1))
				var cfl: int = int(step.get("flags", 0))
				var cz: int = int(step.get("zone", 0))
				var ccard: int = int(step.get("card", 0))
				# The low word holds the card INDEX, not the id (f551a40 reads the effect type from it), exactly as
				# the "window" op below maps it. chainlink accepted no "index" key and wrote the raw id, so a negate
				# cell over a chainlink entry read "not a Spell" for the wrong reason. "index" passes a literal.
				var cval: int = int(step.get("index", -1))
				if cval < 0:
					cval = ccard
					if eng.cards.extra_id_to_index.has(ccard):
						cval = int(eng.cards.extra_id_to_index[ccard])
					elif ccard <= 3999:
						cval = eng.cards.index_of(ccard)
				var cidx: int = cn - 1
				if CustomDuelOps.is_joey(eng):
					var je: int = 0xa55b40 + cidx * 20
					eng.m.set_u16(je, cval & 0xffff)
					eng.m.set_u16(je + 2, ((cz & 0x3f) << 4) | (sp & 1))
					eng.m.set_u8(je + 4, cfl)
					eng.m.set_u16(0xa55c84, cn)
				else:
					var ce: int = 0xa15e80 + cidx * 0x14
					eng.m.set_u16(ce, cval & 0xffff)
					eng.m.set_u16(ce + 2, ((cz & 0x3f) << 4) | (sp & 1))
					eng.m.set_u8(ce + 4, cfl)
					eng.m.set_u16(0xa15fc0, cn)
					# The resolution cursor (0xa15fcf, see f53c2a0 / resolving_chain_entry) must point at this
					# entry, or a negate that reads "the entry being resolved" lands on -1 and marks nothing.
					eng.m.set_u8(0xa15fcf, cidx)
				print("STEP chainlink count=", cn, " card=", ccard, " written=", cval, " p=", sp, " zone=", cz, " flags=", cfl)
			elif typ == "window":
				# resp_window: does the engine's chain response window offer this responder a legal answer to
				# this entry? Writes the entry the way `chainlink` does and then asks f552090 - the function the
				# chain state machine (duel_port_f.gd, states 11-13) calls to decide whether to open the window
				# at all. Green here means the window offers it; it says nothing about whether it resolves.
				var wcount: int = int(step.get("count", 1))
				var wflags: int = int(step.get("flags", 0))
				var wzone: int = int(step.get("zone", 0))
				var wcard: int = int(step.get("card", 0))
				# The chain entry's low word is the card INDEX, not the id (the real writer stores the index);
				# f551a40 reads the effect type from it, so an id here makes every answer read as "not a Spell".
				var widx: int = int(step.get("index", -1))
				if widx < 0:
					widx = wcard
					# >= 0, not > 0: index_of returns 0 both for "not found" and for a card that really sits at
					# index 0 (card_tables.gd:100-106), so > 0 would keep the id for that card and read the
					# wrong effect type. Pass an explicit "index" when the literal value is what the cell means.
					# index_of returns 0 both for "not found" and for a card that really sits at index 0, so ask the
					# id->index table first and fall back to index_of only for base-table ids. Anything above the
					# base table range is not a card id, so the fixture meant the literal value.
					if eng.cards.extra_id_to_index.has(wcard):
						widx = int(eng.cards.extra_id_to_index[wcard])
					elif wcard <= 3999:
						widx = eng.cards.index_of(wcard)
					else:
						widx = wcard
				var wowner: int = int(step.get("owner", sp))
				var wresp: int = int(step.get("p", sp))
				var wexp: bool = bool(step.get("expect", true))
				var wentry: int = 0xa15e80 + (wcount - 1) * 0x14
				if CustomDuelOps.is_joey(eng):
					wentry = 0xa55b40 + (wcount - 1) * 20
					eng.m.set_u16(wentry, widx & 0xffff)
					eng.m.set_u16(wentry + 2, ((wzone & 0x3f) << 4) | (wowner & 1))
					eng.m.set_u8(wentry + 4, wflags)
					eng.m.set_u16(0xa55c84, wcount)
				else:
					eng.m.set_u16(wentry, widx & 0xffff)
					eng.m.set_u16(wentry + 2, ((wzone & 0x3f) << 4) | (wowner & 1))
					eng.m.set_u8(wentry + 4, wflags)
					eng.m.set_u16(0xa15fc0, wcount)
					eng.m.set_u8(0xa15fcf, wcount - 1)
				# WHY THE SEARCH SAID NO. f552090 walks f551dc0 over zones 5..10; when the search returns 0 the
				# cell cannot tell a card gate from a guard, so print each zone's own answer and the fields
				# f551dc0 reads before it looks at the card.
				for wz in range(5, 11):
					var wza: int = DuelMem.zone(wresp & 1, wz)
					var wz_idx: int = eng.m.u16(wza) & 0xfff
					print("  STEP window zone=%d idx=%d fd=%s marks=0x%x f551dc0=%d" % [wz, wz_idx, str((eng.m.u8(wza + 6) & 2) != 0), eng.m.u16(wza + 0x8e), eng.f551dc0(wentry, wresp, wz)])
				# WHAT THE CARD ITSELF SAYS, given the entry. Rebuilds the descriptor f551dc0 builds for the
				# responding zone and asks the custom layer directly, so a 0 can be attributed to the card gate
				# or to something above it (speed, flags, the zone guard) instead of being read as "not offered".
				for wz2 in range(5, 11):
					var wz2a: int = DuelMem.zone(wresp & 1, wz2)
					var wz2_idx: int = eng.m.u16(wz2a) & 0xfff
					if wz2_idx == 0:
						continue
					var e2: int = eng.m.local(20)
					eng.m.copy(e2, wentry, 20)
					eng.m.set_u16(e2, wz2_idx)
					var v2: int = eng.m.u16(e2 + 2)
					v2 = (v2 & 0xfc0e) | (wresp & 1) | ((wz2 << 4) & 0x3f0)
					eng.m.set_u16(e2 + 2, v2)
					var ctx2: Dictionary = CustomCardEffects.build_core_ctx(eng, e2, wentry, 0)
					var raw2: int = eng.cards.id_of(wz2_idx) & 0xffff
					var spd2: int = eng.f551990(wz2_idx)
					var ospd2: int = eng.f551990(eng.m.u16(wentry))
					var loc2: int = CustomDuelOps.LOC_FIELD_ST
					var can2: bool = CustomCardEffects.can_activate(eng, wresp & 1, raw2, loc2, wz2, ctx2)
					print("  STEP card_gate zone=%d id=%d speed=%d other_speed=%d event=%s is_spell=%s t1m=%s t1st=%s destroys_st=%s hand_spells=%d handles=%s can_activate=%s" % [wz2, raw2, spd2, ospd2, str(ctx2.get("event")), str(ctx2.get("is_spell")), str(ctx2.get("targets_1_monster")), str(ctx2.get("targets_1_st")), str(ctx2.get("destroys_st")), CustomDuelOps.pile_count(eng, wresp & 1, CustomDuelOps.LOC_HAND), str(CustomCardEffects.handles(raw2)), str(can2)])
				var wgot: int = 1 if eng.f552090(wentry, wresp) != 0 else 0
				print("STEP window entry=%d card=%d owner=%d responder=%d -> %d (expected %d)" % [wcount - 1, wcard, wowner, wresp, wgot, 1 if wexp else 0])
				# A declared "expect" is the cell's assertion (trap 15): it compares a value the step just read,
				# so it counts in _asserted AND _sc_checks, never in guard_failures.
				if step.has("expect"):
					_asserted += 1
					_sc_checks += 1
				if (wgot == 1) != wexp:
					failures += 1
					print(" !! STEP window: responder %d was %s offered the window for entry %d (card %d, owner %d)" % [wresp, "NOT" if wexp else "wrongly", wcount - 1, wcard, wowner])
			elif typ == "spell_counters":
				# Place N Spell Counters for a player, the way a card that adds them would. 2944 Anti-Spell's gate
				# is ev == chain_negate and is_spell and total_spell_counters(p) >= 2, so a board with no counters
				# measures the card's COST, not its offer - the first version of this cell read that 0 as a defect.
				var scp: int = int(step.get("p", sp))
				var scz: int = int(step.get("zone", 5))
				var scn: int = int(step.get("n", 2))
				var st_sc = CustomDuelOps.state(eng)
				var key: String = "%d:%d:spell" % [scp & 1, scz]
				st_sc["counters"][key] = scn
				print("  STEP spell_counters p=%d zone=%d n=%d total=%d" % [scp, scz, scn, CustomDuelOps.total_spell_counters(eng, scp)])
			elif typ == "arm_st":
				# Arm (or disarm) a Spell/Trap zone the way the engine's own turn-start command 0x01 does: bit
				# 0x200 in the zone's +0x8e word is what f551dc0 requires before it will reach f551a40 at all,
				# and 0x400 is what blocks it. A cell that does not arm the zone measures the guard, not the card.
				var as_p: int = int(step.get("p", sp))
				var as_z: int = int(step.get("zone", 5))
				var as_a: int = DuelMem.zone(as_p & 1, as_z)
				var as_marks: int = eng.m.u16(as_a + 0x8e)
				if bool(step.get("clear", false)):
					as_marks &= ~0x200
				else:
					as_marks |= 0x200
				eng.m.set_u16(as_a + 0x8e, as_marks)
				print("  STEP arm_st p=%d zone=%d marks=0x%x" % [as_p, as_z, as_marks])
			elif typ == "phase":
				CustomCardEffects.on_phase_tick(eng, sp, int(step["phase"]))
			elif typ == "draw":
				CustomCardEffects.on_draw(eng, sp, int(step.get("n", 1)))
			elif typ == "spell":
				CustomEffectsMonsters2.on_spell_resolved(eng, sp)
			elif typ == "enforce":
				CustomCardEffects.on_continuous_enforce(eng)
			elif typ == "damage":
				# direct defaults TRUE on this step but FALSE on the battle_damage act surface: a semantics-changing
				# default, so the effective gates are printed with the step (README: such defaults must be explicit or printed).
				var dmg_n: int = int(step.get("n", 100))
				var dmg_direct: bool = bool(step.get("direct", true))
				print("  STEP damage p=%d z=%d n=%d direct=%s" % [sp, sz, dmg_n, str(dmg_direct)])
				CustomCardEffects.on_battle_damage(eng, sp, sz, 1-sp, dmg_n, dmg_direct)
			elif typ == "pump":
				# Answer whatever prompt is open RIGHT NOW, between steps. A lane that drives its own settle loop sits
				# between act boundaries, where nothing pumps, so a prompt the engine opens mid-loop was unanswerable and
				# the cell ended on PROMPT LEFT OPEN with its declared answers never consumed. Keys: answers, list_picks.
				var psc: Dictionary = sc.duplicate(true)
				psc["answers"] = step.get("answers", sc.get("answers", []))
				_ans_consumed += 1
				psc["list_picks"] = step.get("list_picks", sc.get("list_picks", []))
				# The step before this one only QUEUES its prompt (resolve_chain_link); the window appears when the
				# engine advances. Without this settle the pump looks at an empty window, answers nothing, and the
				# cell ends with its declared answers reported unused - the very failure this op exists to remove.
				if duel.has_method("run_until_idle"):
					_idle(duel, 4000)
				for _pf in 8:
					duel.frame()
				_pump_choices(duel, psc)
				print("  PUMP op: answers=%s list_picks=%s open_now=%s" % [str(psc["answers"]), str(psc["list_picks"]), str(duel.get("dialog_open"))])
			elif typ == "sent":
				# from_loc / opp_effect are the key names the act surfaces use for this same call (:1677, :3404).
				# Without the aliases a fixture carrying them armed nothing and read the defaults in silence.
				var sent_from: int = int(step.get("from", step.get("from_loc", 11)))
				var sent_opp: bool = bool(step.get("opp", step.get("opp_effect", false)))
				print("  STEP sent card=%d from=%d opp_effect=%s" % [int(step["card"]), sent_from, str(sent_opp)])
				CustomCardEffects.on_sent_to_gy(eng, sp, int(step["card"]), sent_from, sent_opp)
			elif typ == "summon" or typ == "summon_trigger":
				# This fires the summon TRIGGER (on_summon_or_flip) and does NOT put a card on the field. It used to be
				# called "summon" and cells were written expecting a real Normal Summon, which it never performed.
				# A real Normal Summon is the core_hand_action act, action 0. "summon_trigger" is the honest name;
				# "summon" still runs so old fixtures do not break, but it says out loud what it does.
				if typ == "summon":
					print("  !! STEP 'summon' fires the summon trigger ONLY - it does not normal summon. Use core_hand_action action 0 for a real summon.")
				# how "tribute" gates read state.last_tribute_ids (2709 Skull Knight #2, custom_effects_monsters_1.gd:1681;
				# 3026 Guardian Tryce, custom_effects_monsters_2.gd:1001) and state.last_tribute_atks (2991/3030 Garzett,
				# custom_effects_monsters_2.gd:849). The engine's tribute payment writes those notes before the Tributes
				# reach the GY; a steps cell has no payment path, so without this seed the gate reads an empty note and the
				# card never fires. Undeclared = no seed, exactly as before.
				if step.has("tributes"):
					var trib_ids: Array = []
					for tc in step.get("tributes", []):
						trib_ids.append(int(tc))
					CustomDuelOps.state(eng).get_or_add("last_tribute_ids", {})[sp & 1] = trib_ids
					print("  STEP summon seeded last_tribute_ids[%d]=%s" % [sp & 1, str(trib_ids)])
				if step.has("tribute_atks"):
					var trib_atks: Array = []
					for ta in step.get("tribute_atks", []):
						trib_atks.append(int(ta))
					CustomDuelOps.state(eng).get_or_add("last_tribute_atks", {})[sp & 1] = trib_atks
					print("  STEP summon seeded last_tribute_atks[%d]=%s" % [sp & 1, str(trib_atks)])
				CustomCardEffects.on_summon_or_flip(eng, sp, sz, int(step["card"]), str(step.get("how", "special")))
			elif typ == "turn":
				eng.m.set_u16(0xa577f8 if CustomDuelOps.is_joey(eng) else 0xa133f0, int(step["n"]))
				if step.has("tp"):
					# test-only: also set whose turn it is (the engine's turn-player byte). "tp" here is the RAW ENGINE
					# index and is NOT flipped on Joey (unlike jst/jplace/jfield "p"). Only bit 0 is written: the byte also
					# carries the phase in bits 1-3, and the old `& 1` write zeroed it, so a step that only meant to change
					# whose turn it is also silently moved the engine to phase 0.
					var _tw_addr: int = JoeyMem.TURN if CustomDuelOps.is_joey(eng) else 0xa133f2
					var _tw_old: int = eng.m.u8(_tw_addr)
					eng.m.set_u8(_tw_addr, (_tw_old & ~1) | (int(step["tp"]) & 1))
					print("  TURN step: turn_player raw engine %d -> %d (byte 0x%x -> 0x%x, phase bits kept)" % [_tw_old & 1, int(step["tp"]) & 1, _tw_old, eng.m.u8(_tw_addr)])
				else:
					# PF24 at run time: the step changed the counter and nothing else, so say so here as well as in the
					# header. The engine's own tick (duel.gd:361/365) will report the player this byte still holds.
					_turn_no_tp_executed += 1
					var _tw_addr2: int = JoeyMem.TURN if CustomDuelOps.is_joey(eng) else 0xa133f2
					print("  !! TURN STEP WITHOUT tp: '%s' set the turn counter to %d and LEFT THE TURN PLAYER AT %d - the step did not say whose turn this is (counted in the trailer as turn_no_tp)" % [name, int(step["n"]), eng.m.u8(_tw_addr2) & 1])
			elif typ == "enter_phase":
				# ENTER a phase through the ENGINE's own phase command, not by writing the byte. f402840
				# (duel/core/duel_cmds.gd:479, command ids 0x50-0x55) is what the game runs when a player clicks
				# through phases: step 0 XORs bits 1-3 of 0xa133f2 and presents "phase", the next call finishes it.
				# Writing the byte directly does NOT enter a phase, and st_native's attack waits for curph == 3, so a
				# battle cell could not be expressed without this. Every call prints the phase it read, so the
				# _unported stub in duel_decl.gd shows up as a line that never moves instead of a silent pass.
				var eph: int = int(step.get("n", 3))
				var ep_from: int = int(CustomDuelOps.phase(eng))
				var ep_calls: int = 0
				# f402840 only WRITES the phase when step() == 0 (duel_cmds.gd:480-484), and the engine's own command
				# dispatch zeroes that byte when it issues a command - which a step calling the command directly never
				# goes through. Measured 2026-12-09: without this, six calls with frames between them returned 0 and left
				# the phase byte at 2, so no Battle Phase could be entered and the attack op refused. Approved by main.
				eng.set_step(0)
				for _ei in range(int(step.get("calls", 6))):
					var _er: int = int(eng.f402840(eph))
					ep_calls += 1
					duel.frame()
					print("  STEP enter_phase call=%d want=%d ret=%d phase=%d | %s" % [_ei, eph, _er, int(CustomDuelOps.phase(eng)), _state(eng)])
					if int(CustomDuelOps.phase(eng)) == eph:
						break
				for _ef in range(int(step.get("frames", 30))):
					duel.frame()
				print("  STEP enter_phase DONE from=%d want=%d phase=%d calls=%d | %s" % [ep_from, eph, int(CustomDuelOps.phase(eng)), ep_calls, _state(eng)])
			elif typ == "end_battle_phase":
				# Calls the engine facility CustomDuelOps.end_battle_phase (custom_duel_ops.gd), the one place an
				# effect ends a Battle Phase. ADDITIVE and off by default: nothing runs here unless a cell declares
				# this step. It prints the phase it read before and after and asserts only what the step declares:
				# expect_ret (the facility's own answer) and expect_phase (the byte after the command was pumped).
				var ebp_p: int = int(step.get("p", p))
				var ebp_from: int = int(CustomDuelOps.phase(eng))
				var ebp_ret: bool = CustomDuelOps.end_battle_phase(eng, ebp_p)
				for _ebf in range(int(step.get("frames", 20))):
					duel.frame()
				var ebp_to: int = int(CustomDuelOps.phase(eng))
				print("  STEP end_battle_phase p=%d from=%d ret=%s phase=%d | %s" % [ebp_p, ebp_from, str(ebp_ret), ebp_to, _state(eng)])
				if step.has("expect_ret"):
					_cov_note_asserted("act.end_battle_phase.ret")
					_asserted += 1
					_asserted_claim += 1
					_sc_checks += 1
					if ebp_ret != bool(step["expect_ret"]):
						failures += 1
						print("  !! STEP end_battle_phase ret=%s, expected %s" % [str(ebp_ret), str(bool(step["expect_ret"]))])
				if step.has("expect_phase"):
					_cov_note_asserted("act.end_battle_phase.phase")
					_asserted += 1
					_asserted_claim += 1
					_sc_checks += 1
					if ebp_to != int(step["expect_phase"]):
						failures += 1
						print("  !! STEP end_battle_phase left phase=%d, expected %d" % [ebp_to, int(step["expect_phase"])])
			elif typ == "trim":
				# trigger is discard_hand_slot's 4th argument (custom_duel_ops.gd:1686): 0 suppresses the engine's
				# discard activation for the trigger-sensitive effect ids (0x215, 0x1ce); default keeps that.
				while CustomDuelOps.pile_count(eng, sp, 11) > int(step["n"]):
					CustomDuelOps.discard_hand_slot(eng, sp, CustomDuelOps.pile_count(eng, sp, 11)-1, int(step.get("trigger", 0)))
			elif typ == "ondestroyed":
				# Calls the destroyed-card hook directly, as duel_port_m.gd:1416 does for a battle death (battle:true)
				# or duel_port_e.gd:122 for an effect (battle:false). The card must already be in the GY (fixture "grave").
				# "by_battle" is the key the act surfaces use for this same fourth argument (:1679, :2223, :2230);
				# a fixture carrying it here silently armed nothing before the alias. Gates printed, not assumed.
				var od_battle: bool = bool(step.get("battle", step.get("by_battle", false)))
				var od_opp: bool = bool(step.get("opp_effect", false))
				# was_tributed_for_p is the 6th argument (custom_card_effects.gd:1018), forwarded to Monsters1/2;
				# default -1 = not a tribute, as before. Alias was_tributed_for_p accepted for the same key.
				var od_trib: int = int(step.get("tributed_for", step.get("was_tributed_for_p", -1)))
				print("  STEP ondestroyed card=%d battle=%s opp_effect=%s tributed_for=%d" % [int(step["card"]), str(od_battle), str(od_opp), od_trib])
				CustomCardEffects.on_destroyed(eng, sp, int(step["card"]), od_battle, od_opp, od_trib)
			elif typ == "destroy":
				# battle arms destroy_zone's by_battle (custom_duel_ops.gd:1978): without it the step can never reach
				# the battle-destruction gates (Armityle 2513/2514, Cobra Jar's token 2882, indest_battle, Tempest).
				var dst_battle: bool = bool(step.get("battle", step.get("by_battle", false)))
				print("  STEP destroy p=%d z=%d by_battle=%s" % [sp, sz, str(dst_battle)])
				CustomDuelOps.destroy_zone(eng, sp, sz, dst_battle)
			elif typ == "send_zone":
				# remove the card in zone z of player p through the engine's send-to-GY route
				CustomDuelOps.send_zone_to_gy(eng, sp, sz)
				_idle(duel, 4000)
			elif typ == "engine_draw":
				# the engine's own draw routine (Core only: Joey has no f54f470)
				if not CustomDuelOps.is_joey(eng):
					var dp: int = int(step.get("p", sp))
					eng.f54f470(dp, int(step.get("n", 1)))
					_idle(duel, 4000)
					# Same-input read for a tree that reports the drawn card in no zone: the hand COUNT byte, the queue
					# state, and the hand slot just past the count (a card sitting there with the count unchanged is a
					# count/dump difference, not a lost card).
					var hb: int = CustomDuelOps.pile_count(eng, dp, 11)
					var slot_id: int = 0
					var si2: int = CustomDuelOps.pile_idx(eng, dp, 11, hb)
					if si2 != 0:
						slot_id = CustomDuelOps.raw_id(eng, si2)
					print("  DRAWDBG p=%d hand_n_byte=%d hand_slot_at_count_id=%d queue=%d running=%s deck_n=%d" % [dp, hb, slot_id, eng.m.u16(DuelMem.QUEUE_COUNT), str(duel.is_running()), CustomDuelOps.pile_count(eng, dp, 13)])
				else:
					# A step the fixture declared but the engine cannot run must not pass silently: guard.
					print("  !! STEP engine_draw skipped: Core only - guard, not a pass")
					guard_failures += 1
					failures += 1
			elif typ == "change_control":
				# temp is temporary_until_ep (custom_duel_ops.gd:2788, callee default TRUE): hard-coded false here, so a
				# Change-of-Heart-shaped return at End Phase was unreachable through the step. Default stays false.
				# forced_z picks the destination zone; -1 = first free, as before.
				var cc_tmp: bool = bool(step.get("temp", false))
				var cc_fz: int = int(step.get("forced_z", -1))
				print("  STEP change_control p=%d z=%d to=%d temp=%s forced_z=%d" % [sp, sz, int(step.get("to", 0)), str(cc_tmp), cc_fz])
				# BYPASS, named (same reason as the cc act): the step moves a monster between sides with no card and no
				# player path, so the log has to say so where the move happens.
				print("  BYPASS change_control: the change_control STEP moved the monster p%d z%d -> p%d (temp=%s) with no card effect and no player path - a cell that claims 'the player took control' from this board is claiming the injection" % [sp, sz, int(step.get("to", 0)), str(cc_tmp)])
				CustomDuelOps.change_control(eng, sp, sz, int(step.get("to", 0)), cc_tmp, cc_fz)
				_idle(duel, 4000)
			elif typ == "ss":
				# loc defaults to hand, as before; a card that special-summons from deck/GY names "loc" and the pile
				# lookup and both calls follow it (the special_summon act kind already takes loc; the step could not).
				var ss_loc: int = int(LOC.get(str(step.get("loc", "hand")), 11))
				var si: int = CustomDuelOps.find_pile_index_by_id(eng, sp, ss_loc, int(step["card"]))
				var can: bool = CustomCardEffects.can_special_summon(eng, sp, int(step["card"]), ss_loc, si)
				print("STEP ss loc=", ss_loc, " can=", can)
				if not can:
					failures += 1
					print(" !! SS unexpectedly false")
				else:
					CustomCardEffects.special_summon(eng, sp, int(step["card"]), ss_loc, si)
			elif typ == "source":
				CustomDuelOps.state(eng)["effect_source"] = str(step.get("kind", "spell"))
				CustomDuelOps.state(eng)["effect_targeted"] = bool(step.get("targeted", false))
				# src_p: whose card the effect belongs to. The immunity helpers read it, so a protection pair can flip
				# only the source side and prove the cell goes red for that reason alone.
				if step.has("src_p"):
					CustomDuelOps.state(eng)["effect_source_p"] = int(step["src_p"])
			elif typ == "damagecalc":
				CustomCardEffects.on_damage_calc(eng, sp, sz, 1-sp, int(step.get("dz", 0)))
			elif typ == "battleend":
				# Fires the battle-end hook (custom_card_effects.gd:894) directly, the way the engine does after a battle.
				# damage/damagecalc cover the earlier hooks; nothing in p16_steps reached this one, so cards gated only
				# here (union equips 2914/2941/2947/2975, 2956, blaze_cannon_turn) could not run in a steps cell.
				var be_dp: int = int(step.get("dp", 1 - sp))
				var be_dz: int = int(step.get("dz", 0))
				var be_ad: bool = bool(step.get("atk_destroyed", false))
				var be_dd: bool = bool(step.get("def_destroyed", false))
				# The engine records battle_rec just before this hook; the hook's destroyed-zone recovery (Kelbek 3039,
				# Getsu Fuhma 3109, the def_destroyed branches) reads it when a zone is already empty. Seeded from the
				# current zones, with explicit atk_idx/def_idx overrides for a fixture that cleared a zone first.
				CustomDuelOps.state(eng)["battle_rec"] = {
					"atk_idx": int(step.get("atk_idx", CustomDuelOps.zone_idx(eng, sp, sz))),
					"def_idx": int(step.get("def_idx", CustomDuelOps.zone_idx(eng, be_dp, be_dz) if be_dz >= 0 else 0)),
				}
				print("  STEP battleend p=%d z=%d dp=%d dz=%d atk_destroyed=%s def_destroyed=%s" % [sp, sz, be_dp, be_dz, str(be_ad), str(be_dd)])
				CustomCardEffects.on_battle_end(eng, sp, sz, be_dp, be_dz, be_ad, be_dd)
			elif typ == "position":
				# face_up is change_position's 5th argument (custom_duel_ops.gd:2734), default -1 = unchanged, as before.
				CustomDuelOps.change_position(eng, sp, sz, int(step.get("mode", 1)), int(step.get("face_up", -1)))
			elif typ == "effon":
				for zz in 11:
					var fa: int = DuelMem.zone(sp, zz) + 6
					eng.m.set_u16(fa, eng.m.u16(fa) & ~0x1000)
			elif typ == "dbgstat":
				var dso: int = eng.m.local(12)
				eng.f546470(sp, sz, dso)
				print("DBGSTAT z=", sz, " out_id=", eng.cards.id_of(eng.m.u16(dso) & 0xfff), " mtype=", eng.m.u8(dso + 2) & 0x1f, " atk=", eng.m.u32(dso + 4), " maiden_active=", ExtraCardEffects._core_has_active_raw_id(eng, 0, 2816), " fs10=", CustomDuelOps.zone_id(eng, sp, 10), " fl0=", "%04x" % eng.m.u16(DuelMem.zone(sp, 0) + 6), " fl1=", "%04x" % eng.m.u16(DuelMem.zone(sp, sz) + 6))
			elif typ == "probe":
				for pp in 2:
					for ii in CustomDuelOps.pile_count(eng, pp, 13):
						var ix: int = CustomDuelOps.pile_idx(eng, pp, 13, ii)
						print("PROBE p=",pp," i=",ii," id=",CustomDuelOps.raw_id(eng,ix)," type=",CustomDuelOps.ctype(eng,ix))
			elif typ == "counter":
				# kind defaults to "spell", as before; the act-level counters key already parameterizes it, and a card
				# gating on another counter kind was unmeasurable through this step while it was hard-coded.
				CustomDuelOps.add_counter(eng, sp, sz, str(step.get("kind", "spell")), int(step["n"]))
			elif typ == "attack":
				# ADDITIVE 2026-12-09: the same declaration the st_native "attack" op makes, reachable from p16_steps.
				# A p16_steps cell that needs the battle route could not declare an attack at all - the op did not exist and
				# the step printed UNKNOWN STEP OP while the rest of its steps ran, which reads like a card that did nothing
				# (hero97_bol_battle2, the banish-on-battle rider cell). No cell named "attack" inside p16_steps before this,
				# so nothing that ran before changes. The declaration is the measured one: mask write + f53a400, with the
				# engine's own battle sub-state machine running on real frames and a cursor click on the target zone.
				var ap3: int = int(step.get("p", sp))
				var az3: int = int(step.get("z", 0))
				var dz3: int = int(step.get("dz", -1))
				var bp_ans3: int = int(step.get("bp_ans", 0))
				var declared3 := false
				# The main-phase handler only asks "to Battle Phase?" when it is told to; the st_native attack op
				# makes the same write before its loop (0xa133fc = 10). Without it the loop sits in phase 2.
				eng.m.set_u8(0xa133fc, 10)
				var alast3 := ""
				for af3 in int(step.get("frames", 200)):
					var curph3: int = (eng.m.u8(0xa133f2) >> 1) & 7
					var hov3 := {}
					var pressed3 := 0
					if declared3 and curph3 == 3 and dz3 >= 0:
						hov3 = {"p": 1 - ap3, "loc": 0, "i": dz3, "card": eng.f5419b0(1 - ap3, 0, dz3)}
						pressed3 = 0x200
					duel.set_frame_input(pressed3, 0, hov3, -1)
					duel.frame()
					if not duel.dialog_open.is_empty():
						if curph3 != 3:
							# "to Battle Phase?" -> 0 = Battle
							_answer(duel, bp_ans3)
						elif step.has("dlg_ans"):
							_answer(duel, int(step["dlg_ans"]))
					if not duel.list_open.is_empty() and step.has("list_ans"):
						_close_list_like_window(duel, step)
						duel.list_gone()
					if not duel.ui_pending.is_empty() and step.has("ui_ans"):
						duel.ui_answer(int(step["ui_ans"]))
					if not declared3 and curph3 == 3 and (eng.m.u8(0xa133f2) & 1) == ap3:
						var aidx3: int = CustomDuelOps.zone_idx(eng, ap3, az3)
						eng.m.set_u32(0xa161a4, ap3)
						eng.m.set_u32(0xa161a8, 0)
						eng.m.set_u32(0xa161ac, az3)
						var amask3: int = eng.f570cb0(aidx3, ap3)
						print("  P16 attack z=%d id=%d atk=%d mask=0x%x" % [az3, CustomDuelOps.zone_id(eng, ap3, az3), CustomDuelOps.eff_atk(eng, ap3, az3), amask3])
						if step.has("mask_has"):
							_asserted += 1
							_asserted_claim += 1
							_sc_checks += 1
							if (amask3 & int(step["mask_has"])) != int(step["mask_has"]):
								print("  !! P16 attack mask missing bits 0x%x (mask 0x%x)" % [int(step["mask_has"]), amask3])
								failures += 1
						eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (2 << 2))
						eng.m.set_u8(0xa1340f, (0 << 1) | (ap3 & 1))
						eng.m.set_u8(0xa13410, az3)
						eng.m.set_u16(0xa13404, aidx3)
						eng.m.set_u8(0xa1340d, 0)
						var aret3: int = eng.f53a400()
						print("  P16 attack action ret=", aret3, " sb=", eng.m.u8(0xa133f4), " a114c0=%x" % eng.m.u32(0xa114c0))
						declared3 = true
					var asn3 := _state(eng)
					if asn3 != alast3:
						print("  P16 attack af%d %s" % [af3, asn3])
						alast3 = asn3
					if declared3 and curph3 == 3 and ((eng.m.u16(0xa133f2) >> 7) & 0xff) == 1 and eng.m.u8(0xa133f4) <= 1 and af3 > int(step.get("settle", 30)) and duel.dialog_open.is_empty() and duel.ui_pending.is_empty():
						break
				if not declared3:
					print("  !! P16 attack: never reached a Battle Phase for player %d (" % ap3, _state(eng), ")")
					guard_failures += 1
					failures += 1
				print("  P16 attack result lp0=%d lp1=%d p0field0=%d p1field0=%d" % [CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1), CustomDuelOps.zone_id(eng, 0, 0), CustomDuelOps.zone_id(eng, 1, 0)])
			else:
				print("  !! UNKNOWN STEP OP '%s' in '%s': the step ran nothing, so whatever it was meant to do did not happen" % [typ, name])
				guard_failures += 1
				failures += 1
			_idle(duel, 4000)
			print("STEP ", typ, " ", _state(eng))
			_check_expect(eng, step)
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "card_table_census":
		# Which ids in the tree's extra_cards.json does THIS engine's card table actually carry? A card missing from it
		# is dropped by the deal, so a "measured on Joey" green for that card would be measuring air.
		var cpath: String = str(act.get("extra", "res://assets/cards/extra_cards.json"))
		var f: FileAccess = FileAccess.open(cpath, FileAccess.READ)
		var all_ids: Array = []
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			# extra_cards.json is {"cards": [{internal_id, index, password, names}]} - the id a fixture uses is internal_id.
			var rows: Array = []
			if parsed is Dictionary and (parsed as Dictionary).has("cards"):
				rows = (parsed as Dictionary)["cards"]
			elif parsed is Array:
				rows = parsed
			for e in rows:
				if e is Dictionary:
					var dd: Dictionary = e
					if dd.has("internal_id"):
						all_ids.append(int(dd["internal_id"]))
					elif dd.has("id"):
						all_ids.append(int(dd["id"]))
		var have := 0
		var missing: Array = []
		for cidc in all_ids:
			if (eng.cards.ids as PackedInt32Array).has(int(cidc)):
				have += 1
			else:
				missing.append(int(cidc))
		print("  CARDTABLE extra=%s ids_in_table=%d carried=%d missing=%d%s" % [cpath, all_ids.size(), have, missing.size(), (" | missing_ids=" + ",".join(missing.slice(0, 40).map(func(x): return str(x)))) if not missing.is_empty() else ""])
		# The table itself: how many ids it holds and which of a probe range it does NOT. A card absent from the table
		# is dropped by the deal on EVERY engine, so this is the number that says whether a green measured anything.
		var probe_ids: Array = []
		for _pi in range(1, 4000):
			probe_ids.append(_pi)
		var p_missing: Array = []
		for _pid in probe_ids:
			if not (eng.cards.ids as PackedInt32Array).has(int(_pid)):
				p_missing.append(int(_pid))
		print("  CARDTABLE table_ids=%d probe_range=1..3999 absent=%d%s" % [(eng.cards.ids as PackedInt32Array).size(), p_missing.size(), (" | absent_sample=" + ",".join(p_missing.slice(0, 30).map(func(x): return str(x))))])
		if missing.size() > 40:
			print("  CARDTABLE (first 40 of %d missing shown)" % missing.size())
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "joey_turn_probe":
		# FIND the Joey state byte: turn_run drives the Core state table at 0xa16180, and nothing in the file says what
		# the Joey engine uses. Click the phase plate (0x200 + plate, one frame at a time, the input a player gives) and
		# print every candidate that CHANGES, so the state byte is identified by measurement instead of guessed.
		var jp_p: int = p & 1
		var cands: Array = []
		for _off in range(0xa577e0, 0xa57840):
			cands.append(_off)
		var last := {}
		for _off2 in cands:
			last[_off2] = eng.m.u8(_off2)
		var jp_plates: Array = act.get("plates", [5])
		var jp_frames: int = int(act.get("frames", 240))
		print("  JTP start turn=0x%x p=%d | %s" % [eng.m.u16(JoeyMem.TURN), jp_p, _state(eng)])
		for _jf in jp_frames:
			var _plate: int = int(jp_plates[mini(_jf / 60, jp_plates.size() - 1)])
			var _press: int = 0x200 if (_jf % 4) == 0 else 0
			duel.set_frame_input(_press, 0, {}, _plate)
			duel.frame()
			var ch: Array = []
			for _off3 in cands:
				var v: int = eng.m.u8(_off3)
				if v != last[_off3]:
					ch.append("0x%x:%d->%d" % [_off3, last[_off3], v])
					last[_off3] = v
			if not ch.is_empty():
				print("  JTP f%d plate=%d turn=0x%x changed %s | %s" % [_jf, _plate, eng.m.u16(JoeyMem.TURN), " ".join(ch), _state(eng)])
		print("  JTP end turn=0x%x | %s" % [eng.m.u16(JoeyMem.TURN), _state(eng)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "turn_run":
		# Ported from the flip line (d1991ea + 16935aa, flip-census-b88): drive the engine's own turn loop
		# (duel.frame -> f53dbf0 -> the state table at 0xa0faf8 indexed by 0xa16180) and report every state and
		# turn transition. State 4 is the native Standby pass (0x577670). With end_turn the scene's EP plate
		# (phase_hover 5) is clicked for one engine frame, which is the input a player gives to leave main.
		var last_state: int = -1
		var last_turn: int = -1
		# REAL-TURN ACT (no phase-register writes, no standby_tick): every transition below comes from a
		# click on the scene's phase panel (0xa114a8=0x200 with phase_hover = plate 0-5), which is the input
		# a player gives, plus the engine's own state machine (f53dbf0 -> table 0xa0faf8 indexed by 0xa16180).
		# "plates" walks the panel: each entry is a plate index, or {"plate":N,"frames":M,"until_phase":P}.
		var _tr_wp: int = int(act.get("watch_p", p))
		var _tr_wz: int = int(act.get("watch_z", 0))
		var _tr_watch: bool = act.has("watch_z")
		if bool(act.get("end_turn", false)):
			duel.set_frame_input(0x200, 0, {}, 5)
			duel.frame()
			duel.set_frame_input(0, 0, {}, 0)
		var _tr_plates: Array = act.get("plates", [])
		var _tr_pi: int = 0
		var _tr_frames: int = int(act.get("frames", 400))
		for _tf in _tr_frames:
			# A plate click is held for exactly one frame, the way a mouse click is: the engine consumes
			# 0xa114a8 and the next frame starts with no button pressed.
			if _tr_pi < _tr_plates.size():
				var _tr_pe = _tr_plates[_tr_pi]
				# JSON numbers arrive as floats, so the discriminator is "is it a Dictionary", not "is it an int".
				var _tr_is_d: bool = typeof(_tr_pe) == TYPE_DICTIONARY
				var _tr_plate: int = int(_tr_pe.get("plate", -1)) if _tr_is_d else int(_tr_pe)
				var _tr_span: int = int(_tr_pe.get("frames", 60)) if _tr_is_d else 60
				var _tr_until: int = int(_tr_pe.get("until_phase", -1)) if _tr_is_d else -1
				var _tr_t0: int = _tf - int(act.get("_plate_at", 0))
				if _tr_t0 >= _tr_span:
					_tr_pi += 1
					act["_plate_at"] = _tf
					duel.set_frame_input(0, 0, {}, 0)
				else:
					# A held mouse button is what the scene feeds the engine: f461350 reads the click only on
					# the frame where 0xa114a8 carries 0x200, and the phase handler may not be reading input
					# yet on the first frame of a substate, so press again every few frames instead of once.
					var _tr_press: int = 0x200 if (_tr_t0 % 4) == 0 else 0
					duel.set_frame_input(_tr_press, 0, {}, _tr_plate)
					if _tr_press != 0:
						print("TR CLICK plate=%d frame=%d phase_before=%d state=%d" % [_tr_plate, _tf, (eng.m.u16(0xa133f2) >> 1) & 7, eng.m.u8(0xa16180)])
					if _tr_until >= 0 and _tr_t0 > 0 and ((eng.m.u16(0xa133f2) >> 1) & 7) == _tr_until:
						_tr_pi += 1
						act["_plate_at"] = _tf
			else:
				duel.set_frame_input(0, 0, {}, 0)
			duel.frame()
			var st2: int = eng.m.u8(0xa16180)
			var tn: int = eng.m.u16(0xa133f0)
			if st2 != last_state or tn != last_turn:
				var a3: int = 0xa1195c
				print("TR f%d state=%d turn=%d phase=0x%x p0z0[+6=0x%x +7=0x%x id=%d] dlg=%s%s | %s" % [
					_tf, st2, tn, eng.m.u8(0xa133f2), eng.m.u8(a3 + 6), eng.m.u8(a3 + 7), eng.m.u16(a3) & 0xfff,
					str(duel.dialog_open.get("msg", -1)),
					(" atk=%d" % CustomDuelOps.eff_atk(eng, _tr_wp, _tr_wz)) if _tr_watch else "", _state(eng)])
				last_state = st2
				last_turn = tn
			if not duel.dialog_open.is_empty() and bool(act.get("dlg_any", false)):
				_credit_declared("dlg_ans")
				duel.answer_dialog(int(act.get("dlg_ans", 1)))
			if not duel.list_open.is_empty() and not duel.list_open.get("closing", false) and act.has("list_ans"):
				_credit_declared("list_ans")
				duel.list_close(int(act["list_ans"]))
				duel.list_gone()
		print("TR diag unported=%s dialog=%s list=%s ui_pending=%d phase_word=0x%x" % [str(duel.unported_calls.keys()), str(duel.dialog_open.get("msg", -1)), str(duel.list_open.keys()), duel.ui_pending.size(), eng.m.u16(0xa133f2)])
		print("TR end state=%d turn=%d phase=%d%s | %s" % [eng.m.u8(0xa16180), eng.m.u16(0xa133f0), (eng.m.u16(0xa133f2) >> 1) & 7,
			(" atk=%d" % CustomDuelOps.eff_atk(eng, _tr_wp, _tr_wz)) if _tr_watch else "", _state(eng)])
		if _tr_watch and act.has("expect_atk"):
			_check_bool("turn_run.atk", act.get("expect_atk", null), CustomDuelOps.eff_atk(eng, _tr_wp, _tr_wz))
		# A cell that claims a turn advanced must say which state and turn it expects: otherwise the run is a log
		# nobody checks, which is the asserted=0 failure this harness already paid for once.
		if act.has("expect_state"):
			_asserted += 1
			_sc_checks += 1
			var got_st: int = eng.m.u8(0xa16180)
			if got_st != int(act["expect_state"]):
				failures += 1
				print("  !! expected state %d, got %d" % [int(act["expect_state"]), got_st])
		if act.has("expect_turn"):
			_asserted += 1
			_sc_checks += 1
			var got_tn: int = eng.m.u16(0xa133f0)
			if got_tn != int(act["expect_turn"]):
				failures += 1
				print("  !! expected turn %d, got %d" % [int(act["expect_turn"]), got_tn])
		# Check the cell's own expect here, not at the end of the run: a handler that returns early otherwise
		# reports its expects as LATE and the cell never sees the state it just produced.
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "auto_turn":
		# REAL-TURN ACT: a player policy over the engine's own turn machine. No phase-register write, no
		# standby_tick, no forced state: the only inputs are the phase panel (0xa114a8=0x200 with
		# phase_hover = plate, read by f461350) and answers to the engine's own dialogs and lists.
		# Plate 3 = M1 -> BP (f571d30 refuses it while the turn counter 0xa133f0 is 0, which is turn 0),
		# plate 4 = BP -> M2, plate 5 = end of turn. It reports every state/phase/turn change with the
		# watched card's ATK, so a clause that fires on a phase entry is visible as it happens.
		var at_wp: int = int(act.get("watch_p", p))
		var at_wz: int = int(act.get("watch_z", 0))
		var at_watch: bool = act.has("watch_z")
		var at_seen: Array = []
		var at_dlg_msgs: Array = []
		var at_phases: Array = []
		var at_last: String = ""
		var at_atk_stage: int = 0
		var at_atk_done: bool = false
		var at_atk_t: int = 0
		var at_base: int = CustomDuelOps.eff_atk(eng, at_wp, at_wz)
		var at_turn0: int = eng.m.u16(0xa133f0)
		var at_stop_reason: String = "frames"
		print("  AT entry turn_p=%d turn=%d phase=%d state=%d atk=%d a133f2=0x%x" % [eng.m.u16(0xa133f2) & 1, eng.m.u16(0xa133f0), (eng.m.u16(0xa133f2) >> 1) & 7, eng.m.u8(0xa16180), at_base, eng.m.u16(0xa133f2)])
		_check_num("auto_turn.baseline_atk", sc.get("expect_baseline_atk", null), at_base)
		for at_f in int(act.get("frames", 1200)):
			var at_ph: int = (eng.m.u16(0xa133f2) >> 1) & 7
			var at_tp: int = eng.m.u16(0xa133f2) & 1
			var at_tn: int = eng.m.u16(0xa133f0)
			var at_st: int = eng.m.u8(0xa16180)
			# STOP CONDITION A: `turns` ends the loop when the engine's turn counter has advanced that many
			# times. `frames` stays as the safety net, and the AT STOP line says which one ended the run - a
			# run that stopped on frames is a timeout in the README's sense, not a policy result.
			if act.has("turns") and at_tn - at_turn0 >= int(act["turns"]):
				at_stop_reason = "turns"
				break
			var at_click: int = 0
			var at_hover: int = -1
			var at_dlg: bool = duel.get("dialog_open") != null and not duel.dialog_open.is_empty()
			var at_lst: bool = duel.get("list_open") != null and not duel.list_open.is_empty() and not duel.list_open.get("closing", false)
			if at_dlg:
				duel.set_frame_input(0x200, 0, {}, -1)
				duel.frame()
				var at_ans: int = int(act.get("dlg_ans", 1))
				print("  AT DLG f%d msg=%s -> %d" % [at_f, str(duel.dialog_open.get("msg", -1)), at_ans])
				at_dlg_msgs.append(int(duel.dialog_open.get("msg", -1)))
				# LOGGED, not only printed: _prompt_log is what the dlg.* readers count, and this branch answers the
				# engine directly (duel.answer_dialog) instead of going through _answer, so before this line an
				# auto_turn cell had NO producer for "a window opened" and a "no prompt" claim here could not be
				# falsified by the cell that made it.
				_log_prompt(duel, "dlg")
				duel.answer_dialog(at_ans)
			elif at_lst:
				duel.set_frame_input(0, 0, {}, -1)
				duel.frame()
				print("  AT LIST f%d body=%s -> %d" % [at_f, str(duel.list_open).substr(0, 160), int(act.get("list_ans", 0))])
				duel.list_close(int(act.get("list_ans", 0)))
				duel.list_gone()
			elif at_tp == 0 and at_ph == 3 and not act.get("attack", {}).is_empty():
				# ATTACK STEP: the same input shape as the natural pick - the cursor over a zone (0xa161a4/a8/ac
				# + ui_hover_card) with the click+confirm press 0x201 - first on the attacker's zone, then on the
				# defender's. The cell declares who attacks what; the act does not choose.
				var at_a: Dictionary = act["attack"]
				var at_az: int = int(at_a.get("z", 0))
				var at_tpz: int = int(at_a.get("target_p", 1))
				var at_tz: int = int(at_a.get("target_z", 0))
				at_atk_t += 1
				if at_atk_t == 1 and act.has("dbg"):
					# BISECT ONLY: the three setup writes ai_battle makes before its battle and auto_turn does
					# not. One per run, so the run that turns LP red names the state the declaration needs.
					var at_dbg: Dictionary = act["dbg"]
					if bool(at_dbg.get("handler5", false)):
						eng.m.set_u8(0xa16180, 5)
					if bool(at_dbg.get("a13402", false)):
						eng.m.set_u8(0xa13402, eng.m.u8(0xa13402) & 0xfe)
					if bool(at_dbg.get("a133fc", false)):
						eng.m.set_u8(0xa133fc, 0x15)
					if bool(at_dbg.get("phase_bits", false)):
						eng.m.set_u16(0xa133f2, eng.m.u16(0xa133f2) & 0x807f)
					if bool(at_dbg.get("state0", false)):
						eng.m.set_u8(0xa133f4, 0)
					print("  AT DBG applied %s" % str(at_dbg))
				if at_atk_stage == 0:
					var hz_a: int = CustomDuelOps.zone_idx(eng, at_tp, at_az)
					# ONE press frame on the attacker, then a frame with no button. f53a1a0 step 0 picks the action
					# on the press and step 1 sets bit 1 of 0xa13408 only when f579890 != 0, and f579890 is
					# 0xa114a8 & 0x201 - the click bit itself. A held press therefore runs both steps on the
					# attacker and commits against the attacker's own zone.
					# TWO press frames: the scene applies the input one frame after it is written, and f53a1a0 is a
					# two-step confirm whose step 1 needs the click still down (f579890 = 0xa114a8 & 0x201). One press
					# frame picks the action into bits 2-5 of 0xa13408 and leaves bit 1 clear, so f53a400 never runs.
					# HOLD the click: frame 1 the hover arms 0xa1340a, frame 2 f53a1a0 step 0 picks the action into
					# bits 2-5 of 0xa13408 and bumps 0xa1340c to 1, frame 3 step 1 sees f579890 != 0 and sets bit 1,
					# which is what makes f571530 call f53a400. Releasing before frame 3 leaves 0x40009 with bit 1
					# clear forever - the action is picked and never executed.
					duel.set_frame_input(0x201 if at_atk_t <= 4 else 0, 0, {"p": at_tp, "loc": 0, "i": at_az, "card": hz_a}, -1)
					if at_atk_t == 1:
						print("  AT ATTACK declare attacker p=%d z=%d id=%d" % [at_tp, at_az, CustomDuelOps.zone_id(eng, at_tp, at_az)])
					duel.frame()
					print("  AT atk f%d a13408=0x%x a1340e=%d a13410=%d a1340f=%d battle=0x%x state=%d" % [at_atk_t, eng.m.u32(0xa13408), eng.m.u8(0xa1340e), eng.m.u16(0xa13410), eng.m.u8(0xa1340f), eng.m.u8(0xa133f4), eng.m.u8(0xa16180)])
					if at_atk_t >= 10:
						at_atk_stage = 1
						at_atk_t = 0
				else:
					# TARGET: a cursor click on the defender. f571530 -> f571510 -> f5713b0 decides whether the
					# hovered object is a legal target and arms it (f5712b0 mask, bit 0 of 0xa13408); the next click
					# commits through f53a400. No register writes: if f5713b0 says no, the arm is cleared and the
					# cell must fix the board, not the act.
					var hz_d: int = CustomDuelOps.zone_idx(eng, at_tpz, at_tz)
					# THE TARGET IS NOT A f5713b0 HOVER. f5713b0 only asks f5712b0 for the ACTION mask of the hovered
					# object, and f5710d0 returns 0 for an object the human does not own unless bits 10-11 of
					# 0xa114b4 are 2 - a mode f53db10 sets and no caller ever passes. An opponent's monster is
					# targeted by the battle object's own state 3 (f572340): it asks f57a060(0xf0 << 16) for the
					# opponent's monster zones, and confirms with f579890 != 0, which is 0xa114a8 & 0x201 - the
					# click bit. So the click has to land on a frame where the battle object is ALREADY in state 3
					# and has to carry 0x200 in that same frame; a hover with no button, or a click before the
					# state arrives, does nothing.
					var st_b: int = eng.m.u8(0xa133f4)
					# HOLD the target click like the attacker click: the battle runs 3 -> 4 -> ... -> damage and each
					# stage needs the button, exactly as the working ai_battle pick2 does (start 14, len 8). One
					# frame at state 3 commits the attack and stops there - the defender is destroyed and no damage
					# is applied. Measured: held 10 frames, P1 lp 8000 -> 6500 with the defender in ATTACK position.
					var press_d: int = 0x201 if at_atk_t <= 10 else 0
					duel.set_frame_input(press_d, 0, {"p": at_tpz, "loc": 0, "i": at_tz, "card": hz_d}, -1)
					if at_atk_t == 1:
						print("  AT ATTACK select target p=%d z=%d id=%d" % [at_tpz, at_tz, CustomDuelOps.zone_id(eng, at_tpz, at_tz)])
					print("  AT tgt f%d battle=0x%x state=%d phase=%d a13408=0x%x a1340a=0x%x tsel=0x%x a114a8=0x%x flags=0x%x dlg=%s" % [at_atk_t, st_b, eng.m.u8(0xa16180), (eng.m.u16(0xa133f2) >> 1) & 7, eng.m.u32(0xa13408), eng.m.u16(0xa1340a), int(eng.ui_target_selection_mask), eng.m.u32(0xa114a8), eng.m.u32(0xa114c0), str(duel.dialog_open.get("msg", -1))])
					duel.frame()
			else:
				if at_tp == 0:
					match at_ph:
						2:
							# f571d30 returns 0 on turn counter 0, so the panel cannot open the Battle Phase then:
							# end the turn instead of clicking a plate the engine will ignore.
							if at_tn == 0:
								at_hover = 5
							else:
								at_hover = 3
							at_click = 0x200
						3:
							at_hover = 4
							at_click = 0x200
						4:
							at_hover = 5
							at_click = 0x200
						_:
							pass
				duel.set_frame_input(at_click, 0, {}, at_hover)
				duel.frame()
			var at_key: String = "%d/%d/%d" % [at_st, at_ph, at_tn]
			if at_key != at_last:
				at_last = at_key
				at_seen.append(at_key)
				if not at_phases.has(at_ph):
					at_phases.append(at_ph)
				print("  AT f%d state=%d turn=%d turn_p=%d phase=%d%s | %s" % [at_f, at_st, at_tn, at_tp, at_ph,
					(" atk=%d" % CustomDuelOps.eff_atk(eng, at_wp, at_wz)) if at_watch else "", _state(eng).substr(0, 400)])
				# A cell stops at the moment its clause fires, so the number it asserts is the one it produced
				# rather than whatever the duel reached after more turns.
				if at_watch and act.has("stop_atk") and CustomDuelOps.eff_atk(eng, at_wp, at_wz) == int(act["stop_atk"]):
					print("  AT STOP atk=%d at frame %d" % [int(act["stop_atk"]), at_f])
					break
				if act.has("stop_when_phases"):
					var at_all: bool = true
					for _sp in act["stop_when_phases"]:
						if not at_phases.has(int(_sp)):
							at_all = false
					if at_all:
						at_stop_reason = "phases"
						print("  AT STOP phases %s all seen at frame %d" % [str(act["stop_when_phases"]), at_f])
						break
		print("  AT STOP reason=%s turns_seen=%d" % [at_stop_reason, eng.m.u16(0xa133f0) - at_turn0])
		print("  AT seen=%s" % str(at_seen))
		print("  AT phases_seen=%s" % str(at_phases))
		print("  AT end turn_p=%d turn=%d phase=%d atk=%d" % [eng.m.u16(0xa133f2) & 1, eng.m.u16(0xa133f0), (eng.m.u16(0xa133f2) >> 1) & 7, CustomDuelOps.eff_atk(eng, at_wp, at_wz)])
		print("  AT ENDSTATE %s" % _state(eng))
		print("  AT ENDBITS a114c0=0x%x c4=0x%x d0=0x%x battle=0x%x" % [eng.m.u32(0xa114c0), eng.m.u8(0xa114c4), eng.m.u8(0xa114d0), eng.m.u8(0xa133f4)])
		print("  AT DIALOGS answered=%d msgs=%s" % [at_dlg_msgs.size(), str(at_dlg_msgs)])
		if act.has("expect_dialogs"):
			# The number of engine dialogs the player policy had to answer. A window that the engine opens and the policy
			# answers is otherwise invisible to every query key (auto_turn answers by a direct answer_dialog call).
			_asserted += 1
			_sc_checks += 1
			if int(act["expect_dialogs"]) != at_dlg_msgs.size():
				failures += 1
				print("  !! AT expected %d dialog(s) answered, got %d %s" % [int(act["expect_dialogs"]), at_dlg_msgs.size(), str(at_dlg_msgs)])
			else:
				print("  AT PASS dialogs answered == %d" % at_dlg_msgs.size())
		if act.has("expect_phases"):
			_asserted += 1
			_sc_checks += 1
			var at_want: Array = []
			for _wp in act["expect_phases"]:
				at_want.append(int(_wp))
			var at_missing: Array = []
			for _wp in at_want:
				if not at_phases.has(_wp):
					at_missing.append(_wp)
			if at_missing.is_empty():
				print("  AT PASS phases %s all seen" % str(at_want))
			else:
				failures += 1
				print("  !! AT phases never reached: %s (seen %s)" % [str(at_missing), str(at_phases)])
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "zone_bytes":
		# Probe only: print a zone's +6/+7 bytes and the card id, so a cell writer can see which placement
		# satisfies a bit test (e.g. f5713b0's `zone + 6 & 2`) instead of trying placements blind.
		for zz in act.get("zones", []):
			var zb_p: int = int(zz.get("p", 0))
			var zb_z: int = int(zz.get("z", 0))
			if CustomDuelOps.is_joey(eng):
				# DuelMem offsets on the Joey engine land in another struct: the bytes printed would be someone else's.
				print("  !! zone_bytes reads DuelMem offsets; the Joey engine keeps its zones elsewhere, so these bytes are not this zone's. Refused (probe only).")
				break
			var zb_a: int = DuelMem.zone(zb_p, zb_z)
			print("  ZB p%d z%d id=%d +6=0x%x +7=0x%x +0x8e=0x%x" % [zb_p, zb_z, eng.m.u16(zb_a) & 0xfff, eng.m.u8(zb_a + 6), eng.m.u8(zb_a + 7), eng.m.u16(zb_a + 0x8e)])
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "can_attack_probe":
		# The engine's own attack gate (custom_effects_monsters_2.gd can_attack), queried for one attacker.
		# This is a query, not an attack declaration: it proves the gate is wired for this card and returns what
		# the engine would answer, and the control cell (same board without the gate card) proves the query moves.
		var ca_p: int = int(act.get("p", p))
		var ca_z: int = int(act.get("z", 0))
		var ca_cid: int = CustomDuelOps.zone_id(eng, ca_p, ca_z)
		var ca_ok: bool = CustomCardEffects.can_attack(eng, ca_p, ca_z, ca_cid)
		print("  CAG p=%d z=%d cid=%d can_attack=%s atk=%d" % [ca_p, ca_z, ca_cid, str(ca_ok), CustomDuelOps.eff_atk(eng, ca_p, ca_z)])
		_check_bool("can_attack", act.get("expect_can", null), ca_ok)
		_sc_ok = true
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act_kind == "p15_native_effect":
		var eidx: int = CustomDuelOps.pile_idx(eng, p, 11, int(ctx["pile_i"]))
		var ee: int = eng.m.local(20)
		eng.m.clear(ee, 20)
		eng.m.set_u16(ee, eidx)
		eng.m.set_u16(ee + 2, p | (11 << 4))
		if act.has("target"):
			eng.m.set_u8(ee + 10, 1)
			eng.m.set_u16(ee + 12, int(act["target"][0]) | (int(act["target"][1]) << 8))
		var row: int = eng.f56e540(eidx)
		var fn: int = eng.effect_column(row, 4)
		print("NATIVE row=", row, " fn=", fn)
		eng.m.set_u16(0xa15fe0, 0x80)
		for it in 12:
			var rr: int = eng.invoke_original(fn, [ee, 0])
			eng.m.set_u8(0xa15fe0, rr)
			_idle(duel, 200)
			print("NATIVE it=", it, " ret=", rr, " state=", _state(eng))
			if rr == 0: break
		_check_expect(eng, sc)
		_sc_ok = true
		return

	if act_kind == "st_native":
		# Core only. Native Spell/Trap path through the card action handler f53a400 (the same entry the UI menu uses):
		#   op "set"      : action 4 on a hand S/T (native Set, face-down placement, re-entered until the handler finishes)
		#   op "activate" : action 3 on an S/T zone (native activation of a set or face-up card: flips it face-up and appends
		#                   the chain entry), then the real engine frames resolve the chain
		#   op "next_turn": advance the turn counter so a just-set card is no longer set-this-turn
		#   op "expect_fd": assert a card id sits face-down in S/T zone z (fails otherwise)
		# Every step may carry "expect" (same queries as the scenario). A DIRECT can_activate/resolve call is never used here.
		if CustomDuelOps.is_joey(eng):
			print("  !! NOT MEASURABLE ON THIS ENGINE: ST_NATIVE has no native S/T entry on Joey - the cell fails here and this is not a card finding")
			not_measurable += 1
			guard_failures += 1  # scope2: set_activate_probe's NOT MEASURABLE site counts a guard; this one did not, so the same verdict class moved guards differently per act
			failures += 1
			_sc_ok = true
			return
		if bool(sc.get("clear_engine_dialog", false)) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty() and not duel.dialog_open.has("custom_yes"):
			# Same clear the activate act and p16_steps do: the engine's own opening-phase message is still open and a
			# custom prompt cannot queue behind it, so a cell that measures the SET would measure the leftover message
			# instead. A dialog carrying custom_yes is a card's own prompt and is never cleared - only the engine's.
			print("  HARNESS cleared a pre-existing engine dialog: ", str(duel.dialog_open).substr(0, 120))
			duel.dialog_open = {}
		# SUMMON-SOURCE WATCH (2026-12-09): the tri-state reader can only see "unknown" from INSIDE a native resolution,
		# because state["native_src"] is erased when the resolution returns. The engine calls this Callable from the
		# monster placement primitive (duel_prims.gd f5422b0), after the zone is written; nothing installs it in a game.
		# Cleared on entry and after the read, so a watch from one cell can never answer for another.
		var _ss_caps: Array = []
		CustomDuelOps.summon_source_watch = Callable()
		for stp in (act.get("steps", []) if typeof(act.get("steps")) == TYPE_ARRAY else []):
			var sop: String = str(stp["op"])
			var spp: int = int(stp.get("p", p))
			# PRINT-ONLY (parent ruling 2026-12-10): a step "expect" is read by the generic _check_expect(eng, stp) at
			# the end of this loop body, so the ONLY way one escapes is a `continue` in the op branch above that call.
			# `set` is the op with such a continue; no cell in the corpus puts an expect on it today, and the day one
			# does this line says so instead of letting a claim that was never evaluated look like a result.
			if typeof(stp) == TYPE_DICTIONARY and (stp as Dictionary).has("expect") and sop == "set":
				print("  !! STEP EXPECT SWALLOWED: step op 'set' returns before the per-step expect check at the end of the loop, so this step's \"expect\" was never evaluated; declare the claim on a step that reaches the check, or on the cell")
			if stp.has("designate"):
				_designate_picks.clear()
				_designate_fed = 0
				for dpk in stp["designate"]:
					_designate_picks.append(dpk)
				_designate_clicking = false
			if sop == "watch_summon_source":
				_ss_caps.clear()
				CustomDuelOps.summon_source_watch = func(_wd, _wp, _wz):
					var _ws: Dictionary = CustomDuelOps.summon_source(_wd, _wp, _wz)
					_ss_caps.append({"p": _wp, "z": _wz, "state": str(_ws.get("state", "")), "cid": int(_ws.get("cid", 0)), "src_loc": int(CustomDuelOps.state(_wd).get("ss_src_loc", -1))})
					var _wst: Dictionary = CustomDuelOps.state(_wd)
					print("  SUMMON_SOURCE_INSIDE p=%d z=%d state=%s cid=%d placed_id=%d native_src=%s resolving=%s" % [_wp, _wz, str(_ws.get("state", "")), int(_ws.get("cid", 0)), CustomDuelOps.zone_id(_wd, _wp, _wz), str(_wst.get("native_src", null) != null), str((_wst.get("resolving_card", null) is Dictionary))])
				print("  SUMMON_SOURCE watch installed")
				continue
			if sop == "expect_summon_source":
				var _we: Dictionary = stp.get("expect", {})
				# PRINT-ONLY: this branch reads its own "expect" and then continues, before the generic per-step check.
				# Saying so here turns a future reader's guess about a swallowed claim into a line.
				if not _we.is_empty():
					print("  STEP EXPECT READ HERE: op 'expect_summon_source' reads its own \"expect\" (keys %s) in this branch and returns before the generic per-step check; nothing is swallowed" % str(_we.keys()))
				if _ss_caps.is_empty():
					print("  !! SUMMON_SOURCE the watch never fired, so this step has nothing to assert about the resolution")
					failures += 1
					guard_failures += 1
					CustomDuelOps.summon_source_watch = Callable()
					continue
				var _wc: Dictionary = _ss_caps[_ss_caps.size() - 1]
				print("  SUMMON_SOURCE INSIDE-READ p=%d z=%d state=%s cid=%d (%d read(s))" % [int(_wc["p"]), int(_wc["z"]), str(_wc["state"]), int(_wc["cid"]), _ss_caps.size()])
				for _wk in ["state", "cid", "src_loc"]:
					if _we.has(_wk):
						_asserted += 1
						_asserted_claim += 1
						_sc_checks += 1
						var _wok: bool = (int(_wc[_wk]) == int(_we[_wk])) if _wk in ["cid", "src_loc"] else (str(_wc[_wk]) == str(_we[_wk]))
						if not _wok:
							failures += 1
							print("  !! SUMMON_SOURCE inside %s=%s, expected %s" % [_wk, str(_wc[_wk]), str(_we[_wk])])
				CustomDuelOps.summon_source_watch = Callable()
				continue
			if eng.invoke_log != null and not eng.invoke_log.is_empty():
				print("  INVOKE_LOG ", ",".join(eng.invoke_log.map(func(a): return "%x" % a)))
			eng.invoke_log = [] if bool(stp.get("log_invoke", false)) else null
			if sop == "set" or sop == "hand_activate":
				var sid2: int = _id(stp["card"])
				var shi: int = CustomDuelOps.find_pile_index_by_id(eng, spp, 11, sid2)
				if shi < 0:
					print("  !! ST_NATIVE ", sop, " card ", sid2, " not in hand")
					guard_failures += 1
					failures += 1
					continue
				var sxi: int = CustomDuelOps.pile_idx(eng, spp, 11, shi)
				eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | (int(stp.get("phase", act.get("phase", 2))) << 1))
				var smask: int = eng.f570450(spp, shi, sxi)
				print("  ST_NATIVE ", sop, " id=", sid2, " mask=0x%x set=%s" % [smask, str((smask & 0x10) != 0)])
				if stp.has("expect_mask_set"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("expect_mask_set") and bool(stp["expect_mask_set"]) != ((smask & 0x10) != 0):
					print("  !! ST_NATIVE expected set-bit ", stp["expect_mask_set"], " mask=0x%x" % smask)
					failures += 1
				# BIT 8 IS "ACTIVATE", bit 0x10 is not. f570450 (duel_port_l.gd:223) builds a hand Spell's mask as
				# 0x10 | (8 if f551c40(...) != 0), so expect_mask_set above was measuring the wrong bit for every
				# hand card: it reads true for a mask of 0x10, where Activate is absent. This key asserts bit 8.
				if stp.has("expect_activate_bit"):
					_asserted += 1
					_sc_checks += 1
					if bool(stp["expect_activate_bit"]) != ((smask & 0x8) != 0):
						print("  !! ST_NATIVE expected activate-bit ", stp["expect_activate_bit"], " mask=0x%x" % smask)
						failures += 1
				eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | ((4 if sop == "set" else 3) << 2))
				eng.m.set_u8(0xa1340f, (11 << 1) | (spp & 1))
				eng.m.set_u8(0xa13410, shi)
				eng.m.set_u16(0xa13404, sxi)
				eng.m.set_u8(0xa1340d, 0)
			elif sop == "activate":
				var az: int = int(stp["z"])
				if az < 5 or az > 9:
					print("  !! ST_NATIVE activate needs z in 5..9")
					guard_failures += 1
					failures += 1
					continue
				var aidx: int = CustomDuelOps.zone_idx(eng, spp, az)
				if aidx == 0:
					print("  !! ST_NATIVE activate: empty zone ", az)
					guard_failures += 1
					failures += 1
					continue
				eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (3 << 2))
				eng.m.set_u8(0xa1340f, (5 << 1) | (spp & 1))
				eng.m.set_u8(0xa13410, az - 5)
				eng.m.set_u16(0xa13404, aidx)
				eng.m.set_u8(0xa1340d, 0)
				print("  ST_NATIVE activate zone=%d id=%d face_up_before=%s" % [az, CustomDuelOps.zone_id(eng, spp, az), str(CustomDuelOps.is_face_up(eng, spp, az))])
			elif sop == "end_phase":
				# run the custom End Phase hooks (turn player = p) like the engine does at the end of the turn
				CustomEffectsTraps.on_end_phase(eng, spp)
				CustomEffectsSpells.on_end_phase(eng, spp)
				CustomEffectsMonsters1.on_end_phase(eng, spp)
				CustomEffectsMonsters2.on_end_phase(eng, spp)
				_idle(duel, 300)
				print("  ST_NATIVE end_phase hooks run: ", _state(eng))
				# SEMANTIC TRAP, named instead of silent: this op calls the four on_end_phase hooks and never
				# CustomCardEffects.on_phase_tick, which is the only caller of _run_delayed_tasks (custom_card_effects.gd:887).
				# A card that arms schedule_delayed therefore CANNOT fire through this op - not "did not fire this time",
				# structurally cannot - and a cell reading "nothing happened" here measures the route, not the card.
				# Reported by the deadcards lane 2026-12-09. Not charged: cells that only want the hooks use this op.
				print("  NOTE st_native end_phase: hooks only. CustomCardEffects.on_phase_tick is NOT called here, so a card using schedule_delayed cannot fire on this route - use the end_phase_tick act kind for delayed tasks (it passes duel and runs the tick).")
				_check_expect(eng, stp)
				continue
			elif sop == "core_summon":
				# A REAL Normal Summon / Set through the player path (core card action handler f53a400, action 0 = Normal
				# Summon, 4 = Set), so a cell can summon and then enter a phase with a later step. Before this op there was
				# no such route: the core_hand_action ACT performs the real summon but ignores act.steps, and next_turn does
				# not pass through any phase, so "summon, then End Phase" could not be written at all.
				# LIMITS, stated so a green here is read for what it is: this op does not answer the Tribute dialog (a
				# Tribute Summon still needs the core_hand_action act with picks), and the end_phase step that usually
				# follows it runs the CUSTOM End Phase hooks, not the engine's own EP transition.
				var cscid: int = _id(stp.get("card", act.get("card", 0)))
				var csp: int = int(stp.get("p", spp))
				var cshi: int = CustomDuelOps.find_pile_index_by_id(eng, csp, 11, cscid)
				if cshi < 0:
					print("  !! CORE_SUMMON card %d is not in p%d hand, so the step summoned nothing" % [cscid, csp])
					guard_failures += 1
					failures += 1
					continue
				var csxi: int = CustomDuelOps.pile_idx(eng, csp, 11, cshi)
				eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | (int(stp.get("phase", 2)) << 1))
				eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (int(stp.get("action", 0)) << 2))
				eng.m.set_u8(0xa1340f, (11 << 1) | (csp & 1))
				eng.m.set_u8(0xa13410, cshi)
				eng.m.set_u16(0xa13404, csxi)
				eng.m.set_u8(0xa1340d, 0)
				var csret: int = eng.f53a400()
				print("  CORE_SUMMON p=%d id=%d action=%d ret=%d ui_pending=%s" % [csp, cscid, int(stp.get("action", 0)), csret, str(duel.ui_pending).substr(0, 120)])
				_idle(duel, 3000)
				if duel.dialog_open != null and not duel.dialog_open.is_empty():
					print("  !! CORE_SUMMON left a dialog open (", str(duel.dialog_open).substr(0, 120), "): this op answers no dialog, so a Tribute Summon needs the core_hand_action act with picks and this step measured nothing past the summon")
					guard_failures += 1
					failures += 1
					continue
				print("  CORE_SUMMON -> ", _state(eng))
				_check_expect(eng, stp)
				continue
			elif sop == "diag_equip":
				# DIAGNOSTIC (print only, no verdict): where the activated card is and whether an equip link exists.
				# "the equip never linked" and "the activated card goes to the GY after resolving" look identical in a
				# board print that only shows occupied zones, so this prints all three facts together.
				for _de in int(stp.get("frames", 5)):
					_idle(duel, 200)
					duel.frame()
				var _dz: Array = []
				for _dz2 in range(5, 11):
					if CustomDuelOps.zone_id(eng, spp, _dz2) != 0:
						_dz.append("%d:%d%s" % [_dz2, CustomDuelOps.zone_id(eng, spp, _dz2), "" if CustomDuelOps.is_face_up(eng, spp, _dz2) else "(fd)"])
				var _dgy: Array = []
				for _dg in CustomDuelOps.pile_count(eng, spp, 14):
					_dgy.append(CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, spp, 14, _dg)))
				var _deq: Dictionary = CustomDuelOps.state(eng).get("equip_links", {})
				print("  DIAG_EQUIP after=%df p%d st_zones=%s gy=%s equip_links=%s | %s" % [int(stp.get("frames", 5)), spp, str(_dz), str(_dgy), str(_deq), _state(eng).substr(0, 200)])
				continue
			elif sop == "place_after_setup":
				# A continuous effect that destroys its OWN card during the setup enforce pass (2761 Thunder Nyan Nyan) leaves
				# no delta to measure: the fixture's field entry is already in the GY on the before: line, and summon_post does
				# not help because the enforce pass runs after that placement too (measured by the deadcards lane). Place the
				# card AFTER setup through the engine's own summon route, and print the board on both sides of the placement, so
				# the destruction is a measured delta and not a declared static claim.
				var pac: int = _id(stp["card"])
				var pap: int = int(stp.get("p", spp))
				print("  PLACE_AFTER_SETUP before card=%d p=%d | %s" % [pac, pap, _state(eng)])
				var pahi: int = CustomDuelOps.find_pile_index_by_id(eng, pap, CustomDuelOps.LOC_HAND, pac)
				if pahi < 0:
					print("  !! PLACE_AFTER_SETUP: card %d is in no hand of p%d, so nothing is placed and every expect below measures an empty board" % [pac, pap])
					guard_failures += 1
					failures += 1
					continue
				var paret: int = CustomDuelOps.special_summon_from_pile(eng, pap, CustomDuelOps.LOC_HAND, pahi, pap, true, false)
				_idle(duel, 2000)
				for _pf in int(stp.get("frames", 10)):
					duel.frame()
				print("  PLACE_AFTER_SETUP after ret=%d | %s" % [paret, _state(eng)])
				_check_expect(eng, stp)
				continue
			elif sop == "send_gy" or sop == "destroy":
				# Remove the card in S/T/monster zone z of player p through the engine route (send_zone_to_gy) or the
				# destroy route (destroy_zone), then let the frames run so the engine's controller recalculation settles.
				var rz: int = int(stp["z"])
				if sop == "send_gy":
					CustomDuelOps.send_zone_to_gy(eng, spp, rz)
				else:
					CustomDuelOps.destroy_zone(eng, spp, rz)
				_idle(duel, 2000)
				for _rf in int(stp.get("frames", 60)): duel.frame()
				print("  ST_NATIVE ", sop, " z=", rz, " -> ", _state(eng))
				_check_expect(eng, stp)
				continue
			elif sop == "require_st":
				# sweep helper: skip the whole scenario unless the card is a custom-handled Spell/Trap
				var rid: int = _id(stp["card"])
				var rhi: int = CustomDuelOps.find_pile_index_by_id(eng, spp, 11, rid)
				var rxi: int = CustomDuelOps.pile_idx(eng, spp, 11, rhi) if rhi >= 0 else 0
				var rty: int = CustomDuelOps.ctype(eng, rxi) if rxi > 0 else -1
				if rty != 0x15 and rty != 0x16 or not CustomCardEffects.handles(rid):
					print("  SWEEP_SKIP id=%d type=0x%x handled=%s" % [rid, rty, str(CustomCardEffects.handles(rid))])
					break
				continue
			elif sop == "sweep_probe":
				# sweep helper: native on-field menu mask of the set card (zone 5) plus the custom layer's own can_activate verdict
				var wz := 5
				# Field Spells are set into the field zone (10), not S/T zone 5: locate the scenario card first
				var wcard: int = _id(stp.get("card", act.get("card", 0))) if (stp.has("card") or act.has("card")) else 0
				if wcard > 0 and CustomDuelOps.zone_id(eng, spp, 5) != wcard and CustomDuelOps.zone_id(eng, spp, 10) == wcard:
					wz = 10
				eng.m.set_u32(0xa161a4, spp)
				eng.m.set_u32(0xa161a8, 5)
				eng.m.set_u32(0xa161ac, wz - 5)
				var widx: int = CustomDuelOps.zone_idx(eng, spp, wz)
				var wmask: int = eng.f5710d0(0, 0, widx)
				var wid: int = CustomDuelOps.zone_id(eng, spp, wz)
				var wca: bool = CustomCardEffects.can_activate(eng, spp, wid, CustomDuelOps.LOC_FIELD_ST, wz, {})
				var wfd: bool = not CustomDuelOps.is_face_up(eng, spp, wz)
				var wty: int = CustomDuelOps.ctype(eng, widx)
				var wver := "ok"
				if str(stp.get("label", "")) == "set":
					if (wmask & 8) != 0 and wty == 0x15:
						wver = "BAD_TRAP_ACTIVATE_ON_SET_TURN"
				else:
					if wca and (wmask & 8) == 0:
						wver = "BAD_NO_ACTIVATE_BUT_CAN_ACTIVATE"
					elif not wca and (wmask & 8) == 0:
						wver = "no_activate_condition_unmet"
					elif (not wca) and (wmask & 8) != 0:
						wver = "mask_has_activate_but_can_activate_false"
				print("  SWEEP id=%d type=%s label=%s face_down=%s mask=0x%x activate_bit=%s custom_can_activate=%s turn=%d VERDICT=%s" % [wid, "trap" if wty == 0x15 else "spell", str(stp.get("label", "")), str(wfd), wmask, str((wmask & 8) != 0), str(wca), CustomDuelOps.turn_number(eng), wver])
				if wver.begins_with("BAD"):
					failures += 1
				_asserted += 1
				_sc_checks += 1  # scope2: the sweep verdict is a real comparison that can go red, so it must register as a check (trap-15 rule)
				continue
			elif sop == "standby_probe":
				# Run the engine's own Standby Phase handler for the turn player (f577670) once from its first state and report
				# whether it ended at once (return 1 = Standby skipped) and whether the skip flag was consumed.
				var sbp: int = int(stp.get("p", p))
				eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xf) | sbp | (1 << 1))
				eng.m.set_u8(0xa133fc, 0)
				var flag_before: bool = (eng.m.u8(DuelMem.pl(sbp) + 0xc) & 2) != 0
				var sbret: int = eng.f577670()
				var flag_after: bool = (eng.m.u8(DuelMem.pl(sbp) + 0xc) & 2) != 0
				print("  STANDBY_PROBE p=%d flag_before=%s ret=%d (1=skipped) flag_after=%s state=%d" % [sbp, str(flag_before), sbret, str(flag_after), eng.m.u8(0xa133fc)])
				if stp.has("expect_ret"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("expect_ret") and int(stp["expect_ret"]) != sbret:
					print("  !! STANDBY_PROBE expected ret ", stp["expect_ret"], " got ", sbret)
					failures += 1
				if stp.has("expect_flag_after"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("expect_flag_after") and bool(stp["expect_flag_after"]) != flag_after:
					print("  !! STANDBY_PROBE expected flag_after ", stp["expect_flag_after"], " got ", flag_after)
					failures += 1
				continue
			elif sop == "next_turn":
				# Real turn start: bump the turn counter, flip the turn player and run the engine's own turn-start
				# command (0x01, f54bab0), which is what arms face-down S/T activation (zone+0x8f bit 1).
				# The phase this step writes is a DEFAULT, not a declaration: 2 is Main Phase 1, and a step that does not
				# say which phase it wants still gets one. The line below names the phase it wrote and says out loud
				# when the fixture declared none, so it is true read on its own - a sweep that never states a phase is
				# a sweep plus an assumption, not a sweep.
				var tnph: int = int(stp.get("phase", 2))
				var tnph_declared: bool = stp.has("phase")
				for _tn in int(stp.get("n", 2)):
					var tnp: int = 1 - (eng.m.u8(0xa133f2) & 1)
					eng.m.set_u16(0xa133f0, eng.m.u16(0xa133f0) + 1)
					eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xf) | tnp | (tnph << 1))
					eng.issue((tnp << 15) | 0x01, 0, 0, 0)
					_idle(duel, 500)
				print("  ST_NATIVE turn -> %d turn_player=%d | LANDS AFTER phase %s%s: the phase byte was written and the turn-start command issued, so this did NOT pass through any phase transition (use engine_standby when a per-phase effect must actually run)" % [CustomDuelOps.turn_number(eng), eng.m.u8(0xa133f2) & 1, PHASE_FIELD_NAMES.get(tnph, "field %d" % tnph), "" if tnph_declared else " (default, fixture declares none)"])
				_check_expect(eng, stp)
				continue
			elif sop == "battle_rec":
				# Arm the engine's battle record (0xa114c0) as "player P's monster in zone Z declared an attack",
				# and optionally the zone flag a Tribute Summon writes, so a set-trap window is measurable without
				# driving a real attack through the AI.
				var brp: int = int(stp.get("p", 1))
				var brz: int = int(stp.get("z", 0))
				var brd: int = int(stp.get("dp", 0))
				var brdz: int = int(stp.get("dz", 0))
				var bval: int = (brp & 1) | ((brd & 1) << 1) | ((brz & 7) << 8) | ((brdz & 7) << 11)
				eng.m.set_u32(0xa114c0, bval)
				if bool(stp.get("tribute", false)):
					CustomDuelOps.set_zflag_net(eng, brp & 1, brz, "tribute_summoned", true)
				print("  BATTLE_REC p=%d z=%d dp=%d dz=%d tribute=%s -> 0x%x" % [brp, brz, brd, brdz, str(stp.get("tribute", false)), bval])
			elif sop == "chain_entry":
				# BUILD A REAL CHAIN LINK, not a cell that pretends one exists. negate_chain_entry() decodes
				# u16(entry+2) as (player | zone<<4) and destroys that zone, so a negate cell with no entry was
				# asserting an artifact: target_link -1 early-returns and 0 pointed at whatever zeroed memory named.
				# Write link <idx> the way the engine's own activation writes it and set the chain count, so the
				# engine's activation path builds its ctx from a live entry and the negate has something to negate.
				var cep: int = int(stp.get("p", 1))
				var cez: int = int(stp.get("z", 0))
				var cecid: int = int(stp.get("card", 0))
				var ceidx: int = int(stp.get("idx", 0))
				var cebase: int = 0xa15e80 + ceidx * 0x14
				eng.m.set_u16(cebase + 2, (cep & 1) | ((cez & 0x3f) << 4))
				eng.m.set_u8(cebase + 4, 0)
				eng.m.set_u8(cebase + 6, cep & 1)
				eng.m.set_u8(cebase + 7, cez & 0x3f)
				eng.m.set_u16(0xa15fc0, ceidx + 1)
				print("  CHAIN_ENTRY link %d -> target p%d z%d (card %d) entry+2=0x%x count=%d" % [ceidx, cep & 1, cez, cecid, eng.m.u16(cebase + 2), eng.m.u16(0xa15fc0)])
			elif sop == "st_menu":
				# native on-field S/T menu mask (f5710d0 -> f570e50) for the card in zone z (5..9); 0x4 etc per engine, bits checked by mask_has/mask_not
				var mz: int = int(stp["z"])
				eng.m.set_u32(0xa161a4, spp)
				eng.m.set_u32(0xa161a8, 5)
				eng.m.set_u32(0xa161ac, mz - 5)
				var midx: int = CustomDuelOps.zone_idx(eng, spp, mz)
				var fm: int = eng.f5710d0(0, 0, midx)
				print("  ST_NATIVE st_menu z=%d id=%d turn=%d face_up=%s mask=0x%x" % [mz, CustomDuelOps.zone_id(eng, spp, mz), CustomDuelOps.turn_number(eng), str(CustomDuelOps.is_face_up(eng, spp, mz)), fm])
				# A DECLARED MASK CHECK IS THE CELL'S ASSERTION. It is a claim about a value the step just read, so it
				# counts in _asserted - cells whose only check was a mask read UNASSERTED - and it is NOT a guard:
				# counting it as one printed UNDECLARED GUARD for every cell that merely measured the mask, and made
				# a control that fails on exactly this check read CONTROL BROKEN.
				if stp.has("mask_has"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("mask_has") and (fm & int(stp["mask_has"])) != int(stp["mask_has"]):
					print("  !! ST_NATIVE st_menu missing bits 0x%x (mask 0x%x)" % [int(stp["mask_has"]), fm])
					failures += 1
				if stp.has("mask_not"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("mask_not") and (fm & int(stp["mask_not"])) != 0:
					print("  !! ST_NATIVE st_menu has forbidden bits 0x%x (mask 0x%x)" % [fm & int(stp["mask_not"]), fm])
					failures += 1
				continue
			elif sop == "direct_attack":
				# AN ATTACK ON THE PLAYER, not on a monster zone.
				# "attack" clicks the defender's MONSTER ZONE and prints f570cb0, which is the ATTACKER's action mask
				# (bit 0x4 = "can attack", duel_port_m.gd:1111) - identical for a vanilla and for a direct attacker, so it
				# says nothing about which target the engine considers legal. The engine decides directness itself:
				# f571600(p,z) is its own predicate (hardcoded ids + CustomCardEffects.can_direct_attack, duel_port_m.gd:180)
				# and an empty opponent board forces it (f5431b0(1-p) == 0 -> 0xa114c0 bit 4). When the attacker may attack
				# directly the battle machine (f572340 state 1 -> 10) opens "Attack directly?" (msg 0xdf) and the answer at
				# 0xa16178 routes to _m_battle_direct, which sets 0xa114c0 |= 0x2804. This op prints that predicate BEFORE
				# the declaration, declares with NO zone click at all, answers the 0xdf window YES as the cell's own
				# declaration (credited, so the cell is not accused of letting the engine answer its own window) and prints
				# the route bit afterwards. Keys: p, z, frames, bp_ans, dlg_ans, settle, expect_legal, expect_route, mask_has.
				var dap: int = spp
				var daz: int = int(stp.get("z", 0))
				var dtp: int = eng.m.u8(0xa133f2) & 1
				var dph: int = (eng.m.u8(0xa133f2) >> 1) & 7
				if dtp != dap or (dph != 2 and dph != 4):
					print("  !! ST_NATIVE direct_attack: need main phase of player ", dap, " (turn=", dtp, " phase=", dph, ")")
					guard_failures += 1
					failures += 1
					continue
				if eng.m.u16(0xa133f0) == 0:
					print("  !! ST_NATIVE direct_attack: turn 0 has no Battle Phase (f571d30); run a next_turn step first")
					guard_failures += 1
					failures += 1
					continue
				var dleg: bool = int(eng.f571600(dap, daz)) != 0
				var dopp: int = int(eng.f5431b0(1 - dap))
				var dmask: int = eng.f570cb0(CustomDuelOps.zone_idx(eng, dap, daz), dap)
				print("  ST_NATIVE direct_attack legal=%s f571600=%d opp_monsters=%d atk_mask=0x%x id=%d atk=%d" % [str(dleg), int(eng.f571600(dap, daz)), dopp, dmask, CustomDuelOps.zone_id(eng, dap, daz), CustomDuelOps.eff_atk(eng, dap, daz)])
				if stp.has("expect_legal"):
					_asserted += 1
					_sc_checks += 1
					if bool(stp["expect_legal"]) != dleg:
						print("  !! ST_NATIVE direct_attack expected legal=", stp["expect_legal"], " f571600=", int(eng.f571600(dap, daz)))
						failures += 1
				if stp.has("mask_has"):
					_asserted += 1
					_sc_checks += 1
					if (dmask & int(stp["mask_has"])) != int(stp["mask_has"]):
						print("  !! ST_NATIVE direct_attack attack mask missing bits 0x%x (mask 0x%x)" % [int(stp["mask_has"]), dmask])
						failures += 1
				print("  ST_NATIVE direct_attack entry lp0=%d lp1=%d turn_p=%d phase=%d turn=%d" % [CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1), dtp, dph, eng.m.u16(0xa133f0)])
				var ddeclared := false
				var ddframe := 0
				var dlast := ""
				var droute_seen := false
				eng.m.set_u8(0xa133fc, 10)
				for df in int(stp.get("frames", 200)):
					var dcurph: int = (eng.m.u8(0xa133f2) >> 1) & 7
					# NO zone click: the target is the player, and a hover on a monster zone is exactly the zone-target
					# route this op exists to stay off. The frame input is empty on every frame.
					duel.set_frame_input(0, 0, {}, -1)
					duel.frame()
					if not duel.dialog_open.is_empty():
						var dmsg: int = int(duel.dialog_open.get("msg", -1))
						if dcurph == 3 and dmsg == 0xdf:
							_log_prompt(duel, "dlg")
							_credit_declared("answers", _window_sig(duel, "dlg"))
							droute_seen = true
							print("  ST_NATIVE direct_attack answers msg 0xdf literal='%s' YES as this cell's declaration" % _dlg_pack_text(0xdf))
							_answer(duel, 1)
						elif dcurph != 3:
							_answer(duel, int(stp.get("bp_ans", 0)))
						elif stp.has("dlg_ans"):
							_answer(duel, int(stp["dlg_ans"]), "dlg_ans")
					if not duel.list_open.is_empty() and stp.has("list_ans"):
						_close_list_like_window(duel, stp); duel.list_gone()
					if not duel.ui_pending.is_empty() and stp.has("ui_ans"):
						duel.ui_answer(int(stp["ui_ans"]))
					if not ddeclared and dcurph == 3 and (eng.m.u8(0xa133f2) & 1) == dap:
						ddeclared = true
						ddframe = df
						var daidx: int = CustomDuelOps.zone_idx(eng, dap, daz)
						eng.m.set_u32(0xa161a4, dap)
						eng.m.set_u32(0xa161a8, 0)
						eng.m.set_u32(0xa161ac, daz)
						eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (2 << 2))
						eng.m.set_u8(0xa1340f, (0 << 1) | (dap & 1))
						eng.m.set_u8(0xa13410, daz)
						eng.m.set_u16(0xa13404, daidx)
						eng.m.set_u8(0xa1340d, 0)
						var dret: int = eng.f53a400()
						print("  ST_NATIVE direct_attack declared z=%d id=%d atk=%d ret=%d sb=%d" % [daz, CustomDuelOps.zone_id(eng, dap, daz), CustomDuelOps.eff_atk(eng, dap, daz), dret, eng.m.u8(0xa133f4)])
					var dsn := _state(eng)
					if dsn != dlast:
						print("  ST_NATIVE direct_attack f%d %s" % [df, dsn])
						dlast = dsn
					if ddeclared and df - ddframe >= 4 and dcurph == 3 and ((eng.m.u16(0xa133f2) >> 7) & 0xff) == 1 and eng.m.u8(0xa133f4) <= 1 and duel.dialog_open.is_empty() and duel.ui_pending.is_empty() and df > int(stp.get("settle", 25)):
						break
				if not ddeclared:
					print("  !! ST_NATIVE direct_attack: never reached a Battle Phase for player ", dap, " (", _state(eng), ")")
					guard_failures += 1
					failures += 1
				var droute: int = eng.m.u32(0xa114c0) & 0x4
				print("  ST_NATIVE direct_attack route a114c0=0x%x direct_bit=%d msg_df_seen=%s lp0=%d lp1=%d" % [eng.m.u32(0xa114c0), droute, str(droute_seen), CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1)])
				if stp.has("expect_route"):
					_asserted += 1
					_sc_checks += 1
					if bool(stp["expect_route"]) != (droute != 0):
						print("  !! ST_NATIVE direct_attack expected route direct=%s, a114c0=0x%x" % [str(bool(stp["expect_route"])), eng.m.u32(0xa114c0)])
						failures += 1
				_check_expect(eng, stp)
				continue
			elif sop == "attack" or sop == "p_attack":
				# Native attack declaration. Enters the Battle Phase through the engine's outer state machine
				# (main-phase handler f576e40 -> "to Battle Phase?" dialog 0xe5 answered 0 = Battle; 1 = next
				# phase, 2 = back to main), picks the attacker with the field-menu attack action (mask bit 2 ->
				# f53a400 action 2, the same entry the UI menu uses), then the engine's own battle sub-state
				# machine (f575e50 dispatch) runs on real frames with a cursor click on the target zone. The
				# chain/response window is the engine's own. Note f571d30: no Battle Phase on turn 0, so a
				# next_turn step must run first when the scenario starts the duel.
				# cpu:true - the step starts from OUR main phase instead: it answers the phase dialog with
				# end_ans (default 1 = end the turn), then the engine's own CPU turn runs (its AI, f57eb90,
				# declares the attacks) while the op only pumps frames and answers the defender's windows
				# (dlg_ans / list_ans). p is the attacking player (the CPU).
				var ap: int = spp
				var az2: int = int(stp.get("z", 0))
				var dz2: int = int(stp.get("dz", -1))
				var cpu_atk: bool = bool(stp.get("cpu", false))
				var tp2: int = eng.m.u8(0xa133f2) & 1
				var ph2: int = (eng.m.u8(0xa133f2) >> 1) & 7
				var want_tp: int = (1 - ap) if cpu_atk else ap
				if tp2 != want_tp or (ph2 != 2 and ph2 != 4):
					print("  !! ST_NATIVE attack: need main phase of player ", want_tp, " (turn=", tp2, " phase=", ph2, ")")
					guard_failures += 1
					failures += 1
					continue
				if not cpu_atk and eng.m.u16(0xa133f0) == 0:
					print("  !! ST_NATIVE attack: turn 0 has no Battle Phase (f571d30); run a next_turn step first")
					guard_failures += 1
					failures += 1
					continue
				var declared := false
				var dframe := 0
				var alast := ""
				var adbg: bool = stp.get("dbg", false)
				# p_attack: THE SAME BOARD, WITH THE DECLARATION COMING FROM THE INPUT INSTEAD OF A WRITE.
				# "attack" writes 0xa13408/0f/10/04 and calls f53a400 itself, so a cell that goes green through it
				# has proved the board and the resolution but nothing about the route a player takes to declare.
				# p_attack writes none of those: the cursor sits on the attacker with the click+confirm press
				# held, f53a1a0 picks the action out of the mask and f571530 calls f53a400 action 2. The
				# declaration is then READ back from the engine, never assumed. "attack" stays beside it as the
				# negative control: it must reach the same board without any input on the attacker, so a red on
				# p_attack is a statement about the route and not about the card.
				var input_declare: bool = sop == "p_attack"
				var adecl_frames: int = 0
				var adlg_seq: int = 0   # dlg_ans as a sequence: how many windows this step has answered
				var alp_entry: int = eng.m.u8(0xa133f2)
				print("  ST_NATIVE %s entry lp0=%d lp1=%d turn_p=%d phase=%d turn=%d sb=%d" % [sop, CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1), alp_entry & 1, (alp_entry >> 1) & 7, eng.m.u16(0xa133f0), eng.m.u8(0xa133f4)])
				var aframes: int = int(stp.get("frames", 200))
				# jump the main-phase handler to its "to Battle Phase?" question (0xe5, or 0xe6 on turn 0).
				# cpu mode keeps auto_answer interactive (-1) so every dialog really opens: the phase dialog
				# gets end_ans (default 1 = end the turn), a response window (0xa16092 bit 0x40, kind in
				# 0xa1608a) gets 1 when its kind is in win_kinds (default [0x10] = attack declaration) and 0
				# otherwise; an accepted window then needs a cursor pick of the S/T zone (pick_i, loc 5).
				eng.m.set_u8(0xa133fc, 10)
				var win_kinds: Array = []
				for wkx in stp.get("win_kinds", [16]):
					win_kinds.append(int(wkx))
				if cpu_atk:
					duel.auto_answer = int(stp.get("win_auto", -1))
				for af in aframes:
					var curph: int = (eng.m.u8(0xa133f2) >> 1) & 7
					var hov := {}
					var pressed := 0
					if input_declare and not declared and curph == 3 and (eng.m.u8(0xa133f2) & 1) == ap and adecl_frames < 4:
						# The attacker touch. Three held frames is the measured minimum: frame 1 the hover arms
						# 0xa1340a, frame 2 f53a1a0 step 0 picks the first action of 0x59df1c into bits 2-5 of
						# 0xa13408, frame 3 step 1 sets bit 1 because f579890 is 0xa114a8 & 0x201 - the click bit
						# itself. Released earlier the action is picked and never executed.
						hov = {"p": ap, "loc": 0, "i": az2, "card": CustomDuelOps.zone_idx(eng, ap, az2)}
						pressed = 0x201
						adecl_frames += 1
					elif not cpu_atk and curph == 3 and declared and dz2 >= 0:
						hov = {"p": 1 - ap, "loc": 0, "i": dz2, "card": eng.f5419b0(1 - ap, 0, dz2)}
						pressed = 0x200
					# 0xc0, not 0x40: the engine sets 0x80 and CLEARS 0x40 when the response window is an attack
					# declaration (duel_port_l.gd:1104; measured a16092=0x80, a16091=0x11, kind 0x10). Testing only
					# 0x40 meant this op never clicked the Set trap in that state - chain count stayed 1 and both
					# boards were byte-identical for 700 frames: waiting, not resolving. Every attack-declaration
					# cell rests on this op, so a cell where the engine used 0x80 was silently not exercising it.
					if cpu_atk and (eng.m.u16(0xa16092) & 0xc0) != 0:
						var wstate: int = eng.m.u8(0xa16091)
						if wstate >= 10 and wstate < 0xf0 and (eng.m.u16(0xa1608a) & 0x3f) in win_kinds:
							var pi: int = int(stp.get("pick_i", 0))
							hov = {"p": 1 - ap, "loc": 5, "i": pi, "card": eng.f541a90(1 - ap, 5, pi)}
							pressed = 0x200
					if stp.has("eff_pick") and eng.m.u16(0xa15fc0) > 0 and eng.m.u8(0xa16091) != 0:
						var epk: Dictionary = stp["eff_pick"]
						var epp: int = int(epk.get("p", 0))
						var epl: int = int(epk.get("loc", 0))
						var epi: int = int(epk.get("i", 0))
						hov = {"p": epp, "loc": epl, "i": epi, "card": eng.f541a90(epp, epl, epi)}
						pressed = 0x200
					duel.set_frame_input(pressed, 0, hov, -1)
					duel.frame()
					if not duel.dialog_open.is_empty():
						if cpu_atk:
							# A DECLARED ANSWER IS STILL DECLARED WHEN THE OP TYPES IT. This path answers every dialog
							# itself, so a cell that declared win_kinds / end_ans had its answer delivered here and was
							# then accused of letting the engine choose (measured 2026-12-09: 1056 Mirror Force green with
							# two AUTO-ANSWERED lines, msg 230 end-of-turn and msg 183 battle-declared). Credit ONLY when
							# the cell declared the key: an answer this op made up from its own default stays accused,
							# which is the honest half of the same rule.
							if (eng.m.u16(0xa16092) & 0xc0) != 0:
								var wk: int = eng.m.u16(0xa1608a) & 0x3f
								if stp.has("win_kinds"):
									_credit_declared("win_kinds", _window_sig(duel, "dlg"))
								_answer(duel, 1 if wk in win_kinds else 0)
							else:
								# end our turn (1 = advance); the CPU turn then runs natively
								if stp.has("end_ans"):
									_credit_declared("end_ans", _window_sig(duel, "dlg"))
								_answer(duel, int(stp.get("end_ans", 1)))
						elif curph != 3:
							# "to Battle Phase?" -> 0 = Battle
							_answer(duel, int(stp.get("bp_ans", 0)))
						elif stp.has("dlg_ans"):
							var da_v: Variant = stp["dlg_ans"]
							if typeof(da_v) == TYPE_ARRAY and not (da_v as Array).is_empty():
								# dlg_ans AS A SEQUENCE (additive: an int keeps the old behaviour, one answer for every window). One value
								# cannot answer two windows that need opposite answers, and 3248 Masked HERO Anki opens exactly that pair on
								# one attack: the engine's "Attack directly?" (msg 0xdf, opened because the card may attack directly) needs
								# NO so the battle is fought against the monster, and the card's own "add a Change Quick-Play Spell?" at
								# battle end needs YES. Declared as a list the values are consumed in the order the windows open; the last
								# value answers any further window. No existing fixture declares a list here.
								var da_arr: Array = da_v
								var da_val: int = int(da_arr[mini(adlg_seq, da_arr.size() - 1)])
								print("  ST_NATIVE dlg_ans sequence #%d -> %d (of %s)" % [adlg_seq, da_val, str(da_arr)])
								adlg_seq += 1
								_answer(duel, da_val)
							else:
								_answer(duel, int(da_v))
					if not duel.list_open.is_empty() and stp.has("list_ans"):
						_close_list_like_window(duel, stp); duel.list_gone()
					if not duel.ui_pending.is_empty() and stp.has("ui_ans"):
						duel.ui_answer(int(stp["ui_ans"]))
					if cpu_atk and not declared and (eng.m.u32(0xa114c0) != 0 or ((eng.m.u16(0xa133f2) >> 7) & 0xff) > 1):
						# the CPU declared an attack by itself
						declared = true
						dframe = af
						print("  ST_NATIVE cpu attack declared at af%d: a114c0=%x" % [af, eng.m.u32(0xa114c0)])
					if input_declare and curph == 3 and not declared and (eng.m.u8(0xa133f2) & 1) == ap and (eng.m.u8(0xa133f4) >= 2 or eng.m.u32(0xa114c0) != 0):
						# The engine declared it: f53a400 action 2 set the battle object going (state >= 2) or wrote
						# the attacker into 0xa114c0. Nothing here writes either register.
						declared = true
						dframe = af
						print("  ST_NATIVE p_attack DECLARED BY INPUT af%d sb=%d a114c0=%x a13408=0x%x a1340a=0x%x" % [af, eng.m.u8(0xa133f4), eng.m.u32(0xa114c0), eng.m.u32(0xa13408), eng.m.u16(0xa1340a)])
					if not cpu_atk and not input_declare and curph == 3 and not declared and (eng.m.u8(0xa133f2) & 1) == ap:
						declared = true
						var aidx2: int = CustomDuelOps.zone_idx(eng, ap, az2)
						eng.m.set_u32(0xa161a4, ap)
						eng.m.set_u32(0xa161a8, 0)
						eng.m.set_u32(0xa161ac, az2)
						var amask: int = eng.f570cb0(aidx2, ap)
						print("  ST_NATIVE attack z=%d id=%d atk=%d mask=0x%x" % [az2, CustomDuelOps.zone_id(eng, ap, az2), CustomDuelOps.eff_atk(eng, ap, az2), amask])
						if stp.has("mask_has"):
							_asserted += 1
							_sc_checks += 1
						if stp.has("mask_has") and (amask & int(stp["mask_has"])) != int(stp["mask_has"]):
							print("  !! ST_NATIVE attack mask missing bits 0x%x (mask 0x%x)" % [int(stp["mask_has"]), amask])
							failures += 1
						eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (2 << 2))
						eng.m.set_u8(0xa1340f, (0 << 1) | (ap & 1))
						eng.m.set_u8(0xa13410, az2)
						eng.m.set_u16(0xa13404, aidx2)
						eng.m.set_u8(0xa1340d, 0)
						var aret: int = eng.f53a400()
						print("  ST_NATIVE attack action ret=", aret, " sb=", eng.m.u8(0xa133f4), " a114c0=%x" % eng.m.u32(0xa114c0))
					if adbg and af < int(stp.get("dbg_frames", 60)):
						print("  ST_DBG af%d ph=%d os=%d st=%d ti=%d/%d bi=%d sb=%d a114c0=%x a16178=%d win=%x ch=%x s91=%d cn=%d s8aa=%x s8ae=%x ui=%s dlg=%s lst=%s %s" % [af, curph, eng.m.u8(0xa16180), eng.m.u8(0xa133fc), eng.m.u8(0xa13438), eng.m.u8(0xa13439), (eng.m.u16(0xa133f2) >> 7) & 0xff, eng.m.u8(0xa133f4), eng.m.u32(0xa114c0), eng.m.u16(0xa16178), eng.m.u16(0xa16092), eng.m.u16(0xa15fce), eng.m.u8(0xa16091), eng.m.u16(0xa15fc0), eng.m.u16(0xa160aa), eng.m.u16(0xa160ac), str(duel.ui_pending).substr(0,50), str(duel.dialog_open).substr(0,50), str(duel.list_open).substr(0,60), _state(eng)])
					var asn := _state(eng)
					if asn != alast:
						print("  ST_NATIVE af%d %s" % [af, asn])
						alast = asn
					# Done when the battle sub-state index is back at entry 1 (f572100 attacker pick):
					# every table handler reuses 0xa133f4 as scratch, so sb==1 alone fires mid-resolution.
					# cpu mode: done when the CPU's battle ends (sub-state 12+ = end-of-battle, or phase left 3).
					if declared and cpu_atk and af - dframe >= 5 and (curph != 3 or ((eng.m.u16(0xa133f2) >> 7) & 0xff) >= 12):
						break
					if declared and not cpu_atk and curph == 3 and ((eng.m.u16(0xa133f2) >> 7) & 0xff) == 1 and eng.m.u8(0xa133f4) <= 1 and af > int(stp.get("settle", 30)) and duel.dialog_open.is_empty() and duel.ui_pending.is_empty():
						# attack resolution finished, back to picking attackers
						break
				# expect_refused: a cell whose whole claim is that the declaration is REFUSED says so with this key,
				# and then the non-attack IS the measurement instead of a guard. Off by default - a step that does not
				# declare it takes the branch below unchanged, so every cell that existed before this key reads exactly
				# as it did (checked against zz_anki_3248_direct, which declares p_attack and no such key).
				# Both directions are checked: declaring the key and having the attack go through is a failure, and so
				# is expect_refused=false on a step whose attack never happened.
				if stp.has("expect_refused"):
					_asserted += 1
					_sc_checks += 1
					var want_refused: bool = bool(stp["expect_refused"])
					if want_refused == declared:
						print("  !! ST_NATIVE attack: step declared expect_refused=%s but the declaration %s (%s)" % [str(want_refused), "went through" if declared else "never reached a Battle Phase", _state(eng)])
						failures += 1
					else:
						print("  .. ST_NATIVE attack expect_refused=%s: the declaration %s, which is what the step claims" % [str(want_refused), "went through" if declared else "never reached a Battle Phase"])
				elif not declared:
					print("  !! ST_NATIVE attack: ", "CPU never declared an attack" if cpu_atk else "never reached a Battle Phase for player %d" % ap, " (", _state(eng), ")")
					guard_failures += 1
					failures += 1
				print("  ST_NATIVE after attack: ", _state(eng), " os=", eng.m.u8(0xa16180), " st=", eng.m.u8(0xa133fc), " sb=", eng.m.u8(0xa133f4))
				print("  ST_NATIVE %s result lp0=%d lp1=%d a114c0=0x%x p0field0=%d p1field0=%d" % [sop, CustomDuelOps.get_lp(eng, 0), CustomDuelOps.get_lp(eng, 1), eng.m.u32(0xa114c0), CustomDuelOps.zone_id(eng, 0, 0), CustomDuelOps.zone_id(eng, 1, 0)])
				print("  ST_DIAG eq0=", eng.m.u16(DuelMem.zone(0,0)+0x88), " link0=%x" % eng.m.u16(DuelMem.zone(0,0)+8), " atk0=", CustomDuelOps.eff_atk(eng,0,0), " s90=", eng.m.u8(0xa16090), " pend=", eng.m.u16(0xa15fc2), " s5cf=", eng.m.u8(0xa15fcf), " s5fce=", eng.m.u16(0xa15fce), " s91=", eng.m.u8(0xa16091), " s92=%x" % eng.m.u16(0xa16092), " s8a=%x" % eng.m.u16(0xa1608a), " s8c=%x" % eng.m.u32(0xa1608c), " chain_n=", eng.m.u16(0xa15fc0), " s178=", eng.m.u16(0xa16178), " unported_duel=", duel.unported_calls, " unported_eng=", eng.unported_calls)
				_check_expect(eng, stp)
				continue
			elif sop == "mask":
				# native hand-menu mask of a hand card (0x1 Normal, 0x10 Set, others per engine); checks bits
				var mhi: int = CustomDuelOps.find_pile_index_by_id(eng, spp, 11, _id(stp["card"]))
				if mhi < 0:
					print("  !! ST_NATIVE mask: card not in hand")
					guard_failures += 1
					failures += 1
					continue
				var mmask: int = eng.f570450(spp, mhi, CustomDuelOps.pile_idx(eng, spp, 11, mhi))
				print("  ST_NATIVE mask id=%s mask=0x%x" % [str(stp["card"]), mmask])
				if stp.has("mask_has"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("mask_has") and (mmask & int(stp["mask_has"])) != int(stp["mask_has"]):
					print("  !! ST_NATIVE mask missing bits 0x%x" % int(stp["mask_has"]))
					failures += 1
				if stp.has("mask_not"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("mask_not") and (mmask & int(stp["mask_not"])) != 0:
					print("  !! ST_NATIVE mask has forbidden bits 0x%x" % (mmask & int(stp["mask_not"])))
					failures += 1
				continue
			elif sop == "discard":
				# real discard of a hand card (goes through the effect ops, fires send-to-GY hooks)
				var dhi: int = CustomDuelOps.find_pile_index_by_id(eng, spp, 11, _id(stp["card"]))
				if dhi >= 0:
					# trigger default 0 matches this step's history, but note the step's comment above claims hooks fire:
					# with trigger 0 the engine's discard activation is suppressed for effect ids 0x215/0x1ce
					# (custom_duel_ops.gd:1702). Declare "trigger": 1 when the cell means a real in-duel discard.
					CustomDuelOps.discard_hand_slot(eng, spp, dhi, int(stp.get("trigger", 0)))
				_idle(duel, 2000)
				print("  ST_NATIVE discard -> ", _state(eng))
				_check_expect(eng, stp)
				continue
			elif sop == "expect_fd":
				# This op IS the check (trap 15): it reads a zone and compares it to the declared card/want, so it
				# counts in _asserted AND _sc_checks and never touches guard_failures.
				var ez: int = int(stp["z"])
				var okfd: bool = CustomDuelOps.zone_id(eng, spp, ez) == _id(stp["card"]) and not CustomDuelOps.is_face_up(eng, spp, ez)
				print("  ST_NATIVE expect_fd z=%d card=%s -> %s" % [ez, str(stp["card"]), str(okfd)])
				# scope2: a declared expect_fd IS the cell assertion (same rule as mask_has/mask_not, trap 15): it counts in
				# _asserted AND _sc_checks and is never a guard. Before this it was guard-only on a miss and counted nothing on a
				# hit, so a cell whose only check was expect_fd could never go green (UNASSERTED + UNDECLARED GUARD) and a failing
				# one was charged as a guard twice (here and via UNDECLARED GUARD).
				_asserted += 1
				_sc_checks += 1
				if okfd != bool(stp.get("want", true)):
					print("  !! ST_NATIVE expect_fd mismatch")
					failures += 1
				continue
			else:
				print("  !! ST_NATIVE unknown op ", sop, " in '", name, "': the step ran nothing")
				# META_SELFTEST_PATCH_0005: one guard, one failure. This pair was written twice, so a single bad step
				# read guards=2 failed=2 in the trailer and over-reported failure_events.
				guard_failures += 1  # scope2: was counted twice (a duplicated increment pair)
				failures += 1
				continue
			# drive the handler to completion (re-entrant, one step per frame) while answering prompts
			if stp.get("dbg", false):
				print("  ST_DBG pre-call action=", (eng.m.u32(0xa13408) >> 2) & 0xf, " loc=", eng.m.u8(0xa1340f) >> 1, " p=", eng.m.u8(0xa1340f) & 1, " z=", eng.m.u8(0xa13410), " index=", eng.m.u16(0xa13404), " zoneflag=%x" % eng.m.u8(DuelMem.zone(spp, eng.m.u8(0xa13410) + 5) + 6))
			var spre: int = eng.m.u8(0xa1340d)
			var sret: int = eng.f53a400()
			var sg := 0
			var slast := ""
			var smulti: bool = sop == "set" or sop == "hand_activate"
			while smulti and spre < 2 and sg < int(stp.get("max_reenter", 24)):
				_idle(duel, 300)
				duel.frame()
				if not duel.list_open.is_empty() and stp.has("list_ans"):
					_close_list_like_window(duel, stp); duel.list_gone()
				if not duel.dialog_open.is_empty() and stp.has("dlg_ans"):
					_answer(duel, int(stp["dlg_ans"]), "dlg_ans")
				if not duel.ui_pending.is_empty() and stp.has("ui_ans"):
					duel.ui_answer(int(stp["ui_ans"]))
				spre = eng.m.u8(0xa1340d)
				sret = eng.f53a400()
				sg += 1
			print("  ST_NATIVE ", sop, " handler ret=", sret, " reenters=", sg, " pending_list=", eng.m.u16(0xa15fc2), " chain_list=", eng.m.u16(0xa15fc0), " step=", eng.m.u8(0xa1340d), " sb=", eng.m.u8(0xa133f4), " running=", duel.is_running())
			# let the real chain resolve
			# A step that DECLARES answers or list_picks wants the player's question to be ASKED. With auto_answer 0
			# (the old default) _ask_optional_ui takes its automatic branch and the prompt never opens at all - the
			# tool silently answers for the player, which is worse than an unanswered prompt: the card looks like it
			# has no question. Declared answers therefore default to interactive (-1).
			# EVERY PICK KEY COUNTS, not just the two. A cell that names a designate target (or a discard, a declare row,
			# a pick id, a pile pick) is the most careful kind of cell, and it was getting auto_answer = 0 - so the port
			# answered the window before the feed could and the lane read it as "the shape does not work". Measured
			# 2026-12-09 by the spells-1 lane: 1004/1009 printed pending_list=1 with SCRIPTED_WINDOWS n=1 while declaring
			# designate [{p:1,loc:5,z:0}]. The click keys (pick_loc/pick_i/pick_p) are NOT included on purpose: cells use
			# them while relying on the port's own answering, and flipping those is a corpus-wide change.
			var sa_declared: bool = stp.has("answers") or stp.has("list_picks") \
				or stp.has("designate") or stp.has("discard_pick") or stp.has("declare_picks") \
				or stp.has("pick_ids") or stp.has("pile_picks")
			# AN IMPLICIT auto_answer 0 IS A FALSE-GREEN GENERATOR, so it says so. A step that declares only dlg_ans (not
			# answers/list_picks) gets auto_answer 0, the port then answers its OWN windows, and the cell reads green on a
			# choice the card made, not the player. Measured by the spells-1 lane 2026-12-09: with only dlg_ans,
			# SCRIPTED_WINDOWS n=2 and both answers gave the identical board; with answers: [0], scripted_windows=0 and two
			# real windows opened (msg 101 the designate, msg 127 the ATK/DEF choice). The default is NOT flipped here - that
			# is a post-release decision with the corpus audited - but every cell that trips it is now named at its verdict.
			if not sa_declared:
				_auto_implicit = true
			var sa_auto: int = int(stp.get("auto_answer", act.get("auto_answer", -1 if sa_declared else 0)))
			if sa_declared and sa_auto != -1:
				print("  !! PUMP: step declares answers/list_picks but auto_answer=%d, so the custom prompt will never open" % sa_auto)
				guard_failures += 1
				if _strict: failures += 1
			duel.auto_answer = sa_auto
			var sf2_ans := {"ai": 0, "li": 0}   # answers already consumed DURING the resolution (see _pump_live)
			# ANSWER TAIL: consume the declared answer INSIDE the act. Measured by the spells-2 lane 2026-12-09 on 1550 and
			# 1213: the cells declared the answer three different ways and every one ended with "WINDOW ANSWERED AT CELL
			# END: 1 answer(s) consumed by the end-of-cell pump, not by the act" - the card's window opens after the step's
			# frames have run out, so the end-of-cell pump answers it when there is no resolution left to feed. What
			# separates those two from 300/1422/1160 is that they must DO something after the pick (attach itself, swap
			# control), not just link and add ATK. So a step that still has declared work unconsumed when its frames run
			# out keeps running, frame by frame, through the same feed and the same _pump_live, up to answer_tail_frames
			# (default 120) - and says which consumer took the answer.
			var sf2_frames: int = int(stp.get("frames", 200))
			var sf2_tail_max: int = int(stp.get("answer_tail_frames", 120)) if sa_declared else 0
			var sf2_tail_used: int = 0
			var sf2: int = 0
			while sf2 < sf2_frames:
				# some resolutions need a cursor pick (e.g. 650 Kunai asks which of your
				# monsters to boost): feed a zone click when the step asks for one.
				var spk := {}
				var spress := 0
				# pick_loc: a zone/loc click on every frame of the step (650 Kunai asks which monster to boost; the equip
				# cells click the S/T slot). RESTORED 2026-12-09: this key is read at cd955421:9458 and was LOST when the
				# designate feed replaced the block around it, which turned every cell that uses it into an UNKNOWN STEP
				# KEY cell on this branch. Both keys are read now: pick_loc names loc+i, pick_i alone is the attack path's
				# index. A shared instrument has to run the cells written on either tree.
				if stp.has("pick_loc"):
					var pkp: int = int(stp.get("pick_p", spp))
					var pkl: int = int(stp["pick_loc"])
					var pki: int = int(stp.get("pick_i", 0))
					spk = {"p": pkp, "loc": pkl, "i": pki, "card": eng.f5419b0(pkp, pkl, pki)}
					spress = 0x200
				# DESIGNATE: name the target of a designate window (msg 101 and its siblings) with a real click.
				# The click is fed on EVERY frame while a pick is outstanding, not only on a frame where the window is
				# visible: the port can close the dialog record inside one frame (scripted_windows=1 is what the trailer
				# reported for an equip with no target), and a feed gated on observing the window then never clicks at
				# all. The window is still named when it IS observable, and the pick is retired either when an observed
				# window closes (a real consumption) or after designate_frames of feeding (the port closed it unseen).
				if not _designate_picks.is_empty():
					var dsel: Dictionary = _designate_picks[0]
					var dsp: int = int(dsel.get("p", spp))
					var dsl: int = int(dsel.get("loc", 0))
					var dsi: int = int(dsel.get("z", dsel.get("i", 0)))
					# THE `card` FIELD IS A CARD INDEX, NOT AN ADDRESS. f5419b0(p, loc, i) returns the ADDRESS of the slot
					# (0xa1195c + (loc + i) * 0x94 + side); f541a90 is just m.u32(that address) & 0xfff, the card index at
					# it (duel_prims.gd:130/147). This feed passed the address, and so did the "slot as it read on the click
					# frame" print, which then masked the ADDRESS to 12 bits before id_of(): every designate cell in the tree
					# printed raw_id=65535 whether the slot was full or empty (measured 2026-12-09). The click itself lands
					# because the engine reads the hover words set_frame_input writes (0xa161a4/a8/ac), not this field.
					var dcard: int = eng.f541a90(dsp, dsl, dsi)
					spk = {"p": dsp, "loc": dsl, "i": dsi, "card": dcard}
					spress = 0x200
					_designate_fed += 1
					# ANY OPEN DIALOG COUNTS, NOT JUST THE IDS WE HAVE SEEN. _designate_window_open keys on DESIGNATE_MSGS plus a
					# literal prefix, so a window outside that list (1421's return window, msg 235, whose literal loads empty)
					# never got the accept and the engine answered it instead - the same class of bug as the 30-frame print:
					# a fix that silently does nothing for the cases nobody had seen yet. A designate pick is outstanding
					# here, so any dialog that is open at this point is the window we are being asked to answer; if its id is
					# outside the list, say so out loud rather than skipping it.
					# ...BUT ONLY A WINDOW THE ENGINE IS ASKING A TARGET IN. Firing on "any open dialog" was wrong in the other
					# direction: spells-2 measured msg 235 on 5451e4a6, which is a DISCARD prompt ("Discard from your hand."),
					# and the feed would have answered it as if it were a designation - and the loud line would have invited
					# the next lane to add 235 to DESIGNATE_MSGS. The state that actually says "this is a target question" is
					# the engine's own selection mask: f57a060 ORs the requested mask into ui_target_selection_mask when a
					# selection routine asks. The mask is captured when the pick starts, so a window that opened without it
					# moving is left alone and says so.
					if not dsel.has("mask0"):
						dsel["mask0"] = eng.ui_target_selection_mask
					var dwin: bool = _designate_window_open(duel, eng)
					if not dwin and not duel.dialog_open.is_empty():
						var dmsg_x: int = int(duel.dialog_open.get("msg", -1))
						if eng.ui_target_selection_mask != int(dsel.get("mask0", -1)):
							dwin = true
							if not DESIGNATE_MSGS.has(dmsg_x):
								print("  !! DESIGNATE window msg=%d is NOT in DESIGNATE_MSGS: the engine asked for a TARGET (ui_target_selection_mask moved) and its literal is '%s', so the feed answers it and this line is the one to add it from" % [dmsg_x, _dlg_pack_text(dmsg_x)])
						else:
							print("  !! DESIGNATE msg=%d literal='%s' is open but the engine has NOT asked for a target (ui_target_selection_mask unchanged): the feed leaves it alone - do not add this id to DESIGNATE_MSGS" % [dmsg_x, _dlg_pack_text(dmsg_x)])
					# THE CLICK PLACES THE CURSOR; THE DIALOG'S ACCEPT RESOLVES THE PICK. Measured 2026-12-09 on 1004 (msg 129
					# "Select 1 face-up Trap card for destruction"): the hover sat on the right card (id=328, flags=0x02) for
					# 320 frames and the window never closed, while the same board with dlg_ans 1 destroyed the trap. The
					# scene's player clicks the card and the dialog's own button answers; the feed was only doing the first
					# half. designate_accept picks the value (default 1, -1 turns the accept off and leaves the click alone).
					if dwin and _designate_fed >= 2 and int(stp.get("designate_accept", act.get("designate_accept", 1))) >= 0:
						var dacc: int = int(stp.get("designate_accept", act.get("designate_accept", 1)))
						print("  DESIGNATE accept %d sent to the open window msg=%d with the cursor on p%d loc%d i%d" % [dacc, int(duel.dialog_open.get("msg", -1)), dsp, dsl, dsi])
						_answer(duel, dacc)
					if dwin and not _designate_clicking:
						_designate_clicking = true
						_designate_last = {"msg": int(duel.dialog_open.get("msg", -1)), "p": dsp, "z": dsi, "card": (CustomDuelOps.raw_id(eng, dcard) if dcard != 0 else 0)}
						_log_prompt(duel, "dlg")
						print("  DESIGNATE window msg=%d literal='%s' -> clicking p%d loc%d i%d (card %d)" % [int(_designate_last["msg"]), _dlg_pack_text(int(_designate_last["msg"])), dsp, dsl, dsi, int(_designate_last["card"])])
					elif _designate_clicking and not dwin:
						_designate_clicking = false
						# THE SLOT AS IT READ ON THE CLICK FRAME. "aimed at an empty slot" and "aimed at the right slot and the
						# engine refused it" used to print identically (both showed card 65535 from the earlier frame), which
						# cost the spells-2 lane a night on 1550 and 1213. 65535 here means the slot really was empty on the
						# frame the window closed; a real id means the click landed on that card and the engine still declined.
						# RAW SLOT, NOT A VERDICT. The old print passed the slot ADDRESS to raw_id(), which masks &0xfff before
						# id_of(): every designate cell in the tree printed raw_id=65535 whether the slot held a card or not,
						# and the spells-1 lane read that as "the click lands on an empty slot". Print the 32-bit entry, the
						# index the engine's own filter reads (entry & 0xfff) and the id it maps to, and let the cell judge.
						var daddr: int = eng.f5419b0(dsp, dsl, dsi)
						var dentry: int = eng.m.u32(daddr) if daddr != 0 else 0
						var didx: int = dentry & 0xfff
						print("  DESIGNATE click frame: slot p%d loc%d i%d entry=0x%08x idx=%d id=%d flags=0x%02x" % [dsp, dsl, dsi, dentry, didx, (CustomDuelOps.raw_id(eng, didx) if didx != 0 else 0), (eng.m.u8(daddr + 6) if daddr != 0 else 0)])
						var ddone: Dictionary = _designate_last
						_designate_picks.pop_front()
						_designate_used += 1
						_credit_declared("designate", _window_sig(duel, "dlg"))
						_designate_fed = 0
						print("  DESIGNATE consumed msg=%d -> p%d zone %d: the window closed after the click" % [int(ddone.get("msg", -1)), int(ddone.get("p", -1)), int(ddone.get("z", -1))])
					elif sf2 >= sf2_frames - 1:
						# FEED UNTIL THE STEP ENDS, NOT FOR 30 FRAMES. The pick used to retire on a frame count alone, so a
						# window that opens late in the resolution (Remove Trap's does) found the click already withdrawn:
						# measured 2026-12-09 on 1004 with a face-up spell in p1 z5, the feed printed "fed 30 frame(s)" at
						# frame 30 and the spell was still there at the end of a 200-frame step.
						_designate_clicking = false
						_designate_picks.pop_front()
						_designate_used += 1
						var dfed: int = _designate_fed
						_designate_fed = 0
						var daddr_t: int = eng.f5419b0(dsp, dsl, dsi)
						var dentry_t: int = eng.m.u32(daddr_t) if daddr_t != 0 else 0
						var didx_t: int = dentry_t & 0xfff
						print("  DESIGNATE click frame (timeout): slot p%d loc%d i%d entry=0x%08x idx=%d id=%d flags=0x%02x" % [dsp, dsl, dsi, dentry_t, didx_t, (CustomDuelOps.raw_id(eng, didx_t) if didx_t != 0 else 0), (eng.m.u8(daddr_t + 6) if daddr_t != 0 else 0)])
						print("  DESIGNATE fed %d frame(s) of click to p%d loc%d i%d (card %d), the whole step, and the window was still open at the end: the click alone did not resolve it (see the accept line above for whether an accept was sent)" % [dfed, dsp, dsl, dsi, int(CustomDuelOps.raw_id(eng, dcard))])
				# picks: [{"f": frame, "p": p, "loc": loc, "i": index}] click one cursor target on that frame only
				for spick in stp.get("picks", []):
					if int(spick.get("f", -1)) == sf2:
						var ppp: int = int(spick.get("p", spp))
						var ppl: int = int(spick["loc"])
						var ppi: int = int(spick["i"])
						spk = {"p": ppp, "loc": ppl, "i": ppi, "card": eng.f5419b0(ppp, ppl, ppi)}
						spress = 0x200
						print("  ST_PICK f%d p=%d loc=%d i=%d" % [sf2, ppp, ppl, ppi])
				duel.set_frame_input(spress, 0, spk, -1)
				_idle(duel, 50)
				duel.frame()
				_pump_live(duel, stp, sc, sf2_ans)
				if not duel.list_open.is_empty() and stp.has("list_ans"):
					_close_list_like_window(duel, stp); duel.list_gone()
				if not duel.dialog_open.is_empty() and stp.has("dlg_ans"):
					_answer(duel, int(stp["dlg_ans"]), "dlg_ans")
				if stp.get("dbg", false) and sf2 < 6:
					print("  ST_DBG f", sf2, " stage=", eng.frame_stage, " st16180=", eng.m.u8(0xa16180), " pend=", eng.m.u16(0xa15fc2), " chain=", eng.m.u16(0xa15fc0), " 15fce=", eng.m.u16(0xa15fce), " 13412=%x" % eng.m.u16(0xa13412), " ui=", str(duel.ui_pending).substr(0,80), " dlg=", str(duel.dialog_open).substr(0,80))
				var ssn: String = _state(eng)
				if ssn != slast:
					print("  ST_NATIVE f%d %s" % [sf2, ssn])
					slast = ssn
				sf2 += 1
				if sf2_tail_max > 0:
					var sa_ans: Array = stp.get("answers", sc.get("answers", []))
					var sa_picks: Array = stp.get("list_picks", sc.get("list_picks", []))
					var sa_left: bool = not sa_ans.is_empty() or not sa_picks.is_empty()
					if sa_left and sf2 >= sf2_frames and sf2_tail_used < sf2_tail_max:
						if sf2_tail_used == 0:
							print("  ANSWER TAIL: at frame %d the step still holds %d answer(s), %d pick(s), %d designate(s): extending the act so the window is answered inside it, not at cell end" % [sf2, sa_ans.size(), sa_picks.size(), _designate_picks.size()])
						sf2_frames += 1
						sf2_tail_used += 1
					elif not sa_left and sf2_tail_used > 0:
						print("  ANSWER TAIL: consumed inside the act at frame %d (%d extra frame(s)); the end-of-cell pump has nothing left to answer" % [sf2, sf2_tail_used])
						sf2_tail_used = 0
						sf2_tail_max = 0
					elif sa_left and sf2_tail_used >= sf2_tail_max:
						print("  ANSWER TAIL: %d extra frame(s) and the step still holds %d answer(s), %d pick(s), %d designate(s): the end-of-cell pump will take them" % [sf2_tail_used, sa_ans.size(), sa_picks.size(), _designate_picks.size()])
						sf2_tail_max = 0
			if not _designate_picks.is_empty():
				print("  !! DESIGNATE %d declared designate pick(s) were never consumed: no designate window opened for them, so the click this cell declared never happened" % _designate_picks.size())
				guard_failures += 1
				_designate_picks.clear()
				_designate_clicking = false
			if not duel.unported_calls.is_empty():
				print("  ST_NATIVE unported_calls: ", duel.unported_calls)
			if stp.get("dbg", false):
				var rc: Array = []
				for rr in eng.recorded:
					rc.append("%x:%x,%x,%x" % [rr[0] & 0xfff, rr[1], rr[2], rr[3]])
				print("  ST_DBG commands issued so far: ", rc)
				var qn: int = eng.m.u16(DuelMem.QUEUE_COUNT)
				print("  ST_DBG queue_count=%d running=%s ui=%s dlg=%s" % [qn, str(duel.is_running()), str(duel.ui_pending).substr(0, 100), str(duel.dialog_open).substr(0, 100)])
				for qi in mini(qn, 4):
					var qa: int = DuelMem.QUEUE + qi * 8
					print("   q%d op=0x%x a=0x%x b=0x%x c=0x%x" % [qi, eng.m.u16(qa) & 0xfff, eng.m.u16(qa + 2), eng.m.u16(qa + 4), eng.m.u16(qa + 6)])
			print("  ST_NATIVE after ", sop, ": ", _state(eng))
			print("  ST_EQ eq0=", eng.m.u16(DuelMem.zone(0,0)+0x88), " link0=%x" % eng.m.u16(DuelMem.zone(0,0)+8), " atk0=", CustomDuelOps.eff_atk(eng,0,0), " base0=", CustomDuelOps.base_atk(eng, CustomDuelOps.zone_idx(eng,0,0)), " gy_n=", CustomDuelOps.pile_count(eng,0,14))
			_check_expect(eng, stp)
		_check_expect(eng, sc)
		_sc_ok = true
		return

	if str(act.get("kind", "activate")) == "special_summon":
		var slot: int = int(ctx.get("pile_i", z))
		# Diagnostico opcional: que pila y hueco recibe el handler, y que ve por cada hueco del Cementerio.
		if bool(sc.get("probe_piles", false)):
			print("  probe loc=", loc, " slot=", slot, " gy_count=", CustomDuelOps.pile_count(eng, p, CustomDuelOps.LOC_GRAVE), " hand_count=", CustomDuelOps.pile_count(eng, p, CustomDuelOps.LOC_HAND))
			for gi in CustomDuelOps.pile_count(eng, p, CustomDuelOps.LOC_GRAVE):
				var gidx: int = CustomDuelOps.pile_idx(eng, p, CustomDuelOps.LOC_GRAVE, gi)
				print("    gy[", gi, "] card_idx=", gidx, " raw_id=", CustomDuelOps.raw_id(eng, gidx))
			for hi2 in CustomDuelOps.pile_count(eng, p, CustomDuelOps.LOC_HAND):
				var hidx: int = CustomDuelOps.pile_idx(eng, p, CustomDuelOps.LOC_HAND, hi2)
				print("    hand[", hi2, "] card_idx=", hidx, " raw_id=", CustomDuelOps.raw_id(eng, hidx))
		var ok: bool = CustomCardEffects.can_special_summon(eng, p, cid, loc, slot)
		print("can_special_summon: ", ok)
		var want_ss: Variant = sc.get("expect_can", null)
		_check_bool("can_special_summon", want_ss, ok)
		if ok:
			var zone: int = CustomCardEffects.special_summon(eng, p, cid, loc, slot)
			_idle(duel, 4000)
			if int(sc.get("drive", 0)) > 0:
				# The cost pick opens a list window; answer it (first row) and let the frames run, as a player clicking would.
				# Dialogs get jdlg (default 1, printed so the default is never silent).
				var _drv_dlg: int = int(sc.get("jdlg", 1))
				if not sc.has("jdlg"):
					print("  DRIVE dlg answer defaulting to 1 (declare jdlg to choose)")
				_drive_auto(duel, int(sc["drive"]), _drv_dlg, 0, null, false, sc.has("jdlg"))
			print("special_summon -> zone ", zone, " joey=", CustomDuelOps.is_joey(eng), " script=", duel.get_script().resource_path)
			for _k in int(sc.get("settle", 0)):
				duel.frame()
			print("  z0 flags=", CustomDuelOps.zone_entry(eng, p, 0) != 0 and eng.m.u8(CustomDuelOps.zone_addr(eng, p, 0) + 6), " atk_pos=", CustomDuelOps.is_atk_pos(eng, p, 0), " face_up=", CustomDuelOps.is_face_up(eng, p, 0))
			print("  unported(eng): ", eng.unported_calls, " unported(adapter): ", duel.unported_calls, " z0 idx=", CustomDuelOps.zone_idx(eng, p, 0), " hand_n=", CustomDuelOps.pile_count(eng, p, 11), " gy_n=", CustomDuelOps.pile_count(eng, p, 14))
			print("after:  ", _state(eng))
			_check_expect(eng, sc)
		else:
			# ROUND 3, FIX 1 (same defect as the generic activate path): the expect sat inside `if ok`, so a refused
			# special summon never read its claim and the cell read GREEN. Read it against the refused board.
			print("  .. special_summon REFUSED (can_special_summon=false): reading the expect against the refused board - a claim that is never read must not read as satisfied")
			_check_expect(eng, sc)
		_sc_ok = true
		return
	if str(act.get("kind", "activate")) == "seq":
		# Core: several activate steps in one duel; per-step expect_can optional.
		for stp in (act.get("steps", []) if typeof(act.get("steps")) == TYPE_ARRAY else []):
			var sp: int = int(stp.get("p", 0))
			# A step that carries no card (next_turn) must not be a hard error here: the ops that need a card say so
			# in their own guard, and one that does not is scid 0 by construction.
			var scid: int = _id(stp["card"]) if stp.has("card") else 0
			var s_op0: String = str(stp.get("op", "activate"))
			if s_op0 == "normal_summon":
				# The engine's own Normal Summon: the core_hand_action action 0 body (same writes as the single-act
				# kind at 5474), inside the seq step loop so ONE duel can Normal Summon a card, bounce it, and Normal
				# Summon it again in the same turn. That sequence is the legitimate-repeat control for the
				# summon-trigger dedupe (state["sof_done"]): a guard that failed to reset at the summon-event
				# boundary would pay the second summon nothing, and no single-act scenario can express it.
				# Deliberately no Tribute/pick path: a step that needs picks belongs in its own scenario, and
				# silently ignoring a pick is the silent no-op this harness keeps getting caught by.
				var hpi: int = CustomDuelOps.find_pile_index_by_id(eng, sp, 11, scid)
				if hpi < 0:
					print("  !! seq normal_summon: card %d is not in hand" % scid)
					guard_failures += 1
					failures += 1
					continue
				var hci: int = CustomDuelOps.pile_idx(eng, sp, 11, hpi)
				eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | (int(stp.get("phase", 2)) << 1))
				var nmask: int = eng.f570450(sp, hpi, hci)
				print("  SEQ normal_summon p%d idx=%d id=%d mask=0x%x normal=%s" % [sp, hci, scid, nmask, str((nmask & 1) != 0)])
				if (nmask & 1) == 0:
					print("  !! seq normal_summon: the hand menu offers no Normal Summon for %d (mask 0x%x)" % [scid, nmask])
					failures += 1
					continue
				eng.m.set_u32(0xa13408, eng.m.u32(0xa13408) & ~0x3c)
				eng.m.set_u8(0xa1340f, (11 << 1) | (sp & 1))
				eng.m.set_u8(0xa13410, hpi)
				eng.m.set_u16(0xa13404, hci)
				eng.m.set_u8(0xa1340d, 0)
				var nret: int = eng.f53a400()
				_idle(duel, 3000)
				print("  SEQ normal_summon ret=%d | %s" % [nret, _state(eng)])
				continue
			if s_op0 == "end_turn":
				# Let the ENGINE run its own turn transition: write the End Phase byte and pump frames, answering any
				# prompt, so the phase machine advances through EP into the opponent's turn and back to ours. This is
				# the difference between a turn-start COMMAND and a real loop: the once-per-turn Normal Summon flag
				# (DuelMem.pl(p)+8 bit 0x10) may be cleared by a routine only the loop reaches, and a probe that only
				# issues the command cannot see that. Prints the bit and the phase on every phase change.
				var et_last: int = -1
				var et_frames: int = int(stp.get("frames", 200))
				# Click the scene's End Phase plate for one engine frame, the same input a player gives and the same
				# call turn_run makes (duel_harness.gd:7710). Writing the phase byte is NOT advancing the machine;
				# this is the click the engine actually consumes.
				duel.set_frame_input(0x200, 0, {}, 5)
				duel.frame()
				duel.set_frame_input(0, 0, {}, 0)
				for _fr in et_frames:
					_idle(duel, 4)
					duel.frame()
					var et_ph: int = (eng.m.u16(0xa133f2) >> 1) & 7
					if et_ph != et_last:
						et_last = et_ph
						print("  SEQ end_turn f%d phase=%d turn=%d tp=%d pl8&0x10=%d" % [_fr, et_ph, CustomDuelOps.turn_number(eng), eng.m.u8(0xa133f2) & 1, eng.m.u8(DuelMem.pl(0) + 8) & 0x10])
					if bool(stp.get("dlg", true)) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
						_answer(duel, int(stp.get("dlg_ans", 1)))
				print("  SEQ end_turn -> phase=%d turn=%d tp=%d pl8&0x10=%d | %s" % [(eng.m.u16(0xa133f2) >> 1) & 7, CustomDuelOps.turn_number(eng), eng.m.u8(0xa133f2) & 1, eng.m.u8(DuelMem.pl(0) + 8) & 0x10, _state(eng)])
				continue
			if s_op0 == "next_turn":
				# The engine's own turn start, the same three writes the p16_steps op makes (8207): bump the counter,
				# flip the turn player, issue command 0x01 so f54bab0 runs and the per-turn flags reset. A seq cell
				# needs it because the engine sells ONE Normal Summon per turn (f543330 counts the free zones), so the
				# only legitimate second summon event that reuses the same dedupe key is the same card summoned on a
				# LATER turn. n=2 comes back to the starting player.
				var tnp: int = 0
				var ns0: int = eng.m.u8(DuelMem.pl(0) + 8) & 0x10
				for _tn in int(stp.get("n", 2)):
					tnp = 1 - (eng.m.u8(0xa133f2) & 1)
					eng.m.set_u16(0xa133f0, eng.m.u16(0xa133f0) + 1)
					eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xf) | tnp | (int(stp.get("phase", 2)) << 1))
					eng.issue((tnp << 15) | 0x01, 0, 0, 0)
					_idle(duel, 500)
					# The turn-start command is not the whole turn start: the once-per-turn Normal Summon flag
					# (DuelMem.pl(p)+8 bit 0x10, read by f570450 as "Ya invoco este turno") is cleared by the engine
					# while it processes the turn, so the frames below are what let IT clear it. Poking the byte by
					# hand would make any cell built on this pass whether or not the engine ever clears it.
					for _fr in int(stp.get("frames", 240)):
						_idle(duel, 200)
						duel.frame()
						if bool(stp.get("dlg", true)) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
							_answer(duel, int(stp.get("dlg_ans", 1)))
				print("  SEQ next_turn -> turn=%d turn_player=%d pl8&0x10: %d -> %d (0 means the engine cleared the summon budget) | %s" % [CustomDuelOps.turn_number(eng), eng.m.u8(0xa133f2) & 1, ns0, eng.m.u8(DuelMem.pl(0) + 8) & 0x10, _state(eng)])
				continue
			if s_op0 == "bounce":
				# CustomDuelOps.bounce_zone, the same call the single-act bounce kind makes (5234): the card returns
				# to its owner's hand, which is what makes the next Normal Summon a NEW summon event. The step names
				# the card it expects in that zone, so a bounce of the wrong zone is a red line, not a silent pass.
				var sbz: int = int(stp.get("z", 0))
				var sid_here: int = CustomDuelOps.zone_id(eng, sp, sbz)
				var sbr: bool = CustomDuelOps.bounce_zone(eng, sp, sbz)
				_idle(duel, 2000)
				print("  SEQ bounce p%d z%d holds=%d want=%d -> %s | %s" % [sp, sbz, sid_here, scid, str(sbr), _state(eng)])
				if sid_here != scid or not sbr:
					print("  !! seq bounce: expected %d in p%d z%d, found %d, bounce=%s" % [scid, sp, sbz, sid_here, str(sbr)])
					failures += 1
					continue
				if CustomDuelOps.find_pile_index_by_id(eng, sp, 11, scid) < 0:
					print("  !! seq bounce: %d did not land in the hand" % scid)
					failures += 1
				continue
			if s_op0 == "hand_activate":
				# ACTIVATE A CARD FROM THE HAND AS A SEQ STEP. seq could summon, bounce, destroy and advance a turn, but
				# every activation it could do was of a card already in an S/T zone, so "activate this, then let the turn
				# advance" - the shape of every end-of-turn clause - had no cell form. The writes are the same ones the
				# st_native hand_activate op makes (mask f570450, action 3 into 0xa13408, loc 11 into 0xa1340f, hand index
				# into 0xa13410, card index into 0xa13404); the frames are driven here so the chain can open and be printed.
				var hsi: int = CustomDuelOps.find_pile_index_by_id(eng, sp, 11, scid)
				if hsi < 0:
					print("  !! seq hand_activate: card %d is not in p%d's hand, so nothing is activated and every expect below measures a board that never changed" % [scid, sp])
					guard_failures += 1
					failures += 1
					continue
				var hxi: int = CustomDuelOps.pile_idx(eng, sp, 11, hsi)
				eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xe) | (int(stp.get("phase", act.get("phase", 2))) << 1))
				var hsmask: int = eng.f570450(sp, hsi, hxi)
				eng.m.set_u32(0xa13408, (eng.m.u32(0xa13408) & ~0x3c) | (3 << 2))
				eng.m.set_u8(0xa1340f, (11 << 1) | (sp & 1))
				eng.m.set_u8(0xa13410, hsi)
				eng.m.set_u16(0xa13404, hxi)
				eng.m.set_u8(0xa1340d, 0)
				print("  SEQ hand_activate card=%d p=%d mask=0x%x activate_bit=%s | %s" % [scid, sp, hsmask, str((hsmask & 0x8) != 0), _state(eng)])
				for _hf in int(stp.get("frames", 120)):
					duel.frame()
					if not duel.dialog_open.is_empty() or not duel.list_open.is_empty():
						_pump_choices(duel, sc)
				_idle(duel, 2000)
				var _hstill: bool = CustomDuelOps.find_pile_index_by_id(eng, sp, 11, scid) >= 0
				var _hchain: int = eng.m.u16(0xa15fc0)
				print("  SEQ hand_activate after card=%d chain=%d still_in_hand=%s st_has=%s | %s" % [scid, _hchain, str(_hstill), str(CustomDuelOps.zone_id(eng, sp, 5)), _state(eng)])
				if _hstill and _hchain == 0:
					# THE STEP IS NOT USABLE YET, and it says so instead of letting a cell read green on a board that never
					# changed. Measured 2026-12-09: the action words are written (mask 0x18, activate bit set) and the engine
					# still does not execute the hand action from a seq frame pump - the st_native op reaches it through the
					# real input pipeline (set_frame_input + the press), which this loop does not reproduce yet.
					print("  !! seq hand_activate: the action words were written (mask=0x%x) but the engine never executed the activation (card still in hand, chain=0). This step is NOT usable yet - it needs the same input-pipeline drive the st_native hand_activate op uses. Nothing was activated, so no expect below is a measurement." % hsmask)
					guard_failures += 1
					_instrument_guards += 1
					failures += 1
					continue
				_check_expect(eng, stp)
				continue
			if s_op0 == "destroy" or s_op0 == "send_gy":
				# A destroy step INSIDE seq: 2739 Twin-Headed Behemoth arms schedule_delayed(PHASE_EP, "revive_behemoth") in
				# on_destroyed, and the revive is only measurable if the destruction and the later phase tick happen in ONE
				# duel. seq could summon, bounce and advance a turn but had no way to destroy anything, so that class of card
				# had no cell shape at all. Same two routes the st_native ops use: destroy_zone (fires the destroyed/sent
				# triggers) and send_zone_to_gy (the silent move), so a lane can say which one its card is meant to see.
				var sdz: int = int(stp.get("z", 0))
				var sdp: int = int(stp.get("p", sp))
				var sdbefore: int = CustomDuelOps.zone_id(eng, sdp, sdz)
				print("  SEQ %s p%d z%d holds=%d | %s" % [s_op0, sdp, sdz, sdbefore, _state(eng)])
				if sdbefore == 0:
					print("  !! seq %s: p%d zone %d is empty, so nothing is destroyed and every expect below measures a board that never changed" % [s_op0, sdp, sdz])
					guard_failures += 1
					failures += 1
					continue
				if s_op0 == "destroy":
					CustomDuelOps.destroy_zone(eng, sdp, sdz)
				else:
					CustomDuelOps.send_zone_to_gy(eng, sdp, sdz)
				_idle(duel, 2000)
				for _sf in int(stp.get("frames", 20)):
					duel.frame()
				print("  SEQ %s after p%d z%d holds=%d | %s" % [s_op0, sdp, sdz, CustomDuelOps.zone_id(eng, sdp, sdz), _state(eng)])
				continue
			if str(stp.get("op", "activate")) == "st_menu":
				# Same native on-field S/T menu mask as st_native's st_menu, usable after a custom ignition in the same duel.
				var smz: int = int(stp.get("z", -1))
				if smz < 0:
					for zz2 in range(5, 11):
						if CustomDuelOps.zone_id(eng, sp, zz2) == scid:
							smz = zz2
							break
				eng.m.set_u32(0xa161a4, sp)
				eng.m.set_u32(0xa161a8, 5)
				eng.m.set_u32(0xa161ac, smz - 5)
				var smidx: int = CustomDuelOps.zone_idx(eng, sp, smz)
				var smm: int = eng.f5710d0(0, 0, smidx)
				print("  SEQ st_menu z=%d id=%d turn=%d face_up=%s mask=0x%x" % [smz, CustomDuelOps.zone_id(eng, sp, smz), CustomDuelOps.turn_number(eng), str(CustomDuelOps.is_face_up(eng, sp, smz)), smm])
				if stp.has("mask_has"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("mask_has") and (smm & int(stp["mask_has"])) != int(stp["mask_has"]):
					print("  !! SEQ st_menu missing bits 0x%x (mask 0x%x)" % [int(stp["mask_has"]), smm])
					failures += 1
				if stp.has("mask_not"):
					_asserted += 1
					_sc_checks += 1
				if stp.has("mask_not") and (smm & int(stp["mask_not"])) != 0:
					print("  !! SEQ st_menu has forbidden bits 0x%x (mask 0x%x)" % [int(stp["mask_not"]), smm])
					failures += 1
				continue
			var sloc: int = int(LOC.get(str(stp.get("loc", "hand")), 11))
			var sz: int = int(stp.get("z", -1))
			var sctx: Dictionary = (stp.get("ctx", {}) as Dictionary).duplicate()
			if sloc != 0 and sloc != 5 and sloc != 10:
				var spi: int = CustomDuelOps.find_pile_index_by_id(eng, sp, sloc, scid)
				sctx["pile_i"] = spi
				if spi < 0:
					print("  !! seq: card %d not in loc %d" % [scid, sloc])
					guard_failures += 1
					failures += 1
					_sc_ok = true
					return
			elif sz < 0:
				for zz in 11:
					if CustomDuelOps.zone_id(eng, sp, zz) == scid:
						sz = zz
						break
			if stp.has("turn"):
				if CustomDuelOps.is_joey(eng):
					eng.m.set_u16(0xa577f8, int(stp["turn"]))
				else:
					eng.m.set_u16(0xa133f0, int(stp["turn"]))
			var s_can: bool = CustomCardEffects.can_activate(eng, sp, scid, sloc, sz, sctx)
			print("  seq can_activate(%d loc=%d z=%d): %s" % [scid, sloc, sz, str(s_can)])
			var s_want: Variant = stp.get("expect_can", null)
			_check_bool("seq can_activate", s_want, s_can)
			var s_op: String = str(stp.get("op", "activate"))
			if s_op == "banish_pile":
				# Sacar una carta de un pozo (GY, destierro, mano) sin pasar por can_activate: deja modelar
				# una cadena que elimina el objetivo entre la activacion y la resolucion.
				var bl: int = int(LOC.get(str(stp.get("loc", "grave")), 14))
				var bi: int = CustomDuelOps.find_pile_index_by_id(eng, sp, bl, scid)
				if bi < 0:
					print("  !! banish_pile: card %d not in loc %d" % [scid, bl])
					guard_failures += 1
					failures += 1
				else:
					var brc: int = CustomDuelOps.banish_from_pile(eng, sp, bl, bi)
					_idle(duel, 4000)
					print("  banish_pile(%d loc=%d idx=%d) -> %d | %s" % [scid, bl, bi, brc, _state(eng)])
				continue
			if s_op == "resolve":
				# Resolver SIN la puerta can_activate: el escenario ya sabe que la cadena estaba en curso
				# y lo que quiere medir es el "then" con el objetivo ya fuera.
				var r_handled: bool = CustomCardEffects.resolve_chain_link(eng, sp, scid, sloc, sz, sctx)
				_idle(duel, 4000)
				print("  resolve (can gate skipped, can_activate=%s) -> %s | %s" % [str(s_can), str(r_handled), _state(eng)])
				continue
			if s_can and bool(stp.get("resolve", true)):
				var s_handled: bool = CustomCardEffects.resolve_chain_link(eng, sp, scid, sloc, sz, sctx)
				_idle(duel, 4000)
				print("  seq resolved: ", s_handled, " | ", _state(eng))
		_check_expect(eng, sc)
		_sc_ok = true
		return
	if act.has("turn"):
		if CustomDuelOps.is_joey(eng):
			eng.m.set_u16(0xa577f8, int(act["turn"]))
		else:
			eng.m.set_u16(0xa133f0, int(act["turn"]))
		print("  turn := %d" % int(act["turn"]))
	if act.has("turn_p"):
		# Turn-player bit (Core 0xa133f2 bit 0, Joey JoeyMem.TURN bit 0): for cards whose
		# can_activate needs the opponent's turn (Physical Double 2952).
		if CustomDuelOps.is_joey(eng):
			eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~1) | (int(act["turn_p"]) & 1))
		else:
			eng.m.set_u16(0xa133f2, (eng.m.u16(0xa133f2) & ~1) | (int(act["turn_p"]) & 1))
		print("  turn_p := %d" % (int(act["turn_p"]) & 1))
	for cn in act.get("counters", []):
		CustomDuelOps.state(eng)["counters"]["%d:%d:%s" % [int(cn["p"]), int(cn["z"]), str(cn.get("kind", "spell"))]] = int(cn["n"])
	# A REAL CHAIN LINK, declared by the act, for any act kind. negate_chain_entry() decodes u16(entry+2) as
	# (player | zone<<4) and destroys that zone, so a negate cell with target_link -1 early-returns and target_link 0
	# with no entry destroys whatever zeroed memory names - the negation was never measured either way. This writes
	# link <idx> the way the engine's own activation does and sets the chain count, so ctx.target_link 0 points at a
	# live entry and the card's own negate has something real to destroy.
	if act.has("chain_entry"):
		var _ce: Dictionary = act["chain_entry"]
		var _cep: int = int(_ce.get("p", 1))
		var _cez: int = int(_ce.get("z", 0))
		var _ceidx: int = int(_ce.get("idx", 0))
		var _cebase: int = 0xa15e80 + _ceidx * 0x14
		eng.m.set_u16(_cebase + 2, (_cep & 1) | ((_cez & 0x3f) << 4))
		eng.m.set_u8(_cebase + 4, 0)
		eng.m.set_u8(_cebase + 6, _cep & 1)
		eng.m.set_u8(_cebase + 7, _cez & 0x3f)
		eng.m.set_u16(0xa15fc0, _ceidx + 1)
		print("  CHAIN_ENTRY link %d -> target p%d z%d entry+2=0x%x count=%d" % [_ceidx, _cep & 1, _cez, eng.m.u16(_cebase + 2), eng.m.u16(0xa15fc0)])
	if act.has("chain_run"):
		# CHAIN_RUN: start the engine's own chain machine and pump it. f53d550 (duel_port_f.gd:981) calls
		# f53c2a0 only while bit 0 of 0xa15fce is set, and it sets that bit itself from the chain count
		# (port_f:997). The harness's activate op resolves custom effects through resolve_chain_link and never
		# transfers anything to the engine's resolution block, so a link written by chain_entry sits in 0xa15e80
		# with the busy flag at 0, f53c2a0 is never called, and no frame count can change that: the machine that
		# would consume the frames is not running. This sets the flag the engine would have set, then pumps.
		# It does NOT decide whether the link resolves. States 3/5 resolve a link only through the target that
		# state 1's f54eed0 set (0xa16080/84); with no offered response, state 2/4 advances by 4 and steps over
		# the link. The before/after line is the result either way, so a run says which happened.
		var _cr: Dictionary = act["chain_run"]
		var _cr_frames: int = int(_cr.get("frames", 400))
		var _cr_n0: int = int(eng.m.u16(0xa15fc0))
		if _cr_n0 < 1:
			print("  !! CHAIN_RUN with an empty chain list (0xa15fc0=0): nothing to resolve")
			failures += 1
		else:
			print("  CHAIN_RUN before chain=%d busy=%d cursor=%d stage=0x%x" % [_cr_n0, int(eng.m.u16(0xa15fce)), int(eng.m.u8(0xa15fcf)), int(eng.m.u8(0xa16180))])
			eng.m.set_u16(0xa15fce, eng.m.u16(0xa15fce) | 1)
			_idle(duel, _cr_frames)
			print("  CHAIN_RUN after chain=%d busy=%d cursor=%d stage=0x%x" % [int(eng.m.u16(0xa15fc0)), int(eng.m.u16(0xa15fce)), int(eng.m.u8(0xa15fcf)), int(eng.m.u8(0xa16180))])
	for zf2 in act.get("zflag", []):
		CustomDuelOps.zflags(eng, _rp(eng, int(zf2["p"]), "zflag"), int(zf2["z"]))[str(zf2["key"])] = zf2["value"]
	if bool(sc.get("clear_engine_dialog", false)) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty() and not duel.dialog_open.has("custom_yes"):
		# The fixture leaves the engine's own dialog (opening-phase message) open; a custom effect prompt cannot queue behind it.
		print("  HARNESS cleared a pre-existing engine dialog: ", str(duel.dialog_open).substr(0, 120))
		duel.dialog_open = {}
	var can: bool = CustomCardEffects.can_activate(eng, p, cid, loc, z, ctx)
	print("can_activate: ", can)
	var expect_can: Variant = sc.get("expect_can", null)
	_check_bool("can_activate", expect_can, can)
	if can and not bool(sc.get("skip_resolve", false)):
		var aud_before := _ss_zones(eng)
		eng.events.clear(); duel.events.clear()
		var dlg0_open: bool = not duel.dialog_open.is_empty()
		var dlg0_lit: String = str(duel.dialog_open.get("literal", "")) if dlg0_open else ""
		var lst0: bool = not duel.list_open.is_empty()
		var ui0: int = duel.ui_pending.size()
		# Same silent-auto-answer trap as in st_native: with auto_answer != -1 _ask_optional_ui takes the automatic
		# branch and the prompt never opens, so a declared answer can never be consumed. Declared answers mean the
		# player's question is the thing under test, so make it interactive unless the fixture says otherwise.
		var _ga_decl: bool = act.has("answers") or act.has("list_picks")
		if act.has("auto_answer"):
			duel.auto_answer = int(act["auto_answer"])
		elif _ga_decl:
			duel.auto_answer = -1
			print("  PUMP: auto_answer=-1 (act declares answers/list_picks) so the custom prompt really opens")
		# The engine moves an activated card from the hand into a free S/T zone BEFORE its effect resolves, so the
		# effect runs with loc = FIELD_ST and an equip has a zone to link from. The harness used to leave the card
		# in the hand and only sweep it to the GY after resolution, which left an equip activated from the hand
		# with no zone (3217 Favorite Hero). Place it the way the engine does and resolve with the placed loc and
		# zone, so no arm needs a special case.
		var res_loc: int = loc
		var res_z: int = z
		if loc == CustomDuelOps.LOC_HAND:
			var placed: int = _activate_place_staying(eng, p, cid)
			if placed >= 0:
				res_loc = CustomDuelOps.LOC_FIELD_ST
				res_z = placed
		var handled: bool = CustomCardEffects.resolve_chain_link(eng, p, cid, res_loc, res_z, ctx)
		# Pump custom prompts raised DURING this resolution (optional_text / choose_pile_then): answer them from the
		# declared answers/list_picks and let the effect continue. Without it the prompt opens, nothing consumes it,
		# and the scenario ends on PUMP GAP with the effect never applied (Wedju Temple 2680, Skyscraper 2 2646).
		var _ga_cnt := {"ai": 0, "li": 0}
		for _gp in 60:
			_pump_live(duel, act, sc, _ga_cnt)
			if duel.dialog_open.is_empty() and duel.list_open.is_empty() and duel.ui_pending.is_empty():
				break
			_idle(duel, 400)
			duel.frame()
		var guard := 0
		while duel.ui_pending.size() > 0 and guard < 20:
			guard += 1
			print("  ui prompt pending: ", duel.ui_pending)
			break
		_idle(duel, 4000)
		# resolve_chain_link returns true while a cost/target selection it opened is still waiting for input, so
		# "resolved: true" is its return value, not proof the effect finished. Declare act.drive (+ act.dlg_ans) to
		# answer that prompt the way a player would; with nothing declared the stall is debt (a guard), never a
		# silent green - a cell whose effect never happened used to read as a clean assert against the old state.
		if int(act.get("drive", 0)) > 0:
			var _drv_ans: int = int(act.get("dlg_ans", act.get("jdlg", 1)))
			print("  DRIVE %d frames, dialog answer %d" % [int(act["drive"]), _drv_ans])
			_drive_auto(duel, int(act["drive"]), _drv_ans, int(act.get("ui_ans", 0)))
			_idle(duel, 4000)
		# Identity by literal, not by "msg": a custom prompt ("Choose the card to discard") carries msg -1.
		var dlg1_open: bool = not duel.dialog_open.is_empty()
		var dlg1_lit: String = str(duel.dialog_open.get("literal", "")) if dlg1_open else ""
		# ARM the stall, do not charge it yet: the answer pass (_pump_choices) has not run. A list the declared
		# picks answer is not a stall, and charging it here made H3400's second effect read red with its board
		# already correct (gy=[81, 3402]) - the guard was measuring its own impatience.
		var stalled: bool = (dlg1_open and (not dlg0_open or dlg1_lit != dlg0_lit)) or (not duel.list_open.is_empty() and not lst0) or (duel.ui_pending.size() > 0 and ui0 == 0)
		if stalled:
			_stall_kind = "dialog" if (dlg1_open and (not dlg0_open or dlg1_lit != dlg0_lit)) else ("list" if (not duel.list_open.is_empty() and not lst0) else "ui")
			_stall_lit = dlg1_lit
			_stall_note = "resolved=%s dlg=%s list=%s ui=%s" % [str(handled), str(duel.dialog_open).substr(0, 120), str(duel.list_open).substr(0, 80), str(duel.ui_pending).substr(0, 80)]
		_activate_spell_to_gy(eng, p, cid, res_loc)
		print("resolved: ", handled)
		print("after:  ", _state(eng))
		_check_expect(eng, sc)
		_ss_report(eng, duel, aud_before)
	else:
		# ROUND 3, FIX 1: this expect used to live inside the `if can and not skip_resolve` block, so a REFUSED act
		# never read its claim at all: _check_bool("can_activate") had already moved _asserted (so neither the LATE nor
		# the NO-EXPECTATION guard fired) and the cell read GREEN with its expect untested. A refusal leaves a defined
		# board, so the claim is read against it, and the line names which state the red is about.
		if not can:
			print("  .. act REFUSED (can_activate=false): reading the expect against the refused board - a claim that is never read must not read as satisfied")
		else:
			print("  .. skip_resolve=true: reading the expect WITHOUT the resolution, by declaration")
		_check_expect(eng, sc)
	if not duel.unported_calls.is_empty():
		print("  unported engine calls: ", duel.unported_calls)
	# End of the handler: reaching here normally is what makes the scenario not-aborted (the generic activate path has
	# no return of its own, so without this a can_activate=false cell read as ABORTED when it had simply finished).
	_sc_ok = true


## Drives the engine frame by frame answering native dialogs, list windows and player decisions, so
## an original-path effect (the native chain) can resolve headless. Without answers the duel loop
## stops at the first prompt, which is why a native flip looked like "no effect".
var _dlg_seq := {}      # {"<msg id>": [a1,a2,...]} answers consumed in order, then dlg_map/dlg_ans
var _rclick_pick := false  # right-click once whenever the chain response pick (state 10) is waiting
var _rclick_prev := false
## Dialog-answer key guard: _drive_auto answers with act["jdlg"], but cells for these kinds were
## written with "dlg_ans" / "dlg_answer" / "answers", which the flip kinds never read - the dialog
## then got the default (1) and the cell proved the default, not its declared answer. Hard failure.
func _dlg_answer_for(act: Dictionary, kind: String) -> int:
	for wrong in ["dlg_ans", "dlg_answer", "answers", "answer"]:
		if act.has(wrong):
			printerr("!! HARNESS: act kind '%s' does not read '%s' (its dialog key is 'jdlg'); the dialog would get the default" % [kind, wrong])
			guard_failures += 1
			failures += 1
	if _no_dialog and not act.has("jdlg"):
		print("  DLG none owed: expect_no_dialog is set and no 'jdlg' is declared, so no default is charged")
		return 1
	if not act.has("jdlg"):
		printerr("!! HARNESS: act kind '%s' drives auto dialogs with no 'jdlg' declared; every dialog gets the default answer 1" % kind)
		guard_failures += 1
		failures += 1
		return 1
	print("  DLG key=jdlg value=%d (declared)" % int(act["jdlg"]))
	return int(act["jdlg"])


## DESIGNATE: the engine's "designate" windows are not answered by a number.
## msg 101 ("Designate the monster that you wish to equip") and its siblings 121/123/125/126/139/148/166 open a dialog
## record and then wait for a BOARD CLICK: the effect routine (f568ac0 for the equips) asks f57a060(mask), which reads
## the cursor and the click bit for a legal target. Nothing in the instrument could name that target, so the port's own
## scripted path closed the window with no target and the card stopped at its first step (equip unlinked, ATK flat).
## `designate: [{"p":0,"z":0}]` names the zone: the harness hovers it with the press bit held while the window is open,
## prints the window it answered (msg id plus the real literal from the pack's common/db/dlg_<lang>.json) and credits
## the declaration, so the cell is not accused of letting the engine answer its own window.
const DESIGNATE_MSGS := [101, 121, 123, 125, 126, 139, 148, 166]
var _designate_picks: Array = []
var _designate_clicking := false
var _designate_last: Dictionary = {}
var _designate_used := 0
var _designate_fed := 0
var _dlg_pack: Array = []
var _dlg_pack_tried := false

## The real text of a dialog message, read from the pack's common/db/dlg_<lang>.json.
## autoload/assets.gd loads that table from res://, where the pack does not live when the harness runs with --data, so
## every dialog record the instrument printed carried literal ''. Reading it here (harness-side, no autoload change)
## makes "msg 101" print the sentence a player actually sees.
func _dlg_pack_text(msg: int) -> String:
	if not _dlg_pack_tried:
		_dlg_pack_tried = true
		var dd := _arg("data")
		var langs: Array = []
		var cur := str(Assets.lang) if Assets != null else ""
		if cur != "":
			langs.append(cur)
		if not langs.has("eng"):
			langs.append("eng")
		for lg in langs:
			if dd == "":
				break
			var pth: String = dd.path_join("common/db/dlg_%s.json" % str(lg))
			if not FileAccess.file_exists(pth):
				continue
			var f := FileAccess.open(pth, FileAccess.READ)
			if f == null:
				continue
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Array and not (j as Array).is_empty():
				_dlg_pack = j
				break
	if msg >= 0 and msg < _dlg_pack.size():
		return str(_dlg_pack[msg])
	return ""

func _designate_window_open(duel, eng) -> bool:
	var dv: Variant = duel.get("dialog_open")
	if typeof(dv) != TYPE_DICTIONARY or (dv as Dictionary).is_empty():
		return false
	var _dmsg: int = int((dv as Dictionary).get("msg", -1))
	if _dmsg in DESIGNATE_MSGS:
		return true
	# THE LIST OF 8 WAS FAR TOO SHORT. The pack's own text names about sixty designate windows - 95..168, including
	# msg 107 "Designate the Spell card that you wish to destroy" and msg 129 "Select 1 face-up Trap card for
	# destruction", which is exactly what the spells-1 lane hit on 1004/1009: the window opened, the feed did not
	# recognise it, and the pump answered it. The text is the authority, not a hand-written list: a window whose
	# loaded literal starts with "Designate" or "Select 1 ... for destruction" is a designate window.
	var _dlit: String = str((dv as Dictionary).get("literal", "")).strip_edges()
	if _dlit == "":
		_dlit = _dlg_pack_text(_dmsg).strip_edges()
	if _dlit.begins_with("Designate") or (_dlit.begins_with("Select 1") and _dlit.find("for destruction") >= 0):
		return true
	return int(eng.get("ui_target_selection_mask")) != 0


## CREDIT A DECLARED ANSWER WHERE IT IS APPLIED (2026-12-10). _resolve_accusations decides "did a declared answer
## decide this window" from _decl_consumed_dlg / _decl_consumed_list, so every route that APPLIES a declared value has
## to credit there. Five did (pump dialog :13151, pump list :13160, declare_picks :10688, pick_ids :10666, the route
## picker :12989/:12995). The act-level and step-level routes applied the cell's own dlg_ans / dlg_answer / list_ans and
## credited nothing, so a window the CELL answered was charged AUTO-ANSWERED and the cell read red - or green - on an
## accusation about the instrument. Credited only where the value is applied, never on the declaration alone.
## The identity of the window a value was applied to, in the SAME words the accusation uses, so a credit and an
## accusation can be compared instead of counted. This is the fix for "answers [1] was consumed by dialog #2 while the
## prompt under test stayed open": declared == consumed cannot see that, a signature can (2026-12-10).
func _window_sig(target, shape: String) -> String:
	if target == null:
		return "%s:unknown" % shape
	if shape == "dlg":
		var dv: Variant = target.get("dialog_open")
		if typeof(dv) == TYPE_DICTIONARY and not (dv as Dictionary).is_empty():
			return "dlg:msg=%d/type=%d" % [int((dv as Dictionary).get("msg", -1)), int((dv as Dictionary).get("type", -1))]
		return "dlg:none"
	var lv: Variant = target.get("list_open")
	if typeof(lv) == TYPE_DICTIONARY and not (lv as Dictionary).is_empty():
		return "list:loc=%d/mode=%d" % [int((lv as Dictionary).get("loc", -1)), int((lv as Dictionary).get("mode", -1))]
	return "list:none"


const CREDIT_ROW_DLG_KEYS := ["pick_ids", "declare_picks"]   # keys that pick a ROW of a declare dialog: dlg counter


func _credit_declared(key: String, sig: String = "") -> void:
	if key in CREDIT_ROW_DLG_KEYS or key in DECL_DLG_KEYS:
		_decl_consumed_dlg += 1
	elif key in DECL_LIST_KEYS:
		_decl_consumed_list += 1
	else:
		_decl_consumed_dlg += 1
	if sig == "":
		sig = "unknown"
	_credit_log.append({"key": key, "sig": sig})
	print("   CREDIT %s landed on %s" % [key, sig])


## Single choke point for answering a dialog, so every route is counted the same way.
## `src` names the declared key that supplied the value; the credit lands where the value is applied, below.
func _answer(target, v: int, src: String = "") -> void:
	# A DECLARE dialog takes its candidate from the HOLDER array, not from the answer: the answer is always Yes and
	# normal_duel.gd:986-999 writes `holder[0] = value` before `_answer_dialog(1)`. An answers array can therefore only
	# ever pick row 0 (measured by the census lane on a hand-pile pick: answers [1,0,1] and [1,1] both took the first
	# card). `declare_picks: [1]` writes the index here, before the Yes, and is consumed one per declare dialog.
	var _dlg_v: Variant = target.get("dialog_open") if target != null else null
	var _dlg: Dictionary = _dlg_v if typeof(_dlg_v) == TYPE_DICTIONARY else {}
	if not _dlg.is_empty() and _dlg.has("declare_holder") and _declare_picks.is_empty() and not _pick_ids.is_empty():
		var hp_id: Array = _dlg["declare_holder"]
		var opts_id: Array = _dlg.get("declare_options", [])
		var want_id: int = int(_pick_ids[0])
		var want_name: String = CustomDuelOps.display_name(target, want_id)
		if want_name == "":
			want_name = _name_of(want_id)
		# One resolver for every path that names a card instead of a row: the guard inside it is the same sentence.
		var row: int = _pick_id_row_in_labels(opts_id, want_id, "declare dialog", want_name, target)
		if row >= 0 and not hp_id.is_empty():
			hp_id[0] = row
			print("   PICK_ID tap row %d for card %d (%s) of %d option(s) %s" % [row, want_id, want_name, opts_id.size(), str(opts_id).substr(0, 160)])
			_pick_ids.pop_front()
			_credit_declared("pick_ids", _window_sig(target, "dlg"))  # the cell named this card and the tap took its row
	if not _dlg.is_empty() and _dlg.has("declare_holder") and not _declare_picks.is_empty():
		var hp: Array = _dlg["declare_holder"]
		var nopts: int = (_dlg.get("declare_options", []) as Array).size()
		var oi: int = int(_declare_picks[0])
		if not hp.is_empty():
			if oi < 0 or (nopts > 0 and oi >= nopts):
				# Out of range is a GUARD, not a silent row 0: a wrong index that quietly picked the first candidate is
				# exactly the false green this key exists to kill.
				print("  !! DECLARE PICK %d is out of range for %d declared option(s); nothing written, dialog answered %d" % [oi, nopts, v])
				guard_failures += 1
				if _strict:
					failures += 1
			else:
				hp[0] = oi
				print("   DECLARE pick %d of %d option(s) %s (mode=%s)" % [oi, nopts, str(_dlg.get("declare_options", [])), str(_dlg.get("declare_mode", "name"))])
				_declare_picks.pop_front()
				# THE CELL DECLARED THIS ROW: credit the dialog here, at the choke point that writes it. Without this the
				# row was written by the cell and the engine was still blamed for it - _resolve_accusations printed
				# AUTO-ANSWERED and _check_expect printed UNCONSUMED DECLARATION on cells whose measured value tracked
				# the row they declared. Measured 2026-12-09 on 2737 declare_picks [0]: lp 7300 and atk 1600 both
				# following row 0, credited_dlg=0, cell RED on two instrument lines and nothing else.
				_credit_declared("declare_picks", _window_sig(target, "dlg"))
	# TYPE 8 is the engine's own hand-selection window: it has no buttons, and closing it with a number moves no
	# card. The selection is a board click, so it is made here before the window is answered.
	if not _dlg.is_empty() and int(_dlg.get("type", -1)) == 8:
		# The window belongs to the player whose hand it is: f53f7e0(who, 0xb, 0) writes the owner to 0xa161b0 when
		# the window opens, and the engine's own f578b00/f578be0 read that same word. Answering player 0's hand for a
		# window raised for p1 took the card out of the wrong hand.
		var who := 0
		if target != null and target.get("m") != null:
			who = int(target.m.u32(0xa161b0)) & 1
		_answer_type8(target, who)
		return
	if src != "":
		_credit_declared(src, _window_sig(target, "dlg"))
	_log_prompt(target, "dlg")
	_dlg_seen += 1
	target.answer_dialog(v)



## Answers a TYPE-8 window ("Discard from your hand", msg 0xeb) the way the real window does: hover the hand slot,
## press, and let the engine's own f578be0 consume the pick; the window is then answered 0. The window belongs to
## `who` - the player stored at 0xa161b0 when it opened - so the hand read here is that player's and `discard_pick`
## names the card by id, not by slot. A cell that raises the window once per hand (1071, 1256 in hot seat) declares
## one pick per window as a list; an int keeps the old meaning and is used for every window.
func _answer_type8(target, who: int = 0) -> void:
	var ids: Array = []
	var slot := -1
	var pick: int = int(_discard_picks.pop_front()) if not _discard_picks.is_empty() else _discard_pick
	if target == null or not target.has_method("f578be0"):
		print("  !! TYPE8 discard window on an engine with no f578be0; answering it 0 with no selection")
		guard_failures += 1
		if _strict:
			failures += 1
		_log_prompt(target, "dlg")
		_dlg_seen += 1
		target.answer_dialog(0)
		return
	var hand_n: int = CustomDuelOps.pile_count(target, who, 11)
	for i in hand_n:
		var idx: int = CustomDuelOps.pile_idx(target, who, 11, i)
		var cid: int = CustomDuelOps.raw_id(target, idx) if idx != 0 else 0
		ids.append(cid)
		if pick != 0 and cid == pick:
			slot = i
	if pick == 0:
		_pump_gap({}, "type-8 discard window opened with no `discard_pick` declared; the engine picks the card, not the cell")
		slot = 0
	elif slot < 0:
		print("  !! DISCARD_PICK %d is not in player %d's hand %s; no card selected, window answered 0" % [pick, who, str(ids)])
		guard_failures += 1
		if _strict:
			failures += 1
	var done := false
	if slot >= 0 and slot < hand_n:
		var hover := {"p": who, "loc": 11, "i": slot, "card": target.f5419b0(who, 11, slot)}
		print("   TYPE8 discard p%d: card %d at hand slot %d of %s" % [who, int(ids[slot]), slot, str(ids)])
		for _k in 40:
			target.set_frame_input(0x200, 0, hover, -1)
			var complete: int = target.f578be0()
			target.set_frame_input(0, 0, hover, -1)
			if complete != 0:
				done = true
				break
	if not done:
		print("  !! TYPE8 discard did not complete after 40 press frames; window answered 0 anyway")
		guard_failures += 1
		if _strict:
			failures += 1
	_log_prompt(target, "dlg")
	_dlg_seen += 1
	target.answer_dialog(0)

## SPEED (patch 12b): ONE place to step the engine, so a cell that never goes idle costs a budget
## instead of the whole run. Semantics are unchanged when --cell-budget is absent: the same
## run_until_idle() call goes through untouched. With a budget, the same call is made in chunks and
## the wall clock is read between chunks, which cannot change the frame sequence: either
## run_until_idle stops at idle (later chunks are no-ops) or it runs its full count (the chunks sum
## to it). A cell that blows the budget is red BY NAME with its last state line, and the rest of the
## file still produces a trailer - the thing rc=124 destroys.
var _cell_budget_ms := 0     # --cell-budget=<seconds>, 0 = off (the default: no behaviour change)
var _cell_deadline := 0
var _cell_over := false
var _cells_over := 0
var _idle_calls := 0
var _scripted_windows := 0   # windows the port answered itself (auto_answer) instead of opening them
var _idle_frames := 0
const IDLE_CHUNK := 250      # frames per chunk while a budget is armed

func _idle(obj, cap: int) -> bool:
	if _cell_over:
		return false
	_idle_calls += 1
	if _cell_budget_ms <= 0:
		_idle_frames += cap
		obj.run_until_idle(cap)
		return true
	var left: int = cap
	while left > 0:
		var chunk: int = mini(left, IDLE_CHUNK)
		obj.run_until_idle(chunk)
		left -= chunk
		_idle_frames += chunk
		if Time.get_ticks_msec() >= _cell_deadline:
			_budget_breach("run_until_idle(%d)" % cap)
			return false
	return true

## One named line, one last state, one red cell. The state is read through the same _state() the
## log already prints, so the line a lane needs at the moment of the stall is the line it would
## have had to re-run at 105s to get.
func _budget_breach(where: String) -> void:
	if _cell_over:
		return
	_cell_over = true
	var last := "no duel"
	if _cur != null:
		last = _state(_cur).substr(0, 400)
	print("  !! CELL BUDGET EXCEEDED in %s (budget %dms, cell '%s'): the engine never went idle, so this cell has no verdict. LAST STATE: %s" % [where, _cell_budget_ms, _sc_cur, last])
	guard_failures += 1
	# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
	_instrument_guards += 1

func _budget_hit() -> bool:
	if _cell_over:
		return true
	if _cell_budget_ms <= 0:
		return false
	if Time.get_ticks_msec() >= _cell_deadline:
		_budget_breach("frame loop")
		return true
	return false

## A budget hit is a defect in the RUN, not a condition a fixture can declare. _budget_breach only counts a guard, and a
## guard is convertible: expect_guards absorbs it, a control (expect_fail) subtracts it, a characterization cell resets
## failures to its start. Every cell verdict path calls this AFTER its own absorption, so the red survives all three.
## Once per cell: _budget_red_charged is cleared where _cell_over is.
var _budget_red_charged := false
func _charge_budget_red() -> void:
	if not _cell_over or _budget_red_charged:
		return
	_budget_red_charged = true
	failures += 1
	print("  !! CELL BUDGET RED: '%s' exceeded its %dms budget. This is a failure of the run, counted in failure_events whatever the cell declares (expect_guards, expect_fail, characterization do not apply)." % [_sc_cur, _cell_budget_ms])

func _drive_auto(eng, frames: int, dlg_ans: int, ui_ans: int, pick: Variant = null, expect_dlg := false, dlg_declared := false) -> void:
	var answered := 0
	for i in frames:
		if _budget_hit():
			print("   AUTO_STOP: cell budget reached at frame %d of %d (no verdict from this drive)" % [i, frames])
			_note_dlg_use(answered, dlg_ans, expect_dlg)
			return
		if pick != null and i >= int(pick.get("click_at", 3)) and i <= int(pick.get("click_at", 3)) + int(pick.get("len", 8)):
			_hover_flag(eng, true)
			eng.m.set_u32(0xa161a4, int(pick.get("p", 0)))
			eng.m.set_u32(0xa161a8, int(pick.get("loc", 0)))
			eng.m.set_u32(0xa161ac, int(pick.get("idx", 0)))
			if pick.get("natural", true):
				_hover_card(eng, CustomDuelOps.zone_idx(eng, int(pick.get("p", 0)), int(pick.get("hz", 0))))
				eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) | 0x201)
			else:
				eng.m.set_u32(0xa13408, eng.m.u32(0xa13408) | 2)
				eng.m.set_u16(0xa1340e, (int(pick.get("loc", 5)) << 9) | (int(pick.get("p", 0)) << 8))
				eng.m.set_u8(0xa13410, int(pick.get("idx", 0)))
		elif pick != null and i > int(pick.get("click_at", 3)) + int(pick.get("len", 8)):
			eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~0x201)
			_hover_flag(eng, false)
		if _rclick_prev:
			eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) & ~0x100)
			_rclick_prev = false
		elif _rclick_pick and eng.dialog_open.is_empty() and eng.m.u8(0xa16090) == 10:
			eng.m.set_u32(0xa114a8, eng.m.u32(0xa114a8) | 0x100)
			_rclick_prev = true
			print("   AUTO_RCLICK f%d at chain response pick (state 10)" % i)
		if not eng.dialog_open.is_empty():
			# Per-dialog answers: _dlg_map {"<msg id>": button}; any other dialog gets dlg_ans.
			var dans: int = int(_dlg_map.get(str(int(eng.dialog_open.get("msg", -1))), dlg_ans))
			var sq: Array = _dlg_seq.get(str(int(eng.dialog_open.get("msg", -1))), [])
			if not sq.is_empty():
				dans = int(sq[0])
				sq.remove_at(0)
			print("   AUTO_DLG f%d %s -> %d" % [i, str(eng.dialog_open).substr(0, 180), dans])
			var _dlg_sig: String = _window_sig(eng, "dlg")  # BEFORE the answer: answering closes the window
			_answer(eng, dans)
			# CREDIT WHERE APPLIED (2026-12-10): when the fixture DECLARED this answer (dlg_declared), the cell chose it
			# and the drive only carried it to the window. Without this, a route whose only answer channel is this driver
			# could never clear AUTO-ANSWERED no matter what the fixture declared: measured on 3617 Toxic Bubble, which
			# declared jdlg and was still charged "the ENGINE answered it". Gated on the declaration, so the DEFAULT
			# answer (no key declared) is still charged as an engine answer.
			if dlg_declared:
				_credit_declared("jdlg", _dlg_sig)
			answered += 1
		elif not eng.list_open.is_empty():
			if eng.list_open.get("closing", false):
				eng.list_gone()
			else:
				print("   AUTO_LIST f%d %s -> 0" % [i, str(eng.list_open).substr(0, 140)])
				_log_prompt(eng, "list")
				eng.list_close(0)
		elif not eng.ui_pending.is_empty():
			print("   AUTO_UI f%d %s -> %d" % [i, str(eng.ui_pending).substr(0, 140), ui_ans])
			eng.ui_answer(ui_ans)
		if not eng.frame():
			print("   AUTO_DONE f%d" % i)
			_note_dlg_use(answered, dlg_ans, expect_dlg)
			return
	print("   AUTO_TIMEOUT after %d frames" % frames)
	_note_dlg_use(answered, dlg_ans, expect_dlg)


## A cell that declares a dialog answer and never gets a dialog proved nothing about that answer.
## AUTO_TIMEOUT used to be a plain print, so such a cell stayed green with its answer unused.
func _note_dlg_use(answered: int, dlg_ans: int, expect_dlg: bool) -> void:
	_no_dialog_consulted = true
	if _no_dialog:
		if _dlg_seen == 0:
			print("   NO DIALOG, as declared by expect_no_dialog: no answer was owed, so no unused-answer charge")
			return
		printerr("!! DECLARED NO DIALOG BUT ONE OPENED: expect_no_dialog is set and the act met %d dialog(s), so the declaration is false" % _dlg_seen)
		guard_failures += 1
		failures += 1
		return
	if not expect_dlg: return
	if _dlg_seen > 0:
		print("   DLG answered %d time(s) with %d" % [answered, dlg_ans])
		return
	printerr("!! NO AUTO DIALOG: the act declared answer %d but the auto_dlg driver never met a dialog, so that answer was never used (an answer given by another route in this act is not counted here)" % dlg_ans)
	guard_failures += 1
	failures += 1


func _name_of(id: int) -> String:
	for k in _cards_by_name:
		if _cards_by_name[k] == id:
			return k
	return "(original card)"


## Append the prompt that is open right now on `target` (a Duel or a JoeyPresentationAdapter) to _prompt_log.
## One place that reports a window the harness logged while the cell declared no answer. Called from BOTH loggers: the
## rising-edge watcher in _process (the path a real list window takes) and _log_prompt (the fallback for a window that
## opens and closes inside one frame). It lived only in the fallback for one run, and the level-up cell it was built for
## printed nothing: the window opened, the engine answered it, and the line never ran.
func _note_prompt(kind: String) -> void:
	if _sc_allow_open:
		return
	# NO KEY-BASED GUARD HERE ANY MORE. The old test suppressed the notice when the cell declared any answer key, and the
	# stage-1 reporter narrowed it to _decl_dlg / _decl_list - which do not contain "answers" and so accused a delivered
	# answer. Both are wrong for the same reason: the question is not which key the cell named, it is whether the pump
	# consumed a declared answer for this window. That is decided at cell end in _resolve_accusations.
	# DEFER THE DECISION TO CELL END. This runs as the window OPENS (the rising-edge watcher in _process and
	# _log_prompt), so nothing has been consumed yet and the only honest thing to record here is which window it was.
	# "Did a declared answer decide it" is known only after the pump has run, and that is what _resolve_accusations
	# asks at the end of the cell.
	var _ident: String = ""
	if not _prompt_log.is_empty():
		var _pe: Dictionary = _prompt_log.back()
		if str(_pe.get("k", "")) == "dlg":
			_ident = "msg %s literal '%s'" % [str(_pe.get("msg", "")), str(_pe.get("text", ""))]
		else:
			_ident = "list loc %s mode %s" % [str(_pe.get("loc", "")), str(_pe.get("mode", ""))]
	var _sig: String = ""
	if not _prompt_log.is_empty():
		var _sp: Dictionary = _prompt_log.back()
		if str(_sp.get("k", "")) == "dlg":
			_sig = "dlg:msg=%d/type=%d" % [int(_sp.get("msg", -1)), int(_sp.get("type", -1))]
		else:
			_sig = "list:loc=%d/mode=%d" % [int(_sp.get("loc", -1)), int(_sp.get("mode", -1))]
	_accuse_pending.append({"kind": kind, "ident": _ident, "sig": _sig})


## Decide, at the end of a cell, which logged windows were really the engine's choice. A window of a kind whose
## declared answer the pump consumed is NOT an accusation: the answer arrived, whatever key carried it. Windows are
## credited in the order they opened, which is the order the pump answers them in - so a cell that declares one answer
## for two prompts gets one delivery and one accusation, instead of both or neither.
func _resolve_accusations(duel = null) -> void:
	# MATCH BY WINDOW, NOT BY SHAPE (2026-12-10). The old rule handed out credits in open order per kind, so an answer
	# spent on dialog #2 paid for dialog #1: declared == consumed stayed true while the window under test was never
	# answered - the shape the engine-gaps lane hit on 3641 clause 2 ("answers [1] consumed by dialog #2, the prompt
	# still open"). A credit now names the window it landed on, and only a credit that NAMES this window pays for it.
	var _used: Array = []
	for _ac in _accuse_pending:
		var _k: String = str(_ac.get("kind", ""))
		var _sig: String = str(_ac.get("sig", ""))
		var _hit: int = -1
		for _ci in _credit_log.size():
			if _ci in _used:
				continue
			if str((_credit_log[_ci] as Dictionary).get("sig", "")) == _sig:
				_hit = _ci
				break
		if _hit >= 0:
			_used.append(_hit)
			continue
		var _elsewhere: String = ""
		for _ci in _credit_log.size():
			if not (_ci in _used):
				_elsewhere = str((_credit_log[_ci] as Dictionary).get("sig", ""))
				break
		if _elsewhere != "":
			# PRINT-ONLY in this commit: it names the mis-credit instead of leaving it to be inferred from counts, and
			# it is counted so the population can be measured before anything is charged for it.
			_wrong_window_n += 1
			print("  !! ANSWER SPENT ON ANOTHER WINDOW in '%s' (%s): this window (%s) has no declared answer of its own, and a declared answer landed on %s instead - declared==consumed cannot see this" % [_sc_cur, _k, _sig, _elsewhere])
		_auto_answered += 1
		_auto_answered_total += 1
		if not _auto_answered_cells.has(_sc_cur):
			_auto_answered_cells.append(_sc_cur)
		print("  !! AUTO-ANSWERED PROMPT in '%s' (%s): %s - no declared answer was consumed for this window, so the ENGINE answered it and the choice this cell measures is not the player's. Declare answers/list_picks, or allow_open_prompt if the open window is the thing under test" % [_sc_cur, _k, str(_ac.get("ident", ""))])
	# A CREDIT WHOSE WINDOW IS STILL OPEN (parent ruling 2026-12-10). The 3641 clause-2 board was answered four times,
	# credited four times, and the question was STILL open: each declared answer bought one more re-ask. A credit that
	# names a window which is still open at cell end did not answer it, so it is charged by name. allow_open_prompt
	# stays out: there the open window IS the thing under test.
	if duel != null and not _sc_allow_open and not _credit_log.is_empty():
		var _still: Array = []
		if typeof(duel.get("dialog_open")) == TYPE_DICTIONARY and not (duel.dialog_open as Dictionary).is_empty():
			_still.append(_window_sig(duel, "dlg"))
		if typeof(duel.get("list_open")) == TYPE_DICTIONARY and not (duel.list_open as Dictionary).is_empty():
			_still.append(_window_sig(duel, "list"))
		for _r in _credit_log:
			if str((_r as Dictionary).get("sig", "")) in _still:
				failures += 1
				_wrong_window_charged += 1
				print("  !! CREDITED BUT STILL OPEN in '%s': the declared %s was credited to %s and that window is STILL OPEN at cell end, so the credit resolved nothing - the answer bought a re-ask, not an answer" % [_sc_cur, str((_r as Dictionary).get("key", "")), str((_r as Dictionary).get("sig", ""))])
	_accuse_pending.clear()


func _log_prompt(target, kind: String) -> void:
	if target == null:
		return
	if kind == "dlg":
		var dv: Variant = target.get("dialog_open")
		if typeof(dv) == TYPE_DICTIONARY and not (dv as Dictionary).is_empty():
			var d: Dictionary = dv
			_prompt_log.append({"k": "dlg", "msg": int(d.get("msg", -1)), "type": int(d.get("type", -1)), "text": str(d.get("literal", ""))})
	else:
		var lv: Variant = target.get("list_open")
		if typeof(lv) == TYPE_DICTIONARY and not (lv as Dictionary).is_empty():
			if _list_edge_logged:
				return   # _process already logged this open window on its rising edge; never log one window twice
			var l: Dictionary = lv
			_prompt_log.append({"k": "list", "loc": int(l.get("loc", -1)), "mode": int(l.get("mode", -1))})
	_note_prompt(kind)


## Route-independent list logging: a list window is logged when it OPENS (rising edge seen on a frame), whichever code
## later closes it. _log_prompt("list") at the pump/auto sites stays as the fallback for a window that opens and is
## closed inside one frame (never seen here) and skips a window this watcher already logged.
var _list_edge_logged := false
func _process(_dt: float) -> void:
	var c = _cur
	if c == null or (typeof(c) == TYPE_OBJECT and not is_instance_valid(c)):
		_list_edge_logged = false
		return
	var lv: Variant = c.get("list_open")
	var open_now: bool = typeof(lv) == TYPE_DICTIONARY and not (lv as Dictionary).is_empty()
	if open_now and not _list_edge_logged:
		_list_edge_logged = true
		var l: Dictionary = lv
		_prompt_log.append({"k": "list", "loc": int(l.get("loc", -1)), "mode": int(l.get("mode", -1))})
		_note_prompt("list")
	elif not open_now:
		_list_edge_logged = false


## n-th logged prompt of `kind` ("dlg" or "list"), field `f`; -1 when there is no such prompt, so an asserted index
## that never opened reads as a mismatch, never as a pass.
## THE ROW A TAP RESOLVED TO, THE CARD THAT ROW SHOWED, AND WHAT THE WINDOW RETURNED. Three fields on the same list
## entry the watcher created, on purpose separate: `row` is what the harness asked the window for, `closed` is the value
## the window actually closed with, and `row_card` is the card the row displayed before the click. A hit-area offset and
## a pick swap disagree differently, and one field cannot tell them apart (live wrong-card picker report, 2026-12-07).
func _list_row_card(target, row: int) -> int:
	if target == null or row < 0:
		return -1
	var lv: Variant = target.get("list_open")
	if typeof(lv) != TYPE_DICTIONARY or (lv as Dictionary).is_empty():
		return -1
	# THE CARD A ROW SHOWS IS THE ENTRY THE WINDOW DRAWS - for a custom list too.
	# custom_pick["keep"] does NOT hold the card each row shows. It holds the PILE POSITION of every drawn row:
	# ask_pile_card appends the loop index of the entry it kept (custom_duel_ops.gd:6132) and finish_pile_pick
	# hands that same position to the effect as the pile index (custom_duel_ops.gd:6205). Resolving it through
	# raw_id - which masks and calls cards.id_of(index), card_tables.gd:147 - prints the card whose TABLE INDEX
	# happens to equal the position: a real id for a card that was never in the window (row 0 of a two-row grave
	# list printed 1504, and the tap had added a different card entirely). Reading it that way is how
	# probe_3155_keepmap blessed the wrong model: position 19 is where the first survivor sat, not "entry 19".
	# ask_pile_card compacts the engine buffer down to the kept entries and clears the tail
	# (custom_duel_ops.gd:6129-6140), so drawn row k is buffer entry k exactly as it is for a native list. Both
	# kinds read f4073f0 here - the same read the LIST ENTRIES line prints - so the two lines cannot disagree.
	# A native list is read the same way: f5419b0 is the ADDRESS of a row's entry (duel_prims.gd: loc 0xd ->
	# 0xa120f8 + q + i*4), and returning that as "the card" printed 0xa120f8 on a one-row list. f4073f0 is what
	# the window draws, and it is what both kinds must report.
	if not target.has_method("f4073f0") or not target.has_method("f4073e0"):
		return -1
	var n_rows: int = int(target.f4073e0())
	# Silent here: this helper is also called per pile row by the pile_view instrument, where "no list entry for
	# this index" is ordinary. The two logging sites below the pick (CHOICE list / LIVE_CHOICE list) turn a -1 into
	# a loud line, so a missing row is never mistaken for a card.
	if row >= n_rows:
		return -1
	var e: int = int(target.f4073f0(row))
	if e == 0:
		return -1
	return int(target.cards.id_of(e))


func _log_list_pick(target, row: int, row_card: int) -> void:
	if target == null:
		return
	var lv2: Variant = target.get("list_open")
	if typeof(lv2) != TYPE_DICTIONARY or (lv2 as Dictionary).is_empty():
		return
	var l2: Dictionary = lv2
	var entry: Dictionary = {}
	for i in range(_prompt_log.size() - 1, -1, -1):
		var e: Dictionary = _prompt_log[i]
		if str(e.get("k", "")) == "list" and int(e.get("loc", -2)) == int(l2.get("loc", -1)) and not e.has("row"):
			entry = e
			break
	if entry.is_empty():
		entry = {"k": "list", "loc": int(l2.get("loc", -1)), "mode": int(l2.get("mode", -1))}
		_prompt_log.append(entry)
	entry["row"] = row
	entry["row_card"] = row_card


## The value the window closed with, written onto the newest list entry once the click has gone through.
func _log_list_closed(v: int, captured := false) -> void:
	for i in range(_prompt_log.size() - 1, -1, -1):
		var e2: Dictionary = _prompt_log[i]
		if str(e2.get("k", "")) == "list":
			e2["closed"] = v
			e2["closed_captured"] = captured
			# `closed` is a measurement ONLY when it was captured, and this line says which it is. `row` is always
			# what the tap asked the window for. A captured value is the row the engine accepted; -1 is the absence
			# of a capture and nothing else - it is not a close value and it is not evidence that the pick failed.
			var _why: String = ("captured: list_close recorded the row the engine accepted before the closing call zeroed it" if captured else "NOT CAPTURED: nothing recorded the close, so -1 here is a placeholder and not a measurement - set \"list_close_capture\": true to record it")
			print("   LIST PICK loc=%s row=%s row_card=%s closed=%d (%s)" % [str(e2.get("loc", -1)), str(e2.get("row", -1)), str(e2.get("row_card", -1)), v, _why])
			return


## A LIVE list window: count, pile loc, kind and row ids, read from the engine's own buffers rather than from
## _prompt_log. Returns -2 for "no window is open" so a caller can tell that apart from a real 0, which is the whole
## point: a reader that answers a plausible number when nothing is open turns every list cell green for free.
## Where the answer came from, printed by _query beside every list read: "live" (the engine's list_open), "prompt" (a
## Joey name list, which is an ask_optional dialog - custom_duel_ops.gd:5975 _open_optional_prompt with declare_mode
## "list"), "prompt_refused" (a dialog that LOOKS like a list but was injected by the fixture) or "none".
var _list_src := "none"

func _list_live(duel, p: int, what: String, i: int = -1) -> int:
	var lo = duel.get("list_open")
	if lo == null or not (lo is Dictionary) or (lo as Dictionary).is_empty() or bool((lo as Dictionary).get("closing", false)):
		return _list_prompt_live(duel, p, what, i)
	var d: Dictionary = lo
	_list_src = "live"
	if d.has("p") and int(d.get("p", -1)) != p:
		return -2
	match what:
		"open": return 1
		"kind": return 1 if d.has("custom_pick") else 0
		"loc": return int(d.get("loc", -1))
		"count":
			var engc = duel.engine if duel is JoeyPresentationAdapter else duel
			return int(engc.m.u16(0xa11924))
		"row":
			if i < 0:
				return -1
			var engr = duel.engine if duel is JoeyPresentationAdapter else duel
			if i >= int(engr.m.u16(0xa11924)):
				return -1
			return CustomDuelOps.raw_id(engr, engr.m.u16(0xa11624 + i * 4) & 0xfff)
	return -2


## THE JOEY ROUTE'S LIST IS A PROMPT, NOT A WINDOW (2026-12-10). ask_pile_card sends Joey down ask_pick
## (custom_duel_ops.gd:6128-6144), which opens an ask_optional dialog with declare_mode "list" instead of the engine's
## list_open, so a Joey pile pick is a name list and the reader has to read it there or not at all. listkind 2 marks this
## shape, so no existing 0/1 claim changes meaning.
##
## THE DISTINCTION THIS ARM HAS TO KEEP, because a fixture can declare a dialog too: an ENGINE-opened list prompt is
## _open_optional_prompt's dict (custom_duel_ops.gd:5975), which always carries callable `custom_yes`/`custom_no` and never
## `response_prompt`; a fixture's `inject_dialog` arms duel.dialog_open itself with `response_prompt: true` (this file's
## SYNTHETIC branch). A cell that injects its own list would otherwise read listkind 2 and look like it measured the Joey
## route when it measured its own fixture, so an injected dialog is REFUSED here by name and the refusal is printed with
## the source, not left in a note.
func _list_prompt_live(duel, p: int, what: String, i: int = -1) -> int:
	var dlg = duel.get("dialog_open")
	if dlg == null or not (dlg is Dictionary) or (dlg as Dictionary).is_empty():
		_list_src = "none"
		return -2
	var d: Dictionary = dlg
	if str(d.get("declare_mode", "")) != "list":
		_list_src = "none"
		return -2
	if bool(d.get("response_prompt", false)) or not (d.get("custom_yes") is Callable):
		_list_src = "prompt_refused"
		print("  LISTREAD prompt-list REFUSED (src=prompt_refused): this dialog was declared by the fixture (response_prompt=%s, custom_yes callable=%s), not opened by the engine - it is not a window and this read does not count" % [str(d.get("response_prompt", false)), str(d.get("custom_yes") is Callable)])
		return -2
	_list_src = "prompt"
	var opts: Array = d.get("declare_options", []) if d.get("declare_options") is Array else []
	match what:
		"open": return 1
		"kind": return 2
		"count": return opts.size()
		"loc":
			# The dialog carries no pile loc: ask_pick builds labels from it and drops it. -1 is the honest answer, and
			# the caller prints it as such rather than borrowing the loc of some other read.
			return -1
		"row":
			# Labels are display names and the tokens stay inside ask_pick's closures, so a row's CARD ID is not
			# readable on this shape. -1, not a label parsed into a number.
			return -1
	return -2


func _prompt_nth(kind: String, f: String, n: int) -> Variant:
	var i := 0
	for e in _prompt_log:
		if str((e as Dictionary).get("k", "")) != kind:
			continue
		if i == n:
			return (e as Dictionary).get(f, -1)
		i += 1
	return -1


func _same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		# exact numeric compare: int() truncation made 0.9 == 0 and 2636.99 == 2636 green
		return absf(float(a) - float(b)) < 0.000001
	return str(a) == str(b)


var _sc_list_text := ""   # last list prompt body seen in an ai_battle scenario (for expect_list)
var _sc_native_idx := 0


func _sc_find_native(eng, p: int) -> int:
	# First native spell whose activation validates for `p` (used as the lock probe card).
	if _sc_native_idx > 0:
		return _sc_native_idx
	var joey: bool = CustomDuelOps.is_joey(eng)
	for i in range(1, 0x1000):
		if joey:
			if (eng.f4025d0(i) & 0xffff) != 0x16:
				continue
			if _s32_j(eng, eng.f59dbe0(i)) < 0:
				continue
			var cand: int = eng._jw_candidate((p << 31) | (11 << 16) | i, 0)
			if eng.f59dd90(cand, 0, 1) != 0:
				_sc_native_idx = i
				break
		else:
			if eng.ctype(i) != 0x16:
				continue
			if eng.f56e540(i) < 0:
				continue
			var e: int = eng.m.local(20)
			eng.m.set_u16(e, i)
			eng.m.set_u16(e + 2, p & 1)
			if eng.f551a40(e, 0, 1) != 0:
				_sc_native_idx = i
				break
	print("  SC native probe card idx=%d raw=%d" % [_sc_native_idx, eng.cards.id_of(_sc_native_idx) & 0xffff if _sc_native_idx > 0 else 0])
	return _sc_native_idx


func _s32_j(eng, v: int) -> int:
	return v - 0x100000000 if v >= 0x80000000 else v


func _sc_probe(eng, p: int, probe: Dictionary) -> void:
	var joey: bool = CustomDuelOps.is_joey(eng)
	if probe.has("set_turn"):
		var t: int = int(probe["set_turn"])
		if joey:
			eng.m.set_u16(0xa577f8, t)
		else:
			eng.m.set_u16(0xa133f0, t)
		print("  SC turn := %d" % t)
		return
	if bool(probe.get("lock", false)):
		for lp in [0, 1]:
			var pf: Dictionary = CustomDuelOps.pflags(eng, lp)
			print("  SC lock p=%d active=%s locked=%s until=%s count=%s count_turn=%s turn=%d" % [lp, str(CustomDuelOps.sc_lock_active(eng, lp)), str(CustomDuelOps.activation_locked(eng, lp)), str(pf.get("sc_lock_until", -1)), str(pf.get("sc_count", 0)), str(pf.get("sc_count_turn", -1)), CustomDuelOps.turn_number(eng)])
		return
	if probe.has("can_custom"):
		var cc: int = _id(probe["can_custom"])
		var cloc: int = int(LOC.get(str(probe.get("loc", "hand")), 11))
		var pi: int = CustomDuelOps.find_pile_index_by_id(eng, p, cloc, cc) if cloc != 0 else -1
		print("  SC can_custom p=%d cid=%d loc=%d -> %s" % [p, cc, cloc, str(CustomCardEffects.can_activate(eng, p, cc, cloc, int(probe.get("z", -1)), {"pile_i": maxi(pi, 0)}))])
		return
	var nidx: int = _sc_find_native(eng, 1 - p)
	if nidx <= 0:
		print("  SC no native probe card found")
		return
	if bool(probe.get("auto_validate", false)):
		for lp in [1 - p, p]:
			if joey:
				var cand2: int = eng._jw_candidate((lp << 31) | (11 << 16) | nidx, 0)
				print("  SC validate p=%d -> f59dd90=%d (locked=%s)" % [lp, eng.f59dd90(cand2, 0, 1), str(CustomDuelOps.activation_locked(eng, lp))])
			else:
				var e2: int = eng.m.local(20)
				eng.m.set_u16(e2, nidx)
				eng.m.set_u16(e2 + 2, lp & 1)
				print("  SC validate p=%d -> f551a40=%d (locked=%s)" % [lp, eng.f551a40(e2, 0, 1), str(CustomDuelOps.activation_locked(eng, lp))])
		return
	if bool(probe.get("auto_append", false)):
		if joey:
			var before_j: int = eng.m.u16(0xa55c84)
			var rj: int = eng.f5ba310(0, (p << 31) | (11 << 16) | nidx, 0, 0)
			var appended_j: bool = eng.m.u16(0xa55c84) != before_j
			eng.m.set_u16(0xa55c84, before_j)
			print("  SC append p=%d -> ret=%d appended=%s (locked=%s)" % [p, rj, str(appended_j), str(CustomDuelOps.activation_locked(eng, p))])
		else:
			var before_c: int = eng.m.u16(0xa15fc2)
			var rc: int = eng.f53b960(0, (p << 31) | (11 << 16) | nidx, 0)
			var appended_c: bool = eng.m.u16(0xa15fc2) != before_c
			eng.m.set_u16(0xa15fc2, before_c)
			print("  SC append p=%d -> ret=%d appended=%s (locked=%s)" % [p, rc, str(appended_c), str(CustomDuelOps.activation_locked(eng, p))])
		return


func _set_phase(duel: Duel, ph: int) -> void:
	var v := duel.m.u16(0xa133f2)
	duel.m.set_u16(0xa133f2, (v & ~0xe) | ((ph & 7) << 1))


var _net_sink: Object = null
var _net_picks: Array = []          # scripted answers to the engine's prompts, in order (ai_battle with "net": true)
var _net_pick_i := 0                # how many of those answers have been used
var _net_default: Dictionary = {}   # answer once the script runs out: {"yes": net_val != -1, "val": net_val}


func _net_req() -> int:
	var n := 0
	if _net_sink == null:
		return 0
	for pk in _net_sink.sent:
		if pk.size() >= 2 and pk.decode_u16(0) == CustomDuelOps.NET_REQUEST_KIND:
			n += 1
	return n


func _net_op15(op := 15) -> int:
	var n := 0
	if _net_sink == null:
		return 0
	for pk in _net_sink.sent:
		if pk.size() > 2 and pk[2] == op:
			n += 1
	return n


# --- NETWORK DRIVE: the three verbs the Dragons lane asked for ---------------------------------
# One install point, used by ai_battle with "net": true (the two-machine rigs have their own hook):
# game_mode GAME_NETWORK, duel.net = the recording transport, and the engine's own prompt hook
# (CustomDuelOps.net_test_hook) answering from the scenario's scripted picks. Every prompt the engine
# asks is printed, with the candidate rows when it offers a list, so a scenario can be written from the
# log instead of from a guess. Nothing here changes a local (non-network) path.
func _net_arm(dl, act: Dictionary) -> void:
	var sink := GDScript.new()
	sink.source_code = "extends RefCounted\nvar sent: Array = []\nvar answers: Array = []\nvar answer_i := 0\nvar terminated := false\nfunc send(pk) -> bool:\n\tsent.append(pk)\n\treturn true\nfunc active() -> bool:\n\treturn true\nfunc take_custom(_seq: int) -> Array:\n\tif answer_i < answers.size():\n\t\tvar a: Array = answers[answer_i]\n\t\tanswer_i += 1\n\t\treturn a\n\treturn [1, 0]\n"
	sink.reload()
	_net_sink = sink.new()
	_net_sink.answers = Array(act.get("net_answers", []))
	_net_picks = Array(act.get("net_picks", []))
	_net_pick_i = 0
	_net_default = {"yes": int(act.get("net_val", 0)) >= 0, "val": int(act.get("net_val", 0))}
	dl.game_mode = DuelBase.GAME_NETWORK
	dl.net = _net_sink
	CustomDuelOps.net_test_hook = func(kind: String, text: String, extra: Dictionary) -> Dictionary:
		var ans: Dictionary = _net_answer(kind, text, extra)
		var opts := ""
		if extra.has("declare_options"):
			opts = " options=%s" % str(extra["declare_options"]).substr(0, 200)
		print("  NET HOOK #%d kind=%s text=%s%s -> yes=%s val=%d" % [_net_pick_i, kind, str(text).substr(0, 120), opts, str(ans.get("yes", false)), int(ans.get("val", 0))])
		return ans
	print("  NET DRIVE on: game_mode=%d answers=%d picks=%d" % [dl.game_mode, _net_sink.answers.size(), _net_picks.size()])


## Scripted answer for one engine prompt. Entries are consumed in order:
##   {"yes": bool, "val": int}                        answer this prompt
##   {"kind": "opt" | "pile", ...}                    only for that hook kind (opt = yes/no or list row, pile = pile index)
##   {"has": "substring", ...}                        only if the prompt text contains it (others are skipped over)
## "val" is what a list prompt reads as the chosen row: the index of the option the engine offered.
func _net_answer(kind: String, text: String, _extra: Dictionary) -> Dictionary:
	while _net_pick_i < _net_picks.size():
		var e: Dictionary = _net_picks[_net_pick_i]
		if str(e.get("kind", "")) != "" and str(e["kind"]) != kind:
			break
		if str(e.get("has", "")) != "" and str(text).find(str(e["has"])) < 0:
			_net_pick_i += 1
			continue
		_net_pick_i += 1
		return {"yes": bool(e.get("yes", true)), "val": int(e.get("val", 0))}
	_net_pick_i += 1
	return _net_default.duplicate()


## The frame loop shared by the network verbs: the engine runs, the prompt hook answers, and a drive that
## stops moving while the peer still owes an answer prints NET WAITING once (that line is the signal that
## this prompt has no scripted answer yet).
func _net_frames(dl, eg, act: Dictionary, frames: int) -> void:
	var last := ""
	var still := 0
	var warned := false
	for fr in frames:
		if _budget_hit():
			return
		_idle(dl, 400)
		dl.frame()
		var st: String = _state(eg)
		if st == last:
			still += 1
		else:
			last = st
			still = 0
		if _net_req() > 0 and still >= 60 and not warned:
			warned = true
			print("  NET WAITING requests=%d sent=%d frame=%d state=%s" % [_net_req(), _net_sink.sent.size(), fr, st.substr(0, 120)])
		if bool(act.get("dlg", false)) and not dl.dialog_open.is_empty() and act.has("dlg_ans"):
			_answer(dl, int(act["dlg_ans"]))
		if bool(act.get("dlg", false)) and not dl.list_open.is_empty() and act.has("list_ans") and not dl.list_open.get("closing", false):
			_sc_list_text = str(dl.list_open)
			dl.list_close(int(act["list_ans"]))
			dl.list_gone()


## Teardown: print what the transport carried, then remove it so the next scenario starts local.
func _net_disarm(dl) -> void:
	if _net_sink == null:
		return
	var hist := {}
	for pk in _net_sink.sent:
		var op: int = int(pk[2]) if pk.size() > 2 else -1
		hist[op] = int(hist.get(op, 0)) + 1
	print("  NET sent=%d requests=%d ops=%s" % [_net_sink.sent.size(), _net_req(), str(hist)])
	dl.net = null
	CustomDuelOps.net_test_hook = Callable()


## One line per scenario: it ran and whether it moved the failure count. A scenario with no RUN line never
## happened (a timeout, a crash), which is what a chunk report has to make visible. Over SLOW_MS is called
## out so a chunk that dies at a timeout can be told apart from a chunk that hangs.
const SLOW_MS := 10000
## SPEED INSTRUMENT (patch 12a): where a cell's wall time goes. Checkpoints are written in _scenario,
## printed by _sc_done, and summed in the trailer. Read-only: no verdict changes.
##   create     Duel.create(data, game) - the per-cell engine/table construction
##   start      start_normal() - the deal
##   apply      apply_scenario() - hands/field/grave/lp
##   setup_idle the setup run_until_idle(4000): the intro frames before the board is readable
##   setup_tail the pile/banish/deck_top work between that idle and the act
##   act        the act itself plus its expect check
var _sp: Dictionary = {}
var _sp_tot: Dictionary = {"cells": 0, "create": 0, "start": 0, "apply": 0, "setup": 0, "act": 0, "total": 0}
var _t_proc := 0            # msec since process start when _run got control: the engine's own boot
var _sc_failed := 0
# UNASSERTED cells: executed, made no claim. Their own bucket, never judged_rejected (no claim failed) and never
# not_judgeable (a no-expect cell is broken under every instrument). One cell counts once, and it raises no failure
# event; the run still exits non-zero on it, so the debt bites without being charged twice.
var _sc_unasserted_cells := 0
# Unasserted cells that ALSO raised a failure event (a guard, an abort). One bucket per cell: the cell is unasserted,
# the event still shows on failed=, and the overlap is subtracted from judged_rejected so nothing is counted twice
# (bth_controls_joey read judged_passed=-1 before this).
var _sc_unasserted_red := 0
# Cells that actually reached a GREEN verdict. Counted positively, never derived by subtraction: on 2026-12-06 two
# files printed judged_passed=1 while their only cell was RED (ctl_0024_guard_in_control) or printed no verdict line at
# all (core_resp) - the subtraction made a cell that did not pass look like a pass.
var _sc_passed := 0
# Its own bucket: a cell that went RED because its own CONTROL broke. That is an instrument failure, not a card claim, so
# it must never sit in judged_rejected - a lane reading that number has to be able to tell a card from a harness.
var _sc_ctl_broken := 0
var _ctl_broken_this_cell := false
# A role="control" cell whose own failing check was taken back out by expect_fail: the designed red the role needs.
var _ctl_designed_red := false
var _ctl_designed_events := 0
# RECORD-ONLY cells (2026-12-06). A cell that RECORDS what the engine did and declares no claim any counter can judge:
# the whole st_native family (decision: it drives the native S/T action handler, so it records, it does not judge) and
# every cell whose fixture says "record_only". It is not a pass, not a rejection and not debt, so it gets its own bucket
# that is COUNTED and PRINTED. A record-only cell printing GREEN is the defect this bucket closes: the green came from
# asserted= moving on a reader the claim counters cannot see, and no lane could tell it from a judged pass.
# _cell_record_reason is the reason for the cell being run ("" for a judged cell); _record_cells carries the reasons to
# the trailer so the record population is named, not just counted.
var _sc_record := 0
var _sc_record_red := 0
# Failure EVENTS raised inside record-only cells. Kept apart from `failures` only so the end of the run can say
# whether a non-zero exit is a card finding or an unclaimed observation; it does not move the exit code.
var _record_fail_events := 0
var _cell_record_reason := ""
# WEAK CLAIMS (parent ruling 2026-12-09): a claim that is real but cannot catch a defect in the card it
# names - the sweep family's "the set card is still in zone 5" on a card whose effect never runs. Marked
# weak_claim: "<why>". Still asserted, so a red stays red; its green is bucketed WEAK and printed with its
# reason, so no lane counts it as proof the card works.
var _sc_weak := 0
var _cell_weak_reason := ""
# ROLE CONTROLS (parent ruling 2026-12-09): a cell whose expects are DESIGNED to fail, so a red is the expected
# outcome and a green is the defect. expect_fail inverts the cell, and on a role="control" cell the two used to
# disagree: the exclusion took the designed failure out of `failures`, so the role read CONTROL BROKEN and the cell
# entered no bucket (measured on the lane tree: a control cell marked expect_fail read GREEN while its expects still
# failed). `_ctl_designed_red` carries the excluded count to the role accounting. role: "control" buckets a red as
# CONTROL and a green as CONTROL BROKEN, and a control's failure events never make the run exit non-zero.
var _sc_role_control := 0
var _sc_role_control_broken := 0
var _cell_role := ""
var _role_control_fail_events := 0
var _role_controls: Dictionary = {}
var _pf_role_control := 0
var _weak_cells: Dictionary = {}
var _record_cells: Dictionary = {}
# Its own bucket: a cell that executed and printed no verdict line at all. The instrument failed to judge; that is
# neither a pass nor the card's fault. counted = executed - verdicts printed.
var _sc_verdicts := 0
# Rejected cells, counted positively for the same reason: _sc_failed is charged in more than one place and skips cells
# whose DONE line already failed, so deriving judged_rejected from it produced -1 on ctl_0024_guard_in_control.
var _sc_rejected := 0
# Which cells reached the CELL verdict block, and what kind each cell declared. The mismatch line uses these to name the
# conclusion path a cell took instead, so a mismatch on a known bypassing kind reads as a bypass and a mismatch with no
# kind named reads as a real finding (parent ruling 2026-12-06).
var _verdict_names: Dictionary = {}
var _cell_kinds: Dictionary = {}
# EXACTLY-ONCE CONCLUSION. A cell may be concluded by its own handler (core_net, core_resp, the net rigs) or by the main
# path at its CELL verdict. The acceptance test is not "does every cell report" but "does every EXECUTED cell report
# exactly once": 4 verdicts for 4 executed cells is correct, 5 is broken, 3 with one bypassing is the original bug.
var _concluded_cells: Dictionary = {}
var _cell_buckets: Dictionary = {}
var _sc_bucket_calls := 0
var _double_bucket := 0
# COVERAGE (print-only first): what a cell DECLARED against what the instrument EVALUATED. The guard at _finish_expect
# measures "did anything assert" when it needs "did every declared key assert", so a can check alone satisfies it while
# nine state keys go unevaluated. Print-only until a run names every honest nested form and nothing else.
var _cov_declared := 0
# _asserted counts TWO different things: a declared expect key evaluated, and a handler's own internal check. The
# trailer says so itself ("own-check assertions count in the trailer's asserted="), and mixing them made coverage print
# NEVER RAN -1 on a core_net cell. Coverage reads this counter only.
var _asserted_claim := 0
## Per cell: is it an expect_fail control? A control stops at its first failure, so it never reaches its later
## claims. Counting those as "never ran" reported a control doing its job as a coverage hole.
var _cov_control_by_cell := {}
var _cov_ctl_early := 0
## Per cell: the claim KEYS this cell actually asserted, as a multiset. A count cannot name a claim; this can.
var _cov_seen_keys := {}
var _cov_seen_by_cell := {}
var _cov_forms: Array[String] = []
var _cov_by_cell: Dictionary = {}
var _cov_a0_by_cell: Dictionary = {}
var _cov_forms_by_cell: Dictionary = {}
## Assign a cell its bucket, exactly once. First call wins; a second call for the same cell prints DOUBLE BUCKET and
## forces a non-zero exit, because a silent overwrite would hide a double charge as a bucket sum that does not add up.
## Loud rather than impossible: impossible is not something you can test.
func _cell_bucket(name: String, bucket: String) -> void:
	_sc_bucket_calls += 1
	if _cell_buckets.has(name):
		_double_bucket += 1
		print("  !! DOUBLE BUCKET: '%s' was already bucketed as '%s' and is being bucketed again as '%s' - a second bucket is a finding, not a second cell" % [name, str(_cell_buckets[name]), bucket])
		return
	# COVERAGE WINS wherever it has an opinion (parent ruling 2026-12-06): a cell that declared no claim at all is
	# no_declared_claim whatever its handler concluded. core_resp is the case - kind=core_resp, no expect key, handler green.
	if bucket != "not_judgeable":
		var _cd0 = _cov_by_cell.get(name, null)
		var _cd_n: int = -1
		if typeof(_cd0) == TYPE_ARRAY:
			_cd_n = int(_cd0[0])
		elif typeof(_cd0) == TYPE_INT:
			_cd_n = int(_cd0)
		if _cd_n == 0 and bucket != "record":
			if bucket != "no_declared_claim":
				print("  !! COVERAGE OVERRIDES BUCKET: '%s' concluded '%s' but declares no claim - bucketed no_declared_claim" % [name, bucket])
			bucket = "no_declared_claim"
	_cell_buckets[name] = bucket
	if bucket == "passed":
		_sc_passed += 1
	elif bucket == "rejected":
		_sc_rejected += 1
	elif bucket == "no_declared_claim":
		_sc_unasserted_cells += 1
	elif bucket == "controls_broken":
		_sc_ctl_broken += 1
	elif bucket == "record":
		_sc_record += 1

## Record that this cell asserted claim `key`, so the coverage block can NAME the claim that never ran instead of
## reporting how many did not. Called from the sites that actually compare, never from the declared side.
func _cov_note_asserted(key: String) -> void:
	_cov_seen_keys[key] = int(_cov_seen_keys.get(key, 0)) + 1


## Count every form a cell can declare a claim in, and keep the dotted names so the print can say what never ran.
func _count_declared(sc: Dictionary) -> void:
	_cov_declared = 0
	_cov_forms = []
	# block_screen is a CLAIM ("a prompt blocks the screen and the answer arrives after it has been held"), evaluated
	# by the hold in _hold_screen. Counted as declared so the coverage counters compare like with like: without this a
	# cell whose hold asserted read COVERAGE NEGATIVE (declares 3, evaluated 4) - measured on zzprobe_block_screen A.
	for _bs_src in [sc, sc.get("act", {})]:
		if typeof(_bs_src) == TYPE_DICTIONARY and (_bs_src as Dictionary).get("block_screen", false):
			_cov_declared += 1
			_cov_forms.append("block_screen")
			break
	# expect_fail IS A CLAIM the instrument asserts: a control that unexpectedly passes registers a claim assertion
	# (_asserted_claim) and charges a failure. Not counting it here made every expect_fail cell report a COVERAGE
	# NEGATIVE - declared N, evaluated N+1 - measured on armed10_list_cancel.json, 4 of 4 cells. forbid_prompt_options
	# is the same shape: the pump reads it as a claim on the window.
	for k in ["expect", "expect_can", "expect_prompt_options", "expect_cancel_offered", "expect_fail", "forbid_prompt_options", "expect_list_closed"]:
		if sc.has(k):
			if typeof(sc[k]) == TYPE_DICTIONARY:
				for kk in (sc[k] as Dictionary).keys():
					_cov_declared += 1
					_cov_forms.append(k + "." + str(kk))
			else:
				_cov_declared += 1
				_cov_forms.append(k)
	var act_v = sc.get("act", null)
	if typeof(act_v) == TYPE_DICTIONARY:
		var a: Dictionary = act_v
		if a.has("expect_can"):
			_cov_declared += 1
			_cov_forms.append("act.expect_can")
		# fmenu_zone (2026-12-08): the zone-menu act asserts on a MASK, not on a query, so its claims have to be
		# counted here or the pre-flight sees a cell that declares nothing and refuses it as PF27. A claim the
		# counter does not know is a claim the instrument cannot see.
		for _zmk in ["expect_mask_has", "expect_mask_not"]:
			if a.has(_zmk):
				var _zmv = a[_zmk]
				if typeof(_zmv) == TYPE_ARRAY:
					for _zi in range((_zmv as Array).size()):
						_cov_declared += 1
						_cov_forms.append("act.%s[%d]" % [_zmk, _zi])
				else:
					_cov_declared += 1
					_cov_forms.append("act." + _zmk)
		if a.has("expect_f850"):
			_cov_declared += 1
			_cov_forms.append("act.expect_f850")
		# summon_source_probe (2026-12-09): the reader asserts on expect_state and expect_cid, and neither is in the
		# generic act list above, so without these lines the cell reads COVERAGE DECLARED UNDERCOUNTED (declared 1,
		# asserted 2) - a count disagreement about the instrument, not a card verdict.
		if str(a.get("kind", "")) == "summon_source_probe":
			for _ssk in ["expect_state", "expect_cid"]:
				if a.has(_ssk):
					_cov_declared += 1
					_cov_forms.append("act." + _ssk)
		# set_phase (2026-12-08): its read-back assert is a claim the trailer must be able to count, and the
		# precondition key is a declared phase rather than a claim.
		if str(a.get("kind", "")) == "set_phase":
			_cov_declared += 1
			_cov_forms.append("act.set_phase.read_back")
		# end_battle_phase inside p16_steps (2026-12-10): the step asserts on expect_ret and expect_phase and
		# neither is in the generic act list above, so both cells of zz_engine_gap_battle_phase read COVERAGE
		# DECLARED UNDERCOUNTED (declared 1, asserted 3) - a count disagreement about the instrument, not a card
		# verdict. Declared once per step that carries the key, named exactly as the assert site records it, so the
		# print can name the claim rather than report a number.
		if str(a.get("kind", "")) == "p16_steps":
			for _ebp_st in (a.get("steps", []) as Array):
				if typeof(_ebp_st) != TYPE_DICTIONARY:
					continue
				if str((_ebp_st as Dictionary).get("op", "")) != "end_battle_phase":
					continue
				for _ebk in ["expect_ret", "expect_phase"]:
					if (_ebp_st as Dictionary).has(_ebk):
						_cov_declared += 1
						_cov_forms.append("act.end_battle_phase." + str(_ebk).substr(7))
		# dialog_text (2026-12-09): the composed-sentence act asserts on expect_text, a scenario-level list of
		# substrings, so its claims have to be counted here or the pre-flight refuses the cell as PF27.
		if str(a.get("kind", "")) == "dialog_text" and sc.has("expect_text"):
			var _dtv = sc["expect_text"]
			if typeof(_dtv) == TYPE_ARRAY:
				for _di in range((_dtv as Array).size()):
					_cov_declared += 1
					_cov_forms.append("expect_text[%d]" % _di)
			else:
				_cov_declared += 1
				_cov_forms.append("expect_text")
		var pr = a.get("pre_resolve", null)
		if typeof(pr) == TYPE_DICTIONARY:
			for k2 in ["expect", "expect_can"]:
				if (pr as Dictionary).has(k2):
					var v2 = (pr as Dictionary)[k2]
					if typeof(v2) == TYPE_DICTIONARY:
						for kk2 in (v2 as Dictionary).keys():
							_cov_declared += 1
							_cov_forms.append("act.pre_resolve." + k2 + "." + str(kk2))
					else:
						_cov_declared += 1
						_cov_forms.append("act.pre_resolve." + k2)
		for key in ["steps", "targets"]:
			var arr = a.get(key, null)
			if typeof(arr) == TYPE_ARRAY:
				for i in range((arr as Array).size()):
					var st = (arr as Array)[i]
					if typeof(st) == TYPE_DICTIONARY:
						for k3 in ["expect", "expect_can"]:
							if (st as Dictionary).has(k3):
								var v3 = (st as Dictionary)[k3]
								if typeof(v3) == TYPE_DICTIONARY:
									for kk3 in (v3 as Dictionary).keys():
										_cov_declared += 1
										_cov_forms.append("act.%s[%d].%s.%s" % [key, i, k3, str(kk3)])
								else:
									_cov_declared += 1
									_cov_forms.append("act.%s[%d].%s" % [key, i, k3])
	# ---- THE CLAIMS THE HANDLERS EVALUATE THAT THIS COUNTER DID NOT KNOW (2026-12-06) ----------------------------
	# Every site below is a comparison in this file: it prints a mismatch, charges a failure, and moves _asserted and
	# _asserted_claim, so it can fail and it registers when it passes. Not counting them is what made a cell whose only
	# check was one of these read "declares no claim" while it could go red - the census and the cell disagreed about
	# what the cell claims. Counted here so both numbers describe the same cells.
	# act.expect_activate stays OUT on purpose: that comparison charges a failure but never registers a pass, so a green
	# there proves nothing and the cell is not a declared claim (see the failures-only note in the no-claim block).
	var _ak: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	var _akind: String = str(_ak.get("kind", "activate"))
	# net_negate and dna_net are SCENARIO kinds (no act block): their expect_pass is read by the scenario branch, so the
	# act kind alone would miss them - which it did, and the four net_negate cells stayed in the no-claim population.
	var _skind: String = str(sc.get("kind", ""))
	if (_akind in ["net_negate", "dna_net"] or _skind in ["net_negate", "dna_net"]) and sc.has("expect_pass"):
		_cov_declared += 1
		_cov_forms.append("scenario.expect_pass")
	if _akind == "battle_damage" and sc.has("expect_text"):
		var _etv: Variant = sc["expect_text"]
		var _etn: int = (_etv as Array).size() if typeof(_etv) == TYPE_ARRAY else 1
		_cov_declared += _etn
		_cov_forms.append("battle_damage.expect_text")
	if _akind == "p16_steps":
		var _p16v: Variant = _ak.get("steps")
		if typeof(_p16v) == TYPE_ARRAY:
			var _pi := 0
			for _pst in (_p16v as Array):
				if typeof(_pst) == TYPE_DICTIONARY and (_pst as Dictionary).has("can"):
					_cov_declared += 1
					_cov_forms.append("act.steps[%d].can" % _pi)
				_pi += 1
	if _akind == "ai_battle" and _ak.has("expect_list"):
		_cov_declared += 1
		_cov_forms.append("ai_battle.expect_list")
	if sc.has("joey_standby"):
		var _jsv: Variant = sc["joey_standby"]
		if typeof(_jsv) == TYPE_ARRAY:
			var _ji := 0
			for _jx in (_jsv as Array):
				if typeof(_jx) == TYPE_DICTIONARY and (_jx as Dictionary).has("expect_skip"):
					_cov_declared += 1
					_cov_forms.append("joey_standby[%d].expect_skip" % _ji)
				_ji += 1
	if _akind == "ids_census" or _skind == "ids_census":
		for _k5 in sc.keys():
			if str(_k5).begins_with("expect_ids_dead"):
				_cov_declared += 1
				_cov_forms.append("ids_census." + str(_k5))
	if _akind == "turn_run" and _ak.has("expect_atk"):
		_cov_declared += 1
		_cov_forms.append("turn_run.expect_atk")

## ---- RECORD-ONLY: a cell that records, and says so ---------------------------------------------------------------
## THE DECISION (2026-12-06, parent ruling, not a lane's preference): st_native is a RECORD-ONLY family by nature - it
## drives the native S/T action handler and prints what the engine did, so its green is not a card claim and must never
## be printed as one. The family's cells are counted and printed as RECORD. A cell in any other family that declares no
## claim is the silent middle: it is either given the claim its name promises, or it carries "record_only": true (or a
## string reason) with "record_reason" and is counted as RECORD. The pre-flight rejects a cell that declares nothing and
## does neither (PF27), so the middle cannot reopen; and a cell that carries the marker AND declares a claim is a
## contradiction it rejects too (PF28), because a cell cannot be both judged and record-only.
func _record_reason_of(sc: Dictionary) -> String:
	if _cov_declared > 0:
		return ""
	if sc.has("record_only") and _pf_truthy(sc.get("record_only")):
		var why := str(sc.get("record_reason", "")).strip_edges()
		if why == "" and typeof(sc.get("record_only")) == TYPE_STRING:
			why = str(sc.get("record_only")).strip_edges()
		if why == "":
			why = "record_only marker without a record_reason (the pre-flight rejects this)"
		return why
	var _ract: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	if str(_ract.get("kind", "")) == "st_native":
		return "st_native family: records the native S/T action handler and declares no counted claim"
	return ""

## ---- NO-CLAIM CLASSES: which of the no-claim cells assert, and through what --------------------------------------
## WHAT THIS ANSWERS, IN THE ONLY WORDS THAT ARE TRUE. _count_declared (above) answers "does this cell declare a claim
## in a form the counters count". It does NOT answer "can this cell assert at all". Several handlers register an
## assertion through a key or an op that _count_declared never looks at, so a cell whose only check is one of those is
## counted in no_declared_claim while it does assert. The number is therefore NOT a list of cells that assert nothing;
## it is a list of cells the counters cannot SEE asserting. This block splits that list and prints the split.
##
## EVERY SITE BELOW IS A READER IN THIS FILE (lines on driver e10d7390f40d8f156829d667f86f6d5d, 10937 lines):
##   st_native steps  op expect_fd (6740-6750) and op sweep_probe (6474-6504): the op IS the check - it moves _asserted
##                    on every run and charges a failure on a miss, so the cell can go red on it. Step keys
##                    expect_mask_set (6412), expect_ret (6518), expect_flag_after (6524), mask_has (6556/6671/6716),
##                    mask_not (6562/6722).
##   seq steps        mask_has (6909), mask_not (6915).
##   p16_steps        step key "can" (5679). A step "expect" (5772) is counted by _count_declared, so it is not here.
##   ai_battle        act.expect_list (5500).
##   turn_run         act.expect_atk (6128, through _check_bool), expect_state (6132), expect_turn (6139).
##   auto_turn        act.expect_phases (6308); scenario expect_baseline_atk (6168, through _check_num).
##   standby_tick     scenario expect_baseline_atk (4108).
##   battle_damage    scenario expect_text (5084).
##   ids_census       scenario expect_ids_dead and expect_ids_dead_<file> (4057).
##   core_net         scenario expect_pump (9942), expect_declare (9978).
##   two_client       scenario expect_a / expect_b (10870), plus one unconditional assertion at 10930.
##   joey_standby     joey_standby[i].expect_skip (8464).
##   joey_st_menu, joey_battle, menu_sweep: act.expect_activate (4315/4384/5345) - FAILURES-ONLY: it can redden a cell
##                    but never moves _asserted, so a cell whose only check is this one still reads unasserted at run
##                    time. Counted here as an assertion and named as failures-only, because a comparison that can fail
##                    is not "nothing" and calling it nothing would be the same mistake in the other direction.
##
## IT IS A STATIC READ, like the rest of the pre-flight: it says what the cell DECLARES, not what ran. A cell classified
## as asserting here can still end UNASSERTED at run time if its step never reaches the check (a require_st step breaks
## first, a prompt is left open). The class is a statement about the fixture, and it is named that way in the print.
const NOCLAIM_ST_STEP_KEYS := ["expect_mask_set", "expect_ret", "expect_flag_after", "mask_has", "mask_not"]
const NOCLAIM_ST_STEP_OPS := ["expect_fd", "sweep_probe"]
const NOCLAIM_ACT_SITES := {
	"ai_battle": ["expect_list"],
	"turn_run": ["expect_state", "expect_turn", "expect_atk"],
	"auto_turn": ["expect_phases", "expect_dialogs"],
	"joey_st_menu": ["expect_activate"],
	"joey_battle": ["expect_activate"],
	"menu_sweep": ["expect_activate"],
}
const NOCLAIM_SC_SITES := {
	"battle_damage": ["expect_text"],
	"dialog_text": ["expect_text"],
	"core_net": ["expect_pump", "expect_refused", "expect_declare"],
	"two_client": ["expect_a", "expect_b"],
	"ids_census": ["expect_ids_dead"],
	"standby_tick": ["expect_baseline_atk"],
	"auto_turn": ["expect_baseline_atk"],
}
var _pf_noclaim_class_n := {"st_native": 0, "other_path": 0, "nothing": 0, "uncounted_path": 0}
# RECORD-ONLY census (2026-12-06): the cells that declare nothing and SAY SO, split the same way the no-claim classes
# are split, plus the per-file counts. These are the population the trailer prints as record=, and they are removed
# from no_declared_claim on purpose: no_declared_claim now means "declares nothing and did not say so", which is the
# silent middle and a PF27 reject. A census that counted a declared record cell as debt would be asking a cell that
# records to assert, which is the mistake the record bucket exists to stop.
var _pf_record_cells := 0
var _pf_weak_cells := 0
var _pf_record_st_native := 0
var _pf_record_marked := 0
var _pf_record_by_class: Dictionary = {}
var _pf_record_by_file: Dictionary = {}
var _pf_record_examples: Dictionary = {}
var _pf_noclaim_sites: Dictionary = {}      # site -> number of no-claim cells carrying it
var _pf_noclaim_by_kind: Dictionary = {}    # class -> {act kind: count}
var _pf_noclaim_examples: Dictionary = {}   # class -> up to 3 "file::cell [kind] sites" lines
var _pf_noclaim_decl_mismatch := 0          # control cells whose declared class the instrument disagreed with (PF26)
var _pf_noclaim_empty_expect := 0           # class nothing, but the cell carries an EMPTY expect block (meant to claim, said nothing)
var _pf_noclaim_unc_declaring := 0          # class uncounted_path, of which the cell declares through act.targets[].expect
var _pf_noclaim_unc_silent := 0             # class uncounted_path, of which the cell declares nothing at all
var _pf_noclaim_unc_targets := 0            # class uncounted_path, how many act.targets[] entries carry an expect
var _pf_targets_expect_cells := 0           # cells declaring through act.targets[].expect under can_attack_target: COUNTED by _count_declared, never asserted
var _pf_targets_expect_files: Dictionary = {}


## The assertion sites this cell declares that _count_declared cannot see. Empty means the cell declares none.
func _pf_noclaim_sites_of(sc: Dictionary) -> Array:
	var out: Array = []
	var act: Dictionary = {}
	if typeof(sc.get("act")) == TYPE_DICTIONARY:
		act = sc["act"]
	var kind := str(act.get("kind", "activate"))
	var steps: Variant = act.get("steps")
	if kind == "st_native" and typeof(steps) == TYPE_ARRAY:
		for st in (steps as Array):
			if typeof(st) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = st
			var op := str(sd.get("op", ""))
			if op in NOCLAIM_ST_STEP_OPS and not out.has("st_native.op." + op):
				out.append("st_native.op." + op)
			for k in NOCLAIM_ST_STEP_KEYS:
				if sd.has(k) and not out.has("st_native." + str(k)):
					out.append("st_native." + str(k))
	if kind == "seq" and typeof(steps) == TYPE_ARRAY:
		for st in (steps as Array):
			if typeof(st) != TYPE_DICTIONARY:
				continue
			for k in ["mask_has", "mask_not"]:
				if (st as Dictionary).has(k) and not out.has("seq." + str(k)):
					out.append("seq." + str(k))
	if kind == "p16_steps" and typeof(steps) == TYPE_ARRAY:
		for st in (steps as Array):
			if typeof(st) == TYPE_DICTIONARY and (st as Dictionary).has("can") and not out.has("p16_steps.can"):
				out.append("p16_steps.can")
	for k2 in NOCLAIM_ACT_SITES.get(kind, []):
		if act.has(str(k2)) and not out.has(kind + "." + str(k2)):
			out.append(kind + "." + str(k2))
	for k3 in NOCLAIM_SC_SITES.get(kind, []):
		if sc.has(str(k3)) and not out.has(kind + "." + str(k3)):
			out.append(kind + "." + str(k3))
	if kind == "ids_census":
		for k4 in sc.keys():
			if str(k4).begins_with("expect_ids_dead") and not out.has("ids_census." + str(k4)):
				out.append("ids_census." + str(k4))
	# _net_negate (scenario kind, not act kind) ends in _check_bool("expect_pass") unconditionally; that moves _asserted and
	# _count_declared never reads it. Found by sweeping every _check_bool/_check_num caller after the first delivery.
	if str(sc.get("kind", "")) in ["net_negate", "dna_net"] and sc.has("expect_pass"):
		out.append(str(sc.get("kind")) + ".expect_pass")
	var js: Variant = sc.get("joey_standby")
	if typeof(js) == TYPE_ARRAY:
		for x in (js as Array):
			if typeof(x) == TYPE_DICTIONARY and (x as Dictionary).has("expect_skip") and not out.has("joey_standby.expect_skip"):
				out.append("joey_standby.expect_skip")
	return out


## Classify ONE no-claim cell and record it. Called only from the branch where _count_declared returned 0, so the three
## classes always describe exactly the population no_declared_claim counts, and the report checks that they add up.
func _pf_noclaim_classify(fname: String, sname: String, sc: Dictionary) -> void:
	var sites: Array = _pf_noclaim_sites_of(sc)
	var act: Dictionary = {}
	if typeof(sc.get("act")) == TYPE_DICTIONARY:
		act = sc["act"]
	var kind := str(act.get("kind", "activate"))
	var cls := "nothing"
	if not sites.is_empty():
		cls = "other_path"
		for s in sites:
			if str(s).begins_with("st_native."):
				cls = "st_native"
				break
	# A THIRD CLASS: the act kind's branch, not the cell, was why a declared claim could not register an assertion.
	# p6 CLOSED THAT HALF AND FALSIFIED THE SENTENCE THIS CLASS WAS CREATED UNDER. Before p6, wmc_cell set _sc_ok = true
	# and returned with no _check_expect at all, and can_attack_target fell through to the generic prelude and read the
	# expect against a board nothing had touched; a declared expect on either kind fell to the late route and printed ACT
	# DID NOT ASSERT, a red naming the wrong cause. Both branches now read the cell's declared top-level expect in-branch
	# and return, so "the branch cannot register an assertion at all" is false and must not be quoted again.
	# What is still true, and is all this class now counts: act.targets[].expect inside can_attack_target compares
	# in-branch and increments failures WITHOUT touching _asserted, so a PASS there is still invisible to every counter;
	# and a cell of either kind that declares nothing has no assertion path to declare through.
	if cls == "nothing" and kind in ["can_attack_target", "wmc_cell"]:
		cls = "uncounted_path"
		var udecl := 0
		var utg: Variant = act.get("targets")
		if typeof(utg) == TYPE_ARRAY:
			for ut in (utg as Array):
				if typeof(ut) == TYPE_DICTIONARY and (ut as Dictionary).has("expect"):
					udecl += 1
		_pf_noclaim_unc_targets += udecl
		if udecl > 0:
			_pf_noclaim_unc_declaring += 1
		else:
			_pf_noclaim_unc_silent += 1
	_pf_noclaim_class_n[cls] = int(_pf_noclaim_class_n[cls]) + 1
	# A cell in class nothing that carries an empty expect block is a different animal from one that never meant to
	# assert: the first wrote the block and left it empty (st_650_main, st_650_probe), the second logs only (ab2769
	# AB3-Ab5). Both assert nothing, and the number says how many of each kind of nothing there are.
	if cls == "nothing":
		var ex0: Variant = sc.get("expect")
		if typeof(ex0) == TYPE_DICTIONARY and (ex0 as Dictionary).is_empty():
			_pf_noclaim_empty_expect += 1
	if not _pf_noclaim_by_kind.has(cls):
		_pf_noclaim_by_kind[cls] = {}
	var bk: Dictionary = _pf_noclaim_by_kind[cls]
	bk[kind] = int(bk.get(kind, 0)) + 1
	for s in sites:
		_pf_noclaim_sites[s] = int(_pf_noclaim_sites.get(s, 0)) + 1
	if not _pf_noclaim_examples.has(cls):
		_pf_noclaim_examples[cls] = []
	var ex: Array = _pf_noclaim_examples[cls]
	if ex.size() < 3:
		ex.append("%s :: %s [%s] %s" % [fname, sname, kind, ("no site" if sites.is_empty() else ",".join(sites))])
	# SELF-CHECK, and the reason the control directory exists. A cell may declare the class this instrument must put it in.
	# A disagreement is a REJECT, not a warning: a classifier that disagrees with a cell about that cell is a classifier
	# whose numbers cannot be quoted, and a check that has never been shown to fire is not a check.
	if sc.has("expect_noclaim_class"):
		var want := str(sc["expect_noclaim_class"])
		if want != cls:
			_pf_noclaim_decl_mismatch += 1
			_pf_rej(fname, sname, "expect_noclaim_class='%s' but the instrument classified it '%s'" % [want, cls], "the classifier and the cell disagree about this cell: one of them is wrong, and a census taken over a corpus where they disagree proves nothing", "PF26")


## Record one record-only cell. Classified with the SAME site reader the no-claim classes use, so the census can still
## say what a record cell records: st_native family, a reader _count_declared cannot see (other_path), a branch that
## cannot register (uncounted_path), or nothing at all (nothing - a pure observation cell).
func _pf_record_cell(fname: String, sname: String, sc: Dictionary, why: String) -> void:
	_pf_record_cells += 1
	var _st_family: bool = why.begins_with("st_native family")
	if _st_family:
		_pf_record_st_native += 1
	else:
		_pf_record_marked += 1
		# PF29: a marker with no reason is a shrug, not a review. The whole point of the marker is that the next lane
		# can read WHY this cell records instead of asserting.
		if str(sc.get("record_reason", "")).strip_edges() == "" and typeof(sc.get("record_only")) != TYPE_STRING:
			_pf_rej(fname, sname, "record_only with no record_reason", "say in one line what the cell records and why that is not a claim: an unexplained marker is the silent middle with a label on it", "PF29")
	var _cls := "st_native"
	if not _st_family:
		var _sites: Array = _pf_noclaim_sites_of(sc)
		_cls = "other_path" if not _sites.is_empty() else "nothing"
		if _cls == "nothing":
			var _a2: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
			if str(_a2.get("kind", "")) in ["can_attack_target", "wmc_cell"]:
				_cls = "uncounted_path"
	_pf_record_by_class[_cls] = int(_pf_record_by_class.get(_cls, 0)) + 1
	_pf_record_by_file[fname] = int(_pf_record_by_file.get(fname, 0)) + 1
	if not _pf_record_examples.has(_cls):
		_pf_record_examples[_cls] = []
	var _ex: Array = _pf_record_examples[_cls]
	if _ex.size() < 2:
		_ex.append("%s :: %s [%s]" % [fname, sname, why])


## The split, printed where the verdict is printed and BEFORE any cell runs, so a capped census still carries it.
func _pf_noclaim_report() -> void:
	var tot: int = int(_pf_noclaim_class_n["st_native"]) + int(_pf_noclaim_class_n["other_path"]) + int(_pf_noclaim_class_n["nothing"]) + int(_pf_noclaim_class_n["uncounted_path"])
	print("== PRE-FLIGHT NO-CLAIM CLASSES st_native=%d other_path=%d nothing=%d uncounted_path=%d | nothing_with_empty_expect=%d | total=%d no_declared_claim=%d%s | method=static read of each no-claim fixture against the assertion sites _count_declared cannot see (see NOCLAIM_* above; each site is a reader in this file, not a guess)" % [int(_pf_noclaim_class_n["st_native"]), int(_pf_noclaim_class_n["other_path"]), int(_pf_noclaim_class_n["nothing"]), int(_pf_noclaim_class_n["uncounted_path"]), _pf_noclaim_empty_expect, tot, _pf_noclaim_cells, ("" if tot == _pf_noclaim_cells else " !! CLASSES DO NOT ADD UP")])
	if _pf_targets_expect_cells > 0:
		var tks: Array = _pf_targets_expect_files.keys()
		tks.sort()
		print("== PRE-FLIGHT DECLARED-BUT-NEVER-ASSERTED %d cell(s) in %d file(s) declaring through act.targets[].expect under can_attack_target (%s) | these ARE counted by _count_declared and still register NOTHING in _asserted at run time: the targets comparison increments failures with no _asserted, and p6 does not change this path (it gives the branch the cell's top-level expect, not the target entries). They are outside the no-claim population and neither number above describes them" % [_pf_targets_expect_cells, tks.size(), ", ".join(tks)])
	if int(_pf_noclaim_class_n["uncounted_path"]) > 0:
		print("  !! UNCOUNTED-PATH CLASS (%d cell(s)): cells on a branch a declared claim could not reach before p6. That half is CLOSED - both kinds now read the cell's declared top-level expect in-branch and return, so the old sentence 'the branch cannot register an assertion' is false and must not be quoted. What remains: %d of them declare through act.targets[].expect (%d target entries), and that comparison still increments failures with no _asserted, so a PASS there registers NOTHING and their green is invisible to every counter - they can go RED for a real reason, but a green says nothing. The other %d declare nothing at all." % [int(_pf_noclaim_class_n["uncounted_path"]), _pf_noclaim_unc_declaring, _pf_noclaim_unc_targets, _pf_noclaim_unc_silent])
	if tot != _pf_noclaim_cells:
		print("  !! NO-CLAIM CLASSES DO NOT ADD UP: %d classified against %d counted by no_declared_claim - the classifier and the counter are describing different cells, so neither number can be quoted" % [tot, _pf_noclaim_cells])
	if _pf_noclaim_decl_mismatch > 0:
		print("  !! NO-CLAIM CLASS SELF-CHECK FAILED on %d cell(s): a cell declared a class and the instrument computed another (PF26, listed above)" % _pf_noclaim_decl_mismatch)
	var ks: Array = _pf_noclaim_sites.keys()
	ks.sort()
	var sp := PackedStringArray()
	for k in ks:
		sp.append("%s=%d" % [str(k), int(_pf_noclaim_sites[k])])
	print("== PRE-FLIGHT NO-CLAIM SITES %s" % (" ".join(sp) if not sp.is_empty() else "(none: no no-claim cell carries a site)"))
	if _pf_role_control > 0:
		print("== PRE-FLIGHT ROLE CONTROLS %d cell(s): role=control - a red is the designed outcome and a green is the defect; their failure events never make the run exit non-zero" % _pf_role_control)
	if _pf_weak_cells > 0:
		print("== PRE-FLIGHT WEAK CLAIMS %d cell(s): weak_claim declared - asserted, but the claim cannot catch a defect in the card, so the trailer buckets it WEAK and never counts it as a pass" % _pf_weak_cells)
	if _pf_record_cells > 0:
		print("== PRE-FLIGHT RECORD-ONLY %d cell(s) in %d file(s): st_native_family=%d marked=%d | by class: st_native=%d other_path=%d nothing=%d uncounted_path=%d | these are counted as RECORD in the trailer, never as a pass, and they are NOT in no_declared_claim" % [_pf_record_cells, _pf_record_by_file.size(), _pf_record_st_native, _pf_record_marked, int(_pf_record_by_class.get("st_native", 0)), int(_pf_record_by_class.get("other_path", 0)), int(_pf_record_by_class.get("nothing", 0)), int(_pf_record_by_class.get("uncounted_path", 0))])
		var _rf: Array = _pf_record_by_file.keys()
		_rf.sort()
		var _rows := PackedStringArray()
		for _f in _rf:
			_rows.append("%s=%d" % [str(_f), int(_pf_record_by_file[_f])])
		print("== PRE-FLIGHT RECORD-ONLY PER FILE (%d file(s)): %s" % [_rf.size(), " ".join(_rows)])
		for _c2 in ["st_native", "other_path", "nothing", "uncounted_path"]:
			for _e2 in (_pf_record_examples.get(_c2, []) as Array):
				print("     record e.g. %s" % str(_e2))
	for c in ["st_native", "other_path", "uncounted_path", "nothing"]:
		var bk: Dictionary = _pf_noclaim_by_kind.get(c, {})
		var kk: Array = bk.keys()
		kk.sort()
		var pp := PackedStringArray()
		for k in kk:
			pp.append("%s=%d" % [str(k), int(bk[k])])
		print("== PRE-FLIGHT NO-CLAIM %s by act kind: %s" % [c, (" ".join(pp) if not pp.is_empty() else "-")])
		for e in (_pf_noclaim_examples.get(c, []) as Array):
			print("     e.g. %s" % str(e))


func _sc_done(name: String, idx: int, declared: int, t0: int, failed: bool, control := false, charge_now := true) -> void:
	if _cov_a0_by_cell.has(name):
		_cov_by_cell[name] = [_cov_by_cell.get(name, 0), _asserted_claim - int(_cov_a0_by_cell[name])]
	if _cell_over:
		# A budget breach is never a pass, not even for a fixture that declared expect_guards.
		failed = true
		_cells_over += 1
		# The own-check rigs (dna_net, core_net, ...) end the cell here and have no later accounting, so the red is charged now.
		# The shared path passes charge_now=false and charges after its guard/control accounting.
		if charge_now:
			_charge_budget_red()
	var cell_late: int = _cell_late
	_cell_late = 0
	# A window the port answers itself never reaches duel.dialog_open, so no cell can see or answer it. Count it per
	# cell and in the trailer, so "this cell declared no answers" can never quietly mean "its window was skipped".
	var _sw: int = int(_cur.scripted_windows) if _cur != null else 0
	_scripted_windows += _sw
	if _sw > 0:
		print("   SCRIPTED_WINDOWS '%s' n=%d (the port answered these windows itself; none of them was opened for the harness)" % [name, _sw])
	var ms: int = Time.get_ticks_msec() - t0
	# A control that "fails" its expect is a control that worked: say so, or the line reads backwards.
	var verdict: String = ("control-ok" if failed else "BROKEN CONTROL") if control else ("FAILED" if failed else "ok")
	# A cell this sweep cannot judge is not "ok" either: its own bucket, counted in not_judgeable= and never in _sc_failed.
	if _sc_wrong_dialect and not failed:
		verdict = "not-judgeable"
	if _cell_over:
		# A control that stalled did not "work": its expect was never evaluated. Never control-ok.
		verdict = "FAILED"
	if verdict == "FAILED" or verdict == "BROKEN CONTROL":
		_sc_failed += 1
	print("== DONE %d/%d '%s' %s (%.1fs)%s late=%d" % [idx, declared, name, verdict, ms / 1000.0, "  <-- SLOW" if ms >= SLOW_MS else "", cell_late])
	# SPEED (patch 12a): the cell's wall time split by phase. A phase that never ran prints 0, so a
	# missing checkpoint shows as a zero instead of being billed to its neighbour.
	var _c: int = int(_sp.get("create", t0))
	var _s: int = int(_sp.get("start", _c))
	var _a: int = int(_sp.get("apply", _s))
	var _u: int = int(_sp.get("setup", _a))
	var _pa: int = int(_sp.get("pre_act", _u))
	var _now: int = Time.get_ticks_msec()
	print("== SPEED '%s' total=%dms create=%d start=%d apply=%d setup_idle=%d setup_tail=%d act=%d" % [name, _now - t0, _c - t0, _s - _c, _a - _s, _u - _a, _pa - _u, _now - _pa])
	_sp_tot["cells"] = int(_sp_tot["cells"]) + 1
	_sp_tot["create"] = int(_sp_tot["create"]) + (_c - t0)
	_sp_tot["start"] = int(_sp_tot["start"]) + (_s - _c)
	_sp_tot["apply"] = int(_sp_tot["apply"]) + (_a - _s)
	_sp_tot["setup"] = int(_sp_tot["setup"]) + (_u - _a)
	_sp_tot["act"] = int(_sp_tot["act"]) + (_now - _pa)
	_sp_tot["total"] = int(_sp_tot["total"]) + (_now - t0)


## The negate bit of a chain entry (see the "chainneg.<entry>" query). Shared process memory means a
## stale entry survives into the next scenario: a cell that reads this must set the entry itself first
## (the "chainlink" step op does), and a negate control has to run before anything that clears the chain.
func _chain_negated(duel, entry: int) -> bool:
	if entry < 0:
		return false
	if CustomDuelOps.is_joey(duel):
		return (duel.m.u8(0xa55b40 + entry * 20 + 4) & 4) != 0
	return (duel.m.u8(0xa15e80 + entry * 0x14 + 4) & 0x04) != 0


## Query keys that read the RAW engine player (no scenario->engine mapping). Empty on purpose: every key that takes
## a player reads the scenario's player. Add a key here only with a probe that shows why.
const _RAW_P_KEYS: Array = []

func _rp(duel, p: int, key: String) -> int:
	if key in _RAW_P_KEYS:
		return p
	return (1 - p) if CustomDuelOps.is_joey(duel) else p


## Query like "p0.hand.count", "p0.grave.has:3131", "p1.lp", "p0.field.3" (zone id)
## pP.counter.Z[.kind] - how many counters of that KIND sit on the card at P's zone Z.
## The reader used to hardcode the "spell" kind, so the engine's other two kinds were unreadable: Magic Reflector (2752)
## puts a "reflector" counter on a face-up Spell it designates (custom_effects_spells.gd:1846) and every cell asking
## pN.counter.Z got the spell count and answered 0 - a card state that existed and could not be asserted. The kind
## segment is checked against the engine's own list, so a typo is a named guard instead of a silent zero.
func _counter_read(duel, p: int, q: String) -> Variant:
	var parts := q.split(".")
	var z := int(parts[2])
	var kind := "spell"
	if parts.size() >= 4:
		kind = str(parts[3])
		if not CustomDuelOps.COUNTER_KINDS.has(kind):
			print("  !! BAD COUNTER KIND '%s' in %s: the engine knows %s; nothing was read" % [kind, q, str(CustomDuelOps.COUNTER_KINDS)])
			guard_failures += 1
			_instrument_guards += 1
			return null
	var v: int = CustomDuelOps.get_counter(duel, p, z, kind)
	print("  COUNTER p%d z%d kind=%s -> %d" % [p, z, kind, v])
	return v


func _query(duel, q: String) -> Variant:
	if q.begins_with("chainneg."):
		# "chainneg.<entry>" = the negate bit (0x04) of that chain entry, 0-based, in the ACTIVE chain.
		# Core: list 0xa15e80, stride 0x14, flag byte +4. Joey: list 0xa55b40, stride 20, flag bit 4.
		# f53b960 writes the entry and CustomDuelOps.negate_chain_entry sets 0x04 (and 0x08 with the destroy).
		# NOTE: the scenarios share one process, so a chain entry left behind leaks into the next cell.
		return _chain_negated(duel, int(q.split(".")[1]))
	var parts := q.split(".")
	# ONE mapping for every key below: the scenario's player -> the engine's player (identity on Core/Kaiba, 1 - p on
	# Joey, whose engine holds the scenario's player 0 as its player 1 for hands, zones, graveyards, LP, everything).
	# It is applied here, once, BEFORE the match, so a key added to the match cannot read the wrong side by forgetting
	# a conditional. A key that must read the raw engine player has to say so by name in _RAW_P_KEYS.
	var p := _rp(duel, int(parts[0].substr(1)), parts[1])
	match parts[1]:
		"ritualrow":
			# "pN.ritualrow.<card id>" = the monster id in the ritual row that card's Spell resolves to, or -1.
			# f56ac20 is SPELL-keyed (it syncs the table for the card it is asked about and returns that card's
			# row), which is why asking it about a monster returns -1 for every ritual monster - measured
			# 2026-12-08. Without this key a row's monster could only be printed, never asserted, and
			# ritual_row_720_1 sat as a record-only cell with undeclared guards because of it.
			var rr_c: int = int(parts[2])
			var rr_i: int = -1
			if duel.cards.extra_id_to_index.has(rr_c):
				rr_i = int(duel.cards.extra_id_to_index[rr_c])
			elif rr_c <= 3999:
				rr_i = duel.cards.index_of(rr_c)
			if rr_i < 0 or rr_i == 0xffff:
				return -1
			var rr_row: int = duel.f56ac20(rr_i)
			if rr_row < 0:
				return -1
			return int(duel.m.u32(0x5aa9f0 + rr_row * 4) & 0x1fff)
		"lp": return CustomDuelOps.get_lp(duel, p)
		"isturn": return CustomDuelOps.turn_player(duel) == p
		# "pN.phase" / "pN.turnno": the engine's current phase (bits 1-3 of the turn byte) and turn counter. The player in
		# the prefix is ignored. Before these keys a cell could assert whose turn it was but never the phase, so a step that
		# zeroed the phase (see the turn step) was unobservable.
		"phase": return (duel.m.u8(JoeyMem.TURN if CustomDuelOps.is_joey(duel) else 0xa133f2) >> 1) & 7
		"turnno": return duel.m.u16(0xa577f8 if CustomDuelOps.is_joey(duel) else 0xa133f0)
		"counter": return _counter_read(duel, p, q)
		"zb":
			# pP.zb.Z.N = byte N of the zone struct (N 6 = position/flip state, 7 = flags:
			# 0x10 on the field and not flipped since it arrived, 0x02 face-up).
			return duel.m.u8(DuelMem.zone(p, int(parts[2])) + int(parts[3]))
		"zlock":
			# On Joey this reader lied: the flag was on the summoning player's own zone (p1.zflag.0.ojama_lock == 10,
			# written by set_zflag_net) while zlock read false, because CustomOjama.zone_locked does `sp = 1 - p` and
			# then looks for a face-up King on THAT side - on joey the adapter's p is not the engine's, so it consulted
			# the wrong side (Ojama lane, 5 Dec). On joey read the lock flag on the zone the query NAMES, and print the
			# whole flag dict so a wrong key is visible instead of silent. Core keeps the King lookup unchanged.
			if CustomDuelOps.is_joey(duel):
				var zl_f: Dictionary = CustomDuelOps.zflags(duel, p, int(parts[2]))
				var zl: bool = int(zl_f.get("ojama_lock", 0)) != 0
				print("  ZLOCK joey p%d z%d -> %s flags=%s (reads the named zone's lock flag, not the opponent's King)" % [p, int(parts[2]), str(zl), str(zl_f)])
				return zl
			return CustomOjama.zone_locked(duel, p, int(parts[2]))
		"zflag": return CustomDuelOps.zflags(duel, p, int(parts[2])).get(parts[3], false)
		"usable": return CustomDuelOps.monster_zone_usable(duel, p, int(parts[2]))
		"freezone": return CustomDuelOps.free_monster_zone(duel, p)
		"field":
			# On Joey the placement helpers (jfield/jplace/jgy) write the ENGINE side, `1 - p`, while this reader
			# read the adapter side - so a fixture asserting on its own player read 0 and looked like a card bug
			# (measured: jplace p0 -> p1.field.0 == the card, p0.field.0 == 0). Read the side the writer used.
			# ROUND 6c: parts[2] is a ZONE. "has:1234" and "count" are not zones, and int() turns both into 0, so
			# the reader used to answer about MONSTER ZONE 0 while the log named the key the lane wrote - a verdict
			# about a zone the cell never named. Refuse it with a named guard, not a silent null: null already means
			# "capability absent" for spirit and _eval_expect cannot tell the two apart. The refusal is the guard; the
			# failure event comes from the null failing its own comparison (the note on the guard says why there is
			# no `failures` line here).
			# ADDITIVE 2026-12-09: pN.field.any:<id> is the zone-agnostic arrival read - true when that card sits
			# in ANY monster zone (0..4) of that side. The matrix's arrival claims are written as pN.field.<zone>,
			# which asserts the engine's PLACEMENT, and placement differs between duelists: joey put a
			# contact-fusion result at zone 0 where core puts it at 2, so the same cell read red on joey for a
			# summon that did happen. A new third segment, so no existing cell's reading changes, and the PF22
			# refusal for pN.field.has/count stays exactly as it was.
			if parts.size() >= 3 and str(parts[2]).begins_with("any:"):
				var fa_id: int = int(str(parts[2]).substr(4))
				for fa_z in 5:
					if CustomDuelOps.zone_id(duel, p, fa_z) == fa_id:
						return true
				return false
			if parts.size() < 3 or not str(parts[2]).is_valid_int():
				print("  !! BAD ZONE QUERY %s: the 'field' reader takes parts[2] as a zone index (0..10) and '%s' is not one, so this would have answered about zone 0. Use pN.field.<zone>, or a pile reader (hand/grave/deck/banish/fusion) for has:/count" % [q, str(parts[2]) if parts.size() >= 3 else ""])
				# ONE REFUSED KEY, ONE FAILURE EVENT: the guard is the named cause and an undeclared guard already
				# fails the run (the verdict charges it), while the null this returns fails its own comparison in
				# _eval_expect. Charging `failures` here as well would count the same key twice - the round-6 lesson.
				guard_failures += 1
				# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
				_instrument_guards += 1
				return null
			return CustomDuelOps.zone_id(duel, p, int(parts[2]))
		"atkpos": return CustomDuelOps.is_atk_pos(duel, p, int(parts[2]))
		"level": return CustomDuelOps.monster_level(duel, CustomDuelOps.zone_idx(duel, p, int(parts[2])))
		"canopt": return CustomDuelOps.can_opt(duel, p, int(parts[2]), int(parts[3]))
		"cannormal":
			# pP.cannormal.<card id>[.<0|1>] = may that card be NORMAL summoned right now, without (0, the default) or
			# with (1) a tribute. A summon gate is a property of the card in this state, not of a board slot, so the key
			# takes an id rather than a zone. Before this reader the gate could only be printed (:6142), never asserted,
			# so a cell that "proved" a gate existed was green on a tree where the gate was missing.
			return CustomCardEffects.can_normal_summon(duel, p, int(parts[2]), parts.size() >= 4 and int(parts[3]) != 0)
		"canspecial":
			# pP.canspecial.<card id>[.<loc>.<zone>] = may that card be SPECIAL summoned from loc (default 11, hand) into
			# zone (default 0). Same reason as cannornormal: the answer existed at :6144 and had no key to be asserted with.
			return CustomCardEffects.can_special_summon(duel, p, int(parts[2]), int(parts[3]) if parts.size() >= 4 else 11, int(parts[4]) if parts.size() >= 5 else 0)
		"atk": return CustomDuelOps.eff_atk(duel, p, int(parts[2]))
		"maxatk":
			# pP.maxatk.Z = how many attacks the card at (P,Z) is allowed this Battle Phase (CustomCardEffects.max_attacks,
			# the function the engine's own extra-attack accounting calls at custom_card_effects.gd:1144). Added for 2700
			# Asura Priest: two attacks in one Battle Phase cannot be driven by the attack op, which refuses outside phase 2
			# or 4 and finds phase 3 after the first attack, so the count itself is the measurable claim - 5 beside two
			# opponent monsters, 1 for a plain monster on the same board.
			return CustomCardEffects.max_attacks(duel, p, int(parts[2]), CustomDuelOps.zone_id(duel, p, int(parts[2])))
		"counter": return _counter_read(duel, p, q)
		"def": return CustomDuelOps.eff_def(duel, p, int(parts[2]))
		"race": return CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p, int(parts[2])))
		"attr": return CustomDuelOps.monster_attr(duel, CustomDuelOps.zone_idx(duel, p, int(parts[2])))
		"isnamed":
			# pP.isnamed.Z.<words> = bool: does the card at (P,Z) count as named "<words>" for the game's own name
			# lookups? Asks CustomDuelOps.name_matches, the single function every "named X" effect in this tree calls,
			# with underscores standing in for spaces (a key cannot hold a dot). Written for 3214 Prisma, whose
			# "this card's name becomes the sent monster's name" leaves the board unchanged: no board read can see it.
			return CustomDuelOps.name_matches(duel, CustomDuelOps.zone_idx(duel, p, int(parts[2])), str(parts[3]).replace("_", " "))
		"canatk": return CustomCardEffects.can_attack(duel, p, int(parts[2]))
		"cantgt":
			# pP.cantgt.Z.D.E = bool: may the monster at (P,Z) declare an attack on (D,E)? parts[0] is mapped above
			# by _rp, so P is the scenario player; D is passed exactly as written, which is the spec's own caveat -
			# def_player is not remapped on joey, so a joey cell using this asserts the raw engine player and the
			# lane's cells are Core-only.
			return CustomCardEffects.can_attack_target(duel, p, int(parts[2]), int(parts[3]), int(parts[4]))
		"direct":
			# pP.direct.Z = bool: may the monster at P's zone Z attack directly, through the engine's own predicate.
			# It used to ask CustomCardEffects.can_direct_attack alone, which knows only the custom layer: 396 Leghul is
			# a direct attacker by the ORIGINAL game's own table (duel_port_m.gd f571600 lists 0x18c) and read false
			# here while the engine attacked the player - a reader that disagreed with the code it was describing.
			# f571600 is what the battle machine calls, and it ORs the custom predicate in itself.
			if duel.has_method("f571600"):
				return int(duel.f571600(p, int(parts[2]))) != 0
			return CustomCardEffects.can_direct_attack(duel, p, int(parts[2]))
		"spirit":
			# pP.spirit.Z = bool: the card in P's Monster Zone Z is a Spirit Message that Dark Sanctuary Special
			# Summoned as a Normal Monster. CustomDuelOps.is_spirit_monster is true iff z < 5 and the trap_monsters
			# record for that zone carries sanct true and a non-zero zone_idx. The engine arms that flag in
			# sanct_summon_from_pile; the activate_trap_as_monster writer at :2499 does NOT set it, which is why
			# looking for "sanct" in this file found nothing before the sanct diff landed.
			# The call lives in engine_probe_spirit.gd (see _probe_capabilities): a missing static function is a parse error.
			if not bool(_caps.get("spirit", false)):
				return null
			return (_cap_probe["spirit"] as GDScript).call("ask", duel, p, int(parts[2]))
		"final":
			# pP.final = int: 1 when player P's FINAL set is complete, 0 otherwise. NOT a letter count - that is all
			# the Dark Sanctuary lane has measured (1 with the full set and Destiny Board, 0 with a letter missing),
			# so the engine's own return value is passed through unchanged and the meaning is stated, not extended.
			# A later cell needing the actual count gets its own key.
			return int(duel.f5bbfd0(p)) if CustomDuelOps.is_joey(duel) else int(duel.f53d6c0(p))
		"up": return CustomDuelOps.is_face_up(duel, p, int(parts[2]))
		"eq":
			# pP.eq.Z = how many cards the engine has linked to the monster at (p,z) as EQUIPS: zone word +0x88 is the
			# link count f546470 walks when it adds the equipped cards' bonuses. A designate window's whole result is
			# "is the equip linked to the monster the cell named", and before this key the only evidence was a print.
			return duel.m.u16(DuelMem.zone(p, int(parts[2])) + 0x88)
		"atkpos": return CustomDuelOps.is_atk_pos(duel, p, int(parts[2]))
		"hasatk": return CustomDuelOps.has_attacked(duel, p, int(parts[2]))
		"flag": return CustomDuelOps.zflags(duel, p, int(parts[2])).get(parts[3], false)
		"pflag":
			# pP.pflag.NAME = the per-player custom flag NAME (CustomDuelOps.pflags), the dictionary every once-per-turn
			# limit in this port writes through set_pflag_net. The player-level twin of "flag", which reads a ZONE.
			# Without this reader a cell could seed a flag and measure that it BLOCKS something, but no cell could
			# measure that a real action SETS it - the half that decides whether the limit works in play.
			# The call lives in engine_probe_pflag.gd (see _probe_capabilities): a missing static function is a parse
			# error, and _is_blocked_key turns an absent capability into BLOCKED-BY-ENGINE before _query runs.
			if not bool(_caps.get("pflag", false)):
				return null
			var pf_nm := ".".join(parts.slice(2))
			var pf_r: Dictionary = (_cap_probe["pflag"] as GDScript).call("ask", duel, p, pf_nm)
			if not bool(pf_r.get("known", false)):
				# A flag that has never been written is a real state (a once-per-turn flag before its action), not a
				# missing reader. Printed so a cell that expects 0 shows WHY it read 0.
				print("  PFLAG p%d.%s NOT SET this duel -> 0" % [p, pf_nm])
				return 0
			var pf_v: Variant = pf_r.get("value")
			print("  PFLAG p%d.%s = %s (%s)" % [p, pf_nm, str(pf_v), "bool" if pf_v is bool else ("int" if pf_v is int else ("float" if pf_v is float else "other"))])
			return pf_v
		"fusedids":
			# pP.fusedids.Z = how many material ids state["fused_ids"] holds for the card now in P's Monster Zone Z,
			# or -1 when that zone has NO entry at all. -1 and 0 are different states on purpose: an empty list is a
			# fusion that recorded nothing, -1 is a card nothing ever recorded for (a non-fusion Special Summon). The
			# store is keyed by the card index in the zone, the same key _note_fusion_materials writes. Read-only.
			var fi_z := int(parts[2])
			var fi_idx: int = CustomDuelOps.zone_idx(duel, p, fi_z)
			var fi_all: Dictionary = CustomDuelOps.state(duel).get("fused_ids", {})
			var fi_key := str(fi_idx)
			if fi_idx == 0 or not fi_all.has(fi_key):
				print("  FUSEDIDS p%d.z%d NO ENTRY -> -1" % [p, fi_z])
				return -1
			print("  FUSEDIDS p%d.z%d = %s" % [p, fi_z, str(fi_all[fi_key])])
			return (fi_all[fi_key] as Array).size()
		"netop15": return _net_op15()
		"netop11": return _net_op15(11)
		"netop23": return _net_op15(23)
		"netop24": return _net_op15(24)
		"canhopt": return CustomDuelOps.can_hopt(duel, p, int(parts[2]), int(parts[3]) if parts.size() > 3 else 0)
		"canopd": return CustomDuelOps.can_opd(duel, p, int(parts[2]))
		"netop13": return _net_op15(13)
		"netop14": return _net_op15(14)
		"netreq": return _net_req()
		"validated": return _validated
		"tribreq":
			# pP.tribreq.<card id> = int: the Tribute count the engine demands for a Normal Summon of that card on
			# this board, asked of CustomCardEffects.normal_tribute_requirement_state - the one question every summon
			# path is supposed to ask. -1 means "no custom requirement, the Level decides". The call lives in
			# engine_probe_tribreq.gd (see _probe_capabilities): a missing static function is a parse error.
			if not bool(_caps.get("tribreq", false)):
				return null
			return int((_cap_probe["tribreq"] as GDScript).call("ask", duel, p, int(parts[2])))
		# pN.dlgmsg.I / pN.dlgtype.I = msg id / type of the I-th (0-based) dialog the harness answered, -1 when there was none.
		# pN.dlghas.<msg> = 1|0, some answered dialog had that msg id. pN.dlgtext.has:<text> = bool, some answered dialog's
		# question contains <text> (custom prompts have msg -1, so this is how a cell names one). pN.listloc.I = engine loc
		# of the I-th list window closed through the pump or the auto drive (13 Deck, 14 GY, 15 Banish, 12 Fusion), -1 when
		# none; pN.listcount = how many. The player in the prefix is ignored, like pN.phase. Dialogs answered by a hook or
		# by a direct answer_dialog call are not in the log (see _prompt_log).
		"dlgmsg": return _prompt_nth("dlg", "msg", int(parts[2]))
		"dlgtype": return _prompt_nth("dlg", "type", int(parts[2]))
		"dlghas":
			for e in _prompt_log:
				if str((e as Dictionary).get("k", "")) == "dlg" and int((e as Dictionary).get("msg", -2)) == int(parts[2]):
					return 1
			return 0
		"dlgtext":
			var want_t: String = q.substr(q.find("has:") + 4) if q.find("has:") >= 0 else ""
			if want_t == "":
				return null
			for e2 in _prompt_log:
				if str((e2 as Dictionary).get("k", "")) == "dlg" and str((e2 as Dictionary).get("text", "")).find(want_t) >= 0:
					return 1
			return 0
		# A LIVE LIST WINDOW (parent request 2026-12-10 04:59). The keys below read the window the ENGINE has open
		# right now, from duel.list_open and the engine's own row buffers, not from _prompt_log: the log only holds
		# windows this harness closed itself, so a window a hook answered, or one still open at the assert, read as
		# "no window" and a cell that named a row could never assert it. pN.listopen = 1 open / 0 closed;
		# pN.listkind = 0 native / 1 custom_pick / -1 closed; pN.listrow.I = card id of row I, -1 when closed or out
		# of range; pN.listcount and pN.listloc.I answer from the live window when one is open and fall back to the
		# recorded log when none is, so no existing claim changes meaning silently - and the LISTREAD line says which
		# source answered.
		"listopen":
			var lo_open: int = _list_live(duel, p, "open")
			print("  LISTREAD p%d open -> %d (src=%s)" % [p, 1 if lo_open == 1 else 0, _list_src])
			return 1 if lo_open == 1 else 0
		"listkind":
			var lo_kind: int = _list_live(duel, p, "kind")
			return lo_kind if lo_kind != -2 else -1
		"listrow":
			var lo_ri: int = int(parts[2]) if parts.size() > 2 else 0
			var lo_row: int = _list_live(duel, p, "row", lo_ri)
			print("  LISTREAD p%d row %d -> %d (src=%s)" % [p, lo_ri, lo_row if lo_row != -2 else -1, "live" if lo_row != -2 else "none"])
			return lo_row if lo_row != -2 else -1
		"listloc":
			var lo_loc: int = _list_live(duel, p, "loc")
			if lo_loc != -2:
				print("  LISTREAD p%d loc -> %d (src=live)" % [p, lo_loc])
				return lo_loc
			return _prompt_nth("list", "loc", int(parts[2]) if parts.size() > 2 else 0)
		"listcount":
			var lo_n: int = _list_live(duel, p, "count")
			if lo_n != -2:
				print("  LISTREAD p%d count -> %d (src=live)" % [p, lo_n])
				return lo_n
			var lc := 0
			for e3 in _prompt_log:
				if str((e3 as Dictionary).get("k", "")) == "list":
					lc += 1
			return lc
		"dlgseen": return _dlg_seen  # dialogs answered during the scenario act (0 = no prompt was ever shown)
		"nsummon": return _nsummon
		"equip_link":
			# pP.equip_link.Z = card id of the custom equip link recorded for the equip at player P, zone Z (0 when none)
			var el: Dictionary = CustomDuelOps.state(duel)["equip_links"].get("%d:%d" % [p, int(parts[2])], {})
			return int(el.get("card_id", 0))
		"equip_link_tgt":
			# pP.equip_link_tgt.Z = target player*10 + target zone of that link (-1 when none)
			var el2: Dictionary = CustomDuelOps.state(duel)["equip_links"].get("%d:%d" % [p, int(parts[2])], {})
			return int(el2.get("target_p", -1)) * 10 + int(el2.get("target_z", -1)) if not el2.is_empty() else -1
		"counter": return _counter_read(duel, p, q)
		"winner": return duel.winner()
		"sbskip":
			# Core: the player's Standby-skip flag (player block +0xc bit 1, read by f577670, set by command 0x45 (f55ca80, card 1096)).
			if CustomDuelOps.is_joey(duel):
				return (duel.m.u32(JoeyMem.pl(p) + 0x6d0) & 0x800004) != 0
			return (duel.m.u8(DuelMem.pl(p) + 0xc) & 2) != 0
		"sb6d0": return duel.m.u32(JoeyMem.pl(p) + 0x6d0)
		"decktop": return CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, LOC["deck"], 0))
		"deckat":
			# pP.deckat.i = raw id at deck pile index i (0 when i is past the deck size)
			var dai := int(parts[2])
			if dai < 0 or dai >= CustomDuelOps.pile_count(duel, p, LOC["deck"]):
				return 0
			return CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, LOC["deck"], dai))
		"top":
			# id of the card on top of the Deck (pile index 0)
			if CustomDuelOps.pile_count(duel, p, 13) == 0:
				return 0
			return CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, 13, 0))
		"terrain": return duel.m.u8(0xa133ec) & 15
		# "pN.field_art": the custom Field Spell art code the duel visual picks (CustomDuelOps.custom_art_code, the
		# 1-based index into CustomDuelOps.CUSTOM_ART_IDS, 0 = the default field). The terrain nibble above is only
		# the low half of the visual's key: DuelFieldVisual.terrain composes (nibble | art_code << 4), so before this
		# reader a cell could prove the terrain but never which background was chosen. OFF BY DEFAULT: a reader is
		# evaluated only when a cell names the key, so no existing cell's expectations or md5 contribution move.
		"field_art": return CustomDuelOps.custom_art_code(duel)
		# "pN.field_art_size": "WxH" of the texture the GAME's own reader loads for that art code, or "" when there
		# is none. DuelFieldVisual.custom_art_texture is the function the duel scene calls, so this asks whether the
		# art file loads and at what size, not whether a path exists on disk.
		"field_art_size":
			var fa_id := 0
			for fa_p in [0, 1]:
				var fa_i: int = CustomDuelOps.zone_idx(duel, fa_p, 10)
				if fa_i != 0 and CustomDuelOps.CUSTOM_ART_IDS.has(CustomDuelOps.raw_id(duel, fa_i)):
					fa_id = CustomDuelOps.raw_id(duel, fa_i)
					break
			if fa_id == 0:
				return ""
			var fa_script = load("res://scenes/duel/duel_field_visual.gd")
			var fa_tex: Texture2D = fa_script.custom_art_texture(fa_id)
			if fa_tex == null:
				return ""
			return "%dx%d" % [fa_tex.get_width(), fa_tex.get_height()]
		# "pN.canopd.<cid>": the once-per-Duel activation store, the reader the OPD_SEED key pairs with.
		"canopd": return CustomDuelOps.can_opd(duel, p, int(parts[2]))
		"chainneg": return _chain_negated(duel, int(parts[2]))
		"chaindepth": return CustomDuelOps.chain_depth(duel)
		"delayed":
			# pP.delayed.count = scheduled effects waiting for player P; pP.delayed.has:<cid> / pP.delayed.action:<name>
			# narrow it. schedule_delayed writes state["delayed"] and NOTHING on the board, so no zone/hand key can
			# see a scheduled revive (Vampire Lord 2678 is the first cell that needs one): without this key the cell
			# could only assert that the card reached the GY, which is true whether or not the effect was scheduled.
			var dn := 0
			for de in CustomDuelOps.state(duel).get("delayed", []):
				if (int(de.get("p", -1)) & 1) != p:
					continue
				if parts.size() > 2:
					if parts[2].begins_with("has:"):
						if int(de.get("card_id", 0)) != int(parts[2].substr(4)):
							continue
					elif parts[2].begins_with("action:"):
						if str(de.get("action", "")) != parts[2].substr(7):
							continue
				dn += 1
			return dn
		"events":
			# Opt-in presentation-event expect: "p0.events.<kind>" counts engine presentation events of that kind
			# for player p; "p0.events.<kind>.<zone>" also filters on the zone. Events accumulate for the whole
			# scenario (headless has no presenter consuming them). "p0.cmds.<op>" below counts recorded commands.
			var n_ev := 0
			for ev in duel.events:
				if str(ev.get("kind", "")) != parts[2]:
					continue
				if (int(ev.get("p", p)) & 1) != p:
					continue
				if parts.size() > 3 and int(ev.get("zone", -1)) != int(parts[3]):
					continue
				n_ev += 1
			return n_ev
		"cmds":
			var n_cmd := 0
			for c in duel.recorded:
				if int(c[0]) == int(parts[2]):
					n_cmd += 1
			return n_cmd
		_:
			# Generic packet count: "p0.netop<NN>" = how many packets with that opcode the recording transport
			# received, for any NN the named queries above do not cover (the battle/summon drive uses this).
			if parts[1].begins_with("netop") and parts[1].substr(5).is_valid_int():
				return _net_op15(int(parts[1].substr(5)))
			var loc: int = LOC[parts[1]]
			if parts[2] == "count":
				return CustomDuelOps.pile_count(duel, p, loc)
			if parts[2].begins_with("has:"):
				return CustomDuelOps.find_pile_index_by_id(duel, p, loc, int(parts[2].substr(4))) >= 0
	return null


## Every card id a declaration key holds, whatever its shape: [[...],[...]] of ids or dicts, or [{card:..},...].
func _declared_ids(v: Variant) -> Array:
	var out: Array = []
	if v is Array:
		for e in (v as Array):
			if e is Array:
				for e2 in (e as Array):
					if e2 is Dictionary:
						if (e2 as Dictionary).has("card"):
							out.append(int((e2 as Dictionary)["card"]))
					else:
						out.append(int(e2))
			elif e is Dictionary:
				if (e as Dictionary).has("card"):
					out.append(int((e as Dictionary)["card"]))
			else:
				out.append(int(e))
	return out


func _pile(duel, p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i)))
	return out


## Zone census of the ENGINE, both players, every zone 0-10. Reads the engine (not the adapter), so the
## scenario->engine player mapping cannot flip it and an empty Joey board cannot be invented by the reader.
func _board_counts(eng) -> Dictionary:
	var zones := 0
	var mzones := 0
	var atk_total := 0
	for p2 in 2:
		for z in 11:
			if CustomDuelOps.zone_id(eng, p2, z) != 0 and CustomDuelOps.zone_idx(eng, p2, z) != 0:
				zones += 1
				if z < 5:
					mzones += 1
					atk_total += CustomDuelOps.eff_atk(eng, p2, z)
	return {"zones": zones, "mzones": mzones, "atk": atk_total}


## A fixture declares a board; if the engine does not hold it, every expect that follows is measuring an empty
## board and its reds look like card findings. Two lanes lost a night to exactly that, so it is a guard: loud,
## named, and it stops the scenario instead of letting it report a verdict.
## The common cause is Joey: that engine cannot load field/grave from the scenario, so a Core-shaped fixture
## (field/grave/deck_top) places nothing and the board reads empty.
func _board_guard(eng, duel, sc: Dictionary) -> bool:
	var field_keys: Array = []
	# jst / jst_up are placement keys too: a fixture whose whole board is a Set or face-up Spell/Trap used to
	# get NO load check at all (field_keys was field/jfield/jplace, and those ids are subtracted from the hand
	# count as "moved"), so a failed set read as a card defect with the guard silent. pretm is deliberately
	# NOT here: the guard runs before the pretm block, so a pretm-only fixture would be called empty.
	for k in ["field", "jfield", "jplace", "jst", "jst_up"]:
		if not sc.has(k) or typeof(sc[k]) != TYPE_ARRAY:
			continue
		# A [[],[]] declaration holds no ids, and the old test `not sc[k].is_empty()` is TRUE for two
		# empty rows - so an all-empty `field` was reported as "declares cards under field"
		# (field_terrain cell 3). Count the ids, not the rows.
		if not _declared_ids(sc[k]).is_empty():
			field_keys.append(k)
	var hand_declared := 0
	var hand_missing := 0
	# A declared hand card that the SAME fixture then places is legitimately gone from the hand: jst / jst_up /
	# jfield / jplace / jgy all take the card OUT of the hand and put it on the field. Measured (CUT 12): a Field
	# Spell declared in `hand` and placed with jst_up reads zone 10 correctly and the hand guard still called the
	# board empty, which would have told every Field Spell cell that its board never loaded. Those ids are excluded
	# from the hand count and named in the log, so the exclusion is visible rather than silent.
	var moved_ids: Array = []
	for kpl in ["jfield", "jplace", "jgy", "jst", "jst_up"]:
		if not sc.has(kpl):
			continue
		for idp in _declared_ids(sc[kpl]):
			if int(idp) > 0 and not moved_ids.has(int(idp)):
				moved_ids.append(int(idp))
	if sc.has("hand") and typeof(sc["hand"]) == TYPE_ARRAY:
		for p in mini(2, (sc["hand"] as Array).size()):
			var row: Variant = (sc["hand"] as Array)[p]
			if typeof(row) != TYPE_ARRAY:
				continue
			# Compare against the same read _state prints (raw ids out of the pile), not find_pile_index_by_id:
			# that helper answers 0 both for "not found" and for a card really at index 0.
			# Same side _state prints: on Joey the adapter's pile readers take the ENGINE player, so the scenario
			# player has to be flipped exactly once (this line used to pass p unflipped and read the other hand).
			var held: Array = _pile(duel, _rp(duel, p, ""), 11)
			for cid in (row as Array):
				if moved_ids.has(_id(cid)):
					print("  note: hand card %d is declared in `hand` AND placed by this fixture (jst/jst_up/jfield/jplace/jgy), so it is not expected to still be in the hand" % _id(cid))
					continue
				hand_declared += 1
				if not held.has(_id(cid)):
					hand_missing += 1
	if eng != duel:
		# Load-time NOTE, not a state check: jfield/jplace/jgy place through the engine's side and the expect reader
		# now applies the same flip, so the p in those keys is the player the expects read. A file written BEFORE
		# the reader flip has them one player over and will read wrong-side; a state comparison at setup cannot see
		# that (measured: at setup the flipped zone does not hold the card yet), so this names the file instead of
		# pretending to police it.
		var placed: Array = []
		for k2 in ["jplace", "jfield", "jgy", "jst", "jst_up"]:
			if sc.has(k2) and typeof(sc[k2]) == TYPE_ARRAY:
				placed.append_array(sc[k2])
		if not placed.is_empty():
			print("  NOTE: this fixture places cards with jfield/jplace/jgy/jst/jst_up; since the reader flip these p values are the players the expects read (pre-migration files have them one player over)")
	if not field_keys.is_empty():
		# The guard used to count MONSTER zones only, so a board that loaded perfectly was called empty whenever
		# every declared card was a Spell/Trap - a face-up Continuous Spell at zone 5, or a monster that arrives
		# from the effect rather than from setup. What the guard exists for is the board that loads NOTHING (the
		# wrong-dialect case), so it asks whether ANY declared zone holds a card, monsters 0-4 or S/T 5-10.
		var bc: Dictionary = _board_counts(eng)
		var zones: int = int(bc["zones"])
		var atk_total: int = int(bc["atk"])
		# A board that lands LATE reads empty here: the loader paints after the deal (README: the board is empty
		# before about frame 860), and the load path's run_until_idle() calls discard their frame count, so this
		# guard is the only place that can tell "not loaded" from "not loaded YET". Give the engine a bounded
		# settle before calling the board empty, and say how many passes it took, so a false BOARD NOT LOADED
		# stops being indistinguishable from a real one.
		var settle_passes := 0
		while zones == 0 and settle_passes < 3:
			settle_passes += 1
			_idle(duel, 1000)
			bc = _board_counts(eng)
			zones = int(bc["zones"])
			atk_total = int(bc["atk"])
		if settle_passes > 0:
			print("  BOARD SETTLE: %d extra idle pass(es) before the declared board read %s (zones=%d)" % [settle_passes, "non-empty" if zones > 0 else "still empty", zones])
			if zones > 0:
				print("  before (settled): ", _state(duel))
		# A cell can also declare its board entirely outside the monster zones - only GY cards for a card that summons
		# from the GY, only S/T for a Continuous Spell, a monster that arrives from the effect. The guard's question is
		# "did this scenario load anything at all", so count every declared id found anywhere (zones, hand, GY, banish,
		# deck) before calling the board empty. Deck presence is evidence only for a card DECLARED in the deck: a
		# field/jplace card still sitting in the deck is a placement that never happened, and counting it made this
		# guard pass in exactly the failure it exists for.
		if zones == 0:
			# WRONG DIALECT IS NOT A REJECT. The trigger is a DECLARED j-placement key with ids - jfield/jplace/jgy/
			# jst/jst_up - plus no `field` ids, under the Core engine. Not the absence of `field` alone: a cell that needs
			# no board at all is a different thing and must keep being judged on whatever it does declare.
			var has_j_place := false
			for _jk in ["jfield", "jplace", "jgy", "jst", "jst_up"]:
				if sc.has(_jk) and typeof(sc[_jk]) == TYPE_ARRAY and not _declared_ids(sc[_jk]).is_empty():
					has_j_place = true
			var has_core_field := false
			if sc.has("field") and typeof(sc["field"]) == TYPE_ARRAY:
				has_core_field = not _declared_ids(sc["field"]).is_empty()
			# Those placement blocks are gated on `if eng != duel:` (1d:1874), so under Core the card never leaves the hand
			# and no expect below can measure a card. Counting that as a reject teaches a lane to ignore the reject count,
			# and counting it as a pass is the lie this guard exists to remove, so it is neither: it goes in its own
			# bucket, named in the trailer, and the cell reads NOT JUDGEABLE instead of GREEN.
			if eng == duel and has_j_place and not has_core_field:
				print("  !! NOT JUDGEABLE IN THIS SWEEP: '%s' declares a j-placement key (jfield/jplace/jgy/jst/jst_up) and no `field`, and a Core run never executes those placement blocks, so the board cannot load and nothing below measures a card. Run it with --game=joey, or port it to field/grave/deck_top. Counted in not_judgeable=, not in failed=." % _sc_cur)
				_wrong_dialect.append(_sc_cur)
				_sc_wrong_dialect = true
				return false
			var any_declared := 0
			var deck_only_ids: Array = []
			for kdecl2 in ["field", "jfield", "jplace", "jgy", "jst", "jst_up", "grave", "hand", "banish", "deck_top"]:
				if not sc.has(kdecl2):
					continue
				var deck_is_evidence: bool = not (kdecl2 in ["field", "jfield", "jplace"])
				for idk2 in _declared_ids(sc[kdecl2]):
					if int(idk2) <= 0:
						continue
					# The harness's own filler (2521/2522, _filler()) sits in every hand, so a fixture that names a filler
					# id as its field card read as "loaded" on an empty board. Padding is not evidence that the fixture's
					# board loaded: exclude the filler ids from this fallback.
					if int(idk2) == 2521 or int(idk2) == 2522:
						continue
					var found_offdeck := false
					for p3 in 2:
						for z3 in 11:
							if CustomDuelOps.zone_id(eng, p3, z3) == int(idk2):
								found_offdeck = true
						for loc3 in [11, 14, 15]:
							if CustomDuelOps.find_pile_index_by_id(eng, p3, loc3, int(idk2)) >= 0:
								found_offdeck = true
					if found_offdeck:
						any_declared += 1
						continue
					var in_deck := false
					for p4 in 2:
						var dn4: int = CustomDuelOps.pile_count(eng, p4, 13)
						for _di in dn4:
							if CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, p4, 13, _di)) == int(idk2):
								in_deck = true
								break
					if in_deck:
						if deck_is_evidence:
							any_declared += 1
						elif not deck_only_ids.has(int(idk2)):
							deck_only_ids.append(int(idk2))
			if any_declared > 0:
				return true
			if not deck_only_ids.is_empty():
				print("  !! BOARD NOT LOADED: the fixture declares card(s) %s under %s and they are ONLY in the deck - a card still in the deck was never placed, so every expect on it measures an empty zone." % [str(deck_only_ids), ", ".join(field_keys)])
				guard_failures += 1
				failures += 1
				return false
		if zones == 0:
			print("  !! BOARD NOT LOADED: the fixture declares cards under %s, and not one of those ids is anywhere - not in monster zones 0-4, not in S/T zones 5-10, not in either hand, GY or banish pile, not in either deck (p0 zone0=%d, p1 zone0=%d, total monster ATK %d). The scenario loaded nothing, so nothing below measures a card." % [", ".join(field_keys), CustomDuelOps.zone_id(eng, 0, 0), CustomDuelOps.zone_id(eng, 1, 0), atk_total])
			if eng != duel:
				print("  !! BOARD NOT LOADED: this is the Joey engine, which cannot load field/grave from a scenario - use jfield/jplace/jgy/jst/jst_up or the board stays empty")
			guard_failures += 1
			failures += 1
			return false
		# Per-entry check: the declared zone must HOLD the declared card. The guard never made this read - it counted
		# "some zone holds something" - so a card that landed in zone 0 instead of the declared zone 3 passed it and
		# the cell's expects then measured the wrong zone. Core/Kaiba only: on Joey the placement helper picks the
		# zone and may relocate, so a strict zone read there would be a false red.
		if eng == duel:
			var frows: Array = sc.get("field", [[], []])
			for p5 in mini(2, frows.size()):
				if typeof(frows[p5]) != TYPE_ARRAY:
					continue
				for fe5 in frows[p5]:
					var d5c: int = _id((fe5 as Dictionary).get("card", 0))
					var d5z: int = int((fe5 as Dictionary).get("zone", 0))
					var d5pos: int = int((fe5 as Dictionary).get("c", 0))
					var g5c: int = CustomDuelOps.zone_id(eng, p5, d5z)
					print("  FIELD CHECK p%d z%d declared=%d got=%d up=%s (c=%d)" % [p5, d5z, d5c, g5c, str(CustomDuelOps.is_face_up(eng, p5, d5z)), d5pos])
					if g5c != d5c:
						print("  !! BOARD NOT LOADED: the fixture declares card %d in p%d zone %d and that zone holds %d - the placement did not land where the fixture put it, so every expect on that card measures another zone" % [d5c, p5, d5z, g5c])
						guard_failures += 1
						if _strict: failures += 1
						return false
					# Face state is printed, not judged: the load path's own position semantics are not proven here, and a
					# cell that depends on face state asserts it with pN.up.Z in its own expect. This line is the evidence
					# that claim is checked against.
	if hand_declared > 0 and hand_missing == hand_declared:
		var h0: Array = _pile(eng, 0, 11)
		print("  !! BOARD NOT LOADED: the fixture declares %d hand card(s) and the engine holds none of them (p0 hand=%s). Nothing below measures a card." % [hand_declared, str(h0.slice(0, 6))])
		guard_failures += 1
		failures += 1
		return false
	return true

func _state(duel) -> String:
	var s := []
	for p in 2:
		var field := {}
		# Same side the writer used: on Joey jfield/jplace write the engine's 1 - p, so the diagnostic must
		# print the player the fixture named or it disagrees with the verdict.
		var rp: int = _rp(duel, p, "")
		for z in 11:
			var id := CustomDuelOps.zone_id(duel, rp, z)
			if id != 0 and CustomDuelOps.zone_idx(duel, rp, z) != 0:
				field[z] = "%d%s%s" % [id, "" if CustomDuelOps.is_face_up(duel, rp, z) else "(fd)", ("@%d" % CustomDuelOps.eff_atk(duel, rp, z)) if z < 5 else ""]
		var hand := _pile(duel, rp, 11)
		var gy := _pile(duel, rp, 14)
		var bn := _pile(duel, rp, 15)
		# THE FUSION DECK IS A PILE THE LINE OMITTED. A card an effect moves into it used to vanish from every printed
		# pile - not hand, not grave, not banished, not the field - while the deck count dropped, which reads as a
		# loss and cost another lane a run. Every pile the engine holds is printed here, not the ones that happened
		# to matter so far: 11 hand, 12 fusion, 13 deck, 14 grave, 15 banished.
		var fu := _pile(duel, rp, 12)
		var dt: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, rp, 13, 0)) if CustomDuelOps.pile_count(duel, rp, 13) > 0 else 0
		s.append("P%d lp=%d hand=%s field=%s gy=%s banish=%s fusion=%s deck=%d decktop=%d" % [p, CustomDuelOps.get_lp(duel, rp), hand, field, gy, bn, fu, CustomDuelOps.pile_count(duel, rp, 13), dt])
	return " | ".join(s) + " | phase=%d turn=%d" % [CustomDuelOps.phase(duel), CustomDuelOps.turn_number(duel)]


## Shared live expect check, used by every scenario kind and step.
## Evaluates sc["expect"] against live state. In --control mode each key is also flipped to a
## deliberately false value and the same evaluator must reject it, else the check itself is untrustworthy.
## expect may be a Dictionary (key -> value) or, as the p20 flip fixtures were written, a list of
## "key==value" strings. Normalise both to a Dictionary so one evaluator serves every fixture.
func _norm_expect(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		return raw
	var out := {}
	if raw is Array:
		for item in raw:
			var s := str(item)
			var cut := s.find("==")
			if cut <= 0:
				# a list item without "==" used to vanish silently, leaving an empty expect (green unless --strict)
				print("  !! MALFORMED EXPECT ITEM (needs 'query == value'), dropped: ", s)
				guard_failures += 1
				_bad_keys.append("malformed expect item: " + s)
				if _strict:
					failures += 1
				continue
			out[s.substr(0, cut).strip_edges()] = _parse_lit(s.substr(cut + 2).strip_edges())
	return out


func _parse_lit(t: String) -> Variant:
	if t == "true":
		return true
	if t == "false":
		return false
	if t.is_valid_int():
		return int(t)
	if t.is_valid_float():
		return float(t)
	return t


## SPEED (patch 12c): the engine image is read and hashed up to four times per cell (two get_md5 for
## identity, one get_file_as_bytes for a size, one get_md5 inside _check_game_image). The bytes cannot
## change inside one run, so cache the answer per path. Same value, one read.
var _md5_cache := {}
var _size_cache := {}

func _file_md5(path: String) -> String:
	if _md5_cache.has(path):
		return str(_md5_cache[path])
	var v: String = FileAccess.get_md5(path) if FileAccess.file_exists(path) else "MISSING"
	_md5_cache[path] = v
	return v

func _file_size(path: String) -> int:
	if _size_cache.has(path):
		return int(_size_cache[path])
	var n := 0
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			n = int(f.get_length())
	_size_cache[path] = n
	return n

## Mode trap guard: Duel.create falls back to Yugi's image when the per-game image is missing
## (kaiba -> IMAGE_FILE), so --game=kaiba can silently BE Yugi. Assert the image that really loads.
func _check_game_image(duel: Duel, game: String) -> void:
	if game == "joey":
		# Joey runs the native engine through JoeyPresentationAdapter (duel.gd:30-31), not the yugi
		# Duel.create path. Prove the ENGINE identity positively: the adapter script, rules_game and
		# native_version. Do NOT key this on joey_image.bin - the adapter deliberately loads the legacy
		# yugi image as its view (joey_presentation_adapter.gd:110-113), so an image md5 check would
		# fail on a correct Joey run.
		var j_sc: String = str(duel.get_script().resource_path) if duel.get_script() != null else ""
		var j_rules: String = str(duel.rules_game)
		var j_nver: int = int(duel.native_version)
		if j_sc.ends_with("joey_presentation_adapter.gd") and j_rules == "joey" and j_nver == 1300:
			var j_view: String = str(duel.loaded_image_path).get_file() if "loaded_image_path" in duel else "n/a (adapter has no loaded_image_path)"
			print("== GAME_LOADED joey engine=%s rules=%s native_version=%d view_image=%s" % [j_sc.get_file(), j_rules, j_nver, j_view])
			if not ("loaded_image_path" in duel):
				print("== image check not available on this adapter (JoeyPresentationAdapter has no loaded_image_path); identity is the engine/rules/native_version above")
		else:
			printerr("!! MODE MISMATCH: requested joey but engine=%s rules=%s native_version=%d; this run is NOT joey" % [j_sc.get_file(), j_rules, j_nver])
			guard_failures += 1
			failures += 1
		return
	if not ("loaded_image_path" in duel):
		print("== image check not available on this adapter (%s has no loaded_image_path); identity is the engine class above" % duel.get_class())
		return
	if not ("loaded_image_path" in duel):
		# JoeyPresentationAdapter has no loaded_image_path; reading it unguarded printed a SCRIPT ERROR on every
		# Joey run, and noise on every run is how a real one gets ignored later.
		print("== image check not available on this adapter (no loaded_image_path); identity is the ENGINE MODE line above")
		return
	var got: Variant = duel.loaded_image_path
	var md5 := _file_md5(got).substr(0, 8) if got != "" else "none"
	var want_img := "common/duel/kaiba_image.bin" if game == "kaiba" else Duel.IMAGE_FILE
	if got.ends_with(want_img.get_file()):
		print("== GAME_LOADED %s image=%s md5=%s" % [game, got.get_file(), md5])
	else:
		printerr("!! MODE MISMATCH: requested %s but the engine loaded %s (md5=%s); this run is NOT %s" % [game, got.get_file(), md5, game])
		guard_failures += 1
		failures += 1


## Contesta lo que el acto dejo abierto, antes de comprobar expect: dialogos opcionales con sc["answers"]
## (0 = no, 1 = si) y la ventana de lista del motor marcando la fila sc["list_picks"] (por defecto la 0).
## Sin esto un escenario con eleccion nunca ejerce la eleccion del jugador: en headless la pregunta ni se
## encola y el llamador toma la eleccion automatica; con display la ventana se queda abierta y el efecto no
## se resuelve (el coste no se paga, la invocacion devuelve -1).
var _choices_seen: Array = []
## Answers the PUMP consumed during a resolution (prompt kind + answer), printed with the scenario result so
## "answered" is never mistaken for "answered correctly".
var _live_seen: Array = []
## How many declared answers / list_picks the pump has consumed in THIS scenario. The count has to outlive a
## single call: an act that pumps its own prompt (battle_damage) consumed the answer, and the second pump from
## _check_expect then found nothing open and reported the SAME answer as never used - a PUMP GAP on a cell whose
## expects had already passed. Cumulative per scenario keeps the guard (a declaration nothing ever asked for
## still reads as unused) without punishing the act that already asked.
var _ans_used := 0
## BLOCK_SCREEN: a cell that declares the SCREEN IS BLOCKED at resolution - a prompt is open, and the answer arrives
## after the player has had the prompt in front of him rather than on the frame it opened. Four fixtures declared it
## (`act.block_screen: true`, probe_ask_queue, probe_3155_ecall, probe_e_chunk1/2) and NOTHING read it: the key
## registry caught it as "UNKNOWN ACT KEY 'block_screen' ... this cell would be credited for a drive that did not
## happen", so the claim in those titles was never observed. This makes it observable: the answer pass finds the open
## window, HOLDS it for `frames` frames re-reading it every frame, and only then answers it through the normal path.
## A declaration that never finds a prompt is a PUMP GAP (UNJUDGED), never a pass: the hold did not happen.
var _block_decl := false      # this scenario declares block_screen
var _block_frames := 30       # frames the window must stay open before it is answered
var _block_held := false      # a window was actually held this scenario (the claim was observed, held or refuted)
var _block_frames_held := 0
var _block_shape := ""
var _list_row_used := 0   # picker rows consumed by _answer_open_picker
var _pick_used := 0
## Declared candidates for a DECLARE dialog (`dialog_open["declare_holder"]`), one option index per dialog, in order.
## An `answers` entry cannot express a candidate: the dialog's answer is always Yes and the candidate is written into
## the holder array (normal_duel.gd:986-999 does `holder[0] = value` then `_answer_dialog(1)`), which is why every
## answers sequence picks row 0 - measured by the census lane on a hand-pile pick. A cell that means "the second
## candidate" declares `declare_picks: [1]` and `_answer` writes it before the Yes.
var _declare_picks: Array = []

## Card ids the scenario names for a list picker (act/scenario key `pick_ids`). A list picker
## (ask_pick in custom_duel_ops.gd) does not take its row from the dialog answer: the picker writes
## the tapped row into dialog_open["declare_holder"] and the Yes answer then uses that row. A Yes
## with no row is deliberately a close that REOPENS the question, which is why a driver that only
## answers Yes loops forever on every multi-candidate effect. `pick_ids` taps the row whose label
## names the card the scenario asked for, and refuses to fall back to row 0 when the named card is
## not among the options: a wrong pick that quietly took the first row is the false green this
## exists to kill.
var _pick_ids: Array = []
var _pick_id_routes: Array = []
## TYPE-8 DISCARD WINDOW ("Discard from your hand", msg 0xeb): the card id this cell means to discard, in player 0's
## hand. The window has no buttons - its answer is a board click - so a cell that answers it with a number moves no
## card at all (measured on 1256's flip: both hands identical). `_answer_type8` hovers this card's hand slot, presses
## and lets the engine consume the pick, the same frames duel_dialog_window._process gives it.
var _discard_pick := 0
## One pick per TYPE-8 window when the cell declares `discard_pick` as a list (the window opens once per hand).
## Popped in window order; empty means every window uses `_discard_pick`.
var _discard_picks: Array = []
## How many expect keys assert a HAND COUNT. The hand is 5 fillers off the front of the 40-card filler deck
## (2521/2522) plus the declared cards, so `p0.hand.count` is 5 + declared + the act's delta: it counts filler as
## well as the card, is not a fixed number, and can pass or fail for reasons that have nothing to do with the card
## (two lanes lost an hour to this on 5 Dec). A warning and a trailer field, not a failure: the cell may still be
## measuring something real next to it.
var _handcount_warns := 0
## The same for `p0.deck.count`: the deck is 40 fillers minus the 5 drawn plus the declared cards, so the number is
## 35 + declared + the act's delta and any edit to _filler() rewrites every such cell. Warning and trailer field.
var _deckcount_warns := 0
## Presentation-event assertions (pN.events.<kind>). Both kinds can be emitted on one route, so the count can be true
## and still not be the count the cell title is about. Counted and warned, not failed.
var _events_warns := 0
## How many cells in this file declared "hook_only": true - they certify a harness hook, not a card, and the
## trailer says so at the top.
var _hook_only_cells := 0


## La ventana (dialogo o lista) vive en el objeto de presentacion. En Joey el acto entrega el motor, que no
## tiene ventana: sin esto el bombeo mira el motor, no ve la pregunta y el efecto opcional se queda esperando
## una respuesta que nunca llega (la carta resuelve a medias, p.ej. Book of Moon gira pero Mirror Force
## Dragon no destruye). El adaptador se alcanza por recording_owner, que create_native deja puesto.
func _ui_owner(duel):
	if not CustomDuelOps.is_joey(duel):
		return duel
	var ro = duel.get("recording_owner")
	if ro == null:
		return duel
	var r = ro.get_ref() if ro is WeakRef else ro
	if r == null or r.get("dialog_open") == null:
		return duel
	return r


## Records a choice the pump was asked to make and did not (or could not) make. A cell that declares
## answers/list_picks and then silently skips them is green without having tested the choice.
## A DECLARED PROMPT-OPTION CHECK IS THE CELL'S ASSERTION (trap 15, prompt path). expect_prompt_options,
## forbid_prompt_options and expect_cancel_offered are claims about a window the hook has just read, but none of
## them touched _asserted or _sc_checks: a cell whose only check was one of these read UNASSERTED, or failed with
## NO EXPECTATION REGISTERED although the check ran, and a failing one was counted as a guard as well as a
## failure. Counted once per key per scenario, the way a declared mask key counts once per step.
func _count_prompt_option_assert(key: String) -> void:
	if _opt_keys_counted.has(key):
		return
	_opt_keys_counted[key] = true
	_asserted += 1
	# A prompt-option claim (expect_prompt_options, expect_cancel_offered, forbid_prompt_options) IS a declared claim
	# evaluated, so coverage must see it: without this line every cancel cell read as a coverage mismatch while its
	# guard was satisfied (measured on fd_optional_batch1_joey 2680, 2026-12-06).
	_asserted_claim += 1
	_sc_checks += 1


## Answer an OPEN picker with a declared ROW. A picker reaches the pump in two shapes and the answer is a
## row in both, so both live here instead of inside one act kind:
##   - a list_open window: list_close(row), row counted from m.u16(0xa11924), the word the engine fills
##     when it builds the window;
##   - a custom dialog that carries declare_holder/declare_options (what ask_pick raises: the literal
##     "Choose the target" with custom_yes/custom_no). declare_holder IS ask_pick's own row slot, so
##     setting holder[0] = row and answering Yes is the same value a tap on card_name_picker writes,
##     without needing the scene node.
## Rows come from `list_picks` (or `declare_picks`) as ROW indices consumed in order, one per window;
## `list_ans` is the single-row form the older act kinds use. A window with no declared row, or a row
## outside the count, raises a PUMP GAP and answers NOTHING: the old default (the scalar, then row 0) is
## what turned a pump mistake into a card verdict. Returns true when it answered a window.
## True when the cell named this route for pick_ids. The declare dialog keeps its old behaviour (it consumes ids with
## no route key, which every existing cell relies on); the list and pile windows answer only when named.
func _pick_route_on(route: String) -> bool:
	return _pick_id_routes.has(route)


## A CELL THAT NAMES A CARD, NOT A ROW. `pick_ids` was read on the declare path only, so a list or pile window
## could still be answered by position: a cell that says "row 0" keeps passing when the window order changes and
## proves nothing about which card the player picked. One resolver for every path that names a card - the declare
## dialog, the list prompt (Core and Joey) and the pile prompt - so the guard below is the same sentence everywhere.
func _pick_id_guard(want_id: int, want_name: String, n_opts: int, where: String) -> void:
	# The named card is not on the list: a guard, never a silent row 0.
	print("  !! PICK_ID %d (%s) is not among the %d option(s) %s; nothing answered, the window is left to the engine" % [want_id, want_name, n_opts, where])
	guard_failures += 1
	if _strict:
		failures += 1


## Resolve a card id against a list of option LABELS: the row whose label names the card.
func _pick_id_row_in_labels(labels: Array, want_id: int, where: String, want_name: String = "", duel = null) -> int:
	# The card NAME comes from the engine when it can be had: _name_of falls back to a placeholder for a card the
	# harness table does not carry (measured: 1037 resolved to "(original card)" while the window printed the real
	# name), and a name that matches nothing turns a correct cell into a guard.
	var nm: String = want_name
	if nm == "" and duel != null:
		nm = str(CustomDuelOps.display_name(duel, want_id))
	if nm == "" or nm.begins_with("("):
		nm = _name_of(want_id)
	for i in labels.size():
		var lab: String = str(labels[i])
		if lab == nm or lab.begins_with(nm + " ") or lab.begins_with(nm + "(") \
				or lab.begins_with(nm + " (") or lab.begins_with(nm + "\t"):
			return i
	_pick_id_guard(want_id, nm, labels.size(), where + " " + str(labels).substr(0, 160))
	return -1


## Resolve a card id against a PILE (the pile prompt answers with a raw pile row): the first row holding that card.
func _pick_id_row_in_pile(duel, p: int, loc: int, want_id: int, where: String) -> int:
	var pnm: String = str(CustomDuelOps.display_name(duel, want_id))
	if pnm == "" or pnm.begins_with("("):
		pnm = _name_of(want_id)
	if loc < 0:
		_pick_id_guard(want_id, pnm, 0, where + " (the prompt named no pile)")
		return -1
	var n: int = CustomDuelOps.pile_count(duel, p, loc)
	for i in n:
		if int(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i))) == want_id:
			return i
	_pick_id_guard(want_id, pnm, n, where + " pile loc=" + str(loc))
	return -1


func _answer_open_picker(duel, eng, sc: Dictionary, act: Dictionary, route: String) -> bool:
	var rows: Array = sc.get("list_picks", act.get("list_picks", []))
	if not (rows is Array):
		rows = []
	var dlg: Dictionary = duel.dialog_open
	var decl_holder = dlg.get("declare_holder", null)
	var decl_opts: Array = dlg.get("declare_options", []) if dlg.has("declare_options") else []
	var is_declare: bool = decl_holder != null and not decl_opts.is_empty()
	var is_list: bool = (not duel.list_open.is_empty()) and not bool(duel.list_open.get("closing", false))
	if not is_declare and not is_list:
		return false
	# BLOCK_SCREEN: third answering route (an act kind answering its own window through this helper).
	if _block_decl and not _block_held:
		if not _hold_screen(duel, sc, is_declare):
			return true
	var n: int = decl_opts.size() if is_declare else int(eng.m.u16(0xa11924))
	var row := -1
	var declared := false
	if rows.size() > _list_row_used:
		row = int(rows[_list_row_used])
		declared = true
	elif act.has("list_ans"):
		row = int(act["list_ans"])
		declared = true
	var shape: String = "declare dialog" if is_declare else "list window"
	if not declared:
		_pump_gap(sc, "%s opened a %s with %d row(s) and no declared list_picks; nothing answered" % [route, shape, n])
		# A ROW DIALOG IS NOT ANSWERED BY A SCALAR. Falling through to the caller's scalar path made a cell that
		# declared only `answers` look like it had chosen, while the engine picked its own row - a value accepted
		# and silently ignored. For a declare dialog the frame is consumed here so nothing answers it.
		return is_declare
	if row < 0 or row >= n:
		_pump_gap(sc, "%s declared row %d is outside the %s (%d row(s)); nothing answered" % [route, row, shape, n])
		return is_declare
	_list_row_used += 1
	if is_declare:
		print("   %s declare row=%d of %d declared=%s" % [route, row, n, str(rows)])
		var dh: Array = decl_holder
		dh[0] = row
		_answer(duel, 1)
		# CREDIT THE ROUTE'S OWN ROW (2026-12-10): this helper declares the row and hands it to the window, so the
		# declared answer decided it - the same rule the pump credits at 13137/13146. Without this the settlement in
		# _resolve_accusations charged the engine for a window the cell answered, and a zone-menu cell ("Choose an
		# opponent Monster Zone", logged as kind dlg) printed three AUTO-ANSWERED lines beside three declare lines.
		# Credited only here, after the row is applied, never on the declaration alone.
		_credit_declared("list_picks", _window_sig(duel, "dlg"))
	else:
		print("   %s list row=%d of %d declared=%s" % [route, row, n, str(rows)])
		_sc_list_text = str(duel.list_open)
		duel.list_close(row)
		duel.list_gone()
		_credit_declared("list_picks", _window_sig(duel, "list"))
	return true


## HOLD A PROMPT OPEN, then hand it back to the answer path. The only thing in this instrument that observes "the screen
## is blocked": a prompt answered on the frame it opens leaves no window in the log, so "the card never asked" and "the
## cell answered before anyone looked" read the same (the SUPPLIED line says a cell answers; it cannot say the prompt was
## ever on screen). Reads the window every frame instead of sleeping for N frames, so a window that closes on its own is
## caught and named rather than assumed held. Returns true when the window is still open and can be answered.
func _hold_screen(ui, sc: Dictionary, was_dialog: bool) -> bool:
	var shape: String
	if was_dialog:
		shape = "dialog literal='%s' msg='%s'" % [str(ui.dialog_open.get("literal", "")), str(ui.dialog_open.get("msg", "")).substr(0, 80)]
	else:
		shape = "list window loc=%s" % str(ui.list_open.get("loc", -1))
	var n := 0
	for _f in maxi(1, _block_frames):
		ui.frame()
		n += 1
		var still: bool = (not ui.dialog_open.is_empty()) if was_dialog else (not ui.list_open.is_empty())
		if not still:
			break
	_block_held = true
	_block_frames_held = n
	_block_shape = shape
	var open_now: bool = (not ui.dialog_open.is_empty()) if was_dialog else (not ui.list_open.is_empty())
	if not open_now:
		# The window went away while nothing was answering it. Something else answered the prompt (an engine default, a
		# scene callback), so the hold the cell declares did not happen - and a hold that did not happen is not a pass.
		_pump_gap(sc, "block_screen held a %s for %d frame(s) and the window CLOSED on its own without this pump answering it: something else answered the prompt, so the hold the cell declares did not happen" % [shape, n])
		return false
	_sc_checks += 1
	_asserted += 1
	_asserted_claim += 1
	print("  BLOCK_SCREEN held %d frame(s), %s still open, answering it now" % [n, shape])
	return true


func _pump_gap(sc: Dictionary, why: String, kind: String = "instrument") -> void:
	# The name comes from the scenario, but _pump_choices is also called with a STEP dict, which carries no name:
	# those gaps printed as "?: ..." and a lane could not tell which cell they belonged to. _sc_cur is the cell.
	var _nm := str(sc.get("name", ""))
	if _nm == "":
		_nm = _sc_cur
	var msg := "%s: %s" % [_nm, why]
	if _pump_gap_seen.has(msg):
		# ONE DECLARATION IS ONE VERDICT. The pump runs from every _check_expect (a five-step st_native cell calls
		# it six times), so the same unconsumed answer was counted once per step and failed= inflated by the step
		# count. The repeat is printed so it is visible, and not counted again.
		print("  !! PUMP GAP (repeat, not counted again) ", msg)
		return
	_pump_gap_seen[msg] = true
	if kind == "decl_unused":
		# THE DECLARATION WAS NOT EXERCISED, and that is not the same claim as "the harness could not prove this".
		# Its own line, its own trailer field, no guard charge: a cell whose assertions all pass keeps its verdict.
		print("  !! UNUSED DECLARATION ", msg)
		_decl_unused_total += 1
		if not _decl_unused_cells.has(_sc_cur):
			_decl_unused_cells.append(_sc_cur)
		_pump_gaps.append(msg)
		if _strict_decl:
			failures += 1
		return
	print("  !! PUMP GAP ", msg)
	guard_failures += 1
	_pump_gap_guards += 1
	_pump_gaps.append(msg)
	if _strict:
		failures += 1


func _pump_choices(duel, sc: Dictionary) -> void:
	# Opt-in `list_close_capture` (default off): a prompt can open AFTER the one the pump just answered, so pump
	# again while a pass still consumed a declared choice. With the key off this is the single pass it always was.
	if not bool(sc.get("list_close_capture", false)):
		_pump_choices_once(duel, sc)
		return
	for _i in 8:
		var _before: int = _live_seen.size()
		_pump_choices_once(duel, sc)
		if _live_seen.size() == _before:
			break

func _pump_choices_once(duel, sc: Dictionary) -> void:
	_choices_seen = []
	if DisplayServer.get_name() == "headless":
		var hs_act: Dictionary = sc.get("act", {})
		if not sc.get("answers", hs_act.get("answers", [])).is_empty() or not sc.get("list_picks", hs_act.get("list_picks", [])).is_empty():
			_pump_gap(sc, "answers/list_picks declared but the display is headless, so no choice was made")
		return
	var ui = _ui_owner(duel)
	if ui.get("dialog_open") == null:
		return
	# Las respuestas pueden venir en el escenario o dentro de act (las dos formas se usan ya).
	var sc_act_c: Dictionary = sc.get("act", {})
	var ans: Array = sc.get("answers", sc_act_c.get("answers", []))
	_ans_consumed += 1
	var picks: Array = sc.get("list_picks", sc_act_c.get("list_picks", []))
	# A pump cannot know which windows are still to come, so it does not judge `declare_picks` here. A cell whose
	# declare dialog opens after this pump (Legend of Heart's once-per-turn, 5 Dec) was reported unused before the
	# window existed, and a PUMP GAP is permanent - the correct cell read red. The verdict is taken ONCE per
	# scenario, after the act has had its chance (see the _declare_picks check after _scenario() in _run).
	# The early return stays for the case it was written for (no answers, no picks, nothing declared to judge):
	# with declare_picks outstanding the loop runs, so a declare dialog the pump has to open gets opened.
	if ans.is_empty() and picks.is_empty() and _declare_picks.is_empty():
		return
	var ai: int = _ans_used
	var li: int = _pick_used
	var pump_done := false
	for _n in int(sc.get("choice_steps", 10)):
		var has_d: bool = not ui.dialog_open.is_empty()
		var has_l: bool = not ui.list_open.is_empty()
		if not has_d and not has_l:
			if ui != duel:
				# Joey: la cola vive en el motor y la ventana la abre el adaptador.
				if ui.has_method("_next_custom_prompt"):
					ui._next_custom_prompt()
			else:
				CustomDuelOps.next_optional_prompt(duel)
			has_d = not ui.dialog_open.is_empty()
			has_l = not ui.list_open.is_empty()
			if not has_d and not has_l:
				pump_done = true
				break
		# BLOCK_SCREEN: the cell declares the screen is blocked at resolution. Hold the window this pass is about to
		# answer, then answer it below through the same path as every other cell - one answering path, one hold. A dialog
		# and a list window are both a blocked screen, so the hold sits before the branch that tells them apart.
		if _block_decl and not _block_held:
			if not _hold_screen(ui, sc, has_d):
				break
			has_d = not ui.dialog_open.is_empty()
			has_l = not ui.list_open.is_empty()
		if has_d:
			# A DECLARE dialog (declare_holder) is answered YES once the holder carries the pick: the real picker
			# writes holder[0] and answers 1 (normal_duel.gd:986-999). A cell that declares only `declare_picks` must
			# therefore not be answered 0 by default here - that is No, the dialog is never accepted, and the entry is
			# then reported unused on a card that was never asked. No answer is consumed in that case.
			var dd: Dictionary = ui.dialog_open
			# A DECLARE dialog takes its candidate from a ROW, and `list_picks` is a legitimate way to declare that row (the
			# picker's own slot is declare_holder, and _answer_open_picker already accepts list_picks for this shape). This
			# branch answered 0 by default instead, so a cell declaring list_picks [1] on a declare dialog had its row
			# NEITHER taken NOR refused: answered 0, the picker reopened, and the cell ran out of choice_steps - measured on
			# ask_queue choose_zone_then (Book of Moon 2520) on 2026-12-07, the same "declared row, wrong card" family the
			# user reported from his phone. One answering path for a row, whether the row arrives here or in an act kind.
			if dd.has("declare_holder") and (not picks.is_empty() or not _pick_ids.is_empty() or not _declare_picks.is_empty()):
				var eng_c = ui.get("engine") if (ui != null and ui.get("engine") != null) else ui
				if _answer_open_picker(ui, eng_c, sc, sc_act_c, "CHOICE"):
					_idle(ui, 600)
					continue
			var implicit_decl: bool = dd.has("declare_holder") and not _declare_picks.is_empty() and ai >= ans.size()
			# pick_ids: the cell names the card, _answer taps that row and says Yes. Without this the pump answers 0
			# (No), the picker closes with no row, and the question reopens forever - the same gap the native route had.
			var implicit_id: bool = dd.has("declare_holder") and not _pick_ids.is_empty()
			var a: int = int(ans[ai]) if ai < ans.size() else (1 if (implicit_decl or implicit_id) else 0)
			if ai < ans.size():
				ai += 1
				_credit_declared("answers", _window_sig(ui, "dlg"))  # a declared answer decided this dialog
			elif not implicit_decl and not implicit_id:
				_pump_gap(sc, "dialog #%d opened with no declared answer; answered 0 by default" % (ai + 1))
			print("  CHOICE dialog %d: literal=%s keys=%s msg=%s" % [a, str(ui.dialog_open.get("literal", "")), str(ui.dialog_open.keys()), str(ui.dialog_open.get("msg", ""))])
			_choices_seen.append("dialog:%d:%s" % [a, str(ui.dialog_open.get("literal", ""))])
			_answer(ui, a)
		else:
			var row: int = int(picks[li]) if li < picks.size() else 0
			if li < picks.size():
				_credit_declared("list_picks", _window_sig(ui, "list"))  # same credit on the list side
			if li >= picks.size():
				_pump_gap(sc, "list window #%d opened with no declared list_picks entry; row 0 was picked by default" % (li + 1))
			var n_rows: int = int(ui.f4073e0())  # real UI returns the row count (int); the earlier .size() only worked on the stub
			# The list as the window draws it (entry k comes from f4073f0(k), duel_list_window.gd _draw), printed next to
			# the deck pile in order and the card the pick actually added: a re-sort at list build, or a row index used as a
			# pile position, both show up on this line and nowhere else.
			var _ents := []
			# Read the five slots the window can draw, not just the declared rows: an entry past the count is what the
			# window shows (and makes tappable) when slot_exists is not bounded by the row count.
			for _k in maxi(n_rows, 5):
				var _e: int = int(ui.f4073f0(_k))
				_ents.append(int(ui.cards.id_of(_e)) if _e != 0 else 0)
			var _deck := []
			var _dn: int = CustomDuelOps.pile_count(ui, 0, CustomDuelOps.LOC_DECK)
			for _k in _dn:
				_deck.append(int(ui.cards.id_of(int(CustomDuelOps.pile_entry(ui, 0, CustomDuelOps.LOC_DECK, _k)))))
			print("  LIST ENTRIES ", str(_ents).replace(" ", ""), " rows=", n_rows, " | DECK ORDER ", str(_deck).replace(" ", ""), " n=", _dn)
			if row < 0 or row >= n_rows:
				_pump_gap(sc, "list_picks row %d is outside the list (%d rows)" % [row, n_rows])
			li += 1
			var _row_card: int = _list_row_card(ui, row)
			if _row_card < 0:
				print("  !! LIST ROW %d HAS NO ENTRY: the window holds %d rows, so row_card=-1 is the absence of a card, not a card id" % [row, n_rows])
			# The KIND on the line, because two different list kinds print through this same format and nothing said
			# which produced the value. A native claim measured on a custom board reads identically without it.
			print("  CHOICE list row %d (loc=%s) kind=%s card=%d" % [row, str(ui.list_open.get("loc", -1)), ("custom" if ui.list_open.has("custom_pick") else "native"), _row_card])
			_log_list_pick(ui, row, _row_card)
			_choices_seen.append("list:%d" % row)
			for _c in ui.f4073e0():
				ui.f407540(_c, 0)
			# Opt-in `list_close_capture` (scenario key, default off), the same wiring _pump_live uses: turn the
			# engine flag on and clear the field before the close, so a value read afterwards is this pick's and
			# never a leftover from an earlier one.
			var _cap: bool = bool(sc.get("list_close_capture", false))
			if _cap:
				ui.set("capture_list_close", true)
				ui.set("list_close_choice", -1)
			if row < 0:
				# No row clicked (forced close). The shipped forced-close branch (scenes/duel/normal_duel.gd,
				# mode 1 with a custom_pick) marks the pick dict ("no_click") = true and closes with 0;
				# finish_pile_pick then leaves idx at -1 and the effect resolves nothing. A scenario with
				# "no_click": false clears that: the close is a plain list_close(0), the pre-fix row-0 hand-over.
				var cp: Variant = ui.list_open.get("custom_pick", null)
				if cp is Dictionary and int(ui.list_open.get("mode", 0)) == 1 and bool(sc.get("no_click", true)):
					(cp as Dictionary)["no_click"] = true
				ui.list_close(0)
			elif int(ui.list_open.get("mode", 0)) == 1 and ui.has_method("f4073a0"):
				# Mode-1 window (duel_list_window.gd: tap sets answer = index, f4073a0(index), _close(answer)):
				# it marks nothing and closes with the clicked row as the answer.
				ui.f4073a0(row)
				ui.list_close(row)
			else:
				ui.f407540(row, 1)
				ui.list_close(1)
			for _f in 120:
				ui.frame()
				if ui.list_open.is_empty():
					break
			# La ventana se cierra con la animacion de la UI, que en el harness no existe: se cierra a mano
			# para que el callback de la eleccion corra (pagar el coste y seguir con el efecto).
			if not ui.list_open.is_empty() and ui.has_method("list_gone"):
				ui.list_gone()
			# `closed` IS A MEASUREMENT ONLY WHEN IT WAS CAPTURED, and this line reports which it is. With
			# `list_close_capture` on, the engine's list_close records the row it accepted (0xa16178) before the
			# closing call zeroes it, and that value is read here - the same capture _pump_live and expect_list_closed
			# use. The field was reset to -1 before the close above, and this pump never closes with -1, so a -1 here
			# means nothing was recorded. With the key off the line prints -1 marked NOT CAPTURED: it used to print
			# -1 unconditionally, and a lane built a card defect on that number once. Captured value: evidence.
			# -1: the absence of a capture, nothing more.
			var _closed_v: int = -1
			var _captured: bool = false
			if _cap:
				var _cv: Variant = ui.get("list_close_choice")
				if _cv != null and int(_cv) != -1:
					_closed_v = int(_cv)
					_captured = true
			_log_list_closed(_closed_v, _captured)
		_idle(ui, 600)
	_ans_used = ai
	_pick_used = li
	if not pump_done:
		if not ui.dialog_open.is_empty() or not ui.list_open.is_empty():
			_pump_gap(sc, "a dialog/list window is still open after choice_steps=%d" % int(sc.get("choice_steps", 10)))
	if ai < ans.size():
		_pump_gap(sc, "%d of %d declared answers were never used" % [ans.size() - ai, ans.size()], "decl_unused")
	# _list_row_used counts the rows _answer_open_picker consumed (a declare dialog or a list window answered
	# from inside an act kind, which does not go through this pump's own `li`). Without it a cell that DID
	# exercise its row was reported as never using it, which is the same false gap in the other direction.
	if li + _list_row_used < picks.size():
		_pump_gap(sc, "%d of %d declared list_picks were never used (no list window opened for them)" % [picks.size() - li - _list_row_used, picks.size()], "decl_unused")
	# `declare_picks` is NOT judged here: this pump may run before the declare dialog opens. Its verdict is taken
	# once per scenario in _run, after _scenario() has returned.


func _joey_standby_probe(duel, sc: Dictionary) -> void:
	if sc.has("joey_standby") and CustomDuelOps.is_joey(duel):
		# list of {"p": engine player, "expect_skip": bool}: run the Joey Standby handler (f5a8090) from its first state for that turn
		# player; phase 200 right away = skipped (it jumps over the upkeep scan and the 0x51 command), 1 = Standby runs.
		for pr in sc["joey_standby"]:
			var jp: int = int(pr["p"])
			duel.m.set_u8(JoeyMem.TURN, (duel.m.u8(JoeyMem.TURN) & ~1) | jp)
			duel.m.set_u16(0xa577fe, 0)
			var jb: bool = (duel.m.u32(JoeyMem.pl(jp) + 0x6d0) & 0x800004) != 0
			duel.f5a8090()
			var jph: int = duel.m.u16(0xa577fe) >> 8
			var jph1: int = jph
			var ja: bool = (duel.m.u32(JoeyMem.pl(jp) + 0x6d0) & 0x800004) != 0
			var jn := 0
			while ja and jn < 6:
				duel.f5a8090()
				jn += 1
				ja = (duel.m.u32(JoeyMem.pl(jp) + 0x6d0) & 0x800004) != 0
			print("  JOEY_STANDBY_PROBE flag consumed after %d more call(s): flag_now=%s phase=%d" % [jn, str(ja), duel.m.u16(0xa577fe) >> 8])
			print("  JOEY_STANDBY_PROBE engine_p=%d flag_before=%s phase_after=%d (200=skipped) flag_after=%s" % [jp, str(jb), jph, str(ja)])
			if pr.has("expect_skip"):
				_sc_checks += 1
				_asserted += 1
				_asserted_claim += 1
			if pr.has("expect_skip") and bool(pr["expect_skip"]) != (jph == 200):
				print("  !! JOEY_STANDBY_PROBE expected skip=", pr["expect_skip"], " got phase ", jph)
				failures += 1


## Judge an armed stall AFTER the answer pass. The prompt is a stall only if the kind that opened during
## resolution is STILL waiting once the declared answers and the pump have had their turn. Cleared stalls are
## printed so a reader can see the guard looked and found an answer, not that it never looked.
func _judge_stall(duel) -> void:
	if _stall_kind == "":
		return
	var kind: String = _stall_kind
	var still: bool = false
	if kind == "dialog":
		still = not duel.dialog_open.is_empty() and str(duel.dialog_open.get("literal", "")) == _stall_lit
	elif kind == "list":
		still = not duel.list_open.is_empty()
	else:
		still = duel.ui_pending.size() > 0
	_stall_kind = ""
	if not still:
		print("  stall cleared by the answer pass (was a ", kind, " prompt): nothing charged")
		return
	printerr("!! EFFECT STALLED: a prompt opened during resolution and the answer pass left it open (resolved=true is the return value, not completion) - declare act.drive + act.dlg_ans or act.answers/list_picks. %s" % _stall_note)
	guard_failures += 1
	# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
	_instrument_guards += 1
	if not (_sc_cur in _stalled_cells):
		_stalled_cells.append(_sc_cur)


## expect_list_closed: the value the list window HANDED BACK when it closed - `duel_base.gd` `list_close_choice`,
## taken from 0xa16178 between the answer call and the closing call that zeroes it. It is the close, not the row the
## cell asked for: a hit-area offset or a pick swap makes the two disagree, and the pick line prints both.
##
## Only measurable under `list_close_capture` (scenario key, default off): with the flag off the engine never writes
## the property, it still reads its -1 default, and that -1 is the ABSENCE OF A CAPTURE rather than a close value. A
## cell that declares the claim without the flag is charged and told which key is missing - a number compared against
## a property nobody wrote is not a measurement, and calling it one would be a green or a red that blames the card.
func _check_list_closed(duel, sc: Dictionary) -> void:
	if not sc.has("expect_list_closed"):
		return
	var _want: int = int(sc["expect_list_closed"])
	var _cap: bool = bool(sc.get("list_close_capture", false))
	var _closed: bool = false
	for _i in range(_prompt_log.size() - 1, -1, -1):
		var _e: Dictionary = _prompt_log[_i]
		if str(_e.get("k", "")) == "list" and _e.has("closed"):
			_closed = true
			break
	if not _closed:
		# No window closed in this cell, so nothing handed a value back and the instrument never made the measurement.
		# An instrument guard, which the run turns into UNMEASURED when nothing else failed - never a card finding.
		print("  !! LIST CLOSE NOT REACHED: expect_list_closed=%d is declared, but no list window closed in this cell, so nothing handed a value back to compare. Drive the window (act.answers / list_picks / a steps list_ans) or drop the claim." % _want)
		guard_failures += 1
		_instrument_guards += 1
		return
	if not _cap:
		print("  !! LIST CLOSE NOT CAPTURED: expect_list_closed=%d is declared without \"list_close_capture\": true, so the engine never wrote duel.list_close_choice and the comparison below reads its untouched -1 default. That -1 is the absence of a capture, not a close value: set the flag." % _want)
	# The Duel holds the property (duel_base.gd). A handler may pass the engine object instead (Joey), so read both and
	# take the first that answers; a tree without the property at all leaves the value at -1 and the print says why.
	var _got_v: Variant = null
	for _src in [duel, _cur]:
		if _src != null and _src.get("list_close_choice") != null:
			_got_v = _src.get("list_close_choice")
			break
	_check_num("list_close_choice", _want, int(_got_v) if _got_v != null else -1)


func _check_expect(duel, sc: Dictionary) -> void:
	if _cell_over:
		# A cell that blew its budget has no board to assert on. One named timeout beats a cascade of
		# expects read off a stalled engine, which would read as card failures.
		print("  SKIP EXPECT: the cell is over its time budget, so its board is a stalled engine and not the card's result. The CELL BUDGET line above is this cell's verdict.")
		return
	if not _pile_decl.is_empty() and _pile_i < _pile_decl.size():
		_pump_gap(sc, "%d of %d declared pile_picks were never used" % [_pile_decl.size() - _pile_i, _pile_decl.size()], "decl_unused")
	if duel.get("invoke_log") != null and not duel.invoke_log.is_empty():
		print("  INVOKE_LOG ", ",".join(duel.invoke_log.map(func(a): return "%x" % a)))
		duel.invoke_log = []
	var _ae_ans: int = _ans_used
	var _ae_pick: int = _pick_used
	_pump_choices(duel, sc)
	if _ans_used != _ae_ans or _pick_used != _ae_pick:
		_pump_at_end_total += 1
		if not _pump_at_end_cells.has(_sc_cur):
			_pump_at_end_cells.append(_sc_cur)
		print("  !! WINDOW ANSWERED AT CELL END in '%s': %d answer(s) and %d pick(s) were consumed by the end-of-cell pump, not by the act, so the act measured this cell's aftermath" % [_sc_cur, _ans_used - _ae_ans, _pick_used - _ae_pick])
	# Lo que las respuestas movieron: sin esto el "after:" impreso es el estado ANTES de contestar y no
	# se ve si la eleccion hizo algo.
	if not _choices_seen.is_empty():
		print("  after choices: ", _state(duel))
	# What the PUMP answered, on the result path: a later reader must not mistake "answered" for "answered
	# correctly", so the kind of prompt and the answer that was consumed sit next to the assertion.
	if not _live_seen.is_empty():
		print("  PUMP ANSWERS ", " | ".join(_live_seen))
		_live_seen = []
	_judge_stall(duel)
	_check_list_closed(duel, sc)
	var ex: Dictionary = _norm_expect(sc.get("expect", {}))
	for hck in ex.keys():
		if str(hck).find(".hand.count") >= 0:
			_handcount_warns += 1
			print("  HARNESS WARNING hand.count assertion '%s': the hand is 5 fillers off the front of the 40-card filler deck (2521/2522) plus the declared cards, so this is 5 + declared + the act's delta and not a fixed number. Assert the pile the card ends in (p0.grave.has:<id>, p0.banish.has:<id>), or p0.hand.has:<id> for an id the cell itself declared - never 2521 or 2522, which the opening draw puts in every hand before the act runs. Counted as handcount_warn in the trailer; not a failure." % str(hck))
		if str(hck).find(".events.") >= 0:
			_events_warns += 1
			print("  HARNESS WARNING events assertion '%s': this counts PRESENTATION events, not card behaviour - on a native flip the flipper's zone gets 1 change_position AND 1 flip, and the flip comes from the effect, not from the command, so the count can be TRUE and still not be the count the title is about. Pair it with a board read (pN.up.<zone>). Counted as events_warn in the trailer; not a failure." % str(hck))
		if str(hck).find(".deck.count") >= 0:
			_deckcount_warns += 1
			print("  HARNESS WARNING deck.count assertion '%s': the deck is 40 fillers minus the 5 drawn plus the declared cards, so this is 35 + declared + the act's delta and not a fixed number; any edit to _filler() rewrites it. Counted as deckcount_warn in the trailer; not a failure." % str(hck))
	if ex.is_empty():
		_joey_standby_probe(duel, sc)
		return
	_sc_checks += 1
	var _blk0: int = blocked_by_engine
	var bad := _eval_expect(duel, ex, true)
	failures += bad
	# ROUND 3, FIX 2: a key that came back BLOCKED-BY-ENGINE was never compared, so it is not an assertion. It used to
	# be counted (asserted += ex.size()), which made a cell whose only expect is a blocked reader read GREEN with
	# asserted=1 - the exact cell the header calls "never a pass".
	var _blk_n: int = blocked_by_engine - _blk0
	_asserted += ex.size() - _blk_n
	_asserted_claim += ex.size() - _blk_n
	if _blk_n > 0:
		print("  .. %d of %d expect key(s) BLOCKED-BY-ENGINE on this tree: not counted as assertions" % [_blk_n, ex.size()])
	if _blk_n > 0 and _blk_n < ex.size():
		# A PARTIAL block: some keys were compared and some were never read. The cell can read GREEN on the keys it did
		# compare while the blocked ones were never looked at, and the old code only failed the ALL-blocked case. Counted
		# as a guard, so it has to be declared with expect_guards and shows up as guards_absorbed in the trailer.
		guard_failures += 1
		# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
		_instrument_guards += 1
		if not _partial_blocked.has(name):
			_partial_blocked[name] = true
		print("  !! PARTLY BLOCKED: %d of %d expect key(s) were never compared on this tree; this cell's green covers only the other %d" % [_blk_n, ex.size(), ex.size() - _blk_n])
	if _blk_n > 0 and _blk_n == ex.size():
		# Every declared claim was unreadable: nothing was tested, so this cell has no verdict. Charged here, and the
		# NO-EXPECTATION guard is told (via _all_blocked_cell) that the cause is already named: one defect, one event.
		_all_blocked_cell = true
		print("  !! ALL EXPECTS BLOCKED-BY-ENGINE: every expect key could not be read on this tree, so the claim was never tested and this cell cannot read GREEN")
		failures += 1
	_joey_standby_probe(duel, sc)
	if _control:
		# Only flip expects that really hold: flipping one that already fails would come out true.
		var flipped := {}
		for key in ex:
			if _eval_expect(duel, {key: ex[key]}, false) == 0:
				flipped[key] = _flip(ex[key])
		if flipped.is_empty():
			return
		var caught := _eval_expect(duel, flipped, false)
		_controls += flipped.size()
		_control_caught += caught
		if caught != flipped.size():
			var holes := flipped.size() - caught
			_control_holes += holes
			failures += holes
			print("  !! CONTROL HOLE: %d flipped expect(s) were accepted, check is not trustworthy" % holes)
			guard_failures += 1
		else:
			print("  CONTROL ok: %d/%d flipped expects rejected" % [caught, flipped.size()])


## Shared boolean expectation (expect_can). Counts as an assertion; --control also checks the flipped value is rejected.
func _check_bool(label: String, want: Variant, got: bool) -> void:
	if want == null:
		return
	_cov_note_asserted(label)
	_sc_checks += 1
	_ran_keys[label] = true
	_asserted += 1
	_asserted_claim += 1
	if bool(want) != got:
		print("  !! expected %s == %s" % [label, want])
		failures += 1
		return
	if _control:
		_controls += 1
		if (not bool(want)) != got:
			_control_caught += 1
			print("  CONTROL ok: flipped %s rejected" % label)
		else:
			_control_holes += 1
			failures += 1
			print("  !! CONTROL HOLE: flipped %s accepted" % label)
			guard_failures += 1


## Numeric expectation (expect_baseline_atk). ROUND 4, F14: the validator (~403) declares this key a NUMBER, and both
## call sites passed it to _check_bool, which compares bool(want) != got - so any non-zero declaration was "true" against
## an ATK count and read RED on a healthy card, and 0 could only ever pass against ATK 0. Compared numerically here, and
## the failure line prints the declared number and the observed one.
func _check_num(label: String, want: Variant, got: int) -> void:
	if want == null:
		return
	_sc_checks += 1
	_asserted += 1
	_asserted_claim += 1
	var w: int = int(want)
	if w != got:
		print("  !! expected %s == %d, got %d" % [label, w, got])
		failures += 1
		return
	if _control:
		_controls += 1
		if w + 1 != got:
			_control_caught += 1
			print("  CONTROL ok: flipped %s rejected" % label)
		else:
			_control_holes += 1
			failures += 1
			print("  !! CONTROL HOLE: flipped %s accepted" % label)
			guard_failures += 1


## Returns the number of mismatching keys. loud=false suppresses per-key output (control runs).
func _eval_expect(duel, ex: Dictionary, loud: bool) -> int:
	var bad := 0
	for key in ex:
		if _is_blocked_key(str(key)):
			blocked_by_engine += 1
			_blocked_keys[str(key)] = true
			if loud:
				print("  ?? BLOCKED-BY-ENGINE %s == %s (%s; not a pass, not a card failure)" % [key, ex[key], ("capability %s is absent on this engine tree" % str(key).split(".")[1]) if _blocked_caps.has(str(key).split(".")[1]) else "this instrument has no reader for it"])
			continue
		_cov_note_asserted(str(key))
		var bnd := _bound(str(key))
		var qk: String = str(bnd.get("base", key))
		var got: Variant = _query(duel, qk)
		var want: Variant = ex[key]
		var ok_here: bool = (got != null and _bound_ok(got, str(bnd["op"]), int(bnd["n"]))) if not bnd.is_empty() else (got != null and _same(got, want))
		if not ok_here:
			bad += 1
			if loud:
				print("  !! expected%s %s == %s, got %s" % [" (CONTROL, must fail)" if _in_control else "", key, want, got])
		elif loud and not _in_control and _pre_expect.has(str(key)) and ((_bound_ok(_pre_expect[str(key)], str(bnd["op"]), int(bnd["n"])) if not bnd.is_empty() else _same(_pre_expect[str(key)], got))):
			# The claim holds AND it already held before the act: the act did not produce this value.
			_no_delta_keys.append(str(key))
		elif loud and not _in_control and _pre_step.has(str(key)) and not _same(_pre_step[str(key)], got):
			# GAP A: a step-level expect that MOVED. The act did produce this change, so a cell-level key that
			# coincides with the opening board is backed by a real measurement rather than by the setup.
			_step_moved += 1
	return bad


## BOUND KEYS: "<reader>>=N", ">N", "<=N", "<N" (for example "p0.dlgseen>=1"). Exact equality cannot say
## "the card asked at least once" without pinning a count the board decides, which is why six cells in the
## already-held row had no positive key at all. The declared value is ignored for a bound key; write true.
## Returns {} for an ordinary key, so every existing expect is untouched.
func _bound(key: String) -> Dictionary:
	for op in [">=", "<=", ">", "<"]:
		var at := key.find(op)
		if at > 0:
			var n := key.substr(at + op.length()).strip_edges()
			if n.is_valid_int():
				return {"base": key.substr(0, at), "op": op, "n": int(n)}
	return {}


## True when a numeric reading satisfies the bound. A non-numeric reading never satisfies one: a bound that
## silently passed on a null would be a green that tests nothing.
func _bound_ok(v: Variant, op: String, n: int) -> bool:
	if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
		return false
	var x := int(v)
	match op:
		">=": return x >= n
		">": return x > n
		"<=": return x <= n
		"<": return x < n
	return false


## "p0.spirit.0" -> true when its reader is one this instrument cannot implement on this tree.
func _is_blocked_key(k: String) -> bool:
	var parts := k.split(".")
	if parts.size() < 2 or not parts[0].begins_with("p"):
		return false
	if BLOCKED_READERS.has(parts[1]):
		return true
	# A reader whose engine capability is absent on this tree: blocked under the capability's name.
	if _caps.has(parts[1]) and not bool(_caps[parts[1]]):
		_blocked_caps[parts[1]] = int(_blocked_caps.get(parts[1], 0)) + 1
		return true
	return false


func _flip(v: Variant) -> Variant:
	if v is bool:
		return not v
	if v is int or v is float:
		return int(v) + 1
	return "__CONTROL_FALSE__:" + str(v)


## True when the ANSWER in this cell came from the fixture rather than from the card: a pick sequence, a pile row,
## or a net pick. Trap 14: such a cell can prove the client answers, sends and applies correctly; it cannot prove
## the card raises anything. The trailer names these cells so a later lane does not read them as card coverage.
func _is_synthetic_question(sc: Dictionary) -> bool:
	if sc.has("prompt_pick") or sc.has("prompt_picks") or sc.has("pile_picks"):
		return true
	var _a: Dictionary = sc.get("act", {}) if typeof(sc.get("act")) == TYPE_DICTIONARY else {}
	return _a.has("net_picks") or _a.has("net_answers")


## After a scenario returns: make sure its expects ran. Handlers that return early never called
## _check_expect, so run it once on the end state (labelled LATE). No asserts at all is reported, never a PASS.
func _finish_expect(sc: Dictionary, name: String) -> void:
	if ran == 0 or _cur == null:
		return
	# THE PICK GUARD. A declared pick is credited only when a REAL list prompt consumed it. The old check here read
	# _prompt_fired, which a plain Yes/No confirm also sets (cancel_confirms, Joey confirm_answers, prompt_cancel):
	# a cell declaring prompt_pick whose only prompt was a gate passed this check with its pick never exercised, and
	# read green for a choice nothing made. _list_prompt_fired is set only in the declare_mode=="list" branch of
	# each hook, which is the only place a pick can be consumed.
	# A pick is judged only when it NAMES an option: a non-empty prompt_pick label, or a prompt_picks sequence.
	# `prompt_pick: ""` + `prompt_pick_any` is the corpus idiom for "install the hook, I do not care which option"
	# (78 cells in the 1205 corpus), and an empty label with a gate is a Cancel/decline cell. Neither is a pick, and
	# judging them here would redden a working family for a key that only exists to install the hook.
	var _ppseq: Array = sc.get("prompt_picks", [])
	var _pp_label := str(sc.get("prompt_pick", ""))
	var _pp_decl: bool = (_pp_label != "" or not _ppseq.is_empty())
	if _pp_decl and not _list_prompt_fired:
		# Name the declaration the way the fixture wrote it: prompt_picks alone has no prompt_pick key to quote,
		# and reading sc["prompt_pick"] there would abort the handler instead of reporting the gap.
		var _what: String = ("prompt_pick '%s'" % _pp_label) if _pp_label != "" else ("prompt_picks (%d entries, and no prompt_pick to install the hook)" % _ppseq.size())
		if _prompt_fired:
			_pump_gap(sc, "%s was never consumed by a real picker window (a prompt opened, but not as a list or pile picker): the pick was not exercised, so nothing about the choice was measured" % _what, "decl_unused")
		else:
			_pump_gap(sc, "%s declared but the engine never opened a picker window, so the pick and the option checks were not exercised" % _what)
	# A DECLARED OPTION CHECK THAT NEVER RAN IS NOT A PASS (parent ruling 2026-12-06, after 2588/2619): the credit in
	# _count_prompt_option_assert lives inside the LIST branch of the picker hook, so a cell that declares one of these
	# keys and gets a Yes/No window (or no window) never evaluates it - it read GREEN with a coverage mismatch that named
	# nothing, and every negative cancel claim in the corpus would be declared and not evaluated. One gap per cell,
	# naming the keys that were declared and never credited.
	var _opt_decl_missing: Array = []
	for _ok in ["expect_prompt_options", "forbid_prompt_options", "expect_cancel_offered"]:
		if sc.has(_ok) and not _opt_keys_counted.has(_ok):
			_opt_decl_missing.append(_ok)
	if not _opt_decl_missing.is_empty():
		if _list_prompt_fired:
			_pump_gap(sc, "%s declared but the window that opened was not a list picker, so the option check was never evaluated (a declared claim that never runs is not a pass)" % ", ".join(_opt_decl_missing))
		else:
			_pump_gap(sc, "%s declared but no list picker window opened, so the option check was never evaluated (a declared claim that never runs is not a pass)" % ", ".join(_opt_decl_missing))
	# A DECLARED CLAIM THIS AUDIT DID NOT ENUMERATE: expect_text and expect_pass are read by their own branches and were
	# outside this comparison, so a cell whose branch never ran kept the claim unread and could be green on another key.
	var _unaudited_missing: Array = []
	for _uk in ["expect_text", "expect_pass"]:
		if sc.has(_uk) and not _ran_keys.has(_uk):
			_unaudited_missing.append(_uk)
	if not _unaudited_missing.is_empty():
		_pump_gap(sc, "%s declared but the branch that reads it never ran, so the claim was never evaluated (a declared claim that never runs is not a pass)" % ", ".join(_unaudited_missing))
	# Only when a picker DID open: with none open the pick gap above already says it, and two gaps for one defect
	# would be two failure events for the same missing window.
	if _list_prompt_fired and _ppseq.size() > _pick_seq_i:
		_pump_gap(sc, "%d of %d declared prompt_picks were never used (only %d list prompt(s) opened)" % [_ppseq.size() - _pick_seq_i, _ppseq.size(), _pick_seq_i], "decl_unused")
	if sc.has("confirm_answers") and _confirm_i == 0:
		_pump_gap(sc, "confirm_answers declared (%d entries) but no confirm prompt opened, so the declared gate answers were never used" % (sc["confirm_answers"] as Array).size(), "decl_unused")
	var has_ex: bool = not sc.get("expect", {}).is_empty()
	if has_ex and _sc_checks == 0 and not _sc_wrong_dialect:
		if _act_refused:
			# The scenario stopped before its act (BOARD NOT LOADED, UNKNOWN CARD, a refused act kind). The guard that
			# stopped it already failed the cell and named the cause. Evaluating the expect here would measure the empty
			# board the fixture failed to load, and adding ACT DID NOT ASSERT plus its guard on top counted one setup
			# failure as three events and two guards. Print it and stop: not measured is not a verdict.
			print("  !! ACT NEVER RAN: '%s' stopped at setup (the guard above names the cause); its expect is NOT evaluated - measuring the setup board is not a verdict, and the guard already failed the cell once." % name)
			return
		_late_checks += 1
		_cell_late += 1
		print("  LATE expect check (handler returned without asserting): ", name)
		# THE ACT DID NOT ASSERT. A cell whose act never reached its own _check_expect is checking the SETUP board,
		# whatever its kind is - the unknown-kind rule only catches exotic kinds, and "activate" is the generic path
		# every common cell takes. ROUND 4, F15: this block used to print "this fails the cell by name, in every mode"
		# four lines above a print saying the opposite ("debt, not a red"). What the code does, in one statement: the
		# route raises ONE guard, and an undeclared guard is a failure - so the cell is RED unless the fixture declares
		# expect_guards; the late check below then re-reads the claim so a mismatch is visible as its own event too.
		print("  !! ACT DID NOT ASSERT: '%s' declared an act and an expect, but the act never reached its own check - one guard is raised (an undeclared guard is a failure), and the expects below are a setup check, not a verdict." % name)
		print("  !! LATE ROUTE: the claim is re-read below against the final board; the route itself costs one guard, never a second failure event: ", name)
		guard_failures += 1
		# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
		_instrument_guards += 1
		var eng = _cur.engine if _cur is JoeyPresentationAdapter else _cur
		_check_expect(eng, sc)
	elif not has_ex and _sc_checks == 0:
		# A cell this sweep cannot judge must not also be reported as asserting nothing: unasserted= is debt for a
		# cell that RAN and had nothing to check, not for a cell that never had a board to measure.
		if _sc_wrong_dialect:
			print("  NOT JUDGEABLE: '%s' declares no expect, and this sweep cannot judge it; not counted in unasserted=" % name)
			return
		if _cell_record_reason != "":
			# A record-only cell's silence is declared, not debt: the fixture says it records and the pre-flight counts
			# it. No UNASSERTED guard, no unasserted list - the RECORD bucket carries it.
			print("  RECORD: '%s' declares no claim and is record-only (%s) - recorded, not asserted, not a pass" % [name, _cell_record_reason])
			return
		_unasserted.append(name)
		print("  !! UNASSERTED: scenario '%s' executed but has no expect; direct handler output is not a PASS" % name)
		if _act_refused:
			return
		# Debt, in its own bucket: reported as unasserted and counted as a guard. The UNDECLARED GUARD rule in _run
		# then turns that guard into a failure unless the fixture declares expect_guards, so an undeclared UNASSERTED
		# cell IS red in both modes today (scope2: the old comment here said "must never land in failed"; the guard
		# rule overrules that, and the comment was lying about the verdict).
		_unasserted_guards += 1
		guard_failures += 1


## Engine-flow mode: let the real turn state machine run (CPU attacks, trap windows) and log what happens.
## flow: {turn, phase, frames, answer}. Logs phase/LP changes and every ui_pending prompt.
func _flow(duel: Duel, flow: Dictionary) -> void:
	if flow.has("turn"):
		duel.m.set_u16(0xa133f0, int(flow["turn"]))
	if flow.has("auto_answer"):
		duel.auto_answer = int(flow["auto_answer"])
	var last := ""
	var prompts := 0
	var clicks := 0
	var logged_tops := false
	for i in int(flow.get("frames", 20000)):
		if flow.get("log_decks", false) and not logged_tops and duel.m.u32(0xa114c0) != 0:
			logged_tops = true
			for pp in 2:
				var top := []
				for k in mini(6, CustomDuelOps.pile_count(duel, pp, 13)):
					top.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pp, 13, k)))
				print("  attack declared, deck top (P%d): %s" % [pp, top])
		duel.set_frame_input(0, 0, {}, -1)
		for sa in flow.get("script", []):
			if int(sa.get("f", -1)) == i:
				print("  [script f%d] %s" % [i, str(sa)])
				if sa.has("click"):
					var hv: Dictionary = (sa["click"] as Dictionary).duplicate()
					hv["p"] = int(hv["p"]); hv["loc"] = int(hv["loc"]); hv["i"] = int(hv["i"])
					hv["card"] = duel.f5419b0(hv["p"], hv["loc"], hv["i"])
					duel.set_frame_input(0x200, 0, hv, -1)
				if sa.has("key"):
					duel.set_frame_input(int(sa["key"]), 0, sa.get("hover", {}), -1)
				if sa.has("answer"):
					duel.ui_answer(int(sa["answer"]))
		duel.ui_phase_hover = -1 if duel.ui_phase_hover < 0 or not flow.has("click_phase") else duel.ui_phase_hover
		if flow.has("click_phase") and i % 50 == 25 and clicks < int(flow.get("max_clicks", 6)):
			duel.ui_phase_hover = int(flow["click_phase"])
			duel.ui_mouse_click = true
			clicks += 1
		var busy := duel.frame()
		if not duel.ui_pending.is_empty():
			prompts += 1
			print("  frame %d ui_pending: %s" % [i, duel.ui_pending])
			if flow.has("answer"):
				duel.ui_answer(int(flow["answer"]))
			if prompts > 30:
				break
		if flow.has("dlg_ans") and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
			print("  frame %d dialog: %s -> answer %d" % [i, str(duel.dialog_open).substr(0, 160), int(flow["dlg_ans"])])
			_answer(duel, int(flow["dlg_ans"]))
		var st := _state(duel) + " sb=%x atk=%x dlg=%s run=%s" % [duel.m.u8(0xa133f4), duel.m.u32(0xa114c0), str(duel.dialog_open), str(duel.is_running())]
		if st != last:
			print("  f%d %s" % [i, st])
			last = st
		if not busy and duel.ui_pending.is_empty() and not flow.has("click_phase"):
			print("  idle at frame ", i)
			break
	print("flow end: ", _state(duel))
	if flow.has("dump_events") and duel is JoeyPresentationAdapter:
		var f := FileAccess.open(str(flow["dump_events"]), FileAccess.WRITE)
		for e in (duel as JoeyPresentationAdapter).events:
			f.store_line(JSON.stringify(e))
		f.close()


func _gy_ids(eng, p: int) -> Array:
	var r := []
	for i in CustomDuelOps.pile_count(eng, p, 14):
		r.append(CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, p, 14, i)))
	return r


## Loopback transport for two Joey engines in one process (net protocol test).
class LoopT extends RefCounted:
	var is_host := false
	var inbox: Array = []
	var peer: LoopT
	var tag := ""
	var log: Array = []
	var frame_no := 0
	func send(packet: PackedByteArray) -> bool:
		var op := packet.decode_u16(0) if packet.size() >= 2 else 0
		log.append("f%d %s send op=0x%x size=%d" % [frame_no, tag, op, packet.size()])
		peer.inbox.append(packet)
		return true
	func receive() -> PackedByteArray:
		if inbox.is_empty():
			return PackedByteArray()
		var pk: PackedByteArray = inbox.pop_front()
		log.append("f%d %s recv op=0x%x size=%d" % [frame_no, tag, pk.decode_u16(0) if pk.size() >= 2 else 0, pk.size()])
		return pk
	func players() -> int:
		return 2
	func active() -> bool:
		return true
	func close() -> void:
		pass


func _dna_net_state(tag: String, v: JoeyPresentationAdapter) -> String:
	var m = v.engine.m
	return "%s req=%08x a58260=%08x a57822=%d a558b4=%d TURN=%02x MODE=%02x dlg=%s" % [tag, m.u32(0xa57810), m.u32(0xa58260), m.u16(0xa57822), m.u16(0xa558b4), m.u8(JoeyMem.TURN), m.u8(JoeyMem.MODE), str(v.dialog_open).substr(0, 60)]


## Two Joey engines linked by LoopT. Forces the DNA Surgery type request (kind 9) on both machines in lockstep
## and answers the picker on the owner. Scenario keys: owner (native player 0/1, default 0), order
## ("owner_first" | "other_first" | "same"), gap (frame pairs between the two f5bcfa0 calls, default 0),
## answer (type index sent from the picker, default 5), settle (frames to run, default 600).
func _dna_net(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "dna_net")))
	var va := JoeyPresentationAdapter.create_native(data)
	var vb := JoeyPresentationAdapter.create_native(data)
	if va == null or vb == null:
		printerr("create_native failed (check --data)")
		failures += 1
		return
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A(host)"
	tb.tag = "B(guest)"
	ta.peer = tb
	tb.peer = ta
	var decks: Array[Dictionary] = []
	for _p in 2:
		var main := _filler()
		main.append(1145)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	va.start_network(decks, 0, 1234, ta)
	vb.start_network(decks, 0, 1234, tb)
	for i in int(sc.get("boot", 3000)):
		ta.frame_no = i
		tb.frame_no = i
		va.frame()
		vb.frame()
	print("  after boot: ", _dna_net_state("A", va))
	print("  after boot: ", _dna_net_state("B", vb))
	print("  local_native A=", va.local_native_player, " B=", vb.local_native_player)
	var owner_native := int(sc.get("owner", 0))
	var owner_view: JoeyPresentationAdapter = va if va.local_native_player == owner_native else vb
	var other_view: JoeyPresentationAdapter = vb if owner_view == va else va
	var order := str(sc.get("order", "owner_first"))
	var first_view: JoeyPresentationAdapter = other_view if order == "other_first" else owner_view
	var second_view: JoeyPresentationAdapter = owner_view if order == "other_first" else other_view
	var gap := int(sc.get("gap", 0))
	var settle := int(sc.get("settle", 600))
	var answer := int(sc.get("answer", 5))
	var answered := false
	var closing_at := -1
	var started_second := false
	first_view.engine.f5bcfa0(owner_native, 0x479)
	if order == "same":
		second_view.engine.f5bcfa0(owner_native, 0x479)
		started_second = true
	for i in settle:
		ta.frame_no = i
		tb.frame_no = i
		if not started_second and i >= gap:
			second_view.engine.f5bcfa0(owner_native, 0x479)
			started_second = true
			print("  f%d second machine request issued" % i)
		va.frame()
		vb.frame()
		if answered and closing_at >= 0 and i >= closing_at + 5 and owner_view.dialog_open is Dictionary and bool(owner_view.dialog_open.get("closing", false)):
			owner_view.dialog_gone()
			closing_at = -1
			print("  f%d window gone (dialog_gone)" % i)
		if not answered and owner_view.dialog_open is Dictionary and not owner_view.dialog_open.is_empty():
			print("  f%d owner dialog open: %s" % [i, str(owner_view.dialog_open).substr(0, 100)])
			print("    ", _dna_net_state("owner", owner_view))
			owner_view.dialog_close(answer)
			closing_at = i
			answered = true
			print("  f%d answered %d on owner" % [i, answer])
		if i % 50 == 0 or i < 5:
			print("  f%d " % i, _dna_net_state("A", va), " | ", _dna_net_state("B", vb))
	print("  packets:")
	for l in ta.log + tb.log:
		print("   ", l)
	var oe = owner_view.engine
	var ne = other_view.engine
	print("  END owner: ", _dna_net_state("owner", owner_view))
	print("  END other: ", _dna_net_state("other", other_view))
	var ok: bool = answered and (ne.m.u16(0xa57822) & 0xff) == answer and (ne.m.u32(0xa57810) & 2) == 0 and (oe.m.u32(0xa57810) & 2) == 0
	print("  CHECK answered=", answered, " other.a57822=", ne.m.u16(0xa57822), " other.req_pending=", (ne.m.u32(0xa57810) & 2) != 0, " owner.req_pending=", (oe.m.u32(0xa57810) & 2) != 0, " => ", "PASS" if ok else "FAIL")
	if not ok:
		failures += 1


## Two Joey engines linked by LoopT. The owner Sets Metal Reflect Slime (2606) face-down through the
## shared ops (which replicate), then activates it through the real custom resolve; the guest must
## converge to the same trap-monster state via the net_rep packets. Scenario keys: owner (native
## player, default 0), boot (frames), settle (frames).
func _net_mrs(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "net_mrs")))
	var va := JoeyPresentationAdapter.create_native(data)
	var vb := JoeyPresentationAdapter.create_native(data)
	if va == null or vb == null:
		printerr("create_native failed (check --data)")
		failures += 1
		return
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A(host)"
	tb.tag = "B(guest)"
	ta.peer = tb
	tb.peer = ta
	var decks: Array[Dictionary] = []
	for _p in 2:
		var main := _filler()
		main.append(2606)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	va.start_network(decks, 0, 1234, ta)
	vb.start_network(decks, 0, 1234, tb)
	for i in int(sc.get("boot", 3000)):
		ta.frame_no = i
		tb.frame_no = i
		va.frame()
		vb.frame()
	print("  after boot: ", _dna_net_state("A", va))
	print("  after boot: ", _dna_net_state("B", vb))
	var owner_native := int(sc.get("owner", 0))
	var owner_view: JoeyPresentationAdapter = va if va.local_native_player == owner_native else vb
	var other_view: JoeyPresentationAdapter = vb if owner_view == va else va
	var oe = owner_view.engine
	var ne = other_view.engine
	# Owner-only setup; the net packets must bring the guest to the same state.
	var di: int = CustomDuelOps.find_pile_index_by_id(oe, owner_native, 13, 2606)
	if di < 0:
		print("  setup: 2606 not in owner's deck")
		failures += 1
		return
	CustomDuelOps.move_pile_card(oe, owner_native, 13, di, owner_native, 11)
	var hi: int = CustomDuelOps.find_pile_index_by_id(oe, owner_native, 11, 2606)
	var set_z: int = CustomDuelOps.set_st_from_pile(oe, owner_native, 11, hi, owner_native, false)
	print("  owner set MRS -> st zone %d" % set_z)
	for i in 200:
		ta.frame_no = 3000 + i
		tb.frame_no = 3000 + i
		va.frame()
		vb.frame()
	print("  after set owner: ", _state(oe))
	print("  after set other: ", _state(ne))
	var oz := -1
	for zz in range(5, 10):
		if CustomDuelOps.zone_id(oe, owner_native, zz) == 2606:
			oz = zz
			break
	var can: bool = CustomCardEffects.can_activate(oe, owner_native, 2606, 5, oz, {})
	print("  owner can_activate=%s (st zone %d)" % [str(can), oz])
	var resolved: bool = false
	if can:
		resolved = CustomCardEffects.resolve_chain_link(oe, owner_native, 2606, 5, oz, {})
	print("  owner resolved=%s" % str(resolved))
	for i in int(sc.get("settle", 800)):
		ta.frame_no = 3200 + i
		tb.frame_no = 3200 + i
		va.frame()
		vb.frame()
	var mz_o := -1
	var mz_n := -1
	for zz2 in 5:
		if CustomDuelOps.zone_id(oe, owner_native, zz2) == 2606:
			mz_o = zz2
		if CustomDuelOps.zone_id(ne, owner_native, zz2) == 2606:
			mz_n = zz2
	print("  END owner: ", _state(oe))
	print("  END other: ", _state(ne))
	var ok2: bool = resolved and mz_o >= 0 and mz_o == mz_n
	if mz_o >= 0 and mz_n >= 0:
		var same_stats: bool = CustomDuelOps.eff_atk(oe, owner_native, mz_o) == CustomDuelOps.eff_atk(ne, owner_native, mz_n) \
			and CustomDuelOps.eff_def(oe, owner_native, mz_o) == CustomDuelOps.eff_def(ne, owner_native, mz_n) \
			and CustomCardEffects.can_attack(oe, owner_native, mz_o) == CustomCardEffects.can_attack(ne, owner_native, mz_n)
		print("  CHECK zone owner=%d other=%d atk=%d/%d def=%d/%d can_atk=%s/%s stats_match=%s" % [mz_o, mz_n, CustomDuelOps.eff_atk(oe, owner_native, mz_o), CustomDuelOps.eff_atk(ne, owner_native, mz_n), CustomDuelOps.eff_def(oe, owner_native, mz_o), CustomDuelOps.eff_def(ne, owner_native, mz_n), str(CustomCardEffects.can_attack(oe, owner_native, mz_o)), str(CustomCardEffects.can_attack(ne, owner_native, mz_n)), str(same_stats)])
		ok2 = ok2 and same_stats
	print("  => ", "PASS" if ok2 else "FAIL")
	if not ok2:
		failures += 1


## Two Joey engines linked by LoopT. Owner (native player) holds a set Dragon's Bead (2780) plus hand cards; a fake chain link
## (entry 0, same bytes on both machines) stands for the opponent's targeting card. Both machines resolve the Bead link as the
## engine does; then the suppress bit (+4 & 4) of the chain entry is read on each machine. `replicate: false` = baseline control.
func _net_negate(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "net_negate")))
	var va := JoeyPresentationAdapter.create_native(data)
	var vb := JoeyPresentationAdapter.create_native(data)
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A(host)"
	tb.tag = "B(guest)"
	ta.peer = tb
	tb.peer = ta
	var decks: Array[Dictionary] = []
	for _p in 2:
		var main := _filler()
		main.append(2780)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	va.start_network(decks, 0, 1234, ta)
	vb.start_network(decks, 0, 1234, tb)
	for i in int(sc.get("boot", 3000)):
		ta.frame_no = i
		tb.frame_no = i
		va.frame()
		vb.frame()
	var on := int(sc.get("owner", 0))
	var ov: JoeyPresentationAdapter = va if va.local_native_player == on else vb
	var nv: JoeyPresentationAdapter = vb if ov == va else va
	var oe = ov.engine
	var ne = nv.engine
	var di: int = CustomDuelOps.find_pile_index_by_id(oe, on, 13, 2780)
	CustomDuelOps.move_pile_card(oe, on, 13, di, on, 11)
	var hi: int = CustomDuelOps.find_pile_index_by_id(oe, on, 11, 2780)
	var set_z: int = CustomDuelOps.set_st_from_pile(oe, on, 11, hi, on, false)
	for k in 2:
		CustomDuelOps.move_pile_card(oe, on, 13, 0, on, 11)
	for i in 200:
		ta.frame_no = 3000 + i
		tb.frame_no = 3000 + i
		va.frame()
		vb.frame()
	print("  setup owner: ", _state(oe))
	print("  setup other: ", _state(ne))
	var hook := func(kind: String, _text: String, _extra: Dictionary) -> Dictionary:
		return {"yes": true, "val": 0}
	CustomDuelOps.net_test_hook = hook
	var results := []
	# Set when a declared chain_p could not be honoured; it must fail the CELL, not only add to failures (measured
	# 2026-12-07: the net_negate path prints its own PASS from the suppress bits and ignored the failure count).
	var _cp_bad: bool = false
	var who: Array = [oe, ne] if str(sc.get("who", "both")) == "both" else ([oe] if str(sc.get("who")) == "owner" else [ne])
	for eng in who:
		# Fake chain link 0 of the opponent: ref with zone field 31 (> 10, so nothing is destroyed), same bytes on both machines.
		var base: int = 0xa55b40
		eng.m.set_u16(base + 2, (31 << 1) | (1 - on))
		eng.m.set_u16(base + 4, 0)
		var oz := -1
		for zz in range(5, 10):
			if CustomDuelOps.zone_id(oe, on, zz) == 2780:
				oz = zz
		# CHAIN_P is a scenario field. Default 1 - on so every existing cell behaves identically; a declared value the
		# builder cannot honour is a loud failure, because a defaulted chain_p measures the other player's turn and
		# reads as a green (parent ruling 2026-12-07).
		var _cp_raw: Variant = sc.get("chain_p", null)
		var _cp: int = 1 - on
		if _cp_raw != null:
			if typeof(_cp_raw) == TYPE_INT or typeof(_cp_raw) == TYPE_FLOAT:
				_cp = int(_cp_raw)
				if _cp < 0 or _cp > 1:
					printerr("!! CHAIN_P: chain_p=%d is not a player index (0 or 1); nothing was defaulted" % _cp)
					failures += 1
					_cp_bad = true
			else:
				printerr("!! CHAIN_P: chain_p is %s, must be 0 or 1; nothing was defaulted" % type_string(typeof(_cp_raw)))
				failures += 1
				_cp_bad = true
		var ctx := {"event": "chain_negate", "target_link": 0, "chain_p": _cp, "other": 1}
		var r: bool = CustomCardEffects.resolve_chain_link(eng, on, 2780, 5, oz, ctx)
		results.append(r)
	for i in int(sc.get("settle", 800)):
		ta.frame_no = 3200 + i
		tb.frame_no = 3200 + i
		va.frame()
		vb.frame()
	CustomDuelOps.net_test_hook = Callable()
	var bo: int = oe.m.u16(0xa55b40 + 4) & 4
	var bn: int = ne.m.u16(0xa55b40 + 4) & 4
	print("  END owner: ", _state(oe))
	print("  END other: ", _state(ne))
	print("  CHECK suppress bit owner=%d other=%d resolved=%s" % [bo, bn, str(results)])
	print("  packets A: ", str(ta.log.size()), " B: ", str(tb.log.size()))
	# A declared chain_p the builder could not honour fails the cell here too: the failure count alone did not move
	# this path's verdict (measured 2026-12-07 - the cell still printed PASS with the refusal in the log).
	var ok: bool = bo != 0 and bn != 0 and not _cp_bad
	print("  => ", "PASS" if ok else "FAIL")
	# ROUND 4, F17: same shape as F16 - a hand-rolled comparison with a default of true, registering no assertion.
	# An own-check rig's verdict is its PASS/FAIL line, but the declared claim still has to be counted as one.
	_check_bool("expect_pass", sc.get("expect_pass", null), ok)


class StubNet extends RefCounted:
	var inbox: Array = []
	func active() -> bool:
		return true
	func send(_p: PackedByteArray) -> bool:
		return true
	func receive() -> PackedByteArray:
		if inbox.is_empty():
			return PackedByteArray()
		return inbox.pop_front()


## Core online: the turn player's machine re-sends the chain list with 0xf061/0xf062 (duel_port_f.gd state 7). The receiver
## flips only the owner bit (+2); the target bytes (+6 player, +7 zone, +8) stay in the sender's perspective. Here machine B
## (the non-turn player, holding The Dragon's Bead 2780 + a Dragon) receives a link from the rival that targets B's Dragon.
## `fix_target_flip` = control: flip +6 the way 0xf054 does, to show can_activate would be true with a correct perspective.
func _core_link(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "core_link")))
	var duel: Duel = Duel.create(data, _arg("game", "yugi"))
	_check_game_image(duel, _arg("game", "yugi"))
	var decks: Array[Dictionary] = []
	for p in 2:
		var mainc := _filler()
		for hid in _ids(sc.get("hand", [])):
			mainc.append(hid)
		decks.append({"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	var card := _id(sc.get("card", 2780))
	var dragon := _id(sc.get("dragon", "Black Dragon's Chick"))
	var field := [[{"card": dragon, "zone": 1, "c": 0}, {"card": card, "zone": 5, "c": 0}], [{"card": _id(sc.get("trap", 2521)), "zone": 5, "c": 0}]]
	duel.start_normal(decks, 0, 1234)
	duel.apply_scenario({"hands": [_ids(sc.get("hand", [])), []], "field": field, "grave": [[], []], "lp": []})
	_idle(duel, 4000)
	print("  state: ", _state(duel))
	var trap_idx: int = CustomDuelOps.zone_idx(duel, 1, 5)
	# Entry as the sender (rival) holds it: owner bit 0 (its own p0), zone 5 in +2 bits 4-9, target = player 1 (B), zone 0.
	var entry := PackedByteArray()
	entry.resize(0x14)
	entry.encode_u16(0, trap_idx)
	entry.encode_u16(2, (5 << 4))
	entry.encode_u16(4, 1 << 13)
	entry.encode_u8(6, 1)
	entry.encode_u8(7, 1)
	var pk := PackedByteArray()
	pk.resize(2 + 2 + 0x14)
	pk.encode_u16(0, 0xf062)
	pk.encode_u16(2, 0)
	for i in 0x14:
		pk[4 + i] = entry[i]
	var net := StubNet.new()
	net.inbox.append(pk)
	duel.net = net
	duel.f53eda0()
	var got := 0xa15a48
	print("  received entry: owner_bit=%d +6=%d +7=%d (sender perspective target was p=1; B's own Dragon is p=0)" % [duel.m.u16(got + 2) & 1, duel.m.u8(got + 6), duel.m.u8(got + 7)])
	var dst := 0xa15e80
	duel.m.copy(dst, got, 0x14)
	if bool(sc.get("fix_target_flip", false)):
		duel.m.set_u8(dst + 6, 1 - duel.m.u8(dst + 6))
	duel.m.set_u16(0xa15fc0, 1)
	var ctx: Dictionary = CustomCardEffects.build_core_ctx(duel, dst, dst, 0)
	print("  ctx event=%s is_trap=%s target_p=%s target_z=%s" % [str(ctx.get("event")), str(ctx.get("is_trap")), str(ctx.get("target_p")), str(ctx.get("target_z"))])
	var can: bool = CustomCardEffects.can_activate(duel, 0, card, CustomDuelOps.LOC_FIELD_ST, 5, ctx)
	print("  can_activate(%d)=%s" % [card, str(can)])
	# ROUND 4, F16: this was hand-rolled (bool(sc.get("expect_can", true)), then failures += 1), so a passing check
	# registered neither _asserted nor _sc_checks (the cell then fell into LATE as a guard, or read UNASSERTED), and a
	# fixture that never wrote the key was asserting can_activate == true. Routed through _check_bool like every other
	# can_* site, with no default: an undeclared key asserts nothing.
	_check_bool("can_activate", sc.get("expect_can", null), can)


## Core online, response path: the non-turn machine sends its response link to the turn machine (0xf072, f53b960 net branch). The
## owner bit in `code` is flipped by the sender, `extra` (+6 target player/zone, +8) is not. Here the turn machine A (P0, holds a
## Dragon at zone 1) receives a Trap from the rival that targets that Dragon; the sender wrote target = (its p1, zone 1).
## Expected stored entry on A: +6 = 0 (A's own side).
func _core_resp(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "core_resp")))
	var duel: Duel = Duel.create(data, _arg("game", "yugi"))
	_check_game_image(duel, _arg("game", "yugi"))
	var decks: Array[Dictionary] = []
	for p in 2:
		decks.append({"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	var dragon := _id("Black Dragon's Chick")
	var field := [[{"card": dragon, "zone": 1, "c": 0}, {"card": 2780, "zone": 5, "c": 0}], [{"card": 2521, "zone": 5, "c": 0}]]
	duel.start_normal(decks, 0, 1234)
	duel.apply_scenario({"hands": [[], []], "field": field, "grave": [[], []], "lp": []})
	_idle(duel, 4000)
	var trap_idx: int = CustomDuelOps.zone_idx(duel, 1, 5)
	var pk := PackedByteArray()
	pk.resize(12)
	pk.encode_u16(0, 0xf072)
	pk.encode_u16(2, 1)
	# code as received: low = card index; high word = zone 5 in bits 16-20 (owner bit 31 already flipped to the receiver's view = 1)
	var code: int = trap_idx | (5 << 16) | (1 << 31)
	pk.encode_u16(4, code & 0xffff)
	pk.encode_u16(6, (code >> 16) & 0xffff)
	pk.encode_u16(8, 1 | (1 << 8))
	pk.encode_u16(10, 0)
	var net := StubNet.new()
	net.inbox.append(pk)
	duel.net = net
	duel.m.set_u16(0xa15fc0, 0)
	duel.f53eda0()
	var e := 0xa15e80
	print("  stored on turn machine: count=%d owner=%d +6=%d +7=%d" % [duel.m.u16(0xa15fc0), duel.m.u16(e + 2) & 1, duel.m.u8(e + 6), duel.m.u8(e + 7)])
	var ok: bool = duel.m.u16(0xa15fc0) == 1 and duel.m.u8(e + 6) == 0 and duel.m.u8(e + 7) == 1
	print("  => ", "PASS" if ok else "FAIL")
	if not ok:
		failures += 1


## Closes an open selection list like the list window does: for a mode-1 (pick one) list the window first stores
## the chosen entry with f4073a0(index) (0xa11622), then closes. `list_pick` (index) opts in to that; without it
## the old behaviour (only list_close(list_ans)) is kept, so earlier scenarios do not change.
## Pump a CUSTOM prompt while a native resolution is still running. Without this the engine parks on an
## optional_text (dialog with custom_yes) or a choose_pile_then pile pick (list window) raised INSIDE the
## native handler: the frames run out with the question still open, the declared answers are never consumed,
## and the effect never applies. That is the whole class of cards whose custom effect asks a question in the
## middle of a native resolution (Wedju Temple 2680, Skyscraper 2 2646, ...).
func _pump_live(duel, stp: Dictionary, sc: Dictionary, cnt: Dictionary) -> void:
	# A question asked while the engine was busy (ask_optional's busy branch) is queued in
	# state["optional_prompts"] and only opens when a screen closes its dialog or list:
	# duel_base.dialog_gone() / list_gone() call _drain_optional_prompts(). The battle path never closes a
	# dialog, so an optional effect that fires inside a battle hook stayed parked forever and the cell read
	# as a card failure. Drain here, exactly as a real screen does once nothing is open, and only while the
	# queue actually has entries (each drain pops one, so this cannot spin).
	if duel.dialog_open.is_empty() and duel.list_open.is_empty() and duel.has_method("_drain_optional_prompts"):
		var _opq: Array = CustomDuelOps.state(duel).get("optional_prompts", [])
		if not _opq.is_empty():
			print("  PUMP drain optional_prompts (%d queued)" % _opq.size())
			duel._drain_optional_prompts()
	# BLOCK_SCREEN: the same hold as the answer pass, at the route that answers a prompt raised INSIDE a native
	# resolution. A hold only in _pump_choices missed every cell whose window is answered here: measured on 3155,
	# the answer pass reported "no window was ever open" while this route had already answered the list.
	if _block_decl and not _block_held and (not duel.dialog_open.is_empty() or not duel.list_open.is_empty()):
		if not _hold_screen(duel, sc, not duel.dialog_open.is_empty()):
			return
	var ans: Array = stp.get("answers", sc.get("answers", []))
	var picks: Array = stp.get("list_picks", sc.get("list_picks", []))
	if not duel.dialog_open.is_empty() and duel.dialog_open.has("declare_holder"):
		# The scene's declare picker (normal_duel._show_declare_picker) works exactly like this: the engine
		# holds a Yes/No dialog with declare_holder + declare_options, the picker puts the chosen value in
		# holder[0] and answers YES. Reproduce that here instead of guessing at Yes/No cycling - this is the
		# player's real choice, not the default one.
		var opts: Array = duel.dialog_open.get("declare_options", [])
		# WAS THE ROW DECLARED? Ask BEFORE popping. The credit below used to be tested after the pops, so a cell
		# that declared exactly one row (the normal case) found both arrays empty and credited nothing: credited_dlg=0
		# on a window the cell itself had answered, which _resolve_accusations then read as "the engine chose" and
		# _check_expect read as UNCONSUMED DECLARATION. Measured 2026-12-09 on 2737 with declare_picks [0]:
		# PUMP ANSWERS declare=row0->0, p0.lp 7300 and p1.atk.0 1600 both tracking the row, and still accused.
		var had_row: bool = not picks.is_empty() or not ans.is_empty()
		var drow: int = 0
		if not picks.is_empty():
			drow = int(picks.pop_front())
		elif not ans.is_empty():
			drow = int(ans.pop_front())
		# Credit a declared row the way the answer pass does: this route consumes the declaration too, and without
		# the credit _resolve_accusations accuses the engine for a window the cell had already answered.
		if had_row:
			_credit_declared("declare_picks", _window_sig(duel, "dlg"))
		# declare_options are the option LABELS ("Dragon", "Zombie", ...) and the picker's buttons carry the
		# id: for a type/name declare that is row+1 (RACE_IDS starts at 1, Dragon=1). int("Zombie") is 0, which
		# is why a naive int() here declares nothing.
		# Measured on field_2760: the engine reads declared_race = holder[0] + 1, so holder[0] is the 0-based ROW.
		# (value 1 declared race 2, value 2 declared race 3 - one off, caught by the fixture, not by a guess.)
		var dval: int = drow
		var holder: Array = duel.dialog_open["declare_holder"]
		holder[0] = dval
		print("  LIVE_CHOICE declare picker: row %d -> value %d (options %s)" % [drow, dval, str(opts).substr(0, 60)])
		_live_seen.append("declare=row%d->%d" % [drow, dval])
		_answer(duel, 1)
		return
	if not duel.dialog_open.is_empty() and (duel.dialog_open.has("custom_yes") or duel.dialog_open.has("custom_done")):
		var ai: int = int(cnt.get("ai", 0))
		# A DIALOG-shaped choice (declare a Type, choose a banished card (1/3)) cycles with Yes = this one,
		# No = next. A fixture that declares list_picks [n] means "the player picked row n", so the pump walks
		# to row n with n No answers and then answers Yes - the same result a real click on that row gives.
		if ans.is_empty() and not picks.is_empty():
			var want_row: int = int(picks[0])
			var dstep: int = int(cnt.get("dstep", 0))
			if dstep < want_row:
				cnt["dstep"] = dstep + 1
				print("  LIVE_CHOICE declare cycle: No (%d of %d) for '%s'" % [dstep + 1, want_row, str(duel.dialog_open.get("literal", "")).substr(0, 50)])
				_live_seen.append("dialog#%d=No(cycle %d/%d)" % [ai + 1, dstep + 1, want_row])
				_answer(duel, 1)
				return
			picks.pop_front()
			_credit_declared("list_picks", _window_sig(duel, "list"))  # the declared row decided this cycling picker
			cnt["dstep"] = 0
			print("  LIVE_CHOICE declare Yes for row %d of '%s'" % [want_row, str(duel.dialog_open.get("literal", "")).substr(0, 50)])
			_live_seen.append("dialog#%d=Yes(row %d)" % [ai + 1, want_row])
			cnt["ai"] = ai + 1
			_answer(duel, 0)
			return
		# POP the entry we consume: the end-of-scenario _pump_choices reads the same array, so an answer the pump
		# already used must not still look unused (that produced false PUMP GAPs on cells the pump had answered).
		var had_a: bool = not ans.is_empty()
		var a: int = int(ans.pop_front()) if had_a else 0
		if had_a:
			_credit_declared("answers", _window_sig(duel, "dlg"))  # a declared answer decided this custom dialog
		# REUSE THE LAST ANSWER FOR THE SAME WINDOW, WITH TWO GUARDS. Measured by the spells-1 lane 2026-12-09: 958 Black
		# Illusion Ritual and 1024 Soul Release ("up to 5") open the same dialog repeatedly, the declared answers list is
		# consumed once, and the run ends with the window still open at choice_steps=10. Reuse is what a player does; the
		# guards are that only the SAME msg id is reused (a new id is a new question), and that the reuse stops after ten in
		# a row with a loud line, because an engine that keeps asking the same window without advancing is a finding about
		# the effect and must not be swallowed. Designate windows are excluded: their whole point is proving the engine asked.
		var dmsg_r: int = int(duel.dialog_open.get("msg", -1))
		if not had_a and _designate_picks.is_empty():
			var d_prev: int = int(cnt.get("last_msg", -2))
			var d_reuse: int = int(cnt.get("reuse", 0))
			if dmsg_r == d_prev and d_reuse < 10:
				a = int(cnt.get("last_ans", 0))
				had_a = true
				cnt["reuse"] = d_reuse + 1
				_credit_declared("answers", _window_sig(duel, "dlg"))
				print("  LIVE_CHOICE reused answer %d for repeated msg %d (%d of 10 consecutive reuses)" % [a, dmsg_r, d_reuse + 1])
			elif dmsg_r == d_prev and d_reuse >= 10:
				print("  !! REPEATED WINDOW CAP: msg %d opened %d times in a row and the engine is not advancing; reuse stops here and this window is left open. That is a finding about the effect, not a fixture problem." % [dmsg_r, d_reuse + 1])
				return
		if had_a and dmsg_r != int(cnt.get("last_msg", -2)):
			cnt["reuse"] = 0
		if had_a:
			cnt["last_msg"] = dmsg_r
			cnt["last_ans"] = a
		if not had_a:
			_pump_gap(sc, "custom prompt '%s' opened with no declared answer; answered 0 by default" % str(duel.dialog_open.get("literal", "")))
		cnt["ai"] = ai + 1
		print("  LIVE_CHOICE dialog %d: %s" % [a, str(duel.dialog_open.get("literal", ""))])
		_live_seen.append("dialog#%d=%d (%s)" % [ai + 1, a, str(duel.dialog_open.get("literal", "")).substr(0, 60)])
		_answer(duel, a)
		return
	if not duel.list_open.is_empty() and (not picks.is_empty() or stp.has("list_ans")):
		var li: int = int(cnt.get("li", 0))
		var had_p: bool = not picks.is_empty()
		var row: int = int(picks.pop_front()) if had_p else int(stp.get("list_ans", 0))
		if had_p:
			_credit_declared("list_picks", _window_sig(duel, "list"))  # same credit, at the route that answers a live window
		if not had_p and not stp.has("list_ans"):
			_pump_gap(sc, "pile list opened with no declared list_picks entry; row 0 picked by default")
		cnt["li"] = li + 1
		var n_rows: int = int(duel.f4073e0())
		# The list as the window draws it: entry k is drawn from f4073f0(k) (duel_list_window.gd _draw). Printed
		# next to the card the pick actually added so a row-vs-pile-position slip is visible on the record.
		var _ents := []
		for _k in n_rows:
			var _e: int = int(duel.f4073f0(_k))
			_ents.append(int(duel.cards.id_of(_e)) if _e != 0 else 0)
		print("  LIST ENTRIES [", str(_ents).replace(" ", ""), "] rows=", n_rows)
		var _lrow_card: int = _list_row_card(duel, row)
		if _lrow_card < 0:
			print("  !! LIST ROW %d HAS NO ENTRY: the window holds %d rows, so row_card=-1 is the absence of a card, not a card id" % [row, n_rows])
		print("  LIVE_CHOICE list row %d of %d kind=%s (custom_pick=%s) card=%d" % [row, n_rows, ("custom" if duel.list_open.has("custom_pick") else "native"), str(duel.list_open.get("custom_pick", {}).keys()), _lrow_card])
		_log_list_pick(duel, row, _lrow_card)
		_live_seen.append("list#%d=row%d/%d" % [li + 1, row, n_rows])
		if row < 0 or row >= maxi(n_rows, 1):
			_pump_gap(sc, "list_picks row %d is outside the list (%d rows)" % [row, n_rows])
		for _c in n_rows:
			duel.f407540(_c, 0)
		# Opt-in `list_close_capture` (scenario key, default off): the close hands a real value back and the engine
		# gets the frames it needs after it. Off by default, so every existing cell takes exactly the path it took
		# before - the same two f540d80 calls, no frames, `closed` read from the same place.
		var _cap: bool = bool(sc.get("list_close_capture", false))
		if _cap:
			duel.set("capture_list_close", true)
			duel.set("list_close_choice", -1)
		if int(duel.list_open.get("mode", 0)) == 1 and duel.has_method("f4073a0"):
			duel.f4073a0(row)
			duel.list_close(row)
		else:
			duel.f407540(row, 1)
			duel.list_close(row)
		if _cap:
			var _uic = _ui_owner(duel)
			for _f in 120:
				_uic.frame()
				if duel.list_open.is_empty():
					break
		var _lclosed: Variant = duel.get("list_close_choice") if _cap else duel.get("answer")
		_log_list_closed(int(_lclosed) if _lclosed != null else -1, _cap and _lclosed != null and int(_lclosed) != -1)
		if not duel.list_open.is_empty() and duel.has_method("list_gone"):
			duel.list_gone()
		return
	if not duel.ui_pending.is_empty():
		print("  LIVE_CHOICE ui_pending -> ", int(stp.get("ui_ans", 0)), " ", str(duel.ui_pending).substr(0, 90))
		_live_seen.append("ui#%d=%d" % [_live_seen.size() + 1, int(stp.get("ui_ans", 0))])
		duel.ui_answer(int(stp.get("ui_ans", 0)))


func _close_list_like_window(duel, stp: Dictionary) -> void:
	if stp.has("list_pick") and int(duel.list_open.get("mode", 0)) == 1:
		duel.f4073a0(int(stp["list_pick"]))
	if stp.has("list_ans"):
		_credit_declared("list_ans", _window_sig(duel, "list"))
	duel.list_close(int(stp["list_ans"]))
## Special Summon audit: monster zones as "p:z" -> "id:face" (engine player numbering).
func _ss_zones(eng) -> Dictionary:
	var r := {}
	for pp in 2:
		for zz in 5:
			if CustomDuelOps.zone_idx(eng, pp, zz) != 0:
				r["%d:%d" % [pp, zz]] = "%d:%s" % [CustomDuelOps.zone_id(eng, pp, zz), "up" if CustomDuelOps.is_face_up(eng, pp, zz) else "down"]
	return r


## For every monster zone that gained a card since `before`, print whether a summon animation event ("special",
## "special_summon", "summon_special", "token_place", joey_summon) and a visible-card event ("move") were presented for it.
## Prints the full event kind list too. A zone that gained a card with no summon event is reported as NOSUMMON.
func _ss_report(eng, duel, before: Dictionary, snap: Array = []) -> void:
	var after := _ss_zones(eng)
	var evs: Array = []
	evs.append_array(snap)
	evs.append_array(eng.events)
	if duel != eng:
		evs.append_array(duel.events)
	var kinds := []
	for e in evs:
		kinds.append("%s%s" % [str(e.get("kind", e)), ("@%s:%s" % [str(e.get("p", "?")), str(e.get("zone", e.get("to", "?")))]) if e is Dictionary and (e.has("zone") or e.has("to")) else ""])
	for k in after:
		if before.has(k) and before[k] == after[k]:
			continue
		if before.has(k) and str(before[k]).split(":")[0] == str(after[k]).split(":")[0]:
			continue
		var pz := str(k).split(":")
		var has_sum := false
		var has_move := false
		for e in evs:
			if not e is Dictionary:
				continue
			var kd := str(e.get("kind", ""))
			var ez := int(e.get("zone", -1))
			var ep := int(e.get("p", -1))
			if kd in ["special", "special_summon", "summon_special", "summon", "token_place", "joey_summon", "token"] and ep == int(pz[0]) and ez == int(pz[1]):
				has_sum = true
			if kd == "move" and int(e.get("to", 0)) & 1 == int(pz[0]) and ((int(e.get("to", 0)) >> 1) & 0xf) == int(pz[1]):
				has_move = true
		print("  SSAUD zone %s %s (was %s) summon_event=%s move_event=%s -> %s" % [k, after[k], before.get(k, "-"), str(has_sum), str(has_move), "OK" if has_sum else "NOSUMMON"])
	print("  SSAUD events: ", kinds)


## kind "activate" used to resolve the effect and leave the Spell sitting in the hand, so every
## activate cell measured its effect against a board where the Spell was still held. A Normal,
## Quick-Play or Ritual Spell goes to its owner's GY after it resolves (the set-activate path
## already did this); Continuous, Field and Equip Spells stay where they are, so they are skipped.
var _card_rows := {}   # internal_id -> extra_cards row, loaded once (no CardDB stub needed)

func _card_row(cid: int) -> Dictionary:
	if _card_rows.is_empty():
		var f: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cards/extra_cards.json"))
		for c: Dictionary in f.get("cards", []):
			_card_rows[int(c["internal_id"])] = c
	return _card_rows.get(cid, {})


## An activated Continuous, Field or Equip Spell STAYS on the field, so before its effect resolves the harness
## places it in the S/T zone the engine would use: a Field Spell in the Field Zone (replacing whatever is there),
## anything else in a free S/T zone. Returns the zone, or -1 when the card does not stay on the field - a Normal,
## Quick-Play or Ritual Spell is swept to the GY after resolution by _activate_spell_to_gy, and a card the fixture
## data does not describe is left in the hand.
func _activate_place_staying(eng, p: int, cid: int) -> int:
	var c: Dictionary = _card_row(cid)
	if c.is_empty() or str(c.get("category", "")) != "spell":
		return -1
	var shape: String = str(c.get("card_shape", ""))
	var sub: String = str(c.get("subcategory", ""))
	var is_field: bool = shape == "spell_field" or sub == "field"
	var stays: bool = is_field or shape == "spell_continuous" or shape == "spell_equip" or sub == "continuous" or sub == "equip"
	if not stays:
		return -1
	var i: int = CustomDuelOps.find_pile_index_by_id(eng, p, CustomDuelOps.LOC_HAND, cid)
	if i < 0:
		return -1
	var tz: int = 10 if is_field else CustomDuelOps.free_st_zone(eng, p)
	if tz < 0:
		printerr("!! HARNESS no free S/T zone for activated card %d (p%d): resolving with it still in the hand" % [cid, p])
		return -1
	if is_field and CustomDuelOps.zone_idx(eng, p, 10) != 0:
		CustomDuelOps.destroy_zone(eng, p, 10)
	var nz: int = CustomDuelOps.set_st_from_pile(eng, p, CustomDuelOps.LOC_HAND, i, p, true)
	if nz < 0:
		return -1
	print("  HARNESS placed activated card %d from the hand into S/T zone %d before resolution (the engine does this)" % [cid, nz])
	return nz

func _activate_spell_to_gy(eng, p: int, cid: int, loc: int) -> void:
	if loc != CustomDuelOps.LOC_HAND:
		return
	# The card's own row decides, not the CardDB stub: the stub only exists when a scenario sets
	# "carddb": true, so keying on it made the placement a silent no-op in every other cell.
	var c: Dictionary = _card_row(cid)
	if c.is_empty():
		print("  !! SPELL->GY: extra_cards.json has no row for %d, so the placement was NOT applied" % cid)
		guard_failures += 1
		# THE ALLOWANCE FLOOR: a guard about the INSTRUMENT is never absorbable by expect_guards.
		_instrument_guards += 1
		return
	if str(c.get("category", "")) != "spell":
		return
	var shape := str(c.get("card_shape", ""))
	var sub := str(c.get("subcategory", ""))
	for stay in ["continuous", "field", "equip"]:
		if shape.find(stay) >= 0 or sub == stay:
			return
	var idx: int = CustomDuelOps.find_pile_index_by_id(eng, p, CustomDuelOps.LOC_HAND, cid)
	if idx < 0:
		print("  SPELL->GY %d already left the hand at resolution, nothing to place" % cid)
		return
	CustomDuelOps.move_pile_card(eng, p, CustomDuelOps.LOC_HAND, idx, p, CustomDuelOps.LOC_GRAVE)
	print("  SPELL->GY %d after resolution" % cid)


# ==== merged from the harness-r3-net lineage (two-machine network rigs) ====
class RelayT extends RefCounted:
	## Real relay transport: one WebSocketPeer speaking the poc relay protocol (same messages as Lan.host_online / join_online).
	var is_host := false
	var tag := ""
	var log: Array = []
	var frame_no := 0
	var ws := WebSocketPeer.new()
	var inbox: Array = []
	var paired := false
	var code := ""
	var role_sent := false
	var err := ""
	var url := ""
	var pname := "harness"
	var pool := "sandbox"
	var join_code := ""
	var controls: Array = []
	func open(u: String) -> int:
		url = u
		ws.outbound_buffer_size = 65536
		ws.inbound_buffer_size = 65536
		return ws.connect_to_url(u)
	func pump() -> void:
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN and not role_sent:
			role_sent = true
			var req := {"type": "host" if is_host else "join", "game": "joey", "name": pname, "pool": pool}
			if not is_host: req["code"] = join_code
			ws.send_text(JSON.stringify(req))
		while ws.get_available_packet_count() > 0:
			var pk: PackedByteArray = ws.get_packet()
			if ws.was_string_packet():
				var txt := pk.get_string_from_utf8()
				controls.append(txt)
				var parsed: Variant = JSON.parse_string(txt)
				if parsed is Dictionary:
					match str(parsed.get("type", "")):
						"hosted": code = str(parsed.get("code", ""))
						"ready": paired = true
						"error": err = str(parsed.get("code", "error"))
						"peer_left": err = "peer_left"
			elif pk.size() >= 2:
				var op := pk.decode_u16(0)
				if op >= 0xfe00:
					continue
				inbox.append(pk)
	func send(packet: PackedByteArray) -> bool:
		if not paired or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			return false
		var op := packet.decode_u16(0) if packet.size() >= 2 else 0
		log.append("f%d %s send op=0x%x size=%d t=%d" % [frame_no, tag, op, packet.size(), Time.get_ticks_msec()])
		return ws.send(packet, WebSocketPeer.WRITE_MODE_BINARY) == OK
	func receive() -> PackedByteArray:
		pump()
		if inbox.is_empty():
			return PackedByteArray()
		var pk: PackedByteArray = inbox.pop_front()
		log.append("f%d %s recv op=0x%x size=%d t=%d" % [frame_no, tag, pk.decode_u16(0) if pk.size() >= 2 else 0, pk.size(), Time.get_ticks_msec()])
		return pk
	func players() -> int:
		return 2
	func close() -> void:
		ws.close(1000, "done")


## Two Core duels linked by LoopT (D17 netcode). A is host (turn player); scenario hands/field are given from A's view
## ([A, B]); B gets them mirrored. A clicks the hand card `card` (rig path); both states are printed side by side.

func _synth_op(da0, db0, op: Dictionary, out: Array) -> void:
	var da = db0 if str(op.get("side", "a")) == "b" else da0
	var k := str(op["op"])
	var who := int(op.get("p", 1))
	var label := str(op.get("label", k))
	var rec := func(v) -> void:
		out.append("%s -> %s" % [label, str(v)])
		print("  SYNTH %s cb -> %s" % [label, str(v)])
	var ok := false
	match k:
		"setfd":
			for pair in [[da0, 1], [db0, 0]]:
				CustomDuelOps.change_position(pair[0], pair[1], int(op.get("z", 0)), 1, 0)
				print("SETFD ", pair[0] == da0, " -> ", _state(pair[0]).substr(0, 200))
			ok = true
		"messenger":
			for pair in [[da0,0],[db0,1]]:
				var dd=pair[0]
				var pp: int=pair[1]
				dd.m.set_u8(0xa133fc,100)
				dd.m.set_u8(0xa133f2,(dd.m.u8(0xa133f2)&~15)|pp|2)
				print("PEACE cost=",dd.f577000(0x46b))
			ok=true
		"phx_stage":
			var own: int = int(op.get("owner", 0))
			var ci: int = CustomDuelOps.find_pile_index_by_id(da, own, 13, 2504)
			if ci >= 0: CustomDuelOps.move_pile_card(da, own, 13, ci, own, 14)
			else:
				ci = CustomDuelOps.find_pile_index_by_id(da, own, 11, 2504)
				if ci >= 0: CustomDuelOps.move_pile_card(da, own, 11, ci, own, 14)
			print("PHX staged own=", own, " gy=", CustomDuelOps.find_pile_index_by_id(da, own, 14, 2504))
			if not op.get("hand", false): CustomDuelOps.special_summon_by_id(da, own, 2501)
			ok = true
		"phx_send":
			var pp: int = int(op.get("owner", 0))
			if op.get("hand", false):
				var hi0: int = CustomDuelOps.find_pile_index_by_id(da, pp, 11, 2501)
				print("PHX hand discard=", CustomDuelOps.discard_hand_slot(da, pp, hi0))
			else:
				print("PHX field send=", CustomDuelOps.destroy_zone(da, pp, 0) if op.get("destroy", false) else CustomDuelOps.send_zone_to_gy(da, pp, 0))
			ok = true
		"native_ss":
			for pair in [[da0, 0]]:
				var dd = pair[0]
				var pp: int = pair[1]
				var ptr: int = dd.m.local(4)
				var ii: int = CustomDuelOps.find_pile_index_by_id(dd, pp, 14, 81)
				dd.f541cb0(ptr, dd.f5419b0(pp, 14, ii))
				if op.get("two", false):
					dd.f57cb60(pp, ptr, 1, 0, 0, 14, pp)
				else:
					dd.f57cc50(pp, ptr, 1, 0, 14, pp)
				print("  native_ss p=", pp, " flags=", dd.m.u16(0xa15bec))
			ok = true
		"pick":
			ok = CustomDuelOps.ask_pick(da, who, "synth pick", ["a", "b", "c"], [10, 11, 12], rec)
		"yn":
			ok = CustomDuelOps.ask_optional(da, who, "synth yes/no", func() -> void:
				rec.call("YES")
				CustomDuelOps.draw(da, who, 1), func() -> void: rec.call("NO"))
		"declare":
			ok = CustomDuelOps.ask_declare(da, who, "synth declare", str(op.get("mode", "name")), rec)
		"pile":
			ok = CustomDuelOps.ask_pile_card(da, who, int(op.get("loc", 14)), func(d, idx, sl): return (op.has("only_slot") and int(sl) == int(op["only_slot"])) or (not op.has("only_slot") and int(op.get("id", 0)) == 0) or (not op.has("only_slot") and CustomDuelOps.raw_id(d, idx) == int(op.get("id", 0))), func(i) -> void:
				rec.call(i)
				if int(i) >= 0:
					CustomDuelOps.add_from_pile_to_hand(da, who, int(op.get("loc", 14)), int(i)))
		"hand":
			ok = CustomDuelOps.ask_hand_pick(da, who, "synth hand", func(_d, _idx, _s): return true, func(slot) -> void:
				rec.call(slot)
				CustomDuelOps.discard_hand_slot(da, who, int(slot), 1))
		"rcl":
			var own: int = 1 - who
			var rcid: int = int(op["card"])
			var rloc: int = int(op.get("loc", 11))
			var rz: int = int(op.get("z", 0))
			if rloc == 11:
				rz = CustomDuelOps.find_pile_index_by_id(da, own, 11, rcid)
			elif rloc == 5 and op.has("zone_scan"):
				for kk in 5:
					if CustomDuelOps.zone_id(da, own, 5 + kk) == rcid: rz = kk
			print("  SYNTH rcl own=%d card=%d loc=%d z=%d" % [own, rcid, rloc, rz])
			var rr = CustomCardEffects.resolve_chain_link(da, own, rcid, rloc, rz, op.get("ctx", {}))
			print("  SYNTH rcl -> ", rr)
			ok = true
		"ep":
			print("  SYNTH ep before A: ", _state(da0))
			CustomCardEffects.on_phase_tick(da0, 0, CustomDuelOps.PHASE_EP)
			CustomCardEffects.on_phase_tick(db0, 1, CustomDuelOps.PHASE_EP)
			print("  SYNTH ep after A: ", _state(da0))
			ok = true
		"ctl":
			# native control move on side's engine, as Change of Heart does: (from p,z) -> (to p,z) via f575750
			var cfp: int = int(op["from_p"]); var cfz: int = int(op["from_z"]); var ctp: int = int(op["to_p"]); var ctz: int = int(op["to_z"])
			print("  SYNTH ctl before: ", _state(da))
			var cres = da.f575750(0, (cfz << 8) | cfp, (ctz << 8) | ctp)
			print("  SYNTH ctl f575750 -> ", cres)
			ok = true
		"garz":
			# Tribute-summon hook of (Great) Maju Garzett on side's engine: the tributed ATK list is noted, then the summon hook runs
			var gp: int = 1 - who
			var gc: int = int(op.get("card", 3030))
			var gz := -1
			for kk in 5:
				if CustomDuelOps.zone_id(da, gp, kk) == gc: gz = kk
			print("  SYNTH garz p=%d z=%d" % [gp, gz])
			CustomDuelOps.state(da).get_or_add("last_tribute_atks", {})[gp & 1] = op.get("atks", [2400])
			CustomEffectsMonsters2.on_summon_or_flip(da, gp, gz, gc, "tribute")
			ok = true
		"reeval":
			var rp2: int = int(op["rp"])
			var rz2: int = int(op["z"])
			print("  SYNTH reeval before: ", _state(da))
			var rres = da.f5743f0(rp2, rz2)
			print("  SYNTH reeval f5743f0(%d,%d) -> %s" % [rp2, rz2, str(rres)])
			print("  SYNTH reeval after: ", _state(da))
			ok = true
		"coffin":
			ok = true
			CustomCardEffects.resolve_chain_link(da, 0, 2792, CustomDuelOps.LOC_FIELD_ST, int(op.get("z", 5)), {"event": "destroyed_set"})
	print("  SYNTH %s issued ok=%s" % [label, str(ok)])
	out.append("%s issued ok=%s" % [label, str(ok)])

func _zdump(tag: String, e) -> void:
	var t := "  ZD %s:" % tag
	for pp in 2:
		t += " | P%d" % pp
		for z in 11:
			var idx: int = CustomDuelOps.zone_idx(e, pp, z)
			if idx != 0:
				var cid: int = CustomDuelOps.raw_id(e, idx)
				var own := ""
				if e.has_method("f56c210") and z < 5:
					own = " ctl=%d" % (e.f56c210(pp, z) & 0xff) if CustomDuelOps.is_joey(e) else ""
				t += " z%d=%d%s" % [z, cid, own]
	print(t)
	if CustomDuelOps.is_joey(e):
		for pp in 2:
			for z in 5:
				if CustomDuelOps.zone_idx(e, pp, z) != 0:
					var off: int = (pp * JoeyMem.PLAYER_SIZE) + z * JoeyMem.ZONE_SIZE
					var base: int = 0xa55d60 + off
					var links := []
					var at: int = 0xa55d60 + off
					var lat: int = 0xa55d74 + off
					var ln: String = ""
					for k in e.m.u16(lat + 0xa):
						ln += " [ref=0x%x kind=0x%x/%x]" % [e.m.u16(lat + 0xc + k * 2), e.m.u8(lat + 0x4c + k * 2), e.m.u8(lat + 0x4c + k * 2 + 1)]
					print("    LINKS %s p%d z%d n=%d%s ctl56c210=%d" % [tag, pp, z, e.m.u16(lat + 0xa), ln, e.f56c210(pp, z) & 0xffff])
					print("    CTLMEM %s p%d z%d b[a55d7a]=0x%x b[a55e00]=0x%x u32[a55e00]=0x%x" % [tag, pp, z, e.m.u8(0xa55d7a + off), e.m.u8(0xa55e00 + off), e.m.u32(0xa55e00 + off)])
	else:
		print("    CTLREC %s %s" % [tag, str(CustomDuelOps.state(e).get("ctrl_rec", {}))])

## MEASUREMENT, NOT A CHECK: does every Draw Phase tick that one client observes reach the other?
##
## The question the code cannot answer by reading: CustomCardEffects.on_phase_tick is called from Duel.frame() AFTER
## the engine stepped (duel.gd:368-369), so a Draw Phase entered and left inside one f53dbf0 call is never sampled by
## that machine; and frame() returns BEFORE the hook on three paths (duel.gd:360 pending unported calls, :363
## net_wait_tick, :365 net_hand_act_tick). _prepare_draw_phase (custom_card_effects.gd:1289) decrements
## skip_draw_phases once per Draw Phase it samples, so a machine that never samples one keeps a higher count and skips
## a draw the other client makes.
##
## This cell drives two Core engines over LoopT with the phase panel only - no _set_phase, no register writes - so
## every phase transition below comes from the engine's own state machine plus the input a player gives. It logs, on
## every frame and on BOTH machines, exactly the state the hook reads: (frame, turn, phase, turn player, engine state)
## plus skip_draw_phases for both players and the three wait states that can return before the hook (unported calls,
## net_wait_pending, net_req_busy). Then it prints whether a Draw Phase appears in one log and not the other.
##
## The skip is set through set_pflag_net, the way the resolution sets it (traps:916), so both machines hold it.
## It asserts nothing: it is an instrument, and its verdict line says what it saw.
var _ft_dlg_n: int = 0
var _ft_lst_n: int = 0


func _flag_tick_net(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "flag_tick")))
	var ft_game: String = _arg("game", str(sc.get("game", "yugi")))
	var da: Duel = Duel.create(data, ft_game)
	var db: Duel = Duel.create(data, ft_game)
	if da == null or db == null:
		printerr("flag_tick: Duel.create failed (check --data)")
		failures += 1
		return
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var hands: Array = sc.get("hand", [[], []])
	var fld: Array = sc.get("field", [[], []])
	var mkdeck := func(own: int, hh: Array, ff: Array) -> Dictionary:
		var main := _filler()
		for id in _ids(hh[own]):
			main.append(id)
		for e in ff[own]:
			main.append(_id(e["card"]))
		return {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	var decksA: Array[Dictionary] = [mkdeck.call(0, hands, fld), mkdeck.call(1, hands, fld)]
	var decksB: Array[Dictionary] = [mkdeck.call(1, hands, fld), mkdeck.call(0, hands, fld)]
	da.start_network(decksA, 0, 1234, ta)
	db.start_network(decksB, 1, 1234, tb)
	var fa := [[], []]
	var fb := [[], []]
	for p in 2:
		for e in fld[p]:
			var ee := {"card": _id(e["card"]), "zone": int(e.get("zone", 0)), "c": int(e.get("c", 0))}
			fa[p].append(ee)
			fb[1 - p].append(ee)
	da.apply_scenario({"hands": [_ids(hands[0]), _ids(hands[1])], "field": fa, "grave": [[], []], "lp": []})
	db.apply_scenario({"hands": [_ids(hands[1]), _ids(hands[0])], "field": fb, "grave": [[], []], "lp": []})
	for i in int(sc.get("boot", 600)):
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
	var ft_skip: int = int(sc.get("ft_skip", 2))
	CustomDuelOps.set_pflag_net(da, 0, "skip_draw_phases", ft_skip)
	for i in 20:
		da.frame()
		db.frame()
	print("  FT setup skip=%d | A p0=%d p1=%d | B p0=%d p1=%d (A p0 is B p1)" % [ft_skip,
		int(CustomDuelOps.pflags(da, 0).get("skip_draw_phases", 0)), int(CustomDuelOps.pflags(da, 1).get("skip_draw_phases", 0)),
		int(CustomDuelOps.pflags(db, 0).get("skip_draw_phases", 0)), int(CustomDuelOps.pflags(db, 1).get("skip_draw_phases", 0))])
	var log_a: Array = []
	var log_b: Array = []
	var key_a: String = ""
	var key_b: String = ""
	var dp_a := {}
	var dp_b := {}
	var ph_a := {}
	var ph_b := {}
	var last_t_a: int = -1
	var last_t_b: int = -1
	var ft_frames: int = int(sc.get("ft_frames", 4000))
	var ft_turns: int = int(sc.get("ft_turns", 5))
	for f in ft_frames:
		# The policy is a player's input on the machine whose local player holds the turn: A is local p0, B is local
		# p1. Plate 3 = M1->BP, 4 = BP->M2, 5 = end of turn (auto_turn's own mapping, duel_harness.gd:7703-7719).
		# The phase word's turn bit is relative to the machine's OWN player on both engines: bit 0 set means the
		# opponent holds the turn (measured here: A reads tp0 while B reads tp1 for the same physical turn, and the
		# skip set on A p0 arrives on B p1). So both machines drive when their own bit is 0.
		_ft_drive(da, 0, int(sc.get("ft_dlg_ans", 1)), f, true)
		_ft_drive(db, 0, int(sc.get("ft_dlg_ans", 1)), f, false)
		ta.frame_no = f
		tb.frame_no = f
		da.frame()
		db.frame()
		var la: String = _ft_line(da, f)
		var lb: String = _ft_line(db, f)
		var ka: String = la.split(" f")[0]
		var kb: String = lb.split(" f")[0]
		var tna: int = da.m.u16(0xa133f0)
		var tnb: int = db.m.u16(0xa133f0)
		if tna != last_t_a:
			last_t_a = tna
			if not ph_a.has(tna):
				ph_a[tna] = []
		if tnb != last_t_b:
			last_t_b = tnb
			if not ph_b.has(tnb):
				ph_b[tnb] = []
		var pa: int = (da.m.u16(0xa133f2) >> 1) & 7
		var pb: int = (db.m.u16(0xa133f2) >> 1) & 7
		if not ph_a[tna].has(pa):
			ph_a[tna].append(pa)
			if pa == 0:
				dp_a[tna] = true
		if not ph_b[tnb].has(pb):
			ph_b[tnb].append(pb)
			if pb == 0:
				dp_b[tnb] = true
		var sa: String = "t%d p%d tp%d" % [tna, pa, da.m.u16(0xa133f2) & 1]
		if sa != key_a:
			key_a = sa
			log_a.append(la)
		var sb: String = "t%d p%d tp%d" % [tnb, pb, db.m.u16(0xa133f2) & 1]
		if sb != key_b:
			key_b = sb
			log_b.append(lb)
		var done_a: bool = int(CustomDuelOps.pflags(da, 0).get("skip_draw_phases", 0)) <= 0
		var done_b: bool = int(CustomDuelOps.pflags(db, 1).get("skip_draw_phases", 0)) <= 0
		if done_a and done_b and tna >= ft_turns and tnb >= ft_turns:
			print("  FT stop at frame %d: both counters spent and turn %d/%d reached" % [f, tna, tnb])
			break
	for l in log_a:
		print("  FT A ", l)
	for l in log_b:
		print("  FT B ", l)
	print("  FT end A skip0=%d skip1=%d turn=%d phase=%d state=%d | B skip0=%d skip1=%d turn=%d phase=%d state=%d" % [
		int(CustomDuelOps.pflags(da, 0).get("skip_draw_phases", 0)), int(CustomDuelOps.pflags(da, 1).get("skip_draw_phases", 0)),
		da.m.u16(0xa133f0), (da.m.u16(0xa133f2) >> 1) & 7, da.m.u8(0xa16180),
		int(CustomDuelOps.pflags(db, 0).get("skip_draw_phases", 0)), int(CustomDuelOps.pflags(db, 1).get("skip_draw_phases", 0)),
		db.m.u16(0xa133f0), (db.m.u16(0xa133f2) >> 1) & 7, db.m.u8(0xa16180)])
	var turns_all := {}
	for t in ph_a.keys():
		turns_all[t] = true
	for t in ph_b.keys():
		turns_all[t] = true
	var turns_sorted: Array = turns_all.keys()
	turns_sorted.sort()
	var only_a: Array = []
	var only_b: Array = []
	for t in turns_sorted:
		var a_phases: Array = ph_a.get(t, [])
		var b_phases: Array = ph_b.get(t, [])
		print("  FT TURN %d | A phases %s | B phases %s | DP A=%s B=%s" % [t, str(a_phases), str(b_phases), str(dp_a.has(t)), str(dp_b.has(t))])
		if dp_a.has(t) and not dp_b.has(t):
			only_a.append(t)
		if dp_b.has(t) and not dp_a.has(t):
			only_b.append(t)
	if only_a.is_empty() and only_b.is_empty():
		print("  FT VERDICT MATCH: every Draw Phase sampled on one machine was sampled on the other (turns %s); the local decrement stands" % str(turns_sorted))
	else:
		print("  FT VERDICT DIVERGENCE: Draw Phase sampled on A only for turns %s, on B only for turns %s" % [str(only_a), str(only_b)])


## One frame of player input on one machine, in the shape auto_turn uses: a prompt is opened with a frame of its
## own and then answered, and the phase panel is clicked only when this machine holds the turn.
func _ft_drive(dd, lp: int, dlg_ans: int, f: int, verbose: bool) -> void:
	var ph: int = (dd.m.u16(0xa133f2) >> 1) & 7
	var tp: int = dd.m.u16(0xa133f2) & 1
	var click: int = 0
	var hover: int = -1
	if tp == lp and not dd.dialog_open.is_empty():
		dd.set_frame_input(0x200, 0, {}, -1)
		dd.frame()
		if verbose and _ft_dlg_n < 6:
			_ft_dlg_n += 1
			print("  FT DLG f%d msg=%s -> %d" % [f, str(dd.dialog_open.get("msg", -1)), dlg_ans])
		dd.answer_dialog(dlg_ans)
	elif tp == lp and not dd.list_open.is_empty():
		dd.set_frame_input(0, 0, {}, -1)
		dd.frame()
		if verbose and _ft_lst_n < 6:
			_ft_lst_n += 1
			print("  FT LIST f%d body=%s -> 0" % [f, str(dd.list_open).substr(0, 120)])
		dd.list_close(0)
		if dd.has_method("list_gone"):
			dd.list_gone()
	elif tp == lp or ph == 5:
		# Phase 5 is the one boundary the turn holder's own click does not advance on its own (measured: the run
		# parks at the guest's EP with the holder clicking), so the EP click is offered to both machines. Every
		# other phase is still the turn holder's alone.
		match ph:
			2:
				# End the turn from M1: plate 5 is the input a player gives to leave main, and this measurement
				# does not want to enter the Battle Phase (auto_turn's 2->3->4->5 walk does).
				hover = 5
				click = 0x200
			3:
				hover = 4
				click = 0x200
			4:
				hover = 5
				click = 0x200
			5:
				# The End Phase: the engine leaves it on its own once both sides have nothing to do, but the turn
				# holder's panel click is what advances it here (measured: without it the run parks at t2 p5).
				hover = 5
				click = 0x200
	dd.set_frame_input(click, 0, {}, hover)


## The state CustomCardEffects.on_phase_tick itself reads, plus the three paths in Duel.frame() that return before it.
func _ft_line(eng, f: int) -> String:
	return "f%d t%d p%d tp%d st%d skip0=%d skip1=%d unp%d wait=%s busy=%s" % [f,
		eng.m.u16(0xa133f0), (eng.m.u16(0xa133f2) >> 1) & 7, eng.m.u16(0xa133f2) & 1, eng.m.u8(0xa16180),
		int(CustomDuelOps.pflags(eng, 0).get("skip_draw_phases", 0)), int(CustomDuelOps.pflags(eng, 1).get("skip_draw_phases", 0)),
		eng.unported_calls.size(), str(CustomDuelOps.net_wait_pending(eng)), str(bool(CustomDuelOps.state(eng).get("net_req_busy", false)))]


## The turn-counter cell. Prints, on both machines, what `turn_number()` reads (0xa133f0, the same field the flag
## code uses) at every phase boundary, and then ASSERTS the two things the flag replication rests on:
##   1. the offset between the machines (B - A) is constant inside a physical turn - a per-frame offset cannot be
##      compensated by any single translation;
##   2. a *_turn flag written by A arrives on B in B's numbering, for a key that travels by index (op 13/14) and for
##      a key that travels by name only (op 23).
## Assertion 2 is where the coverage question is answered: set_pflag_net sends op 14 first and op 23 second, and the
## op-23 receive path drops a key the holder already has, so for a key in NET_FLAG_KEYS the translation never runs.
func _turn_watch(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "turn_watch")))
	var tw_game: String = _arg("game", str(sc.get("game", "yugi")))
	var da: Duel = Duel.create(data, tw_game)
	var db: Duel = Duel.create(data, tw_game)
	if da == null or db == null:
		printerr("turn_watch: Duel.create failed (check --data)")
		failures += 1
		return
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var hands: Array = sc.get("hand", [[], []])
	var fld: Array = sc.get("field", [[], []])
	var mkdeck := func(own: int, hh: Array, ff: Array) -> Dictionary:
		var main := _filler()
		for id in _ids(hh[own]):
			main.append(id)
		for e in ff[own]:
			main.append(_id(e["card"]))
		return {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	var decksA: Array[Dictionary] = [mkdeck.call(0, hands, fld), mkdeck.call(1, hands, fld)]
	var decksB: Array[Dictionary] = [mkdeck.call(1, hands, fld), mkdeck.call(0, hands, fld)]
	da.start_network(decksA, 0, 1234, ta)
	db.start_network(decksB, 1, 1234, tb)
	var fa := [[], []]
	var fb := [[], []]
	for p in 2:
		for e in fld[p]:
			var ee := {"card": _id(e["card"]), "zone": int(e.get("zone", 0)), "c": int(e.get("c", 0))}
			fa[p].append(ee)
			fb[1 - p].append(ee)
	da.apply_scenario({"hands": [_ids(hands[0]), _ids(hands[1])], "field": fa, "grave": [[], []], "lp": []})
	db.apply_scenario({"hands": [_ids(hands[1]), _ids(hands[0])], "field": fb, "grave": [[], []], "lp": []})
	for i in int(sc.get("boot", 600)):
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
	var tw_frames: int = int(sc.get("tw_frames", 4000))
	var tw_turns: int = int(sc.get("tw_turns", 4))
	var phys: int = 0
	var last_tp: int = -1
	var offs := {}
	var key_a: String = ""
	var key_b: String = ""
	for f in tw_frames:
		_ft_drive(da, 0, int(sc.get("ft_dlg_ans", 1)), f, false)
		_ft_drive(db, 0, int(sc.get("ft_dlg_ans", 1)), f, false)
		ta.frame_no = f
		tb.frame_no = f
		da.frame()
		db.frame()
		var tna: int = int(CustomDuelOps.turn_number(da))
		var tnb: int = int(CustomDuelOps.turn_number(db))
		var pa: int = (da.m.u16(0xa133f2) >> 1) & 7
		var pb: int = (db.m.u16(0xa133f2) >> 1) & 7
		var tpa: int = da.m.u16(0xa133f2) & 1
		var tpb: int = db.m.u16(0xa133f2) & 1
		# A physical turn starts when the turn bit flips: both engines see the same event, in their own numbering.
		if last_tp >= 0 and tpa != last_tp:
			phys += 1
			print("  TW TURN CHANGE f%d -> phys=%d | A raw=%d B raw=%d" % [f, phys, da.m.u16(0xa133f0), db.m.u16(0xa133f0)])
		last_tp = tpa
		var sa: String = "t%d p%d tp%d" % [phys, pa, tpa]
		var sb: String = "t%d p%d tp%d" % [phys, pb, tpb]
		if sa != key_a:
			key_a = sa
			print("  TW A f%d phys=%d raw=%d turn_number=%d p%d tp%d st%d" % [f, phys, da.m.u16(0xa133f0), tna, pa, tpa, da.m.u8(0xa16180)])
			if pa == pb:
				if not offs.has(phys):
					offs[phys] = []
				offs[phys].append(db.m.u16(0xa133f0) - da.m.u16(0xa133f0))
		if sb != key_b:
			key_b = sb
			print("  TW B f%d phys=%d raw=%d turn_number=%d p%d tp%d st%d" % [f, phys, db.m.u16(0xa133f0), tnb, pb, tpb, db.m.u8(0xa16180)])
		if phys >= tw_turns:
			print("  TW stop at frame %d: %d physical turns reached" % [f, phys])
			break
	print("  TW end A raw=%d p%d st%d | B raw=%d p%d st%d | phys=%d" % [da.m.u16(0xa133f0),
		(da.m.u16(0xa133f2) >> 1) & 7, da.m.u8(0xa16180), db.m.u16(0xa133f0),
		(db.m.u16(0xa133f2) >> 1) & 7, db.m.u8(0xa16180), phys])
	var turns_seen: Array = offs.keys()
	turns_seen.sort()
	var distinct := {}
	for t in turns_seen:
		var sset := {}
		for d in offs[t]:
			sset[d] = true
		var vals: Array = sset.keys()
		vals.sort()
		print("  TW OFFSET phys=%d (B raw - A raw) %s across %d matched boundary(ies)" % [t, str(vals), offs[t].size()])
		if vals.size() > 1:
			print("  !! TW OFFSET NOT CONSTANT inside phys turn %d: %s - no single turn translation can compensate a per-frame offset" % [t, str(vals)])
			failures += 1
		for v in vals:
			distinct[v] = true
	var dv: Array = distinct.keys()
	dv.sort()
	print("  TW OFFSET SUMMARY distinct (B raw - A raw): %s" % str(dv))
	if phys < tw_turns:
		print("  TW LIMIT reached %d of %d physical turns (the rig parks at an End Phase; the counters above are what it saw)" % [phys, tw_turns])
	# --- the flag test: what each path actually stores on the peer ---
	var wA: int = int(CustomDuelOps.turn_number(da))
	var wB: int = int(CustomDuelOps.turn_number(db))
	var val: int = wA + 1
	CustomDuelOps.set_pflag_net(da, 0, "skip_mp1_turn", val)
	CustomDuelOps.set_pflag_net(da, 0, "turnwatch_probe_turn", val)
	for i in 8:
		da.frame()
		db.frame()
	var got_legacy: int = int(CustomDuelOps.pflags(db, 1).get("skip_mp1_turn", -1))
	var got_name: int = int(CustomDuelOps.pflags(db, 1).get("turnwatch_probe_turn", -1))
	var expect_norm: int = wB + (val - wA)
	print("  TW WRITE A->B sender_turn=%d value=%d | B local_turn=%d translated=%d" % [wA, val, wB, expect_norm])
	print("  TW PATH op14+op23 (skip_mp1_turn, in NET_FLAG_KEYS) stored=%d -> %s" % [got_legacy,
		"NORMED" if got_legacy == expect_norm else ("RAW sender numbering" if got_legacy == val else "UNEXPECTED")])
	print("  TW PATH op23 only (turnwatch_probe_turn, not in NET_FLAG_KEYS) stored=%d -> %s" % [got_name,
		"NORMED" if got_name == expect_norm else ("RAW sender numbering" if got_name == val else "UNEXPECTED")])
	if got_name != expect_norm:
		print("  !! TW NAME PATH FAILED: turnwatch_probe_turn stored %d, expected %d (sender %d, receiver %d)" % [got_name, expect_norm, val, wB])
		failures += 1
	if got_legacy != expect_norm:
		print("  !! TW DEFECT op14 leaves a *_turn flag in the sender's numbering: skip_mp1_turn stored %d, expected %d (sender %d, receiver %d). The op23 translation never ran: op14 put the key in the holder first and the op23 receive path drops a key it already has (custom_duel_ops.gd:4646)." % [got_legacy, expect_norm, val, wB])
		failures += 1

	# --- the four keys that ALSO travel by CustomDuelOps.net_send_flag ---
	# net_send_flag (custom_duel_ops.gd:1641) sends op 14 for a pflag and op 13 for a zflag through _net_flag_send,
	# which has NO name form and NO sender turn - unlike set_pflag_net / set_zflag_net, which also send op 23 carrying
	# the key name and the sender's turn. All four of these keys are in NET_FLAG_KEYS, so the op-23 path would norm
	# them; the op-13/14 path cannot. PREDICTION, written before the run: each of the four arrives RAW (stored == the
	# sender's value), and the receiver's own reader - which compares against its own turn_number() - then reads false
	# on the turn the sender thinks it wrote. Measured on release/1.4.1 at 51671d0a: 4 of 4 RAW, with skip_mp1_turn
	# (dual-carried) and a name-only probe key both NORMED in the same run as the control.
	# THE ZONE TRAP, and a run that forgets it will look like a mechanism that is not firing: a zflag key lands
	# NOWHERE while the zone is empty - both player slots read ABSENT - so the cell needs a card in the sender's zone
	# (turn_watch_zone.json puts 2557 in p0 zone 0) before the op-13 half can be read at all. The pflag half needs no
	# such board.
	if bool(sc.get("tw_four_keys", false)):
		for fk in ["no_battle_damage_turn", "no_effect_damage_turn", "unaffected_until_turn", "blaze_cannon_turn"]:
			var fz: int = -1 if str(fk).begins_with("no_") else 0
			var before: int = int(CustomDuelOps.pflags(db, 1).get(fk, -99)) if fz < 0 else int(CustomDuelOps.zflags(db, 1, 0).get(fk, -99))
			CustomDuelOps.net_send_flag(da, 0, fz, str(fk), val)
			for i in 4:
				da.frame()
				db.frame()
			var stored: int = int(CustomDuelOps.pflags(db, 1).get(fk, -99)) if fz < 0 else int(CustomDuelOps.zflags(db, 1, 0).get(fk, -99))
			var verdict := "NORMED" if stored == expect_norm else ("RAW sender numbering" if stored == val else "UNEXPECTED/ABSENT")
			print("  TW NET_SEND_FLAG %s z=%d before=%d stored=%d expected_norm=%d sender=%d -> %s" % [str(fk), fz, before, stored, expect_norm, val, verdict])
			if stored == val:
				print("  !! TW FOUR KEY %s arrives in the SENDER's numbering via net_send_flag (op %d, no name form): stored %d, translated would be %d" % [str(fk), 13 if fz >= 0 else 14, stored, expect_norm])
			else:
				print("  !! TW FOUR KEY PREDICTION FAILED for %s: stored %d is not the sender value %d - the op-13/14 path normed it after all" % [str(fk), stored, val])
		# the player-visible half, on the pflag key the damage path reads (custom_duel_ops.gd:506)
		var pa_read: bool = int(CustomDuelOps.pflags(da, 0).get("no_effect_damage_turn", 0)) == int(CustomDuelOps.turn_number(da))
		var pb_read: bool = int(CustomDuelOps.pflags(db, 1).get("no_effect_damage_turn", 0)) == int(CustomDuelOps.turn_number(db))
		print("  TW FOUR KEY READER no_effect_damage_turn: A says protected=%s (turn %d) | B says protected=%s (turn %d) -> %s" % [
			str(pa_read), int(CustomDuelOps.turn_number(da)), str(pb_read), int(CustomDuelOps.turn_number(db)),
			"AGREE" if pa_read == pb_read else "DIVERGE on the same turn - the two clients disagree about the card's protection"])
		if pa_read != pb_read:
			print("  !! TW FOUR KEY VISIBLE: the owner's client says the effect damage is prevented this turn and the peer's says it is not")

	# --- idempotency: both paths for the SAME key, in both orders ---
	# The cheap fix on the table is to route net_send_flag's six call sites through set_pflag_net / set_zflag_net, which
	# sends op 14 AND op 23 for one key. PREDICTION, written before the run: op14-then-op23 stays RAW, because the op-23
	# receive path drops a key this machine already holds; and op23-then-op14 goes back to RAW, because op 14 writes
	# unconditionally. MEASURED on release/1.4.1 at 51671d0a: the first half was WRONG (the op-23 path repairs a key
	# op 14 put there: 2 -> 3), the second half held (3 -> 2). So the pair is ORDER-DEPENDENT, last writer wins, and the
	# two writers disagree about the numbering: the setter's order happens to end on op 23, and any op-14 write for the
	# same key that lands after it puts the peer back to the sender's numbering. That is why the cheap fix was not
	# taken and why the durable shape is the one the code's own comment at :4171 asks for - op 23 alone for *_turn keys.
	if bool(sc.get("tw_idem", false)):
		var ik := "no_effect_damage_turn"
		CustomDuelOps.pflags(db, 1).erase(ik)
		CustomDuelOps.net_send_flag(da, 0, -1, ik, val)
		for i in 4:
			da.frame()
			db.frame()
		var a_raw: int = int(CustomDuelOps.pflags(db, 1).get(ik, -99))
		CustomDuelOps.set_pflag_net(da, 0, ik, val)
		for i in 4:
			da.frame()
			db.frame()
		var a_both: int = int(CustomDuelOps.pflags(db, 1).get(ik, -99))
		print("  TW IDEM order op14 then op23: after_op14=%d after_op23=%d expected_norm=%d -> %s" % [a_raw, a_both, expect_norm,
			"NORMED" if a_both == expect_norm else ("STILL RAW - the op23 path dropped the key op14 had already put there" if a_both == val else "UNEXPECTED")])
		CustomDuelOps.pflags(db, 1).erase(ik)
		CustomDuelOps.set_pflag_net(da, 0, ik, val)
		for i in 4:
			da.frame()
			db.frame()
		var b_set: int = int(CustomDuelOps.pflags(db, 1).get(ik, -99))
		CustomDuelOps.net_send_flag(da, 0, -1, ik, val)
		for i in 4:
			da.frame()
			db.frame()
		var b_raw: int = int(CustomDuelOps.pflags(db, 1).get(ik, -99))
		print("  TW IDEM order op23 then op14: after_op23=%d after_op14=%d expected_norm=%d -> %s" % [b_set, b_raw, expect_norm,
			"NORMED" if b_raw == expect_norm else ("BACK TO RAW - op14 overwrote the translated value" if b_raw == val else "UNEXPECTED")])

## The card-level demonstration of the turn-number defect. Tribute Doll (2892) resolves
## `CustomDuelOps.set_zflag_net(duel, p, mz, "cannot_attack_turn", t)` (custom_effects_spells.gd:1777) with
## `t = turn_number(duel)` taken at resolve (:693), and `can_attack` denies the attack only while
## `zflags(...)["cannot_attack_turn"] == turn_number(duel)` (custom_card_effects.gd:1344). The write below is that
## call, on that zone, with that value, at a moment when the two machines' turn numbers differ; the card's
## activation prompt flow is NOT driven. Both engines then answer can_attack for the same monster in the same turn,
## with a control reading taken before the write so a divergence can only come from the flag.
func _turn_card(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "turn_card")))
	var tc_game: String = _arg("game", str(sc.get("game", "yugi")))
	var da: Duel = Duel.create(data, tc_game)
	var db: Duel = Duel.create(data, tc_game)
	if da == null or db == null:
		printerr("turn_card: Duel.create failed (check --data)")
		failures += 1
		return
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var hands: Array = sc.get("hand", [[], []])
	var fld: Array = sc.get("field", [[], []])
	var mkdeck := func(own: int, hh: Array, ff: Array) -> Dictionary:
		var main := _filler()
		for id in _ids(hh[own]):
			main.append(id)
		for e in ff[own]:
			main.append(_id(e["card"]))
		return {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	var decksA: Array[Dictionary] = [mkdeck.call(0, hands, fld), mkdeck.call(1, hands, fld)]
	var decksB: Array[Dictionary] = [mkdeck.call(1, hands, fld), mkdeck.call(0, hands, fld)]
	da.start_network(decksA, 0, 1234, ta)
	db.start_network(decksB, 1, 1234, tb)
	var fa := [[], []]
	var fb := [[], []]
	for p in 2:
		for e in fld[p]:
			var ee := {"card": _id(e["card"]), "zone": int(e.get("zone", 0)), "c": int(e.get("c", 0))}
			fa[p].append(ee)
			fb[1 - p].append(ee)
	da.apply_scenario({"hands": [_ids(hands[0]), _ids(hands[1])], "field": fa, "grave": [[], []], "lp": []})
	db.apply_scenario({"hands": [_ids(hands[1]), _ids(hands[0])], "field": fb, "grave": [[], []], "lp": []})
	for i in int(sc.get("boot", 600)):
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
	var tc_zone: int = int(sc.get("tc_zone", 0))
	var tc_frames: int = int(sc.get("tc_frames", 4000))
	var reached: bool = false
	var f_used: int = -1
	for f in tc_frames:
		_ft_drive(da, 0, int(sc.get("ft_dlg_ans", 1)), f, false)
		_ft_drive(db, 0, int(sc.get("ft_dlg_ans", 1)), f, false)
		ta.frame_no = f
		tb.frame_no = f
		da.frame()
		db.frame()
		# The host's own turn, its Draw Phase: the one window where the two machines' turn numbers differ.
		if (da.m.u16(0xa133f2) & 1) == 0 and ((da.m.u16(0xa133f2) >> 1) & 7) == 0 and da.m.u16(0xa133f0) >= 1:
			reached = true
			f_used = f
			break
	var t_a: int = int(CustomDuelOps.turn_number(da))
	var t_b: int = int(CustomDuelOps.turn_number(db))
	print("  TC window f%d reached=%s | A raw=%d turn_number=%d | B raw=%d turn_number=%d" % [f_used, str(reached),
		da.m.u16(0xa133f0), t_a, db.m.u16(0xa133f0), t_b])
	if CustomDuelOps.zone_id(da, 0, tc_zone) == 0:
		print("  !! TC NO MONSTER in the host's zone %d - the fixture did not place one, nothing to read" % tc_zone)
		failures += 1
		return
	var ctl_a: bool = CustomCardEffects.can_attack(da, 0, tc_zone)
	var ctl_b: bool = CustomCardEffects.can_attack(db, 1, tc_zone)
	print("  TC CONTROL before any flag: can_attack(host zone %d) A=%s B=%s" % [tc_zone, str(ctl_a), str(ctl_b)])
	# Tribute Doll's own write: set_zflag_net(duel, p, mz, "cannot_attack_turn", t) with t = turn_number at resolve.
	var value: int = t_a
	CustomDuelOps.set_zflag_net(da, 0, tc_zone, "cannot_attack_turn", value)
	for i in 8:
		da.frame()
		db.frame()
	var stored_a: int = int(CustomDuelOps.zflags(da, 0, tc_zone).get("cannot_attack_turn", -1))
	var stored_b: int = int(CustomDuelOps.zflags(db, 1, tc_zone).get("cannot_attack_turn", -1))
	if stored_b < 0:
		stored_b = int(CustomDuelOps.zflags(db, 0, tc_zone).get("cannot_attack_turn", -1))
	var translated: int = t_b + (value - t_a)
	var can_a: bool = CustomCardEffects.can_attack(da, 0, tc_zone)
	var can_b: bool = CustomCardEffects.can_attack(db, 1, tc_zone)
	print("  TC WRITE Tribute Doll 2892 style: cannot_attack_turn=%d on the host's zone %d (sender turn %d)" % [value, tc_zone, t_a])
	print("  TC A host machine: local turn %d, stored %d, can_attack=%s" % [t_a, stored_a, str(can_a)])
	print("  TC B peer machine: local turn %d, stored %d (translated value would be %d), can_attack=%s" % [t_b, stored_b, translated, str(can_b)])
	if stored_b != translated:
		print("  !! TC RAW ARRIVAL: the peer holds %d where the translated value is %d" % [stored_b, translated])
		failures += 1
	if can_a != can_b:
		print("  !! TC CARD DIVERGENCE: same monster, same turn - host machine can_attack=%s, peer can_attack=%s (stored %d raw vs %d translated, local turns %d/%d). Tribute Doll's restriction holds on the machine that played it and is dead on the peer." % [str(can_a), str(can_b), stored_b, translated, t_a, t_b])
		failures += 1
	else:
		print("  TC NO DIVERGENCE at this window: both machines answered can_attack=%s" % str(can_a))

## The fg9 echo shape, with the op-23 overwrite in place. Both machines run the same effect and write the same
## *_turn key on the same monster, each in its own numbering (custom_duel_ops.gd:4646). What must hold afterwards:
## each machine holds ITS OWN value, and both machines' reader answers agree. Before the overwrite the peer's op-14
## copy stayed behind (the guest's own monster went 1 -> 2 at f=971); that is the regression this cell exists to
## catch, so it asserts rather than prints.
func _turn_echo(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "turn_echo")))
	var te_game: String = _arg("game", str(sc.get("game", "yugi")))
	var da: Duel = Duel.create(data, te_game)
	var db: Duel = Duel.create(data, te_game)
	if da == null or db == null:
		printerr("turn_echo: Duel.create failed (check --data)")
		failures += 1
		return
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var hands: Array = sc.get("hand", [[], []])
	var fld: Array = sc.get("field", [[], []])
	var mkdeck := func(own: int, hh: Array, ff: Array) -> Dictionary:
		var main := _filler()
		for id in _ids(hh[own]):
			main.append(id)
		for e in ff[own]:
			main.append(_id(e["card"]))
		return {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	var decksA: Array[Dictionary] = [mkdeck.call(0, hands, fld), mkdeck.call(1, hands, fld)]
	var decksB: Array[Dictionary] = [mkdeck.call(1, hands, fld), mkdeck.call(0, hands, fld)]
	da.start_network(decksA, 0, 1234, ta)
	db.start_network(decksB, 1, 1234, tb)
	var fa := [[], []]
	var fb := [[], []]
	for p in 2:
		for e in fld[p]:
			var ee := {"card": _id(e["card"]), "zone": int(e.get("zone", 0)), "c": int(e.get("c", 0))}
			fa[p].append(ee)
			fb[1 - p].append(ee)
	da.apply_scenario({"hands": [_ids(hands[0]), _ids(hands[1])], "field": fa, "grave": [[], []], "lp": []})
	db.apply_scenario({"hands": [_ids(hands[1]), _ids(hands[0])], "field": fb, "grave": [[], []], "lp": []})
	for i in int(sc.get("boot", 600)):
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
	var te_zone: int = int(sc.get("te_zone", 0))
	var te_frames: int = int(sc.get("te_frames", 4000))
	var f_used: int = -1
	for f in te_frames:
		_ft_drive(da, 0, int(sc.get("ft_dlg_ans", 1)), f, false)
		_ft_drive(db, 0, int(sc.get("ft_dlg_ans", 1)), f, false)
		ta.frame_no = f
		tb.frame_no = f
		da.frame()
		db.frame()
		if (da.m.u16(0xa133f2) & 1) == 0 and ((da.m.u16(0xa133f2) >> 1) & 7) == 0 and da.m.u16(0xa133f0) >= 1:
			f_used = f
			break
	var t_a: int = int(CustomDuelOps.turn_number(da))
	var t_b: int = int(CustomDuelOps.turn_number(db))
	print("  TE window f%d | A raw=%d turn_number=%d | B raw=%d turn_number=%d" % [f_used,
		da.m.u16(0xa133f0), t_a, db.m.u16(0xa133f0), t_b])
	if CustomDuelOps.zone_id(da, 0, te_zone) == 0:
		print("  !! TE NO MONSTER in the host's zone %d - the fixture did not place one" % te_zone)
		failures += 1
		return
	# Both machines run the effect: each writes the key itself, in its own numbering, and each sends it.
	CustomDuelOps.set_zflag_net(da, 0, te_zone, "cannot_attack_turn", t_a)
	CustomDuelOps.set_zflag_net(db, 1, te_zone, "cannot_attack_turn", t_b)
	for i in 8:
		da.frame()
		db.frame()
	var sa: int = int(CustomDuelOps.zflags(da, 0, te_zone).get("cannot_attack_turn", -1))
	var sb: int = int(CustomDuelOps.zflags(db, 1, te_zone).get("cannot_attack_turn", -1))
	var can_a: bool = CustomCardEffects.can_attack(da, 0, te_zone)
	var can_b: bool = CustomCardEffects.can_attack(db, 1, te_zone)
	print("  TE both machines wrote the key: A wrote %d, B wrote %d" % [t_a, t_b])
	print("  TE after the packets: A stored %d (own value %d), B stored %d (own value %d)" % [sa, t_a, sb, t_b])
	print("  TE readers: A can_attack=%s, B can_attack=%s" % [str(can_a), str(can_b)])
	if sa != t_a:
		print("  !! TE ECHO REGRESSION on A: stored %d, its own value was %d - the peer's copy overwrote the local numbering" % [sa, t_a])
		failures += 1
	if sb != t_b:
		print("  !! TE ECHO REGRESSION on B: stored %d, its own value was %d - the peer's copy overwrote the local numbering" % [sb, t_b])
		failures += 1
	if can_a != can_b:
		print("  !! TE READER DIVERGENCE: A can_attack=%s, B can_attack=%s" % [str(can_a), str(can_b)])
		failures += 1
	if sa == t_a and sb == t_b and can_a == can_b:
		print("  TE GREEN: each machine kept its own value and both readers agree (can_attack=%s)" % str(can_a))

func _core_net(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "core_net")))
	# The mode comes from --game (scenario "game" only as a fallback) and is ASSERTED below: a cell that ran in
	# the wrong game must not report as that game. core_net builds two Core engines, so it is Core-only by construction.
	var cn_game: String = _arg("game", str(sc.get("game", "yugi")))
	# engine_game exists ONLY as the mutation control for the mode guard below: it builds the engines in another
	# game than the one requested, so the guard must go red. No real cell sets it.
	var cn_engine_game: String = str(sc.get("engine_game", cn_game))
	var da: Duel = Duel.create(data, cn_engine_game)
	var db: Duel = Duel.create(data, cn_engine_game)
	if da == null or db == null:
		printerr("core_net: Duel.create failed (check --data)")
		failures += 1
		return
	var cn_got_a: String = "joey" if (da is JoeyPresentationAdapter) else str(da.rules_game)
	var cn_got_b: String = "joey" if (db is JoeyPresentationAdapter) else str(db.rules_game)
	print("  CORE_NET requested=%s got_A=%s got_B=%s" % [cn_game, cn_got_a, cn_got_b])
	if cn_got_a != cn_game or cn_got_b != cn_game:
		print("  !! CORE_NET MODE MISMATCH requested=%s got=%s/%s - this cell did not run in that mode" % [cn_game, cn_got_a, cn_got_b])
		failures += 1
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var hands: Array = sc.get("hand", [[], []])
	var fld: Array = sc.get("field", [[], []])
	var mkdeck := func(own: int, hh: Array, ff: Array) -> Dictionary:
		var main := _filler()
		for id in _ids(hh[own]):
			main.append(id)
		for id in _ids(sc.get("deck_extra", [[], []])[own]):
			main.append(id)
		for e in ff[own]:
			main.append(_id(e["card"]))
		# deck_top is the TOP of the deck: this rig's deck array is drawn from index 0 (a fresh deck prints
		# decktop=<main[0]>), so the listed order is pushed to the FRONT, first entry on top. Without this a
		# deck-search prompt could only ever offer the hand, and the cell read as a fixture problem.
		var dtop: Array = _ids(sc.get("deck_top", [[], []])[own])
		for i in range(dtop.size() - 1, -1, -1):
			main.insert(0, dtop[i])
		return {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	var decksA: Array[Dictionary] = [mkdeck.call(0, hands, fld), mkdeck.call(1, hands, fld)]
	var decksB: Array[Dictionary] = [mkdeck.call(1, hands, fld), mkdeck.call(0, hands, fld)]
	da.start_network(decksA, 0, 1234, ta)
	db.start_network(decksB, 1, 1234, tb)
	var fa := [[], []]
	var fb := [[], []]
	for p in 2:
		for e in fld[p]:
			var ee := {"card": _id(e["card"]), "zone": int(e.get("zone", 0)), "c": int(e.get("c", 0))}
			fa[p].append(ee)
			fb[1 - p].append(ee)
	var hook_picks: Array = sc.get("picks", []).duplicate()
	var hook_log: Array = []
	if sc.has("picks") or sc.get("hook", false):
		CustomDuelOps.net_test_hook = func(kind: String, text: String, extra: Dictionary) -> Dictionary:
			var v: Dictionary = hook_picks.pop_front() if hook_picks.size() > 0 else {"yes": false, "val": -1}
			if v.has("pile_id"):
				v = v.duplicate()
				v["val"] = CustomDuelOps.find_pile_index_by_id(da if int(v.get("who", 0)) == 0 else db, int(v.get("who", 0)) if int(v.get("who", 0)) == 0 else 0, int(extra.get("loc", 13)), int(v["pile_id"]))
			print("  HOOK kind=", kind, " text=", text.substr(0, 40), " opts=", extra.get("declare_options", []).size(), " mode=", extra.get("declare_mode", ""), " -> ", v)
			return v
	else:
		CustomDuelOps.net_test_hook = Callable()
	var wa := da.apply_scenario({"hands": [_ids(hands[0]), _ids(hands[1])], "field": fa, "grave": [_ids(sc.get("grave", [[], []])[0]), _ids(sc.get("grave", [[], []])[1])], "lp": []})
	var wb := db.apply_scenario({"hands": [_ids(hands[1]), _ids(hands[0])], "field": fb, "grave": [_ids(sc.get("grave", [[], []])[1]), _ids(sc.get("grave", [[], []])[0])], "lp": []})
	print("  warn A=", wa, " B=", wb)
	var n := 0
	for i in int(sc.get("boot", 600)):
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
	if int(sc.get("phase", 2)) >= 0:
		_set_phase(da, int(sc.get("phase", 2)))
		_set_phase(db, int(sc.get("phase", 2)))
	if sc.has("turn_no"):
		da.m.set_u16(0xa133f0, int(sc["turn_no"]))
		db.m.set_u16(0xa133f0, int(sc["turn_no"]))
	for i in 60:
		da.frame()
		db.frame()
	if sc.get("bp", false):
		for dd0 in [da, db]:
			dd0.m.set_u8(0xa13402, dd0.m.u8(0xa13402) & 0xfe)
			dd0.m.set_u16(0xa133f2, dd0.m.u16(0xa133f2) & 0x807f)
			dd0.m.set_u8(0xa133fc, 0x15)
			dd0.m.set_u8(0xa16180, 5)
		for _k in 30:
			da.frame()
			db.frame()
	for gp in 2:
		for gid in _ids(sc.get("gy_post", [[], []])[gp]):
			for pair in [[da, gp], [db, 1 - gp]]:
				var dd = pair[0]
				var pp: int = pair[1]
				var st0 = CustomDuelOps.state(dd)
				st0["net_apply"] = int(st0.get("net_apply", 0)) + 1
				var di: int = CustomDuelOps.find_pile_index_by_id(dd, pp, 13, gid)
				if di >= 0:
					CustomDuelOps.move_pile_card(dd, pp, 13, di, pp, 14)
				st0["net_apply"] = int(st0.get("net_apply", 0)) - 1
	for _k in 30:
		da.frame()
		db.frame()
	print("  A: ", _state(da))
	print("  B: ", _state(db))
	# --- TWO-CLIENT STANDARD (scope 7): the baseline the drive is measured against. Taken after every
	# fixture write (apply_scenario, gy_post, boot) and before the first drive frame, so the delta below
	# cannot contain the fixture's own setup: that setup is in both snapshots and cancels. Both signatures
	# are canonicalised into A's player space, so A's and B's compare key by key.
	var tc_base_a: Dictionary = _tc_sig(da, false)
	var tc_base_b: Dictionary = _tc_sig(db, true)
	var tc_pk0: int = ta.log.size() + tb.log.size()
	var cid: int = _id(sc["card"])
	var hi: int = CustomDuelOps.find_pile_index_by_id(da, 0, 11, cid)
	var hv := {"p": 0, "loc": 11, "i": hi, "card": da.f541a90(0, 11, hi)}
	if sc.has("src_zone"):
		hv = {"p": 0, "loc": 0, "i": int(sc["src_zone"]), "card": da.f541a90(0, 0, int(sc["src_zone"]))}
	if sc.has("ss_loc"):
		var sloc: int = int(sc["ss_loc"])
		var si: int = CustomDuelOps.find_pile_index_by_id(da, 0, sloc, cid)
		print("  SS idx=%d loc=%d" % [si, sloc])
		print("  SS ->", CustomDuelOps.special_summon_from_pile(da, 0, sloc, si, 0))
	var budget := int(sc.get("clicks", 4))
	var cmask := int(sc.get("click_mask", 8))
	var tgi := 0
	var synth_out: Array = []
	var synth: Array = sc.get("synth", [])
	var bbusy: Array = sc.get("b_busy", [])
	var t_start := Time.get_ticks_msec()
	if sc.get("mute_b", false):
		CustomDuelOps.state(db)["net_req_busy"] = true
	for f in int(sc.get("frames", 400)):
		ta.frame_no = 1000 + f
		tb.frame_no = 1000 + f
		for op in synth:
			if int(op.get("at", 0)) == f:
				_synth_op(da, db, op, synth_out)
		if bbusy.size() == 2:
			if f == int(bbusy[0]):
				db.dialog_open = {"busy": 1}
			if f == int(bbusy[1]):
				db.dialog_open = {}
		if sc.has("reopen_at") and f == int(sc["reopen_at"]):
			ta.terminated = false
			tb.terminated = false
		if sc.has("unmute_at") and f == int(sc["unmute_at"]):
			CustomDuelOps.state(db)["net_req_busy"] = false
		if sc.has("close_at") and f == int(sc["close_at"]):
			ta.terminated = true
			tb.terminated = true
		if sc.has("wall_ms"):
			OS.delay_msec(10)
			if Time.get_ticks_msec() - t_start > int(sc["wall_ms"]):
				print("  WALL end f%d elapsed=%d" % [f, Time.get_ticks_msec() - t_start])
				break
		if f % int(sc.get("every", 80)) == 0:
			print("  f%d WAITING A=%s B_inq=%d B_busy=%s" % [f, str(CustomDuelOps.net_wait_pending(da)), (CustomDuelOps.state(db).get("net_req_in", []) as Array).size(), str(CustomDuelOps.state(db).get("net_req_busy", false))])
		var ea := -1
		var eb := -1
		for en in sc.get("ends", []):
			var ef: int = int(en["at"])
			if f >= ef and f < ef + 3:
				if str(en.get("side", "a")) == "a": ea = int(en.get("idx", 5))
				else: eb = int(en.get("idx", 5))
		if ea >= 0 and f % 3 == 0: print("  f%d A end-phase click idx %d turn=%d phase=%d" % [f, ea, CustomDuelOps.turn_number(da), (da.m.u16(0xa133f2) >> 1) & 7])
		if eb >= 0 and f % 3 == 0: print("  f%d B end-phase click idx %d turn=%d phase=%d" % [f, eb, CustomDuelOps.turn_number(db), (db.m.u16(0xa133f2) >> 1) & 7])
		da.set_frame_input(0x201 if ea >= 0 else 0, 0, hv if ea < 0 else {}, ea)
		da.frame()
		db.set_frame_input(0x201 if eb >= 0 else 0, 0, {}, eb)
		db.frame()
		var mk: int = da.m.u16(0xa1340a)
		if (mk & cmask) != 0 and budget > 0 and f % int(sc.get("click_gap", 1)) == 0:
			da.set_frame_input(int(sc.get("click_val", 0x200)), 0, hv, -1)
			da.frame()
			budget -= 1
			print("  f%d A click mask 0x%x" % [f, mk])
		if sc.has("atk_tgt"):
			var at_: Dictionary = sc["atk_tgt"]
			var at0: int = int(at_.get("at", 10))
			if f >= at0 and f < at0 + int(at_.get("len", 6)):
				var ath := {"p": int(at_.get("p", 1)), "loc": int(at_.get("loc", 0)), "i": int(at_.get("i", 0)), "card": da.f541a90(int(at_.get("p", 1)), int(at_.get("z", 0)), 0)}
				if f == at0 + 2 or f == at0 + 3:
					da.set_frame_input(0x200, 0, ath, -1)
					da.frame()
					print("  f%d ATK_TGT click %s mask=0x%x" % [f, str(ath), da.m.u16(0xa1340a)])
				else:
					da.set_frame_input(0, 0, ath, -1)
					da.frame()
		if sc.has("phase2") and f == int(sc["phase2"].get("at", 250)):
			var p2: Dictionary = sc["phase2"]
			var hi2: int = CustomDuelOps.find_pile_index_by_id(da, 0, 11, _id(p2["card"]))
			hv = {"p": 0, "loc": 11, "i": hi2, "card": da.f541a90(0, 11, hi2)}
			budget = 4
			cmask = int(p2.get("click_mask", 1))
			sc = sc.duplicate()
			sc["targets"] = p2.get("targets", [])
			tgi = 0
			print("  f%d PHASE2 click %s hi=%d" % [f, str(p2["card"]), hi2])
		if da.ui_target_selection_mask != 0 and sc.has("targets") and sc["targets"].size() > 0:
			var tgl: Array = sc["targets"]
			var tg: Dictionary = tgl[tgi % tgl.size()]
			tgi += 1
			var th := {"p": int(tg["p"]), "loc": int(tg.get("loc", 0)), "i": int(tg["i"]), "card": da.f541a90(int(tg["p"]), int(tg["z"]), 0)}
			print("  f%d A target select mask=0x%x -> %s" % [f, da.ui_target_selection_mask, str(th)])
			da.set_frame_input(0, 0, th, -1)
			da.frame()
			da.set_frame_input(0x200, 0, th, -1)
			da.frame()
		for d in [da, db]:
			if not d.ui_pending.is_empty():
				print("  f%d %s ui_pending %s" % [f, "A" if d == da else "B", str(d.ui_pending).substr(0, 150)])
				d.ui_answer(int(sc.get("pend_ans", 1)))
		for d in [da, db]:
			if d == db and bbusy.size() == 2 and f >= int(bbusy[0]) and f < int(bbusy[1]):
				continue
			if not d.dialog_open.is_empty():
				print("  f%d %s dialog %s -> 1" % [f, "A" if d == da else "B", str(d.dialog_open).substr(0, 100)])
				d.answer_dialog(1)
			if not d.list_open.is_empty():
				if d.list_open.get("closing", false):
					d.list_gone()
				else:
					print("  f%d %s list %s" % [f, "A" if d == da else "B", str(d.list_open).substr(0, 100)])
					d.list_close(0)
		if sc.get("trace", false):
			for tpair in [["A", da], ["B", db]]:
				var td = tpair[1]
				var tz := ""
				for tq in 2:
					for tk in 11:
						var tidx: int = CustomDuelOps.zone_idx(td, tq, tk)
						if tidx != 0:
							tz += " p%dz%d=%d" % [tq, tk, CustomDuelOps.raw_id(td, tidx)]
				var tdeck := "%d/%d" % [CustomDuelOps.pile_count(td, 0, 13), CustomDuelOps.pile_count(td, 1, 13)]
				var tsum: String = tz + " deck=" + tdeck
				var rkey: String = "_tr_n" + str(tpair[0])
				var lkey: String = "_tr_l" + str(tpair[0])
				var skey: String = "_tr_s" + str(tpair[0])
				var rn: int = int(sc.get(rkey, 0))
				var cmds: Array = td.recorded
				var newc := ""
				while rn < cmds.size():
					newc += " [k=%x a=%x b=%x c=%x]" % [cmds[rn][0], cmds[rn][1], cmds[rn][2], cmds[rn][3]]
					rn += 1
				sc[rkey] = rn
				var newl := ""
				if tsum != str(sc.get(skey, "")) or newc != "" or newl != "":
					sc[skey] = tsum
					print("  TRACE f%d %s zones:%s | cmds:%s | log:%s" % [f, tpair[0], tsum, newc, newl])
		if f < 400 and (f % 10 == 0 or f < 5):
			print("  DBG f%d A mask=0x%x tsm=0x%x a15fe0=%x a16090=%x a13426=%x | B mask=0x%x tsm=0x%x a15fe0=%x a16090=%x a13426=%x" % [f, da.m.u16(0xa1340a), da.ui_target_selection_mask, da.m.u8(0xa15fe0), da.m.u8(0xa16090), da.m.u8(0xa13426), db.m.u16(0xa1340a), db.ui_target_selection_mask, db.m.u8(0xa15fe0), db.m.u8(0xa16090), db.m.u8(0xa13426)])
			print("  DBG2 f%d A st=%d h=%d flags=0x%x ph=0x%x a1340c=%d a13408=0x%x | B st=%d h=%d" % [f, da.m.u8(0xa133f4), da.m.u8(0xa16180), da.m.u32(0xa114c0), da.m.u16(0xa133f2), da.m.u8(0xa1340c), da.m.u32(0xa13408), db.m.u8(0xa133f4), db.m.u8(0xa16180)])
		if f % int(sc.get("every", 80)) == 0:
			print("  f%d A: %s" % [f, _state(da)])
			print("  f%d B: %s" % [f, _state(db)])
	var _cnt := {}
	for l in ta.log + tb.log:
		var k: String = str(l).split(" ")[1] + " " + str(l).split(" ")[2] + " " + str(l).split(" ")[3]
		_cnt[k] = int(_cnt.get(k, 0)) + 1
	for so in synth_out:
		print("  SYNTHOUT ", so)
	print("  PKTS ", _cnt)
	var _dk := func(d, who: String) -> void:
		for pp in 2:
			var ids := []
			for i in CustomDuelOps.pile_count(d, pp, 13):
				ids.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, pp, 13, i)))
			var gy := []
			for i in CustomDuelOps.pile_count(d, pp, 14):
				gy.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, pp, 14, i)))
			var hd := []
			for i in CustomDuelOps.pile_count(d, pp, 11):
				hd.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, pp, 11, i)))
			print("  ORD %s P%d deck=%s gyo=%s hando=%s" % [who, pp, str(ids), str(gy), str(hd)])
	_dk.call(da, "A")
	_dk.call(db, "B")
	if sc.get("art", false):
		for pair in [["A", da], ["B", db]]:
			var vv = pair[1]
			for pp in 2:
				for z in 5:
					var zb: int = DuelMem.zone(pp, z)
					var zi: int = vv.m.u16(zb) & 0xfff
					if zi != 0:
						var rid: int = vv.cards.id_of(zi)
						print("  ARTC %s p%d z%d idx=%d flagsbyte6=0x%x id_of=%d" % [pair[0], pp, z, zi, vv.m.u8(zb + 6), rid])
		for tag in ["A", "B"]:
			var dd: Duel = da if tag == "A" else db
			for c in dd.recorded.slice(0, 60):
				print("  REC %s op=0x%x a=0x%x b=0x%x c=0x%x" % [tag, c[0], c[1], c[2], c[3]])
	_zdump("A", da)
	_zdump("B", db)
	# PROMPT PUMP on the owner engine with the peer live: trigger the prompt, answer it through the rig's hook
	# (picks, which chooses a list row by val), then let both engines run. "pump": {"destroy": {"p","z","by_battle"},
	# "frames"}. expect_pump is the same query-name/value dict as expect_declare, checked on the owner engine.
	if sc.has("pump"):
		var pu: Dictionary = sc["pump"]
		if pu.has("destroy"):
			var pd: Dictionary = pu["destroy"]
			var pp2: int = int(pd.get("p", 0))
			var pz2: int = int(pd.get("z", 0))
			var pid2: int = CustomDuelOps.zone_id(da, pp2, pz2)
			var pb2: bool = bool(pd.get("by_battle", true))
			CustomDuelOps.destroy_zone(da, pp2, pz2, pb2)
			print("  PUMP destroy p=%d z=%d id=%d by_battle=%s" % [pp2, pz2, pid2, str(pb2)])
			if pid2 != 0:
				CustomCardEffects.on_destroyed(da, pp2, pid2, pb2, false)
		for _pf in int(pu.get("frames", 150)):
			ta.frame_no = 3000 + _pf
			tb.frame_no = 3000 + _pf
			da.frame()
			db.frame()
		print("  PUMP after A: %s" % _state(da))
		print("  PUMP after B: %s" % _state(db))
		if sc.has("expect_pump"):
			for pk2 in (sc["expect_pump"] as Dictionary):
				var w2: Variant = sc["expect_pump"][pk2]
				var g2: Variant = _query(da, str(pk2))
				_asserted += 1
				if _same(g2, w2):
					print("  PUMP ok %s == %s" % [str(pk2), str(g2)])
				else:
					print("  !! PUMP expect %s == %s, got %s" % [str(pk2), str(w2), str(g2)])
					failures += 1
	# ATTACK DECLARATION through the engine's real path, on the owner engine with the peer live. This is the
	# folded-in form of the old single-engine net_attack: a "targeted for an attack" trigger effect (Mirror Force
	# Dragon 2616 and friends) resolves here, and the mirror assert below proves the peer holds the same result.
	# Keys: declare {p, z, dz (-1 = direct), frames}, expect_declare {"<query>": <value>} checked on the owner.
	# ROUND 4, F17: expect_pump and expect_declare are only read inside their driver block, so a fixture could declare
	# one with no pump/declare block and the claim was silently unread (K-f). Named and failed instead.
	if sc.has("expect_pump") and not sc.has("pump"):
		print("  !! expect_pump declared with no pump block: the claim was never read, so nothing it names was measured")
		failures += 1
	if sc.has("expect_declare") and not sc.has("declare"):
		print("  !! expect_declare declared with no declare block: the claim was never read, so nothing it names was measured")
		failures += 1
	if sc.has("declare"):
		var dc: Dictionary = sc["declare"]
		var dp_: int = int(dc.get("p", 0))
		var dz_: int = int(dc.get("z", 0))
		var ddz: int = int(dc.get("dz", -1))
		var dres: bool = CustomCardEffects.on_attack_declare(da, dp_, dz_, 1 - dp_, ddz)
		print("  DECLARE p=%d z=%d dz=%d -> %s" % [dp_, dz_, ddz, str(dres)])
		for _df in int(dc.get("frames", 120)):
			ta.frame_no = 2000 + _df
			tb.frame_no = 2000 + _df
			da.frame()
			db.frame()
		print("  DECLARE after A: %s" % _state(da))
		print("  DECLARE after B: %s" % _state(db))
		if sc.has("expect_declare"):
			for dk in (sc["expect_declare"] as Dictionary):
				var want_d: Variant = sc["expect_declare"][dk]
				var got_d: Variant = _query(da, str(dk))
				_asserted += 1
				if _same(got_d, want_d):
					print("  DECLARE ok %s == %s" % [str(dk), str(got_d)])
				else:
					print("  !! DECLARE expect %s == %s, got %s" % [str(dk), str(want_d), str(got_d)])
					failures += 1
	# --- TWO-CLIENT STANDARD (scope 7). The peer's engine must hold the same duel from its own side, and
	# the comparison must be a DELTA against the pre-drive baseline, over both sides, after a drain to
	# quiescence, with the packet evidence attached: a change that appears on both machines with nothing on
	# the wire is the fixture writing both machines, not the game. README "The two-client standard" carries
	# the reasoning, the window numbers and the audit.
	# mirror_break comes from THIS scenario's dictionary only (no static, no carry-over). It takes true (LP)
	# or {"dim": "lp" | "field" | "gy" | "hand"}, so each arm of the compare has its own control.
	var mb_raw: Variant = sc.get("mirror_break", false)
	var mb_on: bool = (mb_raw == true) or typeof(mb_raw) == TYPE_DICTIONARY
	if mb_on:
		var mb: Dictionary = mb_raw if typeof(mb_raw) == TYPE_DICTIONARY else {}
		var mbdim: String = str(mb.get("dim", "lp"))
		_tc_mutate(db, 1, mbdim)
		print("  TC MUTATION: B player 1 %s perturbed (control run, must go red)" % mbdim)
	var tc_cap: int = int(sc.get("tc_window", TC_WINDOW_LOOP))
	var tc_drain: int = _tc_drain(ta, tb, da, db, tc_cap, TC_WINDOW_MS)
	_tc_end(da, db, sc, tc_base_a, tc_base_b, tc_pk0, ta, tb, tc_drain, tc_cap)
	print("  END A: ", _state(da))
	print("  END B: ", _state(db))
	if sc.get("dump_cmds", false):
		for tag in ["A", "B"]:
			var d: Duel = da if tag == "A" else db
			var t := "  CMDS %s n=%d:" % [tag, d.recorded.size()]
			for c in d.recorded:
				t += " [%x %x %x %x]" % [c[0], c[1], c[2], c[3]]
			print(t)
	print("  mismatches A=", da.mismatches.size(), " B=", db.mismatches.size(), " unported A=", da.unported_calls, " B=", db.unported_calls)
	print("  packets A: ", ta.log.size(), " B: ", tb.log.size())
	if sc.get("dump_packets", false):
		for l in ta.log + tb.log:
			print("    ", l)
	print("  a16090 A=", da.m.u8(0xa16090), " B=", db.m.u8(0xa16090), " a13412 A=", da.m.u8(0xa13412), " B=", db.m.u8(0xa13412), " run A=", da.is_running(), " B=", db.is_running(), " qcount A=", da.m.u16(DuelMem.QUEUE_COUNT), " B=", db.m.u16(DuelMem.QUEUE_COUNT))

func _ct_views(tag: String, va: JoeyPresentationAdapter, vb: JoeyPresentationAdapter) -> void:
	for v in [va, vb]:
		v.synchronize_view()
		var eng = v.engine
		var t := "  CTN [%s] machine local=%d ENG:" % [tag, v.local_native_player]
		for q in 2:
			for k in 5:
				var zid: int = CustomDuelOps.zone_id(eng, q, k)
				if zid != 0:
					t += " e%d.z%d=%d" % [q, k, zid]
		t += " gy=%d/%d | VIEW:" % [CustomDuelOps.pile_count(eng, 0, 14), CustomDuelOps.pile_count(eng, 1, 14)]
		for q in 2:
			for k in 5:
				var raw: int = v.m.u32(DuelMem.zone(q, k))
				if raw != 0:
					t += " v%d.z%d=%x" % [q, k, raw]
		print(t)

func _ct_frames(n: int, ta, tb, va: JoeyPresentationAdapter, vb: JoeyPresentationAdapter, base: int, relay: bool) -> void:
	for i in n:
		ta.frame_no = base + i
		tb.frame_no = base + i
		if relay:
			ta.pump()
			tb.pump()
			OS.delay_msec(4)
		va.frame()
		vb.frame()


## 2 Joey machines (loop or relay), control change + tribute of the stolen monster done on both in lockstep.
## Keys: cc (card id for a custom resolve, or "native"), victim (engine player holding the monster, default 1), stolen_id (47), thief_id (2561).

func _ct_net(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "ct_net")))
	# A previous cell's prompt hook must not answer this rig's prompts: _core_net installs one and
	# never clears it before returning, and _scenario's clear (duel_harness.gd:1970) is not reached
	# for a two-machine cell.
	CustomDuelOps.net_test_hook = Callable()
	var va := JoeyPresentationAdapter.create_native(data)
	var vb := JoeyPresentationAdapter.create_native(data)
	var relay: bool = str(sc.get("transport", "loop")) == "relay"
	var ta = RelayT.new() if relay else LoopT.new()
	var tb = RelayT.new() if relay else LoopT.new()
	ta.is_host = true
	ta.tag = "A(host)"
	tb.tag = "B(guest)"
	if relay:
		var room_url: String = str(sc.get("url", ""))
		ta.pname = "harness-a"
		tb.pname = "harness-b"
		ta.pool = str(sc.get("pool", "sandbox"))
		tb.pool = ta.pool
		ta.open(room_url)
		var t0 := Time.get_ticks_msec()
		while ta.code == "" and ta.err == "" and Time.get_ticks_msec() - t0 < 70000:
			ta.pump()
			OS.delay_msec(50)
		if ta.code == "":
			printerr("relay host failed ", ta.err)
			failures += 1
			return
		tb.join_code = ta.code
		tb.open(room_url)
		t0 = Time.get_ticks_msec()
		while not (ta.paired and tb.paired) and ta.err == "" and tb.err == "" and Time.get_ticks_msec() - t0 < 30000:
			ta.pump()
			tb.pump()
			OS.delay_msec(50)
		if not (ta.paired and tb.paired):
			printerr("relay pair failed")
			failures += 1
			return
	else:
		ta.peer = tb
		tb.peer = ta
	var stolen: int = int(sc.get("stolen_id", 47))
	var thief_id: int = int(sc.get("thief_id", 2561))
	var decks: Array[Dictionary] = []
	for _p in 2:
		var main := _filler()
		for id in [stolen, stolen, thief_id, thief_id]:
			main.append(id)
		for id in sc.get("extra", []):
			main.append(int(id))
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	va.start_network(decks, 0, 1234, ta)
	vb.start_network(decks, 0, 1234, tb)
	_ct_frames(int(sc.get("boot", 1500)), ta, tb, va, vb, 0, relay)
	var fno := int(sc.get("boot", 1500))
	var vic: int = int(sc.get("victim", 1))
	var thief: int = 1 - vic
	# stage identically on both engines (direct calls)
	for v in [va, vb]:
		var eng = v.engine
		var plan := [[vic, stolen], [vic, stolen], [thief, thief_id]]
		for e in plan:
			var ji: int = CustomDuelOps.find_pile_index_by_id(eng, e[0], 13, e[1])
			if ji < 0:
				ji = CustomDuelOps.find_pile_index_by_id(eng, e[0], 11, e[1])
				if ji >= 0:
					CustomDuelOps.move_pile_card(eng, e[0], 11, ji, e[0], 13)
					ji = CustomDuelOps.find_pile_index_by_id(eng, e[0], 13, e[1])
			var h: int = CustomDuelOps.move_pile_card(eng, e[0], 13, ji, e[0], 11) if ji >= 0 else -1
			var hi2: int = CustomDuelOps.find_pile_index_by_id(eng, e[0], 11, e[1])
			var jz: int = CustomDuelOps.special_summon_from_pile(eng, e[0], 11, hi2, e[0], true, false)
			if jz >= 0:
				var ja: int = CustomDuelOps.zone_addr(eng, e[0], jz)
				eng.m.set_u8(ja + 6, (eng.m.u8(ja + 6) & ~3) | 2)
	_ct_frames(int(sc.get("gap", 120)), ta, tb, va, vb, fno, relay)
	fno += 120
	_ct_views("staged", va, vb)
	# --- TWO-CLIENT STANDARD (scope 7): baseline after the staging block, before the first control step.
	_tc_precheck(va, vb, sc)
	var tc_base_a: Dictionary = _tc_sig(va.engine, false)
	var tc_base_b: Dictionary = _tc_sig(vb.engine, true)
	var tc_pk0: int = ta.log.size() + tb.log.size()
	if sc.has("spell"):
		# native spell resolved on both machines in lockstep (f59de30), caster = engine player `thief`
		var spell: int = int(sc["spell"])
		var cast: int = int(sc.get("caster", thief))
		for v in [va, vb]:
			var eng = v.engine
			var ji: int = CustomDuelOps.find_pile_index_by_id(eng, cast, 13, spell)
			if ji >= 0:
				CustomDuelOps.move_pile_card(eng, cast, 13, ji, cast, 11)
		for v in [va, vb]:
			var eng = v.engine
			var pi2: int = CustomDuelOps.find_pile_index_by_id(eng, cast, 11, spell)
			var eidx: int = CustomDuelOps.pile_idx(eng, cast, 11, pi2)
			var at: int = eng.m.local(20)
			eng.m.set_u16(at, eidx)
			eng.m.set_u16(at + 2, (cast & 1) | (11 << 1) | (pi2 << 6))
			eng.m.set_u16(at + 4, 0)
			print("  CTN spell idx=", eidx, " eff=0x%x" % (eng.effect_card_id(eidx) & 0xffff), " machine local=", v.local_native_player)
		for it in 12:
			for v in [va, vb]:
				var eng = v.engine
				var at: int = eng.m.local(20)
				var rr: int = eng.f59de30(at, 0)
				print("   it%d local=%d rr=%d" % [it, v.local_native_player, rr])
			_ct_frames(40, ta, tb, va, vb, fno, relay)
			fno += 40
		_ct_frames(200, ta, tb, va, vb, fno, relay)
		_ct_views("after spell", va, vb)
		var tc_cap_s: int = int(sc.get("tc_window", TC_WINDOW_LOOP))
		var tc_drain_s: int = _tc_drain(ta, tb, va.engine, vb.engine, tc_cap_s, TC_WINDOW_MS)
		_tc_end(va.engine, vb.engine, sc, tc_base_a, tc_base_b, tc_pk0, ta, tb, tc_drain_s, tc_cap_s)
		return
	var cc = sc.get("cc", "native")
	var rec_dump := func(tag: String, v: JoeyPresentationAdapter) -> void:
		var t := "  CTN REC %s local=%d n=%d:" % [tag, v.local_native_player, v.engine.recorded.size()]
		for c in v.engine.recorded.slice(0, 14):
			t += " [%x %x %x %x]" % [c[0], c[1], c[2], c[3]]
		print(t)
	for v in [va, vb]:
		v.engine.recorded.clear()
	for v in [va, vb]:
		var eng = v.engine
		var vz := -1
		for k in 5:
			if CustomDuelOps.zone_id(eng, vic, k) == stolen:
				vz = k
				break
		if str(cc) == "native":
			var fz2 := -1
			for k in 5:
				if CustomDuelOps.zone_id(eng, thief, k) == 0:
					fz2 = k
					break
			eng.f575750(vic, ((vz & 0xff) << 8) | (vic & 1), ((fz2 & 0xff) << 8) | (thief & 1))
		else:
			var hd: bool = CustomCardEffects.resolve_chain_link(eng, thief, int(cc), 11, -1, {})
			print("  CTN resolve ", cc, " handled=", hd)
	for v in [va, vb]:
		rec_dump.call("control(pre-frames)", v)
	_ct_frames(int(sc.get("settle", 200)), ta, tb, va, vb, fno, relay)
	fno += 200
	for v in [va, vb]:
		rec_dump.call("control(post-frames)", v)
	_ct_views("after control", va, vb)
	for v in [va, vb]:
		var eng = v.engine
		for k in 5:
			if CustomDuelOps.zone_id(eng, thief, k) == stolen:
				print("  CTN tribute ", CustomDuelOps.tribute_zone(eng, thief, k))
				break
	_ct_frames(int(sc.get("settle", 200)), ta, tb, va, vb, fno, relay)
	fno += 200
	_ct_views("after tribute", va, vb)
	for v in [va, vb]:
		CustomCardEffects.on_phase_tick(v.engine, thief, CustomDuelOps.PHASE_EP)
	_ct_frames(int(sc.get("settle", 200)), ta, tb, va, vb, fno, relay)
	_ct_views("after EP tick", va, vb)
	# --- TWO-CLIENT STANDARD (scope 7): the verdict this rig never had. It printed two states and returned.
	var tc_cap: int = int(sc.get("tc_window", TC_WINDOW_LOOP))
	var tc_drain: int = _tc_drain(ta, tb, va.engine, vb.engine, tc_cap, TC_WINDOW_MS)
	_tc_end(va.engine, vb.engine, sc, tc_base_a, tc_base_b, tc_pk0, ta, tb, tc_drain, tc_cap)

func _joey_net(data: String, sc: Dictionary) -> void:
	ran += 1
	print("=== %s" % str(sc.get("name", "joey_net")))
	var va := JoeyPresentationAdapter.create_native(data)
	var vb := JoeyPresentationAdapter.create_native(data)
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var hands: Array = sc.get("hand", [[], []])
	var mk := func(own: int) -> Dictionary:
		var main := _filler()
		for id in _ids(hands[own]):
			main.append(id)
		for id in _ids(sc.get("deck_extra", [[], []])[own]):
			main.append(id)
		return {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	var dA: Array[Dictionary] = [mk.call(0), mk.call(1)]
	var dB: Array[Dictionary] = [mk.call(1), mk.call(0)]
	va.start_network(dA, 0, 1234, ta)
	vb.start_network(dB, 0, 1234, tb)
	var hook_picks: Array = sc.get("picks", []).duplicate()
	if sc.has("picks"):
		CustomDuelOps.net_test_hook = func(kind: String, text: String, extra: Dictionary) -> Dictionary:
			var v: Dictionary = hook_picks.pop_front() if hook_picks.size() > 0 else {"yes": false, "val": -1}
			if v.has("pile_id"):
				v = v.duplicate()
				v["val"] = CustomDuelOps.find_pile_index_by_id(va.engine, va.local_native_player, int(extra.get("loc", 13)), int(v["pile_id"]))
			print("  HOOK kind=", kind, " text=", text.substr(0, 40), " -> ", v)
			return v
	else:
		CustomDuelOps.net_test_hook = Callable()
	for i in int(sc.get("boot", 3000)):
		ta.frame_no = i
		tb.frame_no = i
		va.frame()
		vb.frame()
	var ea = va.engine
	var eb = vb.engine
	if sc.has("field") or sc.has("grave"):
		var fld: Array = sc.get("field", [[], []])
		var fa := [[], []]
		var fb := [[], []]
		for p in 2:
			for e in fld[p]:
				var ee := {"card": _id(e["card"]), "zone": int(e.get("zone", 0)), "c": int(e.get("c", 0))}
				fa[p].append(ee)
				fb[1 - p].append(ee)
		var gr: Array = sc.get("grave", [[], []])
		print("  warn A=", va.apply_scenario({"hands": [_ids(hands[0]), _ids(hands[1])], "field": fa, "grave": [_ids(gr[0]), _ids(gr[1])], "lp": []}), " B=", vb.apply_scenario({"hands": [_ids(hands[1]), _ids(hands[0])], "field": fb, "grave": [_ids(gr[1]), _ids(gr[0])], "lp": []}))
		for i in 120:
			ta.frame_no = 3500 + i
			tb.frame_no = 3500 + i
			va.frame()
			vb.frame()
	# --- TWO-CLIENT STANDARD (scope 7): baseline after boot and after the fixture's placement.
	_tc_precheck(va, vb, sc)
	var tc_base_a: Dictionary = _tc_sig(va.engine, false)
	var tc_base_b: Dictionary = _tc_sig(vb.engine, true)
	var tc_pk0: int = ta.log.size() + tb.log.size()
	print("  A native=", va.local_native_player, " B native=", vb.local_native_player)
	for sm in sc.get("ss", []):
		var se = ea if str(sm.get("side", "a")) == "a" else eb
		var sv = va if se == ea else vb
		var sp: int = sv.local_native_player
		var sid: int = _id(sm["card"])
		var sidx: int = CustomDuelOps.find_pile_index_by_id(se, sp, 13, sid)
		print("  SS side=%s card=%d deck_i=%d -> %s" % [str(sm.get("side", "a")), sid, sidx, str(CustomDuelOps.special_summon_from_pile(se, sp, 13, sidx, sp)) if sidx >= 0 else "none"])
		if sidx < 0:
			var hidx: int = CustomDuelOps.find_pile_index_by_id(se, sp, 11, sid)
			print("  SS fallback hand_i=%d -> %s" % [hidx, str(CustomDuelOps.special_summon_from_pile(se, sp, 11, hidx, sp)) if hidx >= 0 else "none"])
		for i in 60:
			ta.frame_no = 3600 + i
			tb.frame_no = 3600 + i
			va.frame()
			vb.frame()
	print("  after boot A: ", _state(ea))
	print("  after boot B: ", _state(eb))
	var cid := 0
	var ownv = va
	var oe = va.engine
	var op := 0
	if not sc.has("synth"):
		cid = _id(sc["card"])
		ownv = va if str(sc.get("owner", "a")) == "a" else vb
		oe = ownv.engine
		op = ownv.local_native_player
		var pi: int = CustomDuelOps.find_pile_index_by_id(oe, op, 11, cid)
		print("  owner p=", op, " pile_i=", pi)
		if pi < 0:
			failures += 1
			return
		var eidx: int = CustomDuelOps.pile_idx(oe, op, 11, pi)
		oe.m.set_u16(0xa5780a, (11 << 9) | (op << 8))
		oe.m.set_u16(0xa57802, eidx)
		oe.m.set_u8(0xa5780c, pi)
		oe.m.set_u16(0xa57804, (oe.m.u16(0xa57804) & 0xff87) | (3 << 3) | 4)
		print("  DBG card=", oe.m.u16(0xa57802), " type=", oe.f4025d0(oe.m.u16(0xa57802)) & 0xffff, " canact=", CustomCardEffects.can_activate(oe, op, cid, CustomDuelOps.LOC_HAND, pi, {"pile_i": pi}), " a57804=", oe.m.u16(0xa57804), " a5780a=", oe.m.u16(0xa5780a))
		print("  DBG2 locked=", CustomDuelOps.activation_locked(oe, op), " handles=", CustomCardEffects.handles(cid), " m1=", CustomEffectsMonsters1.handles(cid), " hopt=", CustomDuelOps.can_hopt(oe, op, 2543), " cnt=", CustomDuelOps.pile_count(oe, op, 11), " joey=", CustomDuelOps.is_joey(oe), " phase=", CustomDuelOps.phase(oe))
		var r = oe.f5b8c60()
		print("  f5b8c60 -> ", r)
		if sc.get("two_step", false):
			for i in 200:
				ta.frame_no = 4000 + i
				tb.frame_no = 4000 + i
				va.frame()
				vb.frame()
			var zi := -1
			for k in 5:
				if CustomDuelOps.zone_idx(oe, op, 5 + k) != 0:
					zi = k
			print("  set zone=", zi, " state ", _state(oe))
			if zi >= 0:
				oe.m.set_u16(0xa5780a, (5 << 9) | (op << 8))
				oe.m.set_u16(0xa57802, CustomDuelOps.zone_idx(oe, op, 5 + zi))
				oe.m.set_u8(0xa5780c, zi)
				oe.m.set_u16(0xa57804, (oe.m.u16(0xa57804) & 0xff87) | (3 << 3) | 4)
				print("  f5b8c60(2) -> ", oe.f5b8c60())
				print("  CHAIN after act: a55c80=%d a55c84=%d a58260=0x%x" % [oe.m.u16(0xa55c80), oe.m.u16(0xa55c84), oe.m.u32(0xa58260)])
				for i2 in int(sc.get("act_frames", 400)):
					ta.frame_no = 5000 + i2
					tb.frame_no = 5000 + i2
					va.frame()
					vb.frame()
					for v2 in [va, vb]:
						if v2.dialog_open is Dictionary and not v2.dialog_open.is_empty():
							var dk: String = str(v2.dialog_open).substr(0, 120)
							if dk != str(sc.get("_lastdlg_" + ("A" if v2 == va else "B"), "")):
								print("  ACT f%d %s dialog %s" % [i2, "A" if v2 == va else "B", dk])
								sc["_lastdlg_" + ("A" if v2 == va else "B")] = dk
							if v2.dialog_open.get("closing", false):
								v2.dialog_gone()
							elif not sc.get("act_noclose", false):
								v2.dialog_close(int(sc.get("act_dlg", 0)))
					if sc.has("act_tgt") and sc["act_tgt"].get("raw", true):
						# what the target prompt writes when the player taps the monster (as in "resolve")
						oe.m.set_u32(0xa55044, 1 - op)
						oe.m.set_u32(0xa5504c, int(sc["act_tgt"].get("z", 0)))
						oe.m.set_u32(0xa55048, 0)
					if sc.has("act_tgt") and va.ui_target_selection_mask != 0:
						var atz: int = int(sc["act_tgt"].get("z", 0))
						var ath := {"p": 1, "loc": 0, "i": atz, "card": va.f541a90(1, atz, 0)}
						if not sc.has("_tgt_logged"):
							sc["_tgt_logged"] = true
							print("  ACT f%d target mask=0x%x click %s" % [i2, va.ui_target_selection_mask, str(ath)])
						va.set_frame_input(0, 0, ath, -1)
						va.frame()
						va.set_frame_input(0x200, 0, ath, -1)
						va.frame()
						va.set_frame_input(0, 0, {}, -1)
					if i2 % 100 == 50:
						print("  ACTDBG f%d A: c86=0x%x a58260=0x%x c94=0x%x ce8=0x%x mode=0x%x wait=%s | B: c80=%d c84=%d c86=0x%x wait=%s dlgA=%s dlgB=%s" % [i2, oe.m.u16(0xa55c86), oe.m.u32(0xa58260), oe.m.u32(0xa55c94), oe.m.u32(0xa55ce8), oe.m.u32(JoeyMem.MODE), str(CustomDuelOps.net_wait_pending(ea)), eb.m.u16(0xa55c80), eb.m.u16(0xa55c84), eb.m.u16(0xa55c86), str(CustomDuelOps.net_wait_pending(eb)), str(va.dialog_open).substr(0,60), str(vb.dialog_open).substr(0,60)])
						var ent := ""
						for q in 20: ent += "%02x" % oe.m.u8(0xa55b40 + q)
						print("  ACTDBG entry0=", ent, " list=", str(va.list_open).substr(0, 80))
					if i2 % 100 == 0:
						print("  ACT f%d chain a55c80=%d a55c84=%d | A: %s" % [i2, oe.m.u16(0xa55c80), oe.m.u16(0xa55c84), _state(ea)])
	if sc.has("uiclick"):
		var uc: Dictionary = sc["uiclick"]
		var uv = va if str(uc.get("side", "a")) == "a" else vb
		var ue = uv.engine
		var uhi: int = CustomDuelOps.find_pile_index_by_id(ue, uv.local_native_player, 11, int(uc["card"]))
		var uhv := {"p": 0, "loc": 11, "i": uhi, "card": uv.f541a90(0, 11, uhi)}
		print("  UIC hand idx=%d hover=%s" % [uhi, str(uhv)])
		var ubud: int = int(uc.get("clicks", 3))
		var umask: int = int(uc.get("click_mask", 1))
		var uph: int = 0
		var useen := {}
		for f in int(uc.get("frames", 300)):
			ta.frame_no = 7000 + f
			tb.frame_no = 7000 + f
			uv.set_frame_input(0, 0, uhv, -1)
			uv.frame()
			(vb if uv == va else va).frame()
			var umk: int = uv.m.u16(0xa1340a)
			if not useen.has(umk):
				useen[umk] = f
				print("  UIC f%d mask=0x%x" % [f, umk])
			if (umk & umask) != 0 and ubud > 0 and uph == 0:
				uv.set_frame_input(0x200, 0, uhv, -1)
				uv.frame()
				ubud -= 1
				print("  UIC f%d click mask=0x%x left=%d" % [f, umk, ubud])
			if uv.ui_target_selection_mask != 0 and uc.has("tgt"):
				var ut: Dictionary = uc["tgt"]
				var uth := {"p": 1, "loc": 0, "i": int(ut.get("z", 0)), "card": uv.f541a90(1, int(ut.get("z", 0)), 0)}
				print("  UIC f%d target select mask=0x%x %s" % [f, uv.ui_target_selection_mask, str(uth)])
				uv.set_frame_input(0, 0, uth, -1)
				uv.frame()
				uv.set_frame_input(0x200, 0, uth, -1)
				uv.frame()
			for vv in [va, vb]:
				if vv.dialog_open is Dictionary and not vv.dialog_open.is_empty():
					print("  UIC f%d %s dialog %s" % [f, "A" if vv == va else "B", str(vv.dialog_open).substr(0, 100)])
					vv.answer_dialog(int(uc.get("dlg", 1)))
			if f % 50 == 0:
				print("  UIC f%d A: %s" % [f, _state(ea)])
				print("  UIC f%d B: %s" % [f, _state(eb)])
	if sc.has("scan_names"):
		for cid3 in range(1, 3300):
			var cd3: Dictionary = CardDB.by_id(cid3)
			if cd3.is_empty(): continue
			var nm: String = str(cd3.get("names", {}).get("eng", ""))
			for w in sc["scan_names"]:
				if nm.findn(str(w)) >= 0: print("  NAME %d %s" % [cid3, nm])
	if sc.has("scan_race"):
		var found_ids := []
		for cid2 in range(1, 900):
			var cd: Dictionary = CardDB.by_id(cid2)
			if cd.is_empty(): continue
			if cid2 == 81: print("  SCAN sample ", str(cd).substr(0, 200))
			if int(cd.get("race", -1)) == int(sc["scan_race"]) and int(cd.get("level", 0)) > 0 and found_ids.size() < 12:
				found_ids.append(cid2)
		print("  SCAN race ids ", found_ids)
	if sc.has("resolve"):
		var rs: Dictionary = sc["resolve"]
		var rown = va if str(rs.get("side", "a")) == "a" else vb
		var re_ = rown.engine
		var rp: int = rown.local_native_player
		var rpi: int = CustomDuelOps.find_pile_index_by_id(re_, rp, 11, int(rs["card"]))
		var rtz := -1
		for k in 5:
			if CustomDuelOps.zone_id(re_, 1 - rp, k) == int(rs.get("target", 0)):
				rtz = k
		print("  RES p=%d pile_i=%d target z=%d" % [rp, rpi, rtz])
		var reidx: int = CustomDuelOps.pile_idx(re_, rp, 11, rpi)
		var rat: int = re_.m.local(20)
		re_.m.set_u16(rat, reidx)
		re_.m.set_u16(rat + 2, (rp & 1) | (11 << 1) | (rpi << 6))
		re_.m.set_u16(rat + 4, 0)
		re_.m.set_u8(JoeyMem.MODE, re_.m.u8(JoeyMem.MODE) | (1 << (1 + rp)))
		re_.recorded.clear()
		for it in int(rs.get("iters", 12)):
			var rr: int = re_.f59de30(rat, 0)
			print("  RES iter %d ret=%d" % [it, rr])
			if rr != 0: break
			re_.m.set_u32(0xa55044, 1 - rp)
			re_.m.set_u32(0xa5504c, rtz)
			re_.m.set_u32(0xa55048, 0)
			_idle(re_, 2000) if re_.has_method("run_until_idle") else null
			for _f in 5:
				va.frame()
				vb.frame()
		if rs.get("res2", false):
			re_.m.set_u32(JoeyMem.MODE, re_.m.u32(JoeyMem.MODE))
			for it in int(rs.get("iters", 12)):
				var rr2: int = re_.f59de70(rat, 0)
				print("  RES2 iter %d ret=%d" % [it, rr2])
				if rr2 != 0: break
				re_.m.set_u32(0xa55044, 1 - rp)
				re_.m.set_u32(0xa5504c, rtz)
				re_.m.set_u32(0xa55048, 0)
				for _f in 5:
					va.frame()
					vb.frame()
		for c in re_.recorded.slice(0, 30): print("  RES cmd op=0x%x a=0x%x b=0x%x c=0x%x" % [c[0], c[1], c[2], c[3]])
		for i in int(rs.get("settle", 300)):
			ta.frame_no = 7000 + i
			tb.frame_no = 7000 + i
			va.frame()
			vb.frame()
		print("  RES after A: ", _state(ea))
		print("  RES after B: ", _state(eb))
		if rs.has("turns"):
			for tn in int(rs["turns"]):
				for ee in [ea, eb]:
					pass
	if sc.has("bat"):
		var bt: Dictionary = sc["bat"]
		var bvv = va if str(bt.get("side", "a")) == "a" else vb
		var bve = bvv.engine
		var bp2: int = bvv.local_native_player
		var baz := -1
		var bdz := -1
		for k in 5:
			if CustomDuelOps.zone_id(bve, bp2, k) == int(bt["card"]):
				baz = k
			if CustomDuelOps.zone_id(bve, 1 - bp2, k) != 0 and bdz < 0:
				bdz = k
		if bt.has("dz"):
			bdz = int(bt["dz"])
		print("  BAT p=%d az=%d dz=%d" % [bp2, baz, bdz])
		print("  BAT before A: ", _state(ea))
		print("  BAT before B: ", _state(eb))
		bve.m.set_u32(0xa57840, (bp2 & 1) | ((1 - bp2) << 1) | (baz << 8) | (bdz << 11))
		bve.m.set_u16(0xa57810, 0)
		bve.m.set_u16(0xa577fc, 0)
		bve.m.set_u16(0xa5799e, 0)
		bve.m.set_u8(JoeyMem.TURN + 1, 0)
		var blast := ""
		var bai: bool = bool(bt.get("ai", true))
		if bai:
			var bidx := -1
			for hi in 14:
				if bve.m.u32(0x5efb78 + hi * 4) == 0x5b7a50: bidx = hi
			var bmode: int = bve.m.u32(JoeyMem.MODE)
			bve.m.set_u32(JoeyMem.MODE, bmode | (1 << (1 + bp2)))
			var btw: int = bve.m.u16(JoeyMem.TURN)
			bve.m.set_u16(JoeyMem.TURN, (btw & 0xff00) | (bp2 & 1) | (int(bt.get("tphase", 4)) << 1))
			bve.m.set_u8(0xa577fe, 6)
			bve.m.set_u8(0xa579a2, 0)
			var btb := ""
			for hi in 14: btb += "%d=0x%x " % [hi, bve.m.u32(0x5efb78 + hi * 4)]
			print("  BAT ai table ", btb)
			if bt.has("ai_idx"): bve.m.set_u8(0xa577fe, int(bt["ai_idx"]))
			print("  BAT ai idx=%d turn=0x%x" % [bidx, bve.m.u16(JoeyMem.TURN)])
		for fr in int(bt.get("frames", 300)):
			var brr: int = bve.f5b7a50() if bai else bve.f5a4090(bp2)
			var bl := "turn=0x%x step=0x%x" % [bve.m.u16(JoeyMem.TURN), bve.m.u16(0xa577fc)]
			if bl != blast:
				print("  BAT f%d rr=%d %s | %s" % [fr, brr, bl, _state(bve)])
				blast = bl
			ta.frame_no = 5000 + fr
			tb.frame_no = 5000 + fr
			va.frame()
			vb.frame()
		for fr in 300:
			ta.frame_no = 6000 + fr
			tb.frame_no = 6000 + fr
			va.frame()
			vb.frame()
		print("  BAT after A: ", _state(ea))
		print("  BAT after B: ", _state(eb))
	if sc.has("drv"):
		var dv: Dictionary = sc["drv"]
		var dvv = va if str(dv.get("side", "a")) == "a" else vb
		var dve = dvv.engine
		var dp: int = dvv.local_native_player
		var dz := -1
		for k in 5:
			if CustomDuelOps.zone_id(dve, dp, k) == int(dv["card"]):
				dz = k
		if dz < 0:
			dz = int(dv.get("z", 0))
			print("  DRV zone scan failed, using z=", dz, " state ", _state(dve))
		print("  DRV fn=%s p=%d z=%d" % [str(dv["fn"]), dp, dz])
		for gi in int(dv.get("gy_discard", 0)):
			for ee in [ea, eb]:
				var hp: int = CustomDuelOps.find_pile_index_by_id(ee, dp, 11, int(dv.get("gy_card", 0)))
				if hp >= 0:
					CustomDuelOps.move_pile_card(ee, dp, 11, hp, dp, 14)
		match str(dv["fn"]):
			"battle_damage":
				CustomEffectsMonsters1.on_battle_damage(dve, 1 - dp, 0, dp, 1000, false)
			"destroyed":
				CustomEffectsMonsters2.on_destroyed(dve, dp, int(dv["card"]), true, false, -1)
			"attack_declare":
				print("  attack_declare ->", CustomEffectsMonsters1.on_attack_declare(dve, dp, dz, 1 - dp, 0))
		for i in int(dv.get("frames", 900)):
			ta.frame_no = 4500 + i
			tb.frame_no = 4500 + i
			va.frame()
			vb.frame()
		print("  AFTER A: ", _state(ea))
		print("  AFTER B: ", _state(eb))
	if sc.has("obe"):
		var ov = va if str(sc["obe"].get("side", "a")) == "a" else vb
		var op2: int = ov.local_native_player
		var oz := -1
		for k in 5:
			if CustomDuelOps.zone_id(ov.engine, op2, k) == 2500:
				oz = k
		print("  OBE p=%d z=%d" % [op2, oz])
		var probe := func(tag: String) -> void:
			for pr in [["A", ea], ["B", eb]]:
				print("  OBE %s %s can_activate=%s has_attacked=%s turn=%d" % [tag, pr[0], str(CustomCardEffects.can_activate(pr[1], op2, 2500, CustomDuelOps.LOC_FIELD_MONSTER, oz, {})), str(CustomDuelOps.has_attacked(pr[1], op2, oz)), CustomDuelOps.turn_number(pr[1])])
		probe.call("fresh")
		for pr2 in [ea, eb]:
			pr2.f56c180(op2, oz)
		probe.call("after_attack")
		for pr3 in [ea, eb]:
			CustomDuelOps.state(pr3)["atk_turn:%d:%d" % [op2 & 1, oz]] = CustomDuelOps.turn_number(pr3) - 1
		probe.call("next_turn_sim")
	if sc.has("boost"):
		for bo in sc["boost"]:
			var bv = va if str(bo.get("side", "b")) == "a" else vb
			var bp: int = bv.local_native_player
			for be in ([eb] if bo.get("only", "") == "b" else [ea, eb]):
				CustomDuelOps.add_stat_mod(be, bp, int(bo.get("z", 0)), int(bo.get("atk", 0)), int(bo.get("def", 0)), false)
				CustomDuelOps.zflags(be, bp, int(bo.get("z", 0)))["boost_test"] = 1
			print("  BOOST side=%s p=%d z=%d atk=%d" % [str(bo.get("side", "b")), bp, int(bo.get("z", 0)), int(bo.get("atk", 0))])
	if sc.has("hand_act"):
		var ha: Dictionary = sc["hand_act"]
		var hv = va if str(sc.get("owner", "a")) == "a" else vb
		var he = hv.engine
		var hop: int = hv.local_native_player
		var hcid: int = _id(sc["card"])
		var hpi: int = CustomDuelOps.find_pile_index_by_id(he, hop, 11, hcid)
		var hidx: int = CustomDuelOps.pile_idx(he, hop, 11, hpi)
		he.m.set_u8(JoeyMem.TURN, (he.m.u8(JoeyMem.TURN) & ~0xe) | (2 << 1))
		he.m.set_u16(0xa57802, hidx)
		he.m.set_u8(0xa5780c, hpi)
		he.m.set_u8(0xa5780b, (11 << 1) | (hop & 1))
		he.m.set_u16(0xa57804, (he.m.u16(0xa57804) & 0xff87) | (int(ha.get("kind_code", 10)) << 3))
		he.m.set_u8(0xa57809, 0)
		print("  HANDACT idx=%d pi=%d menu=0x%x" % [hidx, hpi, he.f5a02a0(hidx, hop, hpi)])
		for it in 8:
			var rr: int = he.f59df40(int(ha.get("face", 1)), int(ha.get("set", 0)), 0)
			print("   iter %d ret=%d state=%d" % [it, rr, he.m.u8(0xa57809)])
			if rr != 0:
				break
		for i in int(ha.get("frames", 600)):
			ta.frame_no = 4000 + i
			tb.frame_no = 4000 + i
			va.frame()
			vb.frame()
		print("  AFTER A: ", _state(ea))
		print("  AFTER B: ", _state(eb))
	if sc.has("mill"):
		for me in [ea, eb]:
			for mp in 2:
				for _m in int(sc["mill"]):
					CustomDuelOps.move_pile_card(me, mp, 13, CustomDuelOps.pile_count(me, mp, 13) - 1, mp, 14)
		print("  MILL done A: ", _state(ea))
	if sc.has("flip") and sc.get("pre", false):
		for pair in [["A", ea], ["B", eb]]:
			for pp in 2:
				print("  PRE %s native%d hand=%d deck=%d" % [pair[0], pp, CustomDuelOps.pile_count(pair[1], pp, 11), CustomDuelOps.pile_count(pair[1], pp, 13)])
	if sc.has("flip"):
		var fe = ea if str(sc["flip"].get("side", "a")) == "a" else eb
		var fv = va if fe == ea else vb
		var fp: int = fv.local_native_player
		print("  FLIP call p=%d z=%d id=%d" % [fp, int(sc["flip"].get("z", 0)), int(sc["flip"]["card"])])
		CustomCardEffects.on_summon_or_flip(fe, fp, int(sc["flip"].get("z", 0)), int(sc["flip"]["card"]), "flipped")
		if sc["flip"].get("both", false):
			var fo = eb if fe == ea else ea
			print("  FLIP call (other machine) p=%d" % fp)
			CustomCardEffects.on_summon_or_flip(fo, fp, int(sc["flip"].get("z", 0)), int(sc["flip"]["card"]), "flipped")
		for i in 200:
			ta.frame_no = 3900 + i
			tb.frame_no = 3900 + i
			va.frame()
			vb.frame()
	if sc.get("abs_before", false):
		for pair in [["A", ea], ["B", eb]]:
			for pp in 2:
				var e2 = pair[1]
				var hh := []
				for i in CustomDuelOps.pile_count(e2, pp, 11):
					hh.append(CustomDuelOps.raw_id(e2, CustomDuelOps.pile_idx(e2, pp, 11, i)))
				var dd := []
				for i in CustomDuelOps.pile_count(e2, pp, 13):
					dd.append(CustomDuelOps.raw_id(e2, CustomDuelOps.pile_idx(e2, pp, 13, i)))
				print("  BEFORE %s native%d hand=%s deck=%s" % [pair[0], pp, str(hh), str(dd)])
	var jout: Array = []
	if sc.has("standby"):
		var tpn: int = va.local_native_player if str(sc["standby"]) == "a" else vb.local_native_player
		for e3 in [ea, eb]:
			e3.m.set_u8(JoeyMem.TURN, (e3.m.u8(JoeyMem.TURN) & ~0xf) | (tpn & 1) | (1 << 1))
		print("  STANDBY set turn player native %d phase SP" % tpn)
	var wait_a := 0
	var wait_b := 0
	var wait_a_last := -1
	var wait_b_last := -1
	for i in int(sc.get("settle", 900)):
		if sc.has("standby"):
			if CustomDuelOps.net_wait_pending(ea):
				wait_a += 1
				wait_a_last = i
			if CustomDuelOps.net_wait_pending(eb):
				wait_b += 1
				wait_b_last = i
		for jop in sc.get("synth", []):
			if int(jop.get("at", 0)) == i:
				var jo: Dictionary = jop.duplicate()
				jo["p"] = 1 - (vb.local_native_player if str(jop.get("side", "a")) == "b" else va.local_native_player)
				_synth_op(ea, eb, jo, jout)
		if sc.has("poll_stats") and i >= int(sc["poll_stats"].get("from", 6)):
			# the real UI recomputes every card's displayed stats each frame on both machines
			for pe in [ea, eb]:
				for ppl in 2:
					for pz in 5:
						var pcid: int = CustomDuelOps.zone_id(pe, ppl, pz)
						if pcid == int(sc["poll_stats"]["card"]):
							CustomCardEffects.modify_post_stats(pe, ppl, pz, 0, 0)
		ta.frame_no = 5000 + i
		tb.frame_no = 5000 + i
		va.frame()
		vb.frame()
		for v in [va, vb]:
			if v.dialog_open is Dictionary and not v.dialog_open.is_empty():
				print("  f%d %s dialog %s" % [i, "A" if v == va else "B", str(v.dialog_open).substr(0, 100)])
				v.dialog_close(0)
	for so in jout:
		print("  SYNTHOUT ", so)
	if sc.has("standby"):
		print("  WAITFRAMES A=%d (last f%d) B=%d (last f%d) of %d" % [wait_a, wait_a_last, wait_b, wait_b_last, int(sc.get("settle", 900))])
	var _cnt := {}
	for l in ta.log + tb.log:
		var sp = str(l).split(" ")
		var k: String = sp[1] + " " + sp[2] + " " + sp[3]
		_cnt[k] = int(_cnt.get(k, 0)) + 1
	print("  PKTS ", _cnt)
	for tg in [["A", ta], ["B", tb]]:
		var ops := []
		for l in tg[1].log:
			var sp2 = str(l).split(" ")
			if sp2.size() > 3 and sp2[2] == "recv":
				ops.append(sp2[3].replace("op=", ""))
		print("  RECVORD %s: %s" % [tg[0], " ".join(ops)])
	for l in ta.log + tb.log:
		if "f0c" in str(l) or "f059" in str(l):
			print("  LOG ", l)
	print("  owner native idx=", op, " A local=", va.local_native_player, " B local=", vb.local_native_player)
	for pair in [["A", ea], ["B", eb]]:
		for pp in 2:
			var e2 = pair[1]
			var hh := []
			for i in CustomDuelOps.pile_count(e2, pp, 11):
				hh.append(CustomDuelOps.raw_id(e2, CustomDuelOps.pile_idx(e2, pp, 11, i)))
			var gg := []
			for i in CustomDuelOps.pile_count(e2, pp, 14):
				gg.append(CustomDuelOps.raw_id(e2, CustomDuelOps.pile_idx(e2, pp, 14, i)))
			var dd := []
			for i in CustomDuelOps.pile_count(e2, pp, 13):
				dd.append(CustomDuelOps.raw_id(e2, CustomDuelOps.pile_idx(e2, pp, 13, i)))
			print("  ABS %s native%d hand=%s gy=%s decklen=%d deck=%s" % [pair[0], pp, str(hh), str(gg), dd.size(), str(dd)])
	_zdump("A", ea)
	_zdump("B", eb)
	print("  END A: ", _state(ea))
	print("  END B: ", _state(eb))
	# --- TWO-CLIENT STANDARD (scope 7): the compare this rig never had.
	var tc_cap: int = int(sc.get("tc_window", TC_WINDOW_LOOP))
	var tc_drain: int = _tc_drain(ta, tb, ea, eb, tc_cap, TC_WINDOW_MS)
	_tc_end(ea, eb, sc, tc_base_a, tc_base_b, tc_pk0, ta, tb, tc_drain, tc_cap)
	CustomDuelOps.net_test_hook = Callable()

# ================== TWO-CLIENT STANDARD (scope 7) ===========================================
# The shape every two-client cell must have, implemented once and called by each rig. The reasoning,
# the numbers and the audit live in README "The two-client standard". Everything below reads state
# through CustomDuelOps readers only, so it works on Core and on Joey, and it never writes either
# machine: a check that writes is a fixture, and a fixture cannot witness itself.
const TC_WINDOW_LOOP := 8    # frames. LoopT: one hop per frame, a request+response is two, so 8 = 4 round trips
const TC_WINDOW_MS := 2000   # RelayT: a socket has no frame counter, so the cap is wall time

func _tc_pile_ids(eng, p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(eng, p, loc):
		out.append(CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, p, loc, i)))
	return out


## One comparable snapshot of a whole duel, in CANONICAL player space: `inv` renames this machine's
## player p as 1 - p, so A's snapshot (inv=false) and B's (inv=true) compare key by key with `==`.
## Two snapshots are the same duel from opposite sides exactly when their dictionaries are equal.
func _tc_sig(eng, inv: bool) -> Dictionary:
	var d := {}
	for p in 2:
		var cp: int = (1 - p) if inv else p
		d["lp.%d" % cp] = CustomDuelOps.get_lp(eng, p)
		for z in 11:
			var id: int = CustomDuelOps.zone_id(eng, p, z)
			var extra := ""
			if id != 0 and z < 5:
				extra = "/%d/%d" % [CustomDuelOps.eff_atk(eng, p, z), 1 if CustomDuelOps.is_atk_pos(eng, p, z) else 0]
			d["z.%d.%d" % [cp, z]] = "%d%s" % [id, extra]
		for loc in [11, 13, 14, 15]:
			var ids: Array = _tc_pile_ids(eng, p, loc)
			ids.sort()
			d["pile.%d.%d" % [cp, loc]] = str(ids)
	return d


## Keys whose value moved between two snapshots, sorted. This is what subtracts the fixture's own
## setup: the baseline is taken after every fixture write, so only the drive can appear here.
func _tc_delta(before: Dictionary, after: Dictionary) -> Array:
	var keys := {}
	for k in before:
		keys[k] = true
	for k in after:
		keys[k] = true
	var out: Array = []
	for k in keys:
		if str(before.get(k, "")) != str(after.get(k, "")):
			out.append(str(k))
	out.sort()
	return out


## The full field of view. Both arguments are canonical snapshots, so this is a plain dictionary
## compare and it cannot silently read the wrong side.
func _tc_mirror_bad(sa: Dictionary, sb: Dictionary, label: String) -> Array:
	var bad: Array = []
	for k in sa:
		var a: String = str(sa[k])
		var b: String = str(sb.get(k, "<absent>"))
		if a != b:
			bad.append("%s %s A=%s B(mirror)=%s" % [label, str(k), a, b])
	for k in sb:
		if not sa.has(k):
			bad.append("%s %s A=<absent> B(mirror)=%s" % [label, str(k), str(sb[k])])
	return bad


## Drain to quiescence: run both machines until neither has a queued request and neither inbox holds a
## packet, or until the cap is spent. The cap is a CEILING, not a wait: a cell that needs one frame
## pays one frame. Reaching the cap is a stall and the caller reports it as a failure.
func _tc_drain(ta, tb, da, db, cap: int, ms_cap: int) -> int:
	var t0 := Time.get_ticks_msec()
	var used := 0
	while used < cap:
		var qa: bool = CustomDuelOps.net_wait_pending(da)
		var qb: bool = CustomDuelOps.net_wait_pending(db)
		var ia: bool = ta.inbox.size() > 0
		var ib: bool = tb.inbox.size() > 0
		if not qa and not qb and not ia and not ib:
			break
		if ta.has_method("pump"):
			ta.pump()
		if tb.has_method("pump"):
			tb.pump()
		ta.frame_no = 9000 + used
		tb.frame_no = 9000 + used
		da.frame()
		db.frame()
		used += 1
		if Time.get_ticks_msec() - t0 > ms_cap:
			print("  !! TC DRAIN hit the wall-clock cap %dms after %d frame(s)" % [ms_cap, used])
			break
	print("  TC DRAIN frames=%d cap=%d" % [used, cap])
	return used


## The mutation control. Perturb ONE side in ONE dimension, so each arm of the compare has its own
## control: a control that only ever moves LP proves one arm of a compare that has four.
func _tc_mutate(eng, p: int, dim: String) -> void:
	match dim:
		"gy":
			if CustomDuelOps.pile_count(eng, p, 14) > 0:
				CustomDuelOps.move_pile_card(eng, p, 14, 0, p, 15)
		"field":
			for z in 5:
				if CustomDuelOps.zone_id(eng, p, z) != 0:
					CustomDuelOps.change_position(eng, p, z, 1, 0)
					break
		"hand":
			if CustomDuelOps.pile_count(eng, p, 11) > 0:
				CustomDuelOps.move_pile_card(eng, p, 11, 0, p, 14)
		_:
			CustomDuelOps.pay_lp(eng, p, 500)


## A declared claim against ONE named machine, in that machine's own player space: B's p1 is B's p1,
## not A's p0. A cell that wants the mirror relation writes the claim twice, once per side.
func _tc_expect(eng, d: Variant, side: String) -> void:
	if d == null or typeof(d) != TYPE_DICTIONARY:
		return
	for k in (d as Dictionary):
		var want: Variant = (d as Dictionary)[k]
		var got: Variant = _query(eng, str(k))
		_asserted += 1
		_sc_checks += 1
		if _same(got, want):
			print("  TC %s ok %s == %s" % [side, str(k), str(got)])
		else:
			print("  !! TC %s expect %s == %s, got %s" % [side, str(k), str(want), str(got)])
			failures += 1


## A rig whose two machines are the same local player cannot show a peer applying anything: the second
## machine is a copy of the first. Declare "tc_same_side": true only when that is deliberate.
func _tc_precheck(va, vb, sc: Dictionary) -> bool:
	var la: int = int(va.local_native_player)
	var lb: int = int(vb.local_native_player)
	print("  TC MACHINES local_A=%d local_B=%d" % [la, lb])
	if la == lb and not bool(sc.get("tc_same_side", false)):
		print("  !! TC SINGLE-SIDED: both machines are local player %d, so the second one is a copy of the first and no compare between them can show a peer applying anything" % la)
		failures += 1
		return false
	return true


## The whole verdict, once, for any two-machine rig. Six checks, in the order a wrong answer would be
## cheapest to catch: the map, the delta, the wire, the convergence, the mirror, the cell's claim.
func _tc_end(da, db, sc: Dictionary, base_a: Dictionary, base_b: Dictionary, pk0: int, ta, tb, drain: int, cap: int) -> bool:
	var bad: Array = []
	# 1. The map. If the two machines did not already hold the same duel before the drive, the player
	#    map is wrong and nothing after it means anything. This is the check the double flip needs.
	var base_bad: Array = _tc_mirror_bad(base_a, base_b, "BASELINE")
	if not base_bad.is_empty():
		print("  !! TC BASELINE NOT MIRRORED: %s" % str(base_bad).substr(0, 600))
		bad.append("the two machines did not hold the same duel before the drive, so the player map is wrong")
	# 2. The delta, in canonical space, so the fixture's own setup is subtracted out.
	var after_a: Dictionary = _tc_sig(da, false)
	var after_b: Dictionary = _tc_sig(db, true)
	var d_a: Array = _tc_delta(base_a, after_a)
	var d_b: Array = _tc_delta(base_b, after_b)
	var pk: int = (ta.log.size() + tb.log.size()) - pk0
	print("  TC DELTA A=%s" % str(d_a).substr(0, 400))
	print("  TC DELTA B=%s" % str(d_b).substr(0, 400))
	print("  TC PACKETS crossed=%d drain=%d cap=%d" % [pk, drain, cap])
	# 3. The injection proof. A change on both machines with nothing on the wire was written by the
	#    fixture. An empty delta on both is a compare of two nothings.
	if d_a.is_empty() and d_b.is_empty():
		bad.append("the drive changed nothing on either machine: this cell measured its own setup")
	if pk == 0 and not (d_a.is_empty() and d_b.is_empty()):
		bad.append("the board changed on %d side(s) with no packet on the wire: the fixture wrote it, not the game" % (int(not d_a.is_empty()) + int(not d_b.is_empty())))
	if str(d_a) != str(d_b):
		bad.append("the two machines changed different things (A=%d key(s), B=%d key(s))" % [d_a.size(), d_b.size()])
	# 4. Convergence. A cell that spent the whole window is reporting a stall, not lag.
	if drain >= cap:
		bad.append("the two machines had not converged after %d frames (cap %d): a stall, not lag" % [drain, cap])
	# 5. The mirror over the full field of view, after the drain.
	var post_bad: Array = _tc_mirror_bad(after_a, after_b, "POST")
	if not post_bad.is_empty():
		print("  !! TC POST DIVERGENCE: %s" % str(post_bad).substr(0, 600))
		bad.append("the two machines do not hold the same duel after the drain")
	# 6. The cell's own claims, per side.
	_tc_expect(da, sc.get("expect_a", null), "A")
	_tc_expect(db, sc.get("expect_b", null), "B")
	_asserted += 1
	_sc_checks += 1
	if bad.is_empty():
		print("  TC OK: baseline mirrored, delta equal on both sides, %d packet(s) crossed, converged in %d frame(s), post state mirrored" % [pk, drain])
		return true
	print("  !! TC FAIL: %s" % " | ".join(bad))
	failures += 1
	return false


## ADDITIVE 2026-12-09: the Joey engine is a NativeSessionEngine, which has no ui_hover_object or ui_hover_card
## property, so `eng.ui_hover_object = true` inside the ai_battle and pick paths aborted the act with a GDScript
## error and the cell reported NO EXPECTATION REGISTERED instead of a verdict (measured on 3213, joey). The flag
## is a display/derived value, not the input: the register writes the same blocks make (0xa161a4/a8/ac, 0xa114a8
## bit 0x201) still run on every engine. Probed once per engine instance, and printed, so a skipped flag is
## visible rather than silent.
var _hover_prop_cache := {}
func _hover_prop(eng) -> bool:
	var k: int = eng.get_instance_id()
	if not _hover_prop_cache.has(k):
		var has := false
		for pr in eng.get_property_list():
			if String(pr.get("name", "")) == "ui_hover_object":
				has = true
				break
		_hover_prop_cache[k] = has
		print("  HOVER FLAG on this engine: ", "set" if has else "absent (skipped; the register writes still run)")
	return bool(_hover_prop_cache[k])
func _hover_flag(eng, v: bool) -> void:
	if _hover_prop(eng):
		eng.ui_hover_object = v
func _hover_card(eng, v: int) -> void:
	if _hover_prop(eng):
		eng.ui_hover_card = v
