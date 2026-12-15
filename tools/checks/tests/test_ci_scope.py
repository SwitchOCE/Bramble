"""The UI shortcut can skip only the bot simulation. Unknown changes run everything."""

import subprocess
import unittest
from pathlib import Path

CLASSIFIER = Path(__file__).resolve().parents[3] / "scripts" / "docs_only.sh"


class ScopeTests(unittest.TestCase):
    def scope(self, *paths: str) -> str:
        return subprocess.check_output(
            [str(CLASSIFIER), "--scope0"], input="".join(f"{path}\0" for path in paths), text=True
        ).strip()

    def test_docs_and_ui_can_mix(self):
        self.assertEqual(self.scope("docs/STATUS.md", "README.md"), "docs")
        self.assertEqual(self.scope("docs/STATUS.md", "src/glass/glass_card.gd", "tests/screens/test_shop.gd"), "ui")
        self.assertEqual(self.scope("assets/glass/l1/layout.json", "src/sound/sound_player.gd"), "ui")

    def test_both_sides_of_renames_count(self):
        for path in (
            "src/core/recruit/recruit.gd",
            "src/table/market.gd",
            "tests/core/core_kit.gd",
            "scripts/check.sh",
            "export_presets.cfg",
            "docs/ideation-track-2/tribes/mouse/units.json",
            "tools/art/waiting.txt",
            "unknown",
        ):
            with self.subTest(path=path):
                self.assertEqual(self.scope(path, "docs/old", "src/screens/foo.gd"), "full")
                self.assertEqual(self.scope("src/glass/foo.gd", "docs/new", path), "full")

    def test_empty_and_unusual_names(self):
        self.assertEqual(self.scope(), "full")
        self.assertEqual(self.scope("src/core/name\ndocs/other"), "full")
        self.assertEqual(self.scope("src/glass/space and\nnewline.gd"), "ui")

    def test_manual_docs_shortcut(self):
        for name, status in [("docs/STATUS.md", 0), ("src/screens/shop.gd", 1), ("", 1)]:
            self.assertEqual(
                subprocess.run([str(CLASSIFIER)], text=True, input=name, capture_output=True).returncode, status
            )
