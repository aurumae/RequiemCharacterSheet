"""Per-game contract inputs. Paths are repository relative; fixture ownership is exact."""
import hashlib
import json
from pathlib import Path
import re
import subprocess

REGISTRY = "shared/save-contracts.json"
REQUIEM = {
    "manifest": "shared/fixtures/contracts.json", "fixtures": "shared/fixtures",
    "catalogContract": "shared/catalog-contract.json",
    "catalogInputs": ["RequiemCharacterSheet/Catalogs/*.json"],
    "coreCatalog": "vtr2e-core.json", "catalogFormats": ["requiem-catalog"],
    "catalogOrder": ["vtr2e-core.json"], "catalogSort": "filename",
    "readers": {
        "ios": {"file": "RequiemCharacterSheet/Models/Character.swift", "pattern": r"currentSchemaVersion\s*=\s*(\d+)"},
        "android": {"file": "android/requiem/src/main/kotlin/ie/requiem/rules/CharacterSave.kt", "pattern": r"CURRENT_SCHEMA\s*=\s*(\d+)"}},
    "catalogSources": {"ios": "RequiemCharacterSheet/Models/Catalog.swift", "android": "android/requiem/src/main/kotlin/ie/requiem/rules/Catalog.kt"},
    "swiftModule": "RequiemCharacterSheetTests",
    "requiredTests": {
        "ios": [{"file": "RequiemCharacterSheetTests/SaveContractTests.swift", "name": name} for name in
                ["declarationsMatchActualReaderAndConditionalWriters", "everyNewerScenarioIsRejectedWithoutChangingStorage"]],
        "android": [
            {"file": "android/requiem/src/test/kotlin/ie/requiem/rules/CompatibilityTest.kt", "name": "declarationsMatchActualReaderAndConditionalWriters"},
            {"file": "android/app/src/test/java/ie/requiem/sheet/CharacterTransferTest.kt", "name": "everyNewerScenarioIsRejectedWithoutChangingStorage"}]},
    "androidModules": ["requiem", "app"],
}


def require(condition, message):
    if not condition: raise ValueError(message)


def safe_path(path):
    require(isinstance(path, str) and path and not Path(path).is_absolute() and ".." not in Path(path).parts,
            f"Invalid contract path: {path}")
    return path


def load(root):
    data = json.loads((root / REGISTRY).read_text())
    require(data["format"] == 1 and "requiem" in data["games"], "Invalid game registry")
    for game, config in data["games"].items():
        require(re.fullmatch(r"[a-z][a-z0-9-]*", game), f"Invalid game identity: {game}")
        for key in ["manifest", "fixtures", "catalogContract"]: safe_path(config[key])
        for path in config["catalogInputs"]: safe_path(path)
        for platform in ["ios", "android"]:
            safe_path(config["readers"][platform]["file"])
            safe_path(config["catalogSources"][platform])
        require(config["catalogInputs"] and config["requiredTests"], f"Missing inputs/probes: {game}")
    return data


def fixture_files(root, config):
    """Nested games have separate ownership; never classify their metadata as saves."""
    registry = load(root) if (root / REGISTRY).is_file() else {"games": {"requiem": REQUIEM}}
    metadata = {c["manifest"] for c in registry["games"].values()}
    nested = [root / c["fixtures"] for c in registry["games"].values()
              if c["fixtures"] != config["fixtures"] and (root / c["fixtures"]).is_relative_to(root / config["fixtures"])]
    return {str(p.relative_to(root / config["fixtures"])) for p in (root / config["fixtures"]).rglob("*.json")
            if str(p.relative_to(root)) not in metadata and not any(p.is_relative_to(n) for n in nested)}


