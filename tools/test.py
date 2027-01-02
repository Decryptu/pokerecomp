#!/usr/bin/env python3
"""Run affected GUT scripts, or the full suite with --full. No third-party dependencies."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent

# Rounded seconds on a CI runner. Case counts miss expensive fixtures.
SLOW_SCRIPT_SECONDS = {
    "tests/integration/test_battle_animation_screen.gd": 7,
    "tests/integration/test_battle_move_forget.gd": 15,
    "tests/integration/test_battle_renderer.gd": 14,
    "tests/integration/test_battle_switch_screen.gd": 20,
    "tests/integration/test_intro_screen.gd": 12,
    "tests/integration/test_launcher_focus.gd": 5,
    "tests/integration/test_renderer_interface.gd": 4,
    "tests/integration/test_world_credits_screen.gd": 8,
    "tests/integration/test_world_field_move_screen.gd": 6,
    "tests/integration/test_world_gen1_pc.gd": 5,
    "tests/integration/test_world_mon_specials.gd": 8,
    "tests/integration/test_world_pc_items.gd": 6,
    "tests/integration/test_world_service_screen.gd": 29,
    "tests/integration/test_world_start_menu_screen.gd": 38,
    "tests/integration/test_world_trainer_battle.gd": 48,
    "tests/unit/test_battle.gd": 8,
    "tests/unit/test_gen3_world.gd": 37,
    "tests/unit/test_gen4_saves.gd": 16,
    "tests/unit/test_launcher.gd": 5,
    "tests/unit/test_launcher_ui.gd": 8,
    "tests/unit/test_move_effect.gd": 10,
    "tests/unit/test_smoke.gd": 13,
    "tests/unit/test_source_budget.gd": 6,
    "tests/unit/test_world_api.gd": 5,
    "tests/unit/test_world_party_host.gd": 8,
}
STARTUP_SECONDS = 10


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT).decode().split("\0")[:-1]


def select(changed):
    files = {str(p.relative_to(ROOT)): p.read_text() for folder in
             ("game", "autoload", "tests", "tools", "mods")
             for p in (ROOT / folder).rglob("*") if p.suffix in (".gd", ".tscn", ".tres")}
    tests = {p for p in files if p.startswith("tests/") and p.endswith(".gd")
             and Path(p).name.startswith("test_")}
    classes = {m[1]: p for p, source in files.items()
               if (m := re.search(r"^class_name\s+(\w+)", source, re.M))}
    reverse = {}
    for path, source in files.items():
        dependencies = {classes[token] for token in re.findall(r"\b\w+\b", source) if token in classes}
        dependencies.update(re.findall(r'res://([^"\s\)]+)', source))
        for dependency in dependencies:
            reverse.setdefault(dependency, set()).add(path)
    affected = set(changed)
    for path in changed:
        if path.endswith((".md", ".uid")) or path.startswith(("docs/", "assets/brand/")):
            continue
        if path not in files or not (ROOT / path).exists():
            return sorted(tests), "full suite: shared configuration, asset, infrastructure or deleted file"
    pending = list(affected)
    while pending:
        for consumer in reverse.get(pending.pop(), ()):
            if consumer not in affected:
                affected.add(consumer)
                pending.append(consumer)
    selected = tests & affected
    if any(p in files and not p.startswith("tests/") for p in changed):
        selected.add("tests/unit/test_smoke.gd")
    return sorted(selected), "changed files and transitive consumers"


def seconds(path):
    if path in SLOW_SCRIPT_SECONDS:
        return SLOW_SCRIPT_SECONDS[path]
    cases = len(re.findall(r"^func test_", (ROOT / path).read_text(), re.M))
    return max(0.2, cases * (0.1 if "/integration/" in path else 0.02))


def partition(selected, count):
    """At most count groups of similar cost; fewer when starting another Godot costs more than it saves."""
    costs = {path: seconds(path) for path in selected}
    count = max(1, min(count, len(selected), int(sum(costs.values()) / STARTUP_SECONDS)))
    buckets = [[] for _ in range(count)]
    weights = [0] * count
    for path in sorted(selected, key=lambda p: (-costs[p], p)):
        bucket = min(range(count), key=weights.__getitem__)
        buckets[bucket].append(path)
        weights[bucket] += costs[path]
    return [sorted(bucket) for bucket in buckets if bucket]


def godot(arguments, output=None, **env):
    binary = os.environ.get("GODOT_BIN") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    env = {"GODOT_CAP": "480", **os.environ, "GODOT_GRACE": "3", "GODOT_DONE": "---- All tests passed! ----", **env}
    return subprocess.run(["tools/ci_godot.sh", binary, "--headless", "--path", ".", *arguments],
                          env=env, stdout=output, stderr=output and subprocess.STDOUT).returncode


def run_scripts(scripts, home, live):
    """Run one Godot with its own user:// and return its status, log and suites."""
    report, log = home / "results.xml", home / "output.log"
    arguments = ["-s", "res://addons/gut/gut_cmdln.gd", "-gdir=", "-gexit",
                 "-gtest=" + ",".join("res://" + p for p in scripts), "-gjunit_xml_file=" + str(report)]
    user_env = {"XDG_DATA_HOME": str(home)}
    if sys.platform == "darwin":
        user_env["HOME"] = str(home)
    with log.open("wb") as output:
        status = godot(arguments, None if live else output, **user_env)
    text = log.read_text(errors="replace")
    if not report.exists():
        return status or 1, text + "\nERROR: GUT produced no test report", []
    suites = ET.parse(report).getroot().findall("testsuite")
    missing = set(scripts) - {s.attrib["name"] for s in suites if int(s.attrib["tests"]) > 0}
    if missing:
        return 1, text + "\nERROR: selected scripts did not run: " + ", ".join(sorted(missing)), suites
    return status, text, suites


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", nargs="*", help="changed files; default: working tree vs HEAD")
    parser.add_argument("--base", help="compare merge base with this Git ref, including working changes")
    parser.add_argument("--full", action="store_true")
    parser.add_argument("--list", action="store_true", help="show selection without starting Godot")
    parser.add_argument("--import", dest="scan", action="store_true", help="refresh Godot class index")
    parser.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 1), help="Godot processes to run at once")
    parser.add_argument("--shard", default="1/1", help="CI partition, e.g. 1/2; separate runners only")
    args = parser.parse_args()
    os.chdir(ROOT)
    index, count = map(int, args.shard.split("/"))
    if not 1 <= index <= count or args.jobs < 1:
        parser.error("--shard must be INDEX/COUNT with 1 <= INDEX <= COUNT, and --jobs at least 1")
    if args.full:
        selected, reason = select(["project.godot"])
    else:
        base = subprocess.check_output(["git", "merge-base", args.base, "HEAD"]).decode().strip() if args.base else "HEAD"
        changed = args.paths or sorted(set(git("diff", "--name-only", "--no-renames", "-z", base) +
                                           git("ls-files", "--others", "--exclude-standard", "-z")))
        selected, reason = select(changed)
    groups = partition(selected, count * args.jobs)[index - 1::count]
    selected = sorted(path for group in groups for path in group)
    print(f"{len(selected)} test scripts: {reason}", flush=True)
    if args.list:
        if selected:
            print("\n".join(selected))
        return 0
    if not selected:
        return 0
    if args.scan or not (ROOT / ".godot/global_script_class_cache.cfg").exists():
        status = godot(["--editor", "--quit"])
        if status:
            return status
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="pokerecomp-tests-") as temporary:
        homes = [Path(temporary) / str(number) for number in range(len(groups))]
        for home in homes:
            home.mkdir()
        with ThreadPoolExecutor(len(groups)) as pool:
            results = list(pool.map(run_scripts, groups, homes, [len(groups) == 1] * len(groups)))
    for status, text, _ in results:
        if status:
            print(text)
    slowest = sorted((s for _, _, suites in results for s in suites), key=lambda s: -float(s.attrib["time"]))
    for suite in slowest[:5]:
        print(f"  {float(suite.attrib['time']):.2f}s  {suite.attrib['name']}")
    status = max(status for status, _, _ in results)
    print(f"Validation: {len(selected)} scripts in {time.monotonic() - started:.1f}s; exit {status}")
    return status


if __name__ == "__main__":
    sys.exit(main())
