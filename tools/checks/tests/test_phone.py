"""Tests for tools/phone/phone.py: what fails a shape, what the scratch copy changes, what is measured.

No emulator and no Godot: the judging, the project patch and the measuring are plain functions.
"""

from __future__ import annotations

import hashlib
import importlib.util
import json
import shutil
import tempfile
import unittest
from pathlib import Path

from tools.phone import phone

ROOT = Path(__file__).resolve().parents[3]
READY = f"12-05 10:00:00.000 I/godot   ( 1): {phone.READY_LINE}\n"
RESULT = f"12-05 10:09:00.000 I/godot   ( 1): {phone.PROBE}screen result\n"
PASSED = {"tap_opened_recruit": True, "swipe_bought_card": True}


class FakeGame:
    """What judge() reads of a Game."""

    def __init__(self, text: str, checks: dict, blank: list[str] | None = None) -> None:
        self.text = text
        self.result: dict = {"checks": checks, "shots": [{"file": "01-start.jpg"}]}
        self.blank = blank or []

    def log_text(self) -> str:
        return self.text


class JudgeTests(unittest.TestCase):
    def test_a_whole_game_with_both_touch_checks_passes(self):
        self.assertEqual(phone.judge(FakeGame(READY + RESULT, dict(PASSED))), [])

    def test_no_result_screen_fails(self):
        reasons = phone.judge(FakeGame(READY, dict(PASSED)))
        self.assertTrue(any("not played to its result screen" in reason for reason in reasons), reasons)

    def test_a_result_before_the_ready_line_does_not_count(self):
        reasons = phone.judge(FakeGame(RESULT + READY, dict(PASSED)))
        self.assertTrue(any("not played to its result screen" in reason for reason in reasons), reasons)

    def test_each_touch_check_is_needed(self):
        for missing in PASSED:
            checks = {name: True for name in PASSED if name != missing}
            reasons = phone.judge(FakeGame(READY + RESULT, checks))
            self.assertEqual(reasons, [f"touch check '{missing}' did not pass"])

    def test_an_error_line_fails(self):
        text = READY + "12-05 10:01:00.000 E/godot   ( 1): ERROR: CanvasShaderGLES3: Program linking failed:\n" + RESULT
        reasons = phone.judge(FakeGame(text, dict(PASSED)))
        self.assertEqual(len(reasons), 1)
        self.assertIn("Program linking failed", reasons[0])

    def test_a_blank_screenshot_fails(self):
        reasons = phone.judge(FakeGame(READY + RESULT, dict(PASSED), ["01-start.jpg (1 colours)"]))
        self.assertEqual(reasons, ["blank screenshot(s): 01-start.jpg (1 colours)"])

    def test_a_crash_fails(self):
        text = READY + RESULT + "12-05 10:09:01.000 E/AndroidRuntime( 1): FATAL EXCEPTION: main\n"
        self.assertTrue(any("crashed" in reason for reason in phone.judge(FakeGame(text, dict(PASSED)))))


class ProblemLineTests(unittest.TestCase):
    def test_the_two_engine_lines_are_tolerated_and_nothing_else(self):
        text = "\n".join(
            [
                "E/godot: WARNING: Property not found: 'xr/shaders/enabled'.",
                "E/godot: WARNING: Failed to load cached shader, recompiling.",
                "E/godot: WARNING: Something else.",
                "E/godot: SCRIPT ERROR: Invalid call.",
                "I/godot: phone-probe: screen start",
            ]
        )
        self.assertEqual(
            phone.problem_lines(text), ["E/godot: WARNING: Something else.", "E/godot: SCRIPT ERROR: Invalid call."]
        )


class PatchTests(unittest.TestCase):
    def test_only_the_copy_changes_and_only_the_apk_preset(self):
        originals = {name: (ROOT / name).read_bytes() for name in ("project.godot", "export_presets.cfg")}
        with tempfile.TemporaryDirectory(prefix="phone-test-") as folder:
            project = Path(folder)
            for name, data in originals.items():
                (project / name).write_bytes(data)
            phone.patch_project(project, seed=7)
            presets = (project / "export_presets.cfg").read_text()
            settings = (project / "project.godot").read_text()
            self.assertTrue((project / "phone_probe/phone_probe.gd").exists())
        for name, data in originals.items():
            self.assertEqual(hashlib.sha256((ROOT / name).read_bytes()).digest(), hashlib.sha256(data).digest())
        self.assertIn('PhoneProbe="*res://phone_probe/phone_probe.gd"', settings)
        apk = presets[presets.index('name="Android APK"') : presets.index('name="Android AAB"')]
        for line in (
            "architectures/armeabi-v7a=false",
            "architectures/arm64-v8a=false",
            "architectures/x86=false",
            "architectures/x86_64=true",
            'command_line/extra_args="-- --seed 7"',
        ):
            self.assertIn(line + "\n", apk)
        # every other preset is as shipped
        shipped = originals["export_presets.cfg"].decode()
        self.assertEqual(presets[presets.index('name="Android AAB"') :], shipped[shipped.index('name="Android AAB"') :])
        self.assertEqual(presets[: presets.index('name="Android APK"')], shipped[: shipped.index('name="Android APK"')])

    def test_the_shipped_apk_preset_is_arm_only(self):
        shipped = (ROOT / "export_presets.cfg").read_text()
        apk = shipped[shipped.index('name="Android APK"') : shipped.index('name="Android AAB"')]
        self.assertIn("architectures/arm64-v8a=true\n", apk)
        self.assertIn("architectures/x86_64=false\n", apk)