def ownership(root, registry):
    owners = {}
    metadata = {c["manifest"] for c in registry["games"].values()}
    for game, config in registry["games"].items():
        m = json.loads((root / config["manifest"]).read_text())
        for name in m["scenarios"]:
            safe_path(name)
            if not name.endswith(".json"): continue
            path = str(Path(config["fixtures"]) / name)
            require(path not in metadata and path not in owners, f"Fixture has multiple owners or is metadata: {path}")
            require((root / path).is_file(), f"Missing fixture: {game}/{name}")
            owners[path] = game
    actual = {str(p.relative_to(root)) for p in (root / "shared/fixtures").rglob("*.json")} - metadata
    require(actual == set(owners), f"Unowned/misclassified fixtures: {sorted(actual ^ set(owners))}")
    for move in registry.get("fixtureMoves", []):
        source, target = safe_path(move["from"]), safe_path(move["to"])
        require(not (root / source).exists() and target in owners, f"Incomplete fixture move: {source}")
        require(hashlib.sha256((root / target).read_bytes()).hexdigest() == move["sha256"], f"Moved fixture changed: {target}")


def catalog_files(root, config):
    files = sorted({p for pattern in config["catalogInputs"] for p in root.glob(pattern)})
    require(files, "No catalog inputs")
    names = [p.name for p in files]
    require(len(names) == len(set(names)), "Catalog filenames collide across games")
    if "sharedBooksSource" in config:
        source = (root / config["sharedBooksSource"]).read_text()
        books = re.search(r"sharedBooks\s*=\s*\[([^]]+)\]", source)
        require(books, "Missing Swift shared-book declaration")
        expected = {name + ".json" for name in re.findall(r'"([^"]+)"', books[1])}
        actual = {p.name for p in files if "RequiemCharacterSheet/Catalogs" in str(p)}
        require(expected == actual, "Registry shared books disagree with iOS")
    core = config["catalogOrder"]
    return sorted(files, key=lambda p: (json.loads(p.read_text())["book"].get("official", True) is False,
                                       core.index(p.name) if p.name in core else len(core),
                                       p.stem if config["catalogSort"] == "stem" else p.name))


def test_identity(root, config, platform, ref):
    source = (root / ref["file"]).read_text()
    method = re.search(r"\b(?:fun|func)\s+" + re.escape(ref["name"]) + r"\s*\(", source)
    require(method, f"Missing evidence method: {ref}")
    types = list(re.finditer(r"^(?:(?:private|final|public|internal) )*(?:struct|class)\s+(\w+)", source[:method.start()], re.M))
    require(types, f"Missing test suite: {ref}")
    module = config["swiftModule"] if platform == "ios" else re.search(r"^package\s+([\w.]+)", source, re.M)[1]
    return module + "." + types[-1][1], ref["name"]


def check_base(root, base, current):
    def git(*args): return subprocess.check_output(["git", "-C", str(root), *args])
    paths = set(git("ls-tree", "-r", "--name-only", base).decode().splitlines())
    old = json.loads(git("show", f"{base}:{REGISTRY}")) if REGISTRY in paths else {"games": {"requiem": REQUIEM}, "fixtureMoves": []}
    for game, config in old["games"].items():
        require(game in current["games"], f"Removed enrolled game: {game}")
        new = current["games"][game]
        for key, value in config.items():
            if key == "catalogInputs":
                require(set(value) <= set(new[key]), f"Removed {game} catalog input")
            else:
                require(new.get(key) == value, f"Changed established registry declaration: {game}/{key}")
    require(all(move in current.get("fixtureMoves", []) for move in old.get("fixtureMoves", [])), "Removed fixture migration record")
    for move in current.get("fixtureMoves", []):
        if move in old.get("fixtureMoves", []): continue
        # This is the agreed, one-time Forsaken adoption, not a general fixture rewrite bypass.
        require(move["from"] in {"ForsakenCharacterSheetTests/Fixtures/forsaken-v1-play.json",
                                  "ForsakenCharacterSheetTests/Fixtures/forsaken-v1-creation.json"}, "Unapproved fixture relocation")
        require(move["to"] == "shared/fixtures/forsaken/characters/" + Path(move["from"]).name, "Unexpected fixture destination")
        require(move["from"] in paths, "Missing original fixture at PR base")
        require(hashlib.sha256(git("show", f"{base}:{move['from']}" )).hexdigest() == move["sha256"], "Relocated fixture differs from PR base")
