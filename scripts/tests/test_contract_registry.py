import copy
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import contract_policy as policy
import contract_registry as registry


class RegistryTests(unittest.TestCase):
    def write(self, root, path, value):
        target = root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(json.dumps(value))

    def pair(self, root):
        first = copy.deepcopy(registry.REQUIEM)
        second = copy.deepcopy(first)
        second.update(manifest="shared/fixtures/forsaken/contracts.json", fixtures="shared/fixtures/forsaken")
        data = {"format": 1, "games": {"requiem": first, "forsaken": second}, "fixtureMoves": []}
        self.write(root, registry.REGISTRY, data)
        for game, config in data["games"].items():
            self.write(root, config["manifest"], {"scenarios": {"characters/one.json": {}}})
            self.write(root, config["fixtures"] + "/characters/one.json", {"game": game})
        return data

    def test_same_scenario_names_have_separate_owners_and_metadata_is_not_a_fixture(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); data = self.pair(root)
            registry.ownership(root, data)
            for config in data["games"].values():
                self.assertEqual({"characters/one.json"}, registry.fixture_files(root, config))
            self.write(root, "shared/fixtures/forsaken/forgotten.json", {})
            with self.assertRaisesRegex(ValueError, "Unowned"):
                registry.ownership(root, data)

    def test_fixture_cannot_belong_to_two_games_or_escape_its_root(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); data = self.pair(root)
            manifest = data["games"]["requiem"]["manifest"]
            self.write(root, manifest, {"scenarios": {"characters/one.json": {}, "forsaken/characters/one.json": {}}})
            with self.assertRaisesRegex(ValueError, "multiple owners"):
                registry.ownership(root, data)
            self.write(root, manifest, {"scenarios": {"../outside.json": {}}})
            with self.assertRaisesRegex(ValueError, "Invalid contract path"):
                registry.ownership(root, data)

    def test_enrolled_game_and_reader_probes_cannot_be_removed(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); data = self.pair(root)
            def git(*args):
                subprocess.run(["git", "-C", str(root), *args], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            git("init"); git("add", ".")
            git("-c", "user.name=Contract test", "-c", "user.email=test@example.invalid", "commit", "-m", "Baseline")
            registry.check_base(root, "HEAD", data)
            changed = copy.deepcopy(data); del changed["games"]["forsaken"]
            with self.assertRaisesRegex(ValueError, "Removed enrolled game"):
                registry.check_base(root, "HEAD", changed)
            changed = copy.deepcopy(data); changed["games"]["forsaken"]["readers"]["android"]["pattern"] = "fake"
            with self.assertRaisesRegex(ValueError, "established registry"):
                registry.check_base(root, "HEAD", changed)

    def test_evidence_from_another_game_or_suite_cannot_satisfy_capabilities(self):
        manifest = policy.read(policy.ROOT, policy.MANIFEST)
        refs = [definition["tests"]["ios"] for cap, definition in manifest["capabilities"].items()
                if cap in manifest["platforms"]["ios"]["capabilities"]] + registry.REQUIEM["requiredTests"]["ios"]
        identities = {registry.test_identity(policy.ROOT, registry.REQUIEM, "ios", ref) for ref in refs}
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "tests.xml"
            def report(replace):
                suite = ET.Element("testsuite")
                for classname, name in identities:
                    ET.SubElement(suite, "testcase", classname=replace(classname), name=name + "()")
                ET.ElementTree(suite).write(path)
            report(lambda name: name.replace("RequiemCharacterSheetTests", "ForsakenCharacterSheetTests"))
            with self.assertRaisesRegex(ValueError, "lack passing tests"):
                policy.evidence(policy.ROOT, manifest, "ios", [path])
            report(lambda name: "RequiemCharacterSheetTests.UnrelatedTests")
            with self.assertRaisesRegex(ValueError, "lack passing tests"):
                policy.evidence(policy.ROOT, manifest, "ios", [path])
            report(lambda name: name)
            policy.evidence(policy.ROOT, manifest, "ios", [path])

    def test_each_game_preserves_its_reference_catalog_order(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name in ["vtr2e-core", "wtf2e-core", "cofd-core", "beast", "dark-eras", "dark-eras-2", "fan"]:
                self.write(root, "books/" + name + ".json", {"book": {"official": name != "fan"}})
            config = {**registry.REQUIEM, "catalogInputs": ["books/*.json"]}
            names = [p.stem for p in registry.catalog_files(root, config)]
            self.assertEqual(["vtr2e-core", "beast", "cofd-core", "dark-eras-2", "dark-eras", "wtf2e-core", "fan"], names)
            config.update(catalogOrder=["wtf2e-core.json", "cofd-core.json"], catalogSort="stem")
            names = [p.stem for p in registry.catalog_files(root, config)]
            self.assertEqual(["wtf2e-core", "cofd-core", "beast", "dark-eras", "dark-eras-2", "vtr2e-core", "fan"], names)


if __name__ == "__main__": unittest.main()
