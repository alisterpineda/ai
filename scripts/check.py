# /// script
# requires-python = ">=3.9"
# ///
"""Run every deterministic check in the repo and report one pass or fail.

  1. tests: every *-test.sh, tracked or new, runs with bash. Each exits 0
     when all its checks pass.
  2. manifests: scripts/check-manifests.py (needs network).
  3. validate: `claude plugin validate` on the marketplace and each plugin it
     lists. Skipped, without failing, when `claude` is not on PATH.
  4. versions: every plugin with a file changed since the base ref (committed
     or not) must raise .claude-plugin/plugin.json "version" exactly one step
     over the base: patch, minor, or major. Which step a change needs is a
     judgment call, so any one of the three passes. A plugin the base lacks
     passes. The root plugin.json's copy is check-manifests.py's to compare.

The base defaults to origin/main, or main when there is no origin/main. CI
passes the commit before a push to main, since that commit is what consumers
last installed.

Run from anywhere: uv run scripts/check.py [--base <ref>]
"""

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
TEST_TIMEOUT = 600


def git(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(REPO), *args], capture_output=True, text=True)


def show_output(text: str) -> None:
    for line in text.rstrip().splitlines():
        print(f"    {line}")


def run_tests() -> bool:
    listed = git("ls-files", "--cached", "--others", "--exclude-standard", "--", "*-test.sh")
    tests = sorted(set(listed.stdout.split()))
    if not tests:
        print("– no *-test.sh files")
        return True
    ok = True
    for test in tests:
        try:
            result = subprocess.run(
                ["bash", str(REPO / test)], capture_output=True, text=True, timeout=TEST_TIMEOUT
            )
        except subprocess.TimeoutExpired:
            ok = False
            print(f"✘ {test}: timed out after {TEST_TIMEOUT}s")
            continue
        checks = sum(line.startswith("ok ") for line in result.stdout.splitlines())
        if result.returncode == 0:
            print(f"✔ {test} ({checks} checks)")
        else:
            ok = False
            print(f"✘ {test}: exit {result.returncode}")
            show_output(result.stdout + result.stderr)
    return ok


def run_manifests() -> bool:
    result = subprocess.run(
        ["uv", "run", "--quiet", str(REPO / "scripts/check-manifests.py")], capture_output=True, text=True
    )
    show_output(result.stdout + result.stderr)
    return result.returncode == 0


def run_validate(plugins: list[str]) -> bool:
    if shutil.which("claude") is None:
        print("– skipped: claude is not on PATH")
        return True
    ok = True
    for target in [".", *plugins]:
        result = subprocess.run(
            ["claude", "plugin", "validate", target], cwd=REPO, capture_output=True, text=True
        )
        name = "marketplace" if target == "." else target
        if result.returncode == 0:
            print(f"✔ {name}")
        else:
            ok = False
            print(f"✘ {name}: exit {result.returncode}")
            show_output(result.stdout + result.stderr)
    return ok


def parse_version(text: object) -> "tuple[int, int, int] | None":
    parts = str(text).split(".")
    if len(parts) != 3 or not all(part.isdigit() for part in parts):
        return None
    major, minor, patch = (int(part) for part in parts)
    return major, minor, patch


def one_step_over(base: "tuple[int, int, int]") -> "list[tuple[int, int, int]]":
    major, minor, patch = base
    return [(major, minor, patch + 1), (major, minor + 1, 0), (major + 1, 0, 0)]


def show_version(version: "tuple[int, int, int]") -> str:
    return ".".join(str(part) for part in version)


def check_versions(plugins: list[str], base: str) -> bool:
    if git("rev-parse", "--verify", "--quiet", f"{base}^{{commit}}").returncode != 0:
        print(f"✘ base {base} is not a commit; fetch it, or pass --base <ref>")
        return False
    fork = git("merge-base", base, "HEAD").stdout.strip()
    if not fork:
        print(f"✘ HEAD shares no history with {base}")
        return False
    # Changes since the fork point, committed or not, plus new untracked files.
    changed = git("diff", "--name-only", fork).stdout.split("\n")
    changed += git("ls-files", "--others", "--exclude-standard").stdout.split("\n")
    changed = [path for path in changed if path]

    touched = [plugin for plugin in plugins if any(path.startswith(f"{plugin}/") for path in changed)]
    if not touched:
        print(f"– no plugin changed since {base}")
    ok = True
    for plugin in touched:
        name = Path(plugin).name
        manifest = REPO / plugin / ".claude-plugin/plugin.json"
        if not manifest.exists():
            continue  # check-manifests.py and the validator report a missing manifest
        current_text = json.loads(manifest.read_text()).get("version")
        current = parse_version(current_text)
        if current is None:
            ok = False
            print(f'✘ {name}: version {json.dumps(current_text)} is not MAJOR.MINOR.PATCH')
            continue
        at_base = git("show", f"{base}:{plugin}/.claude-plugin/plugin.json")
        if at_base.returncode != 0:
            print(f"✔ {name}: new since {base}")
            continue
        base_text = json.loads(at_base.stdout).get("version")
        base_version = parse_version(base_text)
        if base_version is None:
            print(f'– {name}: version at {base} is {json.dumps(base_text)}, not MAJOR.MINOR.PATCH; not compared')
            continue
        steps = one_step_over(base_version)
        if current in steps:
            print(f"✔ {name}: {show_version(base_version)} → {show_version(current)}")
            continue
        ok = False
        expected = ", ".join(show_version(step) for step in steps)
        if current == base_version:
            print(f"✘ {name}: files changed since {base} but version is still {show_version(current)}; bump to one of {expected}")
        else:
            print(f"✘ {name}: {show_version(base_version)} → {show_version(current)} is not one step; use one of {expected}")
    return ok


def default_base() -> str:
    return "origin/main" if git("rev-parse", "--verify", "--quiet", "origin/main").returncode == 0 else "main"


def main() -> int:
    parser = argparse.ArgumentParser(description="Run every deterministic check in the repo.")
    parser.add_argument("--base", help="ref the version check compares against (default: origin/main, else main)")
    args = parser.parse_args()
    base = args.base or default_base()

    marketplace = json.loads((REPO / ".claude-plugin/marketplace.json").read_text())
    plugins = [
        (REPO / entry["source"]).resolve().relative_to(REPO).as_posix() for entry in marketplace["plugins"]
    ]

    sections = [
        ("tests", run_tests),
        ("manifests", run_manifests),
        ("validate", lambda: run_validate(plugins)),
        (f"versions (against {base})", lambda: check_versions(plugins, base)),
    ]
    failed = []
    for title, run in sections:
        print(f"\n== {title}")
        if not run():
            failed.append(title.split(" ")[0])
    print()
    if failed:
        print(f"✘ failed: {', '.join(failed)}")
        return 1
    print("✔ all checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
