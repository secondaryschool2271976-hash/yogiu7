"""The Arabic dialog table is only read while the pack has no dlg_ara.json.

`dialog_texts()` in the game tries `dlg_<lang>.json` first and falls back to `dlg_eng.json` plus the Arabic
table in `game/translations/arabic_dialogs.gd`. The shipped pack carries dlg_eng, dlg_fra, dlg_ger, dlg_ita,
dlg_jpn and dlg_spa - and no dlg_ara.json - which is the only reason the Arabic table wins.

So the failure this test prevents is silent by construction: the day a dlg_ara.json appears in the pack, the
Arabic table stops being read and the box reverts to English with no error anywhere, in the game or in a log.
Failing the build is the only place that can catch it, because nothing at runtime can.

This test reads the tree only; it needs no downloads and no pack.
"""
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
FORBIDDEN_NAME = "dlg_ara.json"
ARABIC_TABLE = REPO_ROOT / "game" / "translations" / "arabic_dialogs.gd"


class DlgAraGuardTests(unittest.TestCase):
    def test_no_dlg_ara_json_anywhere_in_the_tree(self):
        found = [str(p.relative_to(REPO_ROOT)) for p in REPO_ROOT.rglob(FORBIDDEN_NAME) if p.is_file()]
        self.assertEqual(
            [], found,
            "A dlg_ara.json exists: " + ", ".join(found) + ". dialog_texts() tries dlg_<lang>.json FIRST, so this "
            "file silently replaces the Arabic table in game/translations/arabic_dialogs.gd and the box reverts to "
            "English with no error. Delete the file, or teach dialog_texts() to merge it with the table before "
            "adding one - do not ship it as-is.")

    def test_the_arabic_table_is_present_and_not_empty(self):
        # The guard above is only meaningful while the table it protects is still there and still carries keys.
        self.assertTrue(ARABIC_TABLE.is_file(), f"missing {ARABIC_TABLE.relative_to(REPO_ROOT)}")
        text = ARABIC_TABLE.read_text(encoding="utf-8")
        keys = [line for line in text.splitlines() if line.strip() and line.strip()[0].isdigit() and ":" in line]
        self.assertGreater(len(keys), 0, "arabic_dialogs.gd carries no numeric dialog keys")


if __name__ == "__main__":
    unittest.main()
