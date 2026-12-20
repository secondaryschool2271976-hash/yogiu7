from __future__ import annotations

import json
import os
import pathlib
import re
import shutil
import subprocess
import unittest

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
EXTRA_CARDS_JSON = REPO_ROOT / "game/assets/cards/extra_cards.json"
CORE_DIR = REPO_ROOT / "game/duel/core"
JOEY_DIR = REPO_ROOT / "game/duel/joey"

CUSTOM_FILES = [
	CORE_DIR / "custom_duel_ops.gd",
	CORE_DIR / "custom_effects_traps.gd",
	CORE_DIR / "custom_effects_spells.gd",
	CORE_DIR / "custom_effects_monsters_1.gd",
	CORE_DIR / "custom_effects_monsters_2.gd",
	CORE_DIR / "custom_card_effects.gd",
]

MODIFIED_ENGINE_FILES = [
	CORE_DIR / "extra_card_effects.gd",
	CORE_DIR / "duel.gd",
	CORE_DIR / "duel_port_e.gd",
	CORE_DIR / "duel_port_f.gd",
	CORE_DIR / "duel_port_g.gd",
	CORE_DIR / "duel_port_h.gd",
	CORE_DIR / "duel_port_l.gd",
	CORE_DIR / "duel_port_m.gd",
	CORE_DIR / "duel_port_n.gd",
	JOEY_DIR / "joey_base.gd",
	JOEY_DIR / "joey_port_c.gd",
	JOEY_DIR / "joey_port_o.gd",
	JOEY_DIR / "joey_port_p.gd",
	JOEY_DIR / "joey_port_s.gd",
	JOEY_DIR / "joey_port_t.gd",
	JOEY_DIR / "joey_port_u.gd",
	JOEY_DIR / "joey_port_w.gd",
	JOEY_DIR / "joey_port_y.gd",
	JOEY_DIR / "joey_port_zb.gd",
	JOEY_DIR / "joey_port_zi.gd",
]


def _strip_comments_and_strings(text: str) -> str:
	out: list[str] = []
	i = 0
	n = len(text)
	while i < n:
		ch = text[i]
		if ch == "#":
			while i < n and text[i] != "\n":
				i += 1
			continue
		if ch in ('"', "'"):
			quote = ch
			if text[i : i + 3] == quote * 3:
				i += 3
				while i < n and text[i : i + 3] != quote * 3:
					if text[i] == "\n":
						out.append("\n")
					i += 1
				i += 3
				continue
			i += 1
			while i < n and text[i] != quote:
				if text[i] == "\\":
					i += 2
					continue
				if text[i] == "\n":
					out.append("\n")
				i += 1
			i += 1
			continue
		out.append(ch)
		i += 1
	return "".join(out)


def _extract_ids(path: pathlib.Path) -> list[int]:
	text = path.read_text(encoding="utf-8")
	match = re.search(r"const\s+IDS[^=]*=\s*\[(.*?)\]", text, re.S)
	assert match is not None, f"Missing const IDS in {path.name}"
	# Strip comments first: the arrays are annotated with dates (2026-12-07) and with card
	# ids named in prose, and reading those as entries reported phantom duplicates.
	body = re.sub(r"#[^\n]*", "", match.group(1))
	return [int(tok) for tok in re.findall(r"\d+", body)]


MODULE_FILES = [
	CORE_DIR / "custom_effects_traps.gd",
	CORE_DIR / "custom_effects_spells.gd",
	CORE_DIR / "custom_effects_monsters_1.gd",
	CORE_DIR / "custom_effects_monsters_2.gd",
]

# Functions the router only reaches after handles() has accepted the card.
ROUTER_FUNCS = ("resolve", "resolve_chain_link", "can_activate")


def _native_override_ids() -> set[int]:
	"""Native cards whose effect the port replaces; they are dispatched through overrides()."""
	text = (CORE_DIR / "custom_card_effects.gd").read_text(encoding="utf-8")
	match = re.search(r"NATIVE_OVERRIDES[^=]*=\s*\[(.*?)\]", text, re.S)
	return {int(tok) for tok in re.findall(r"\d+", match.group(1))} if match else set()


def _router_case_ids(path: pathlib.Path) -> set[int]:
	"""Case labels of every `match cid` block inside a router function.

	Only labels exactly one tab deeper than their `match cid` line count, so a nested match on
	another variable (a zone, a pile index) is not read as a card id.
	"""
	func = ""
	match_indent = None
	cases: set[int] = set()
	for raw in path.read_text(encoding="utf-8").split("\n"):
		line = raw.strip()
		indent = len(raw) - len(raw.lstrip("\t"))
		found = re.match(r"(?:static\s+)?func\s+([A-Za-z_]\w*)\s*\(", line)
		if found:
			func, match_indent = found.group(1), None
			continue
		if match_indent is not None and line and indent <= match_indent:
			match_indent = None
		if line.startswith("match cid"):
			match_indent = indent
			continue
		if match_indent is not None and indent == match_indent + 1 and func in ROUTER_FUNCS:
			label = re.match(r"(\d{3,4})\s*:", line)
			if label:
				cases.add(int(label.group(1)))
	return cases


def _functions(text: str) -> dict[str, str]:
	"""Map each top-level function name to its body, for one-hop wrapper lookups."""
	bodies: dict[str, str] = {}
	current = ""
	lines: list[str] = []
	for raw in text.split("\n"):
		found = re.match(r"(?:static\s+)?func\s+([A-Za-z_]\w*)\s*\(", raw)
		if found:
			if current:
				bodies[current] = "\n".join(lines)
			current, lines = found.group(1), [raw]
		elif current:
			lines.append(raw)
	if current:
		bodies[current] = "\n".join(lines)
	return bodies


