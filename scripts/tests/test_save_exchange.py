import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from save_exchange import verify_forsaken


class ExchangeEvidenceTests(unittest.TestCase):
    def test_missing_export_or_partial_consumer_receipt_cannot_pass(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            plan = {"game": "forsaken", "scenarios": ["characters/one.json", "ordinary-play-v1.json"]}
            (root / "plan.json").write_text(json.dumps(plan))
            with self.assertRaisesRegex(ValueError, "Missing producer output"):
                verify_forsaken(root, "producer")
            for prefix in ["swift", "kotlin"]:
                for name in ["one.json", "ordinary-play-v1.json", "catalog.json"]:
                    (root / f"{prefix}-{name}").write_text('{}')
            verify_forsaken(root, "producer"); verify_forsaken(root, "android")
            with self.assertRaises(FileNotFoundError): verify_forsaken(root, "consumer")
            (root / "swift-consumed.json").write_text(json.dumps({"game": "forsaken", "scenarios": ["characters/one.json"]}))
            with self.assertRaisesRegex(ValueError, "every selected"):
                verify_forsaken(root, "consumer")
            (root / "swift-consumed.json").write_text(json.dumps({**plan, "game": "requiem"}))
            with self.assertRaisesRegex(ValueError, "every selected"):
                verify_forsaken(root, "consumer")
            (root / "swift-consumed.json").write_text(json.dumps(plan))
            verify_forsaken(root, "consumer")

    def test_colliding_export_names_and_wrong_game_are_refused(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "plan.json").write_text(json.dumps({"game": "requiem", "scenarios": []}))
            with self.assertRaisesRegex(ValueError, "Wrong game"):
                verify_forsaken(root, "producer")
            (root / "plan.json").write_text(json.dumps({"game": "forsaken", "scenarios": ["characters/save.json", "archive/save.json"]}))
            with self.assertRaisesRegex(ValueError, "collide"):
                verify_forsaken(root, "producer")


if __name__ == "__main__": unittest.main()