def answer(screen: str, **parts: list) -> dict:
    out: dict = {"screen": screen, "targets": [], "controls": [], "texts": [], "marks": [], "cog": {}}
    out.update(parts)
    return out


class MeasureTests(unittest.TestCase):
    def measure(self, answers: dict[str, dict], window: list[int], transform: list[float], dpi: int) -> dict:
        result = {
            "device": {"dpi": dpi},
            "display": {"window": window, "viewport": [1920.0, 1080.0], "final_transform": transform},
        }
        with tempfile.TemporaryDirectory(prefix="phone-test-") as folder:
            for name, data in answers.items():
                (Path(folder) / f"{name}.json").write_text(json.dumps(data))
            return phone.measure(result, Path(folder))

    def test_a_20_by_9_phone_has_bars_left_and_right(self):
        measured = self.measure({}, [2400, 1080], [1.0, 0.0, 0.0, 1.0, 240.0, 0.0], 420)
        self.assertEqual(measured["bars_px"], {"left": 240, "right": 240, "top": 0, "bottom": 0})
        self.assertEqual(measured["unused_share"], 0.2)
        self.assertEqual(measured["screen_dp"], [914, 411])

    def test_small_targets_and_small_text_are_listed_at_the_size_drawn(self):
        start = answer(
            "start",
            controls=[
                {"name": "Button_Play", "path": "/root/Main/Start/Stage/Button_Play", "rect": [810, 500, 300, 58]},
                {"name": "Start", "path": "/root/Main/Start", "rect": [0, 0, 1920, 1080]},
            ],
            targets=[{"kind": "shop", "index": 0, "id": "", "name": "Sentry", "rect": [478, 52, 140, 250]}],
            texts=[
                {"words": "Play", "px": 24.0, "class": "GlassText", "path": "/root/Main/Start/a", "alpha": 1.0},
                {"words": "Bramble", "px": 84.0, "class": "GlassText", "path": "/root/Main/Start/b", "alpha": 1.0},
            ],
        )
        measured = self.measure({"start": start}, [1920, 1080], [1.0, 0.0, 0.0, 1.0, 0.0, 0.0], 420)
        # 58 px at 420 dpi is 22.1 dp; a 140 px card is 53.3 dp and passes; the screen itself is not a target
        self.assertEqual(
            [(entry["what"], entry["dp"]) for entry in measured["small_targets"]], [("Button_Play", [114.3, 22.1])]
        )
        self.assertEqual([(entry["words"], entry["sp"]) for entry in measured["small_text"]], [("Play", 9.1)])

    def test_under_a_panel_only_the_panel_counts(self):
        pause = answer(
            "pause",
            controls=[
                {
                    "name": "Button_Resume",
                    "path": "/root/Main/PauseLayer/Pause/Stage/Button_Resume",
                    "rect": [0, 0, 300, 58],
                },
                {"name": "CardsButton", "path": "/root/Main/Game/Recruit/CardsButton", "rect": [0, 0, 62, 62]},
            ],
            targets=[{"kind": "button", "index": 0, "id": "freeze", "rect": [0, 0, 88, 88]}],
        )
        measured = self.measure({"pause": pause}, [1920, 1080], [1.0, 0.0, 0.0, 1.0, 0.0, 0.0], 420)
        self.assertEqual([entry["what"] for entry in measured["small_targets"]], ["Button_Resume"])

    def test_a_target_past_the_edge_is_named(self):
        held = answer(
            "recruit", targets=[{"kind": "shop", "index": 4, "id": "", "name": "A", "rect": [1288, -8, 168, 300]}]
        )
        measured = self.measure({"recruit": held}, [1920, 1080], [1.0, 0.0, 0.0, 1.0, 0.0, 0.0], 420)
        self.assertEqual([entry["what"] for entry in measured["past_the_edge"]], ["shop A"])


@unittest.skipUnless(importlib.util.find_spec("PIL"), "Pillow is not installed")
class BlankTests(unittest.TestCase):
    def test_one_flat_colour_is_blank_and_a_picture_is_not(self):
        from PIL import Image

        self.assertTrue(phone.is_blank(Image.new("RGB", (1280, 720), (128, 128, 128)))[0])
        picture = Image.radial_gradient("L").resize((1280, 720)).convert("RGB")
        self.assertFalse(phone.is_blank(picture)[0])


class ShapeTests(unittest.TestCase):
    def test_the_default_run_has_a_16_by_9_a_20_by_9_and_a_small_phone(self):
        shapes = {name: phone.SHAPES[name] for name in phone.DEFAULT_SHAPES}
        ratios = {round(max(w, h) / min(w, h), 2) for w, h, _, _ in shapes.values()}
        self.assertIn(1.78, ratios)
        self.assertIn(2.22, ratios)
        self.assertTrue(any(min(w, h) * 160 / dpi <= 360 for w, h, dpi, _ in shapes.values()))

    def test_the_tools_are_where_the_readme_says(self):
        self.assertTrue(shutil.which("git"))
        for name in ("phone", "phone.py", "phone_probe.gd", "log_allowlist.txt", "README.md"):
            self.assertTrue((ROOT / "tools/phone" / name).exists(), name)


if __name__ == "__main__":
    unittest.main()
