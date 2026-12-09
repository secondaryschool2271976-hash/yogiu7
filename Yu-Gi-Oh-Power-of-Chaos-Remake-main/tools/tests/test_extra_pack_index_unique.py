from __future__ import annotations

import json
import os
import pathlib
import struct
import unittest

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
EXTRA_CARDS_JSON = REPO_ROOT / "game/assets/cards/extra_cards.json"

# Mirrors CardTables.MAX_INDEX (game/duel/core/card_tables.gd): the engine's card reference is 12 bits, so
# prop() reads the index with PROP_INDEX_MASK 0xfff and MAX_INDEX is one below it; the merge refuses
# anything above MAX_INDEX.
MAX_INDEX = 0xFFE

# The pool the engine actually ships in the data pack. It is not in the repo, so the base-slot half of the
# check runs only where it can be found; the duplicate half always runs. Where it is looked for, in order:
# the data directory named by POC_DATA_DIR (the same directory a duel run takes as --data), a copy
# committed inside the repo, and the path this test has always used on a machine that keeps the pack there.
def pool_candidates() -> list[pathlib.Path]:
	data_dir = os.environ.get("POC_DATA_DIR", "").strip()
	candidates = []
	if data_dir:
		candidates.append(pathlib.Path(data_dir) / "common/bin/card_id.bin")
	candidates.append(REPO_ROOT / "game/assets/common/bin/card_id.bin")
	candidates.append(pathlib.Path("/tmp/data/common/bin/card_id.bin"))
	return candidates


def rows() -> list[dict]:
	parsed = json.loads(EXTRA_CARDS_JSON.read_text(encoding="utf-8"))
	return parsed["cards"]


class ExtraPackIndexUnique(unittest.TestCase):
	"""The index in extra_cards.json is the engine's table slot, not a label.

	CardTables._merge_extra_cards does ids[idx] = iid, props[idx] = ..., packs[idx] = ... in file order, so a
	second row on an index already held by another card overwrites it and the earlier card disappears with no
	error anywhere. MEASURED 2026-12-08: six rows at 2030-2034 evicted the five Legendary Knights, the engine
	answered "UNKNOWN CARD 3504", and pytest, ship_check and the scene gate all stayed green.
	"""

	def test_no_two_rows_share_an_index(self) -> None:
		seen: dict[int, int] = {}
		duplicates = []
		for row in rows():
			idx = int(row.get("index", 0))
			iid = int(row.get("internal_id", 0))
			if idx in seen:
				duplicates.append((idx, seen[idx], iid))
			else:
				seen[idx] = iid
		self.assertEqual(
			[],
			duplicates,
			"two rows share an index, so the later one silently evicts the earlier card "
			"(index, first internal_id, second internal_id): %s" % duplicates,
		)

	def test_every_index_is_inside_the_table(self) -> None:
		bad = [
			(int(row.get("index", 0)), int(row.get("internal_id", 0)))
			for row in rows()
			if not 1 <= int(row.get("index", 0)) <= MAX_INDEX
		]
		self.assertEqual([], bad, "rows outside 1..%d, which the merge refuses: %s" % (MAX_INDEX, bad))

	def test_no_row_lands_on_an_occupied_pool_slot(self) -> None:
		candidates = pool_candidates()
		pool = next((p for p in candidates if p.exists()), None)
		if pool is None:
			# Fails rather than skips on purpose. A skip shows up as "OK (skipped=1)", which reads as a
			# pass in any summary, and MEASURED 2026-12-09: this half had never actually executed for
			# exactly that reason - the pack was not at either path it looked in.
			self.fail(
				"no card_id.bin at any of %s, so the base-slot half of this test did not run. Set "
				"POC_DATA_DIR to the data directory that holds common/bin/card_id.bin (the directory a "
				"duel run passes as --data)." % ", ".join(str(p) for p in candidates)
			)
		raw = pool.read_bytes()
		slots = len(raw) // 2
		base = struct.unpack("<%dH" % slots, raw[: slots * 2])
		collisions = []
		for row in rows():
			idx = int(row.get("index", 0))
			iid = int(row.get("internal_id", 0))
			if 0 < idx < slots and base[idx] not in (0, iid):
				collisions.append((idx, base[idx], iid))
		self.assertEqual(
			[],
			collisions,
			"a row lands on a card_id.bin slot another card already holds "
			"(index, pool internal_id, row internal_id): %s" % collisions,
		)


if __name__ == "__main__":
	unittest.main()
