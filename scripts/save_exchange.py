#!/usr/bin/env python3
"""Run each enrolled game's Swift → production Kotlin store → Swift exchange."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

import contract_registry as registry

ROOT = Path(__file__).resolve().parent.parent


def require(condition, message):
    if not condition: raise ValueError(message)


def verify_forsaken(directory, stage):
    plan = json.loads((directory / "plan.json").read_text())
    require(plan["game"] == "forsaken", "Wrong game exchange plan")
    names = [Path(name).name for name in plan["scenarios"]]
    require(len(names) == len(set(names)), "Exchange scenario filenames collide")
    prefix = "swift" if stage == "producer" else "kotlin"
    for name in names + ["catalog.json"]:
        require((directory / f"{prefix}-{name}").is_file(), f"Missing {stage} output: forsaken/{name}")
    if stage == "consumer":
        receipt = json.loads((directory / "swift-consumed.json").read_text())
        require(receipt.get("game") == "forsaken" and receipt.get("scenarios") == plan["scenarios"],
                "Swift did not consume every selected Forsaken scenario")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--strict", action="store_true")
    parser.add_argument("--game")
    args = parser.parse_args()
    os.chdir(ROOT)
    enrolled = registry.load(ROOT)
    games = [args.game] if args.game else list(enrolled["games"])
    require(set(games) <= set(enrolled["games"]), f"Unknown game: {args.game}")
    report_root = Path(os.environ.get("REQUIEM_REPORT_DIR", ROOT / ".contract-reports")).resolve()
    report_root.mkdir(parents=True, exist_ok=True)
    directory = Path(tempfile.mkdtemp(prefix="exchange.", dir=report_root))
    env = os.environ.copy()
    # No stale consumer flag or other game's directory may leak into a new producer invocation.
    for game in enrolled["games"]:
        for suffix in ["EXCHANGE_DIR", "EXCHANGE_PLAN", "CHECK_KOTLIN"]: env.pop(game.upper() + "_" + suffix, None)
    def run(*command, environment=env): subprocess.run([str(x) for x in command], env=environment, check=True)
    policy = [sys.executable, "scripts/contract_policy.py"]
    selection = (["--strict"] if args.strict else []) + (["--game", args.game] if args.game else [])
    run(*policy, *selection, "--output", directory)
    for game in games:
        env[game.upper() + "_EXCHANGE_DIR"] = str(directory / game)
        env[game.upper() + "_EXCHANGE_PLAN"] = str(directory / game / "plan.json")
    swift = os.environ.get("REQUIEM_SWIFT", "swift")
    run(swift, "test", "--xunit-output", directory / "swift-tests.xml")
    swift_reports = sorted(directory.glob("swift-tests*.xml"))
    for game in games: run(*policy, "--game", game, "--evidence", "ios", "--reports", *swift_reports)
    if "forsaken" in games: verify_forsaken(directory / "forsaken", "producer")
    gradle = ["android/gradlew", "-p", "android"]
    for variable, flag in [("REQUIEM_GRADLE_CACHE", "--project-cache-dir"), ("REQUIEM_GRADLE_INIT", "--init-script")]:
        if os.environ.get(variable): gradle += [flag, os.environ[variable]]
    gradle += [":core:test"]
    for game in games:
        rules, app = enrolled["games"][game]["androidModules"]
        gradle += [f":{rules}:test", f":{app}:testDebugUnitTest"]
        prefix = "" if game == "requiem" else game
        gradle += [f"-P{prefix + 'ExchangeDir' if prefix else 'exchangeDir'}={directory / game}",
                   f"-P{prefix + 'ContractPlan' if prefix else 'contractPlan'}={directory / game / 'plan.json'}"]
    run(*gradle)
    for game in games:
        rules, app = enrolled["games"][game]["androidModules"]
        jvm_root = Path(os.environ.get(game.upper() + "_JVM_REPORT_ROOT", f"android/{rules}/build"))
        app_root = Path(os.environ.get(game.upper() + "_APP_REPORT_ROOT", f"android/{app}/build"))
        reports = sorted(jvm_root.glob("test-results/test/TEST-*.xml")) + sorted(app_root.glob("test-results/testDebugUnitTest/TEST-*.xml"))
        run(*policy, "--game", game, "--evidence", "android", "--reports", *reports)
    if "forsaken" in games: verify_forsaken(directory / "forsaken", "android")
    consumer_env = {**env, **{game.upper() + "_CHECK_KOTLIN": "1" for game in games}}
    run(swift, "test", "--skip-build", "--filter", "readsKotlin", "--xunit-output", directory / "swift-consumer-tests.xml", environment=consumer_env)
    if "forsaken" in games:
        verify_forsaken(directory / "forsaken", "consumer")
        executed = {(test.get("classname"), test.get("name", "").split("(")[0])
                    for report in directory.glob("swift-consumer-tests*.xml")
                    for test in ET.parse(report).getroot().iter("testcase")
                    if not any(test.find(tag) is not None for tag in ["failure", "error", "skipped"])}
        require(("ForsakenCharacterSheetTests.ForsakenContractTests", "readsKotlinForsaken") in executed,
                "Missing successful Forsaken consumer test report")
    print(f"Exchange passed ({', '.join(games)}); reports: {directory}")


if __name__ == "__main__":
    try: main()
    except (ValueError, KeyError, OSError, subprocess.CalledProcessError) as error:
        print(f"Exchange failed: {error}", file=sys.stderr)
        sys.exit(1)
