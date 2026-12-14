"""Tests for tools/checks/pack_contents.py: missing data, art and scenes are caught; a full pack passes."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from tools.checks import pack_contents

IMPORT = '[deps]\nsource_file="res://assets/art/a.jpg"\ndest_files=["res://.godot/imported/a.jpg-1.ctex"]\n'
RUN = f"ghosts/field/runs/aa/{'a' * 64}.json"
FILES = {
    "project.godot": '[application]\nrun/main_scene="res://src/main/play.tscn"\n',
    "src/main/play.tscn": "",
    "src/main/main.tscn": "",
    "src/table/trial_recruit.gd": "",
    "src/table/grove_menu_sound/deal.wav": "",
    "src/table/grove_menu_sound/deal.wav.import": '[remap]\n\nimporter="keep"\n',
    "assets/card_data.json": "{}",
    "assets/art/a.jpg": "",
    "assets/art/a.jpg.import": IMPORT,
    "tests/test_x.gd": "",
    ".godot/imported/a.jpg-1.ctex": "",
    pack_contents.GHOST_INDEX: "",
    RUN: "{}",
}
FULL = {
    "src/main/play.tscn.remap",
    "src/main/main.tscn.remap",
    "src/table/trial_recruit.gd",
    "src/table/grove_menu_sound/deal.wav",
    "assets/card_data.json",
    "assets/art/a.jpg.import",
    ".godot/imported/a.jpg-1.ctex",
    pack_contents.GHOST_INDEX,
    RUN,
}


class PackContentsTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        for rel, text in FILES.items():
            (self.root / rel).parent.mkdir(parents=True, exist_ok=True)
            (self.root / rel).write_text(text, encoding="utf-8")

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def problems(self, listing: set[str]) -> list[str]:
        return pack_contents.missing_files(listing, self.root, pack_contents.project_files(self.root))

    def test_full_pack_passes(self) -> None:
        self.assertEqual(self.problems(FULL), [])

    def test_missing_json_is_caught(self) -> None:
        self.assertEqual(self.problems(FULL - {"assets/card_data.json"}), ["assets/card_data.json (data file)"])

    def test_missing_imported_art_is_caught(self) -> None:
        found = self.problems(FULL - {".godot/imported/a.jpg-1.ctex"})
        self.assertEqual(found, ["assets/art/a.jpg (imported copy .godot/imported/a.jpg-1.ctex)"])

    def test_missing_main_scene_and_shipped_test_files_are_caught(self) -> None:
        found = self.problems((FULL - {"src/main/play.tscn.remap"}) | {"tests/test_x.gd"})
        self.assertIn("the main scene (src/main/play.tscn)", found)
        self.assertIn("tests/test_x.gd (development-only folder)", found)

    def test_table_needs_raw_clips_and_rule_sources(self) -> None:
        for path in ["src/table/grove_menu_sound/deal.wav", "src/table/trial_recruit.gd"]:
            with self.subTest(path=path):
                self.assertEqual(self.problems((FULL - {path}) | {path + ".remap"}), [f"{path} (raw table file)"])

    def test_clean_table_does_not_need_a_staged_field(self) -> None:
        (self.root / "ghosts/field").rename(self.root / ".unstaged")
        self.assertEqual(self.problems(FULL - {pack_contents.GHOST_INDEX, RUN}), [])

    def test_table_retains_the_replay_scene(self) -> None:
        found = self.problems(FULL - {"src/main/main.tscn.remap"})
        self.assertIn("the recorded game scene (src/main/main.tscn)", found)

    def test_legacy_scene_still_needs_a_field(self) -> None:
        (self.root / "ghosts/field").rename(self.root / ".unstaged")
        (self.root / "project.godot").write_text('[application]\nrun/main_scene="res://src/main/main.tscn"\n')
        found = self.problems(FULL - {pack_contents.GHOST_INDEX, RUN})
        self.assertIn(f"{pack_contents.GHOST_INDEX} (ghost field index)", found)
        self.assertIn("ghosts/field/runs/ (ghost field)", found)

    def test_missing_ghost_index_and_runs_are_caught(self) -> None:
        found = self.problems(FULL - {pack_contents.GHOST_INDEX, RUN})
        self.assertIn(f"{pack_contents.GHOST_INDEX} (ghost field index)", found)
        self.assertIn("ghosts/field/runs/ (ghost field)", found)


if __name__ == "__main__":
    unittest.main()
