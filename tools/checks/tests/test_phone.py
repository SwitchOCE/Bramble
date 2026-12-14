"""Tests for tools/phone/phone.py: the parts of its proof that need no emulator and no Godot.

The build touches only its own copy and its own adb; a missing touch fails a shape; a blank or
a frozen picture fails it; and a size in pixels becomes the right size in dp.
"""

from __future__ import annotations

import importlib.util
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from tools.phone import phone

ROOT = Path(__file__).resolve().parents[3]
LOG = (
    f"12-05 10:00:00.000 I/godot   ( 1): {phone.READY_LINE}\n"
    f"12-05 10:09:00.000 I/godot   ( 1): {phone.PROBE}screen result\n"
)


def record(**checks: bool) -> dict:
    """What judge() reads of a finished game."""
    shots = [{"file": f"0{i}-{name}.jpg", "blank": False} for i, name in enumerate(phone.REQUIRED, 1)]
    return {"checks": checks, "screens": list(phone.REQUIRED), "shots": shots}


class BuildIsolationTests(unittest.TestCase):
    def test_only_the_copy_changes_and_only_its_apk_preset(self):
        names = ("project.godot", "export_presets.cfg")
        shipped = {name: (ROOT / name).read_text() for name in names}
        with tempfile.TemporaryDirectory(prefix="phone-test-") as folder:
            for name, text in shipped.items():
                (Path(folder) / name).write_text(text)
            phone.patch_project(Path(folder), seed=7)
            settings, presets = ((Path(folder) / name).read_text() for name in names)
        self.assertEqual({name: (ROOT / name).read_text() for name in names}, shipped)
        self.assertIn('PhoneProbe="*res://phone_probe/phone_probe.gd"', settings)
        start, end = presets.index('name="Android APK"'), presets.index('name="Android AAB"')
        self.assertIn("architectures/x86_64=true\n", presets[start:end])
        self.assertIn("architectures/arm64-v8a=false\n", presets[start:end])
        self.assertIn('command_line/extra_args="-- --seed 7 --ghost-field res://ghosts/field"\n', presets[start:end])
        ours = shipped["export_presets.cfg"]
        self.assertEqual(presets[:start], ours[: ours.index('name="Android APK"')])
        self.assertEqual(presets[end:], ours[ours.index('name="Android AAB"') :])

    def test_the_build_has_its_own_adb_and_godot_folders(self):
        shared = {"ADB_SERVER_SOCKET": "tcp:localhost:5037", "ANDROID_ADB_SERVER_ADDRESS": "localhost"}
        with tempfile.TemporaryDirectory(prefix="phone-test-") as folder, mock.patch.dict("os.environ", shared):
            env, godot_env = phone.build_env(phone.Setup(), Path(folder))
            for name in shared:  # either would send adb to a server that is not this build's
                self.assertNotIn(name, env)
                self.assertNotIn(name, godot_env)
            self.assertNotIn(env["ANDROID_ADB_SERVER_PORT"], ("", "5037"))
            self.assertEqual(godot_env["ANDROID_ADB_SERVER_PORT"], env["ANDROID_ADB_SERVER_PORT"])
            for name in ("XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME", "HOME", "TMPDIR"):
                self.assertTrue(godot_env[name].startswith(folder), name)


class JudgeTests(unittest.TestCase):
    def test_a_whole_game_with_both_touch_checks_passes(self):
        self.assertEqual(phone.judge(LOG, record(tap_opened_recruit=True, swipe_bought_card=True)), [])

    def test_a_missing_touch_check_fails(self):
        self.assertEqual(
            phone.judge(LOG, record(tap_opened_recruit=True)), ["touch check 'swipe_bought_card' did not pass"]
        )
        self.assertEqual(
            phone.judge(LOG, record(swipe_bought_card=True)), ["touch check 'tap_opened_recruit' did not pass"]
        )

    def test_a_second_launch_fails(self):
        reasons = phone.judge(LOG + LOG, record(tap_opened_recruit=True, swipe_bought_card=True))
        self.assertEqual(reasons, ["the game started more than once: the checks must come from one launch"])


@unittest.skipUnless(importlib.util.find_spec("PIL"), "Pillow is not installed")
class PictureTests(unittest.TestCase):
    def setUp(self):
        from PIL import Image

        self.flat = phone.grey(Image.new("RGB", (1280, 720), (128, 128, 128)))
        self.one = phone.grey(Image.radial_gradient("L").resize((1280, 720)))
        self.other = phone.grey(Image.linear_gradient("L").resize((1280, 720)))

    def test_a_blank_picture_fails(self):
        with self.assertRaisesRegex(phone.CheckError, "is blank"):
            phone.check_picture("start", self.flat, {})

    def test_a_frozen_picture_fails(self):
        with self.assertRaisesRegex(phone.CheckError, "same picture as that of 'start'"):
            phone.check_picture("recruit", list(self.one), {"start": self.one})

    def test_different_pictures_pass(self):
        phone.check_picture("recruit", self.other, {"start": self.one})


class MeasureTests(unittest.TestCase):
    def test_pixels_become_dp_by_the_screens_density(self):
        # 58 px at 420 dpi is 58 x 160 / 420 = 22.1 dp; a 20:9 screen leaves 240 px either side
        start = {"controls": [{"name": "Button_Play", "rect": [810, 500, 300, 58]}], "texts": []}
        result = {
            "device": {"dpi": 420},
            "display": {
                "window": [2400, 1080],
                "viewport": [1920.0, 1080.0],
                "final_transform": [1.0, 0.0, 0.0, 1.0, 240.0, 0.0],
            },
        }
        with tempfile.TemporaryDirectory(prefix="phone-test-") as folder:
            (Path(folder) / "start.json").write_text(json.dumps(start))
            measured = phone.measure(result, Path(folder))
        self.assertEqual(measured["pressed_dp"], {"Play": [114.3, 22.1]})
        self.assertEqual(measured["screen_dp"], [914, 411])
        self.assertEqual(measured["bars_px"], {"left": 240, "right": 240, "top": 0, "bottom": 0})


if __name__ == "__main__":
    unittest.main()