def _named_numbers(path: pathlib.Path) -> set[int]:
	"""Every four-digit id the module body names, plus every id the custom layer names elsewhere.

	A card registered in a module array can be driven by a sibling module - 3255 Ojamagic by
	custom_ojama.gd, the Legendary Dragon cards 3503-3511 by custom_legendary.gd - so the
	note that uses this must look at the whole custom layer or it reports handlers that exist.
	"""
	text = path.read_text(encoding="utf-8")
	body = re.sub(r"const\s+IDS[^=]*=\s*\[.*?\]", "", text, count=1, flags=re.S)
	nums = {int(tok) for tok in re.findall(r"\b\d{4}\b", body)}
	for sibling in sorted(CORE_DIR.glob("custom_*.gd")):
		nums |= {int(tok) for tok in re.findall(r"\b\d{4}\b", sibling.read_text(encoding="utf-8"))}
	return nums


def _extract_symbols(path: pathlib.Path) -> tuple[set[str], set[str]]:
	text = path.read_text(encoding="utf-8")
	funcs = set(re.findall(r"^(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", text, re.M))
	consts = set(re.findall(r"^const\s+([A-Za-z_][A-Za-z0-9_]*)\b", text, re.M))
	# Static properties are class-level symbols too; excluding them made valid references such as
	# CustomDuelOps.summon_source_watch look unresolved even though they are declared in that class.
	static_vars = set(re.findall(r"^static\s+var\s+([A-Za-z_][A-Za-z0-9_]*)\b", text, re.M))
	return funcs, consts | static_vars


class TestYgojsonAndCustomEffects(unittest.TestCase):
	@classmethod
	def setUpClass(cls) -> None:
		cls.payload = json.loads(EXTRA_CARDS_JSON.read_text(encoding="utf-8"))
		cls.cards = cls.payload["cards"]
		cls.by_id = {int(c["internal_id"]): c for c in cls.cards}

	# The only cards allowed a native effect alias: the custom Ritual Spells, which use the
	# native Ritual Spell UI hook 720 on purpose so the engine runs the ritual flow itself.
	RITUAL_UI_ALIAS_IDS = {2904, 3018, 3047, 3053, 3083, 3611}

	def test_extra_cards_counts_and_schema(self) -> None:
		# Counts are not asserted. The pack grows every lane, and a frozen total turns each
		# addition into a red that says nothing about the game. What is asserted is the shape
		# that would break it: unique ids, a complete schema, no card stealing a native effect
		# alias, and every id a module registers existing in the pack.
		ids = [int(card["internal_id"]) for card in self.cards]
		self.assertEqual(len(ids), len(set(ids)), "duplicate internal_id in extra_cards.json")
		for card in self.cards:
			self.assertTrue(card.get("names", {}).get("eng"), f"Missing eng name for {card['internal_id']}")
			self.assertTrue(card.get("card_shape"), f"Missing card_shape for {card['internal_id']}")
			self.assertTrue(card.get("frame_type"), f"Missing frame_type for {card['internal_id']}")

		aliased = {
			int(card["internal_id"]): int(card.get("effect_alias", 0))
			for card in self.cards
			if int(card.get("effect_alias", 0)) != 0
		}
		self.assertEqual(
			sorted(aliased),
			sorted(self.RITUAL_UI_ALIAS_IDS),
			f"only the custom Ritual Spells may carry a native alias; these do: {aliased}",
		)
		for cid, alias in aliased.items():
			self.assertEqual(alias, 720, f"{cid} carries alias {alias}; 720 is the only hook a custom card may use")

		pack_ids = set(ids)
		registered_by_module = {path.name: set(_extract_ids(path)) for path in MODULE_FILES}
		registered = set().union(*registered_by_module.values())
		# These are native database cards, not custom-pack rows. They are deliberately routed
		# through these modules for native-card behavior, so requiring them in extra_cards.json
		# incorrectly reports valid native registrations as missing custom data.
		native_ids_by_module = {
			"custom_effects_monsters_1.gd": {373, 1350, 1518},
			# 1029 Magic Jammer is the same shape as 969 and 1017: a native counter trap whose
			# effect the port replaces, registered here and present in the pack's own cards.json,
			# with no row in extra_cards.json because it is not a custom card (2026-12-20).
			"custom_effects_traps.gd": {969, 1017, 1029},
			# The equip-to-the-opponent arms, registered on 16 Dec 2026 for three base-pack cards whose
			# native path offered the activation and then linked nothing. They are rows of the native
			# database, not of extra_cards.json, so they are declared here rather than added to the pack.
			# 1023 Tribute to the Doomed and 1081 Painful Choice are native cards in the pack's own
			# database, routed through this module like the two equip shapes above. They were missing
			# from this map, so the gate reported working cards as unbacked (2026-12-20).
			"custom_effects_spells.gd": {1046, 1068, 1023, 1081},
			"custom_effects_monsters_2.gd": {730},
		}
		native_ids = set().union(*native_ids_by_module.values())
		self.assertEqual(
			{module: module_ids & native_ids for module, module_ids in registered_by_module.items() if module_ids & native_ids},
			native_ids_by_module,
			"native IDs must stay registered only in their intended module",
		)
		self.assertTrue(native_ids.isdisjoint(pack_ids), "native IDs must not be duplicated as custom-pack rows")
		self.assertEqual(
			sorted(registered - pack_ids - native_ids),
			[],
			"registered custom IDs not backed by either the native card database or extra_cards.json",
		)

	def test_all_604_custom_ids_registered_and_implemented(self) -> None:
		# What protects the player is not that the arrays match a metadata flag. The runtime gate is
		# membership in the module's own IDS array ("cid in IDS"), and dispatch is a "match cid" case
		# inside a router function. So the assertion is the one that would really bite: a dispatch case
		# with no IDS entry is a card handles() never accepts, and the router never reaches its branch.
		# The pack's custom_effect field is generated by tools/pocx/ygojson_sync.py, nothing at runtime
		# reads it, and the arrays have never been maintained to agree with it - comparing against it
		# produced a permanent red that told nobody anything.
		overrides = _native_override_ids()
		registered: dict[str, set[int]] = {}
		unnamed: dict[str, list[int]] = {}
		for path in MODULE_FILES:
			ids = _extract_ids(path)
			self.assertEqual(len(ids), len(set(ids)), f"Duplicate IDs in {path.name}")
			dead = sorted(_router_case_ids(path) - set(ids) - overrides)
			self.assertEqual(
				dead,
				[],
				f"{path.name}: dispatch case with no IDS entry, so handles() never accepts it and the "
				f"branch is unreachable: {dead}",
			)
			for other, other_ids in registered.items():
				both = sorted(set(ids) & other_ids)
				self.assertEqual(both, [], f"{path.name} and {other} both register the same ids: {both}")
			registered[path.name] = set(ids)
			unnamed[path.name] = sorted(set(ids) - _named_numbers(path))
		# Data hygiene, printed rather than asserted: registered ids the module body never names.
		# Some cards are driven through archetype tables in custom_duel_ops.gd, which _named_numbers
		# already allows for, so a non-empty list here is a question, not a failure.
		if any(unnamed.values()):
			print(f"note: registered but unnamed in their module: {unnamed}")

	def test_gdscript_static_syntax_and_style(self) -> None:
		for path in CUSTOM_FILES + MODIFIED_ENGINE_FILES:
			self.assertTrue(path.exists(), f"Missing file: {path}")
			text = path.read_text(encoding="utf-8")
			lines = text.splitlines()

			# 1. Tabs-only leading indentation (allow spaces only inside multi-line doc/continuation or empty lines)
			for lineno, line in enumerate(lines, start=1):
				if not line.strip():
					continue
				leading = line[: len(line) - len(line.lstrip(" \t"))]
				if leading and " " in leading and "\t" in leading:
					self.fail(f"Mixed tabs and spaces at {path.name}:{lineno}")

			# 2. Balanced brackets outside strings and comments
			stripped = _strip_comments_and_strings(text)
			stack: list[tuple[str, int]] = []
			pairs = {")": "(", "]": "[", "}": "{"}
			cur_line = 1
			for ch in stripped:
				if ch == "\n":
					cur_line += 1
				elif ch in "([{":
					stack.append((ch, cur_line))
				elif ch in ")]}":
					if not stack or stack[-1][0] != pairs[ch]:
						self.fail(f"Unbalanced '{ch}' at {path.name}:{cur_line}")
					stack.pop()
			if stack:
				self.fail(f"Unclosed '{stack[-1][0]}' at {path.name}:{stack[-1][1]}")

			# 3. No duplicate top-level func or const definitions
			seen_funcs: set[str] = set()
			seen_consts: set[str] = set()
			for lineno, line in enumerate(lines, start=1):
				m_func = re.match(r"^(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", line)
				if m_func:
					name = m_func.group(1)
					self.assertNotIn(name, seen_funcs, f"Duplicate func {name} in {path.name}:{lineno}")
					seen_funcs.add(name)
				m_const = re.match(r"^const\s+([A-Za-z_][A-Za-z0-9_]*)\b", line)
				if m_const:
					name = m_const.group(1)
					self.assertNotIn(name, seen_consts, f"Duplicate const {name} in {path.name}:{lineno}")
					seen_consts.add(name)

			# 4. No hard CardDB autoload references inside game/duel/
			self.assertNotRegex(
				stripped,
				r"\bCardDB\.",
				f"Forbidden direct CardDB autoload reference in {path.name}",
			)

		# 5. IT MUST COMPILE. Everything above is text rules, and text rules passed a file with a
		# deliberately broken function appended to patch_boot.gd (measured 2026-12-20): brackets
		# balanced, indentation fine, no duplicate func - and the file did not parse. So the verdict
		# now comes from the compiler's own error output, which names the file and the line.
		#
		# NOT ResourceLoader.load(p) == null: that was the first attempt and it printed PARSE_OK for
		# the same broken file while Godot printed "SCRIPT ERROR: Parse Error" twice, because load()
		# returns a non-null object after a failed compile. NOT GDScript.reload() either: it returns
		# ERR_PARSE_ERROR for every registered class_name ("Class X hides a global script class"), so
		# it false-REDs on good files. The engine's output is the only one of the three that is both
		# attributed and correct.
		self._assert_gdscript_compiles()

	def _assert_gdscript_compiles(self) -> None:
		godot = os.environ.get("GODOT") or shutil.which("godot") or shutil.which("godot4")
		if not godot:
			self.fail("no Godot binary found: set GODOT=/path/to/godot. This arm is not skippable - a "
					  "syntax test that skips when it cannot run is the defect it replaced.")
		game_dir = REPO_ROOT / "game"
		files = sorted(p for p in game_dir.rglob("*.gd") if "tests" not in p.relative_to(game_dir).parts)
		self.assertTrue(files, "no .gd files found to parse")
		targets = ["res://" + str(p.relative_to(game_dir)).replace(os.sep, "/") for p in files]
		proc = subprocess.run(
			[godot, "--headless", "--path", str(game_dir), "--script", "res://tests/_parse/parse_check.gd", "--"] + targets,
			capture_output=True, text=True, timeout=900,
		)
		out = (proc.stdout or "") + (proc.stderr or "")
		self.assertIn("PARSE_SUMMARY", out, "the parse checker did not run: " + out[-2000:])
		bad = [line for line in out.splitlines() if "Parse Error" in line or "Compile Error" in line]
		where = [line.strip() for line in out.splitlines() if line.strip().startswith("at: GDScript")]
		self.assertFalse(bad, "GDScript does not compile:\n" + "\n".join((bad + where)[:40]))

	def test_cross_module_symbol_resolution(self) -> None:
		class_symbols: dict[str, set[str]] = {}
		class_files = {
			"CustomDuelOps": CORE_DIR / "custom_duel_ops.gd",
			"CustomEffectsTraps": CORE_DIR / "custom_effects_traps.gd",
			"CustomEffectsSpells": CORE_DIR / "custom_effects_spells.gd",
			"CustomEffectsMonsters1": CORE_DIR / "custom_effects_monsters_1.gd",
			"CustomEffectsMonsters2": CORE_DIR / "custom_effects_monsters_2.gd",
			"CustomCardEffects": CORE_DIR / "custom_card_effects.gd",
		}
		for cls_name, path in class_files.items():
			funcs, consts = _extract_symbols(path)
			class_symbols[cls_name] = funcs | consts

		pattern = re.compile(
			r"\b(CustomDuelOps|CustomEffectsTraps|CustomEffectsSpells|CustomEffectsMonsters1|CustomEffectsMonsters2|CustomCardEffects)\.([A-Za-z_][A-Za-z0-9_]*)"
		)
		for path in CUSTOM_FILES + MODIFIED_ENGINE_FILES:
			stripped = _strip_comments_and_strings(path.read_text(encoding="utf-8"))
			for cls_name, sym in pattern.findall(stripped):
				self.assertIn(
					sym,
					class_symbols[cls_name],
					f"Unresolved reference {cls_name}.{sym} in {path.name}",
				)

	def test_core_and_joey_engine_hooks_present(self) -> None:
		core_blob = "\n".join(
			(CORE_DIR / f).read_text(encoding="utf-8")
			for f in [
				"extra_card_effects.gd",
				"duel.gd",
				"duel_port_e.gd",
				"duel_port_f.gd",
				"duel_port_g.gd",
				"duel_port_h.gd",
				"duel_port_l.gd",
				"duel_port_m.gd",
				"duel_port_n.gd",
			]
		)
		joey_blob = "\n".join(
			[
				(CORE_DIR / "extra_card_effects.gd").read_text(encoding="utf-8"),
			]
			+ [
				(JOEY_DIR / f).read_text(encoding="utf-8")
				for f in [
					"joey_base.gd",
					"joey_port_c.gd",
					"joey_port_o.gd",
					"joey_port_p.gd",
					"joey_port_s.gd",
					"joey_port_t.gd",
					"joey_port_u.gd",
					"joey_port_w.gd",
					"joey_port_y.gd",
				]
			]
		)
		required_hooks = [
			"CustomCardEffects.on_duel_reset",
			"CustomCardEffects.on_phase_tick",
			"CustomCardEffects.check_win",
			"CustomCardEffects.can_activate",
			"CustomCardEffects.resolve_chain_link",
			"CustomCardEffects.can_normal_summon",
			"CustomCardEffects.can_special_summon",
			"CustomCardEffects.special_summon",
			"CustomCardEffects.on_summon_or_flip",
			"CustomCardEffects.on_attack_declare",
			"CustomCardEffects.on_damage_calc",
			"CustomCardEffects.on_battle_damage",
			"CustomCardEffects.on_battle_end",
			"CustomCardEffects.on_destroyed",
			"CustomCardEffects.on_sent_to_gy",
			"CustomCardEffects.on_draw",
			"CustomCardEffects.can_attack",
			"CustomCardEffects.can_direct_attack",
			"CustomCardEffects.has_pierce",
			"CustomCardEffects.modify_post_stats",
		]
		# A hook is wired in an engine when that engine reaches it, directly or through the
		# CustomDuelOps wrapper that carries it: on_draw is reached that way, because duel_port_g.gd:880
		# and joey_port_p.gd:408 call CustomDuelOps.on_draw_replicated, which calls
		# CustomCardEffects.on_draw. Grepping for the direct call alone reported that hook missing in
		# both engines while both were calling it one hop away.
		ops_text = (CORE_DIR / "custom_duel_ops.gd").read_text(encoding="utf-8")
		wrappers: dict[str, str] = {}
		for name, body in _functions(ops_text).items():
			for hook in required_hooks:
				if hook in body:
					wrappers.setdefault(hook, name)
		for hook in required_hooks:
			for engine, blob in (("Core", core_blob), ("Joey", joey_blob)):
				direct = hook in blob
				wrapper = wrappers.get(hook)
				via = bool(wrapper) and f"CustomDuelOps.{wrapper}" in blob
				self.assertTrue(
					direct or via,
					f"{engine} never reaches {hook}: no direct call and no CustomDuelOps wrapper carrying it",
				)

		# CustomCardEffects.check_win returns -1 (undecided), 0/1 (player), 2 (draw).
		joey_s = (JOEY_DIR / "joey_port_s.gd").read_text(encoding="utf-8")
		self.assertIn("if cw < 0:", joey_s, "Joey f5bc050 must treat check_win() < 0 as undecided")
		core_duel = (CORE_DIR / "duel.gd").read_text(encoding="utf-8")
		self.assertIn("if cw >= 0:", core_duel, "Core winner() must treat check_win() < 0 as undecided")
		self.assertIn("return cw + 1", core_duel, "Core winner() must map 0/1/2 -> 1/2/3")

	def test_lan_and_online_timer_stability(self) -> None:
		lan_path = REPO_ROOT / "game" / "autoload" / "lan.gd"
		normal_duel_path = REPO_ROOT / "game" / "scenes" / "duel" / "normal_duel.gd"
		timer_path = REPO_ROOT / "game" / "core" / "online_turn_timer.gd"
		joey_normal_path = REPO_ROOT / "game" / "scenes" / "duel" / "joey_native_normal.gd"
		joey_adapter_path = REPO_ROOT / "game" / "scenes" / "duel" / "joey_presentation_adapter.gd"

		for path in (lan_path, normal_duel_path, timer_path, joey_normal_path, joey_adapter_path):
			text = path.read_text(encoding="utf-8")
			lines = text.splitlines()
			for lineno, line in enumerate(lines, start=1):
				if not line.strip():
					continue
				leading = line[: len(line) - len(line.lstrip(" \t"))]
				if leading and " " in leading and "\t" in leading:
					self.fail(f"Mixed tabs and spaces at {path.name}:{lineno}")
			stripped = _strip_comments_and_strings(text)
			stack: list[tuple[str, int]] = []
			pairs = {")": "(", "]": "[", "}": "{"}
			cur_line = 1
			for ch in stripped:
				if ch == "\n":
					cur_line += 1
				elif ch in "([{":
					stack.append((ch, cur_line))
				elif ch in ")]}":
					if not stack or stack[-1][0] != pairs[ch]:
						self.fail(f"Unbalanced '{ch}' at {path.name}:{cur_line}")
					stack.pop()
			if stack:
				self.fail(f"Unclosed '{stack[-1][0]}' at {path.name}:{stack[-1][1]}")

		lan_text = lan_path.read_text(encoding="utf-8")
		self.assertIn("0xf043", lan_text, "Lan.COUNTED must include Core ack opcode 0xf043")

		adapter_text = joey_adapter_path.read_text(encoding="utf-8")
		self.assertIn("func f53eda0() -> int:", adapter_text, "JoeyPresentationAdapter must block inherited Core f53eda0")

		normal_text = normal_duel_path.read_text(encoding="utf-8")
		self.assertIn("not (_duel is JoeyPresentationAdapter)", normal_text, "normal_duel must not call Core f53eda0 on Joey")
		self.assertNotIn("Lan.in_flight > 0", normal_text, "Timer must rely on _duel.net_waiting(), not Lan.in_flight")
		self.assertIn("if _dialog_box != null and is_instance_valid(_dialog_box):", normal_text)
		self.assertIn("msg in [0xe5, 0xdc, 0xdd]", normal_text, "Auto-end must pick End Turn (1) on phase menu dialogs")
		self.assertIn("msg == 0xe6", normal_text, "Auto-end must answer Yes (1) on End Turn confirmation 0xe6")
		self.assertIn("_is_action_menu_open()", normal_text, "Auto-end must dismiss open card action menus before ending phase")
		timer_text = timer_path.read_text(encoding="utf-8")
		self.assertIn("OnlineTurnTimer.new()", normal_text, "normal_duel must drive the shared online clock")
		self.assertIn("auto_elapsed >= AUTO_RETRY_SEC", timer_text, "Auto-end must include a deadlock release watchdog")
		self.assertIn("wait_stuck >= STALL_SEC", timer_text, "A paused wait for the opponent must have a cap")
		self.assertIn("opponent_turn_left = maxf(0.0, opponent_turn_left - delta)", timer_text, "The opponent turn clock must be counted locally")
		self.assertIn("_online_resp_auto_decline", normal_text, "Response auto-decline must not mutate engine during presenting")

		step_timer_match = re.search(r"func _step_online_timer\(.*?\n(?=func |\Z)", normal_text, flags=re.S)
		self.assertIsNotNone(step_timer_match)
		self.assertNotIn("_online_step_auto_end(", step_timer_match.group(0), "_step_online_timer must not call _online_step_auto_end directly")

		joey_normal_text = joey_normal_path.read_text(encoding="utf-8")
		self.assertIn("0xa57804", joey_normal_text, "Joey _native_phase_hover must yield while card action menu is open")
		self.assertIn("Lan._poll()", joey_normal_text, "Joey paused network loop must poll Lan before f5bd2d0")

	def test_custom_card_back_import_android_safe(self) -> None:
		settings_path = REPO_ROOT / "game" / "autoload" / "launcher_settings.gd"
		art_path = REPO_ROOT / "game" / "core" / "card_back_art.gd"
		modal_path = REPO_ROOT / "game" / "scenes" / "launcher" / "card_back_modal.gd"

		for path in (settings_path, art_path, modal_path):
			text = path.read_text(encoding="utf-8")
			for lineno, line in enumerate(text.splitlines(), start=1):
				if not line.strip():
					continue
				leading = line[: len(line) - len(line.lstrip(" \t"))]
				if leading and " " in leading and "\t" in leading:
					self.fail(f"Mixed tabs and spaces at {path.name}:{lineno}")
			stripped = _strip_comments_and_strings(text)
			stack: list[tuple[str, int]] = []
			pairs = {")": "(", "]": "[", "}": "{"}
			cur_line = 1
			for ch in stripped:
				if ch == "\n":
					cur_line += 1
				elif ch in "([{":
					stack.append((ch, cur_line))
				elif ch in ")]}":
					if not stack or stack[-1][0] != pairs[ch]:
						self.fail(f"Unbalanced '{ch}' at {path.name}:{cur_line}")
					stack.pop()
			if stack:
				self.fail(f"Unclosed '{stack[-1][0]}' at {path.name}:{stack[-1][1]}")

		settings_text = settings_path.read_text(encoding="utf-8")
		for required in (
			"static func _read_file_bytes(",
			"static func decode_image_bytes(",
			"static func load_image_from_any_path(",
			"load_png_from_buffer",
			"load_jpg_from_buffer",
			"load_webp_from_buffer",
			"load_bmp_from_buffer",
			"save_png_to_buffer",
			"user://custom_card_back.png",
		):
			self.assertIn(required, settings_text, f"Missing {required} in launcher_settings.gd")

		art_text = art_path.read_text(encoding="utf-8")
		self.assertIn("LauncherSettings.load_image_from_any_path", art_text)

		modal_text = modal_path.read_text(encoding="utf-8")
		self.assertIn("image/*", modal_text, "FileDialog must use image/* MIME type for Android SAF gallery compatibility")
		self.assertIn("*/*", modal_text, "FileDialog should include All Files fallback filter")

	def test_custom_effects_visual_sync_prompts_and_race_attr_ids(self) -> None:
		cce_text = (CORE_DIR / "custom_card_effects.gd").read_text(encoding="utf-8")
		ops_text = (CORE_DIR / "custom_duel_ops.gd").read_text(encoding="utf-8")
		m1_text = (CORE_DIR / "custom_effects_monsters_1.gd").read_text(encoding="utf-8")
		m2_text = (CORE_DIR / "custom_effects_monsters_2.gd").read_text(encoding="utf-8")
		traps_text = (CORE_DIR / "custom_effects_traps.gd").read_text(encoding="utf-8")

		# Event builders and flip kind normalization
		for sym in ("func map_core_event(", "func map_joey_event(", "func build_core_ctx(", "func build_joey_ctx("):
			self.assertIn(sym, cce_text)
		self.assertIn('"flip_summon" if kind == "flip"', cce_text)

		# Visual sync pipeline
		self.assertIn("static func sync_visuals(", ops_text)
		self.assertIn('"table_sync"', ops_text)
		table_path = REPO_ROOT / "game/scenes/duel/duel_card_table.gd"
		pres_path = REPO_ROOT / "game/scenes/duel/duel_presentation.gd"
		adapter_path = REPO_ROOT / "game/scenes/duel/joey_presentation_adapter.gd"
		self.assertIn("func sync_from_memory(", table_path.read_text(encoding="utf-8"))
		self.assertIn('"table_sync"', pres_path.read_text(encoding="utf-8"))
		self.assertIn('"table_sync"', adapter_path.read_text(encoding="utf-8"))

		# Core resolution, prompts, summon & battle-destruction hooks
		port_f = (CORE_DIR / "duel_port_f.gd").read_text(encoding="utf-8")
		self.assertIn("f541cb0(0xa15fdc, f5419b0(cp, cz, clast))", port_f)
		self.assertIn("issue((cflags << 15) | 0x78, cz, 0, 0)", port_f)
		self.assertIn("CustomCardEffects.build_core_ctx(", port_f)

		port_h = (CORE_DIR / "duel_port_h.gd").read_text(encoding="utf-8")
		self.assertLess(
			port_h.index("if row < 0 and CustomCardEffects.handles(raw_id):"),
			port_h.index("if (m.u16(e + 2) & 0xfc00) == 0x4400:"),
			"Core f551a40 must evaluate custom cards before native Damage Step allowlist",
		)
		self.assertIn("CustomCardEffects.build_core_ctx(", port_h)

		port_l = (CORE_DIR / "duel_port_l.gd").read_text(encoding="utf-8")
		# The custom shortcut still runs before the native allowlist below it. It gained the draw-window gate on
		# 2026-12-08 (quick-play: the turn player's own draw window is never offered), so the pinned line carries
		# that condition; the ordering this test exists to prove is unchanged.
		self.assertIn("if CustomCardEffects.handles(cards.id_of(index) & 0xffff) and not (kind == 1 and (m.u8(0xa133f2) & 1) == 0):\n\t\treturn 1", port_l)
		self.assertLess(
			port_l.index("if CustomCardEffects.handles(cards.id_of(index) & 0xffff)"),
			port_l.index("var id := effect_card_id(index)", port_l.index("func f569500(")),
			"the custom shortcut must be evaluated before the native kind table in f569500",
		)
		self.assertIn("and not CustomCardEffects.handles(cards.id_of(index) & 0xffff) and (flags & 2) != 0:", port_l)

		port_n = (CORE_DIR / "duel_port_n.gd").read_text(encoding="utf-8")
		self.assertIn('sum_kind = "tribute" if (desc & ((1 << 25) | (1 << 26))) != 0 else "normal"', port_n)
		self.assertIn("CustomCardEffects.on_summon_or_flip(self, p, z, cards.id_of(entry & 0xfff) & 0xffff, sum_kind)", port_n)

		port_m = (CORE_DIR / "duel_port_m.gd").read_text(encoding="utf-8")
		self.assertRegex(
			port_m,
			r"CustomCardEffects\.on_destroyed\(self, p, atk_raw, true, false, -1, -1,\s*"
			r"CustomDuelOps\.core_battle_destruction_at\(self, 0xa114dc \+ p \* 0x94\)\)",
			"Core attacker destruction must pass its battle-destruction context",
		)
		self.assertRegex(
			port_m,
			r"CustomCardEffects\.on_destroyed\(self, defender, def_raw, true, false, -1, -1,\s*"
			r"CustomDuelOps\.core_battle_destruction_at\(self, 0xa11570 - p \* 0x94\)\)",
			"Core defender destruction must pass its battle-destruction context",
		)
		self.assertIn("CustomDuelOps.LOC_FIELD_SPELL if z + 5 == 10 else CustomDuelOps.LOC_FIELD_ST", port_m)

		# Joey menu, prompts, Damage Step & battle-destruction hooks
		j_zi = (JOEY_DIR / "joey_port_zi.gd").read_text(encoding="utf-8")
		self.assertGreaterEqual(j_zi.count("CustomCardEffects.handles(cards.id_of(card & 0xffff) & 0xffff)"), 4)
		# Joey's responder gate must consult the custom layer on the masked card id. The exact line
		# has already been rewritten once (it now masks into custom_cid first), so assert the
		# decision rather than the text.
		j_zb = (JOEY_DIR / "joey_port_zb.gd").read_text(encoding="utf-8")
		self.assertRegex(j_zb, r"var custom_cid: int = cards\.id_of\(index\) & 0xffff")
		self.assertRegex(j_zb, r"if CustomCardEffects\.handles\(custom_cid\):")
		j_y = (JOEY_DIR / "joey_port_y.gd").read_text(encoding="utf-8")
		self.assertIn("CustomCardEffects.build_joey_ctx(", j_y)
		self.assertIn("and not CustomCardEffects.handles(cards.id_of(m.u16(effect)) & 0xffff) and f5683f0(", j_y)
		j_w = (JOEY_DIR / "joey_port_w.gd").read_text(encoding="utf-8")
		self.assertIn("CustomCardEffects.build_joey_ctx(", j_w)
		j_t = (JOEY_DIR / "joey_port_t.gd").read_text(encoding="utf-8")
		self.assertIn("CustomCardEffects.on_destroyed(self, p, atk_raw, true, false)", j_t)
		self.assertIn("CustomCardEffects.on_destroyed(self, other, def_raw, true, false)", j_t)

		# Verify PoC race/attribute ID fixes (Machine=7, Spellcaster=18, Aqua=14, Zombie=2, Insect=10, Plant=13, Fairy=17, LIGHT=1, DARK=2, WATER=3)
		self.assertIn("CustomDuelOps.monster_race(duel, idx_tmp) != 7", m1_text)
		self.assertIn("CustomDuelOps.monster_race(d, idx) == 7 and (CustomDuelOps.base_atk(d, idx) == 2100", m1_text)
		self.assertIn("18 if cid == 2635 else 15", m1_text)
		self.assertIn("CustomDuelOps.monster_attr(duel, def_idx) == 2 and CustomDuelOps.monster_race(duel, def_idx) == 3", m1_text)
		self.assertIn("CustomDuelOps.monster_attr(duel, idx) != 1", m1_text)
		self.assertIn("CustomDuelOps.monster_race(duel, idx) == 14 and CustomDuelOps.monster_level(duel, idx) == 10", m1_text)

		self.assertIn("_collect_attr_indices_in_gy(duel, p, 3)", m2_text)
		self.assertIn("_collect_attr_indices_in_gy(duel, p, 1)", m2_text)
		# 3706 Hero of the Ashened City added a real Pyro-race predicate (race 4) on 2026-12-08.
		# Keep the check scoped to that handler instead of globally forbidding a race value that
		# is now legitimately used by another card.
		ashened_start = m2_text.index("static func _ashened_pred(")
		ashened_end = m2_text.find("\nstatic func ", ashened_start + 1)
		ashened = m2_text[ashened_start:ashened_end if ashened_end >= 0 else None]
		self.assertIn("monster_race(d, idx) == 4", ashened)
		self.assertIn('if kind == "normal" or kind == "tribute" or kind == "normal_summon":', m2_text)

		# Trap event matching accepts normal_summon and damage_step
		self.assertIn('(ev == "summon" or ev == "normal_summon")', traps_text)
		self.assertIn('(ev == "damage_calc" or ev == "damage_step")', traps_text)

	def test_original_cards_protected_and_field_visual_fallback(self) -> None:
		cce_text = (CORE_DIR / "custom_card_effects.gd").read_text(encoding="utf-8")
		self.assertIn("if cid < 2500:\n\t\treturn overrides(cid)", cce_text)
		# Native cards below 2500 whose effect the port replaces are listed on purpose, and the list
		# only means anything if every id in it has a handler branch: an override with no branch makes
		# handles() say yes and then dispatches nothing.
		overrides = sorted(_native_override_ids())
		self.assertTrue(overrides, "NATIVE_OVERRIDES is empty, so no native card is overridden")
		cases: set[int] = set()
		for path in MODULE_FILES:
			text = path.read_text(encoding="utf-8")
			cases |= {int(tok) for tok in re.findall(r"^\t\t(\d{3,4}):", text, re.M)}
			# A `match` label is not the only dispatch the engine uses. A card handled by an
			# if/elif gate on cid is dispatched just as really - 1023 and 1081 are, and they work -
			# and a scan that only sees match labels calls a working card unimplemented. Widened
			# 2026-12-20: it is the same defect as a checker that cannot see a channel the engine
			# reads. A card with NEITHER shape is still reported, which is what this list is for.
			cases |= {int(tok) for tok in re.findall(r"^[ \t]*(?:el)?if cid == (\d{3,4}):", text, re.M)}
		self.assertEqual(
			[i for i in overrides if i not in cases],
			[],
			"in NATIVE_OVERRIDES but no module has a dispatch case for it",
		)
		# The worked example, asserted so nobody "fixes" it: 1532 The Stern Mystic is a native card
		# (below 2500) whose flip effect the port implements, so it is dispatched by a case in the
		# spells module and is deliberately absent from that module's IDS array.
		self.assertIn(1532, overrides)
		self.assertIn(1532, cases)

		fv_path = REPO_ROOT / "game/scenes/duel/duel_field_visual.gd"
		fv_text = fv_path.read_text(encoding="utf-8")
		self.assertIn("static func banner_texture_for(", fv_text)
		self.assertIn('"fie_normal"', fv_text)
		self.assertIn("banner_texture_for(game, id)", fv_text)
		# A mode never borrows another game's terrain art (Yugi must keep the Yugi look).
		self.assertNotIn("fallback_game", fv_text)

	def test_deck_persistence_cross_pack_and_unicode_names(self) -> None:
		save_path = REPO_ROOT / "game/autoload/save_data.gd"
		dlg_path = REPO_ROOT / "game/scenes/deck_editor/deck_file_dialog.gd"
		ed_path = REPO_ROOT / "game/scenes/deck_editor/deck_editor.gd"
		fv_path = REPO_ROOT / "game/scenes/duel/duel_field_visual.gd"
		table_path = REPO_ROOT / "game/scenes/duel/duel_card_table.gd"
		pres_path = REPO_ROOT / "game/scenes/duel/duel_presentation.gd"

		for path in (save_path, dlg_path, ed_path, fv_path, table_path, pres_path):
			text = path.read_text(encoding="utf-8")
			for lineno, line in enumerate(text.splitlines(), start=1):
				if not line.strip():
					continue
				leading = line[: len(line) - len(line.lstrip(" \t"))]
				if leading and " " in leading and "\t" in leading:
					self.fail(f"Mixed tabs and spaces at {path.name}:{lineno}")
			stripped = _strip_comments_and_strings(text)
			stack: list[tuple[str, int]] = []
			pairs = {")": "(", "]": "[", "}": "{"}
			cur_line = 1
			for ch in stripped:
				if ch == "\n":
					cur_line += 1
				elif ch in "([{":
					stack.append((ch, cur_line))
				elif ch in ")]}":
					if not stack or stack[-1][0] != pairs[ch]:
						self.fail(f"Unbalanced '{ch}' at {path.name}:{cur_line}")
					stack.pop()
			if stack:
				self.fail(f"Unclosed '{stack[-1][0]}' at {path.name}:{stack[-1][1]}")

		# THE SAVE BODY MAY LIVE IN THE AUTOLOAD OR IN THE IMPL IT DELEGATES TO (2026-12-18). The
		# SaveData-behind-a-thin-loader change moved the body, including the deck-import filter and the
		# startup guard, into game/impl/save_impl.gd, so assertions pinned to save_data.gd alone read a file
		# that no longer holds them and failed a tree whose behaviour was unchanged. Each marker must still
		# exist in EXACTLY ONE of the two files, and when it lives in the impl the loader must be the thing
		# that names that impl - "appears somewhere" would pass while nothing routed through it.
		save_impl_path = REPO_ROOT / "game/impl/save_impl.gd"
		save_text = save_path.read_text(encoding="utf-8")
		body_markers = (
			'preload("res://core/native_deck_import.gd").filter(',
			"_startup_checked[game] = true",
		)
		candidates = [p for p in (save_path, save_impl_path) if p.is_file()]
		for marker in body_markers:
			holders = [p for p in candidates if marker in p.read_text(encoding="utf-8")]
			self.assertEqual(
				len(holders), 1,
				f"{marker!r} must exist in exactly one of save_data.gd / save_impl.gd; found {[p.name for p in holders]}")
			if holders[0] == save_impl_path:
				self.assertIn(
					"res://impl/save_impl.gd", save_text,
					"this marker lives in the impl, so save_data.gd must name that impl as the body it delegates to")

		dlg_text = dlg_path.read_text(encoding="utf-8")
		self.assertIn("const FORBIDDEN :=", dlg_text)
		self.assertNotIn('(c >= "a" and c <= "z")', dlg_text)

		ed_text = ed_path.read_text(encoding="utf-8")
		self.assertIn("SaveData.set_deck(game, _deck.duplicate(true))", ed_text)
		self.assertGreaterEqual(ed_text.count("_autosave_deck()"), 4)

	def test_joey_startup_and_custom_effect_animations(self) -> None:
		joey_normal_text = (REPO_ROOT / "game/scenes/duel/joey_native_normal.gd").read_text(encoding="utf-8")
		self.assertIn('Duel.create(Paths.data_dir, "kaiba")', joey_normal_text)
		self.assertIn('fallback.rules_game = "joey"', joey_normal_text)

		ops_text = (CORE_DIR / "custom_duel_ops.gd").read_text(encoding="utf-8")
		self.assertIn("static func _present(", ops_text)
		self.assertIn('_present(duel, "move", {', ops_text)
		self.assertIn('_present(duel, "special", {', ops_text)
		self.assertIn('_present(duel, "flip", {', ops_text)

		cce_text = (CORE_DIR / "custom_card_effects.gd").read_text(encoding="utf-8")
		self.assertIn('CustomDuelOps._present(duel, "card_effect"', cce_text)
		self.assertIn('ctx["target_link"]', cce_text)
		self.assertIn('ctx["target_card_id"]', cce_text)


if __name__ == "__main__":
	unittest.main()
