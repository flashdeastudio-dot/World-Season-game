import fnmatch
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CODE_DIRS = ["sim", "view", "scenes", "tests"]
MAX_NONBLANK = 500
LINE_LENGTH = "160"
GOLDEN = ROOT / "tests" / "sim_golden.txt"
SECRET_PATTERNS = [
    r"[0-9]{8,10}:[A-Za-z0-9_-]{35}",
    r"AKIA[0-9A-Z]{16}",
    r"-----BEGIN [A-Z ]*PRIVATE KEY",
    r"(?i)(keystore|store)_?pass(word)?\s*=\s*\S+",
]
SECRET_ALLOW = {"123456789:AAHfakeTokenForOfflineTestingOnly_o"}
ENV = dict(os.environ, PYTHONUTF8="1")


def walk(patterns, exclude_dirs):
    for path in sorted(ROOT.rglob("*")):
        rel = path.relative_to(ROOT)
        if not path.is_file() or set(rel.parts) & set(exclude_dirs):
            continue
        if any(fnmatch.fnmatch(path.name, p) for p in patterns):
            yield path, rel.as_posix()


def run(cmd, timeout=300):
    try:
        proc = subprocess.run(cmd, cwd=ROOT, env=ENV, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired:
        return 124, f"timeout after {timeout}s"
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def check_style():
    rules = json.loads((ROOT / "tools" / "style-rules.json").read_text(encoding="utf-8"))
    problems = []
    for path, rel in walk(rules["include"], rules["exclude_dirs"]):
        if rel in rules["exclude_files"]:
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8", errors="replace").split("\n"), 1):
            problems += [f"{rel}:{number}: {why}" for ch, why in rules["chars"].items() if ch in line]
            problems += [f"{rel}:{number}: phrase '{p}'" for p in rules["phrases"] if re.search(rf"(?<![\w]){re.escape(p)}(?![\w])", line, re.I)]
    return problems


def check_size():
    problems = []
    for path, rel in walk(["*.gd", "*.gdshader", "*.py"], [".godot", ".git", "_to_delete", "create-kit", "android", "build", "godot-cpp"]):
        count = sum(1 for line in path.read_text(encoding="utf-8").split("\n") if line.strip())
        if count > MAX_NONBLANK:
            problems.append(f"{rel}: {count} non-blank lines > {MAX_NONBLANK}, split it by structure")
    return problems


def check_comments():
    code, out = run([sys.executable, "tools/gdcomments.py"])
    return [] if code == 0 else out.strip().split("\n")


def check_format():
    code, out = run([sys.executable, "-m", "gdtoolkit.formatter", "--check", "--line-length", LINE_LENGTH, *CODE_DIRS])
    return [] if code == 0 else [line for line in out.split("\n") if "would reformat" in line] or [out.strip()]


def check_lint():
    code, out = run([sys.executable, "-m", "gdtoolkit.linter", *CODE_DIRS])
    if code == 0:
        return []
    baseline = set()
    for line in (ROOT / "tools" / "lint-baseline.txt").read_text(encoding="utf-8").split("\n"):
        if line.strip():
            baseline.add(line.split(" | ")[0].strip())
    problems = []
    matched = 0
    for line in out.split("\n"):
        match = re.match(r"(.+?):\d+: Error: (.*)", line.strip())
        if not match:
            continue
        matched += 1
        if f"{match[1].replace(chr(92), '/')}: {match[2]}" not in baseline:
            problems.append(line.strip())
    if not matched:
        return [out.strip()[-600:] or f"gdlint exited with {code}"]
    return problems


def check_dupes():
    npx = shutil.which("npx")
    if not npx:
        return ["npx not found: install Node.js for jscpd"]
    cmd = [npx, "--yes", "jscpd@4.0.5", "--min-lines", "6", "--min-tokens", "60", "--formats-exts", "python:gd", "--reporters", "console", "--exitCode", "1", "--silent", *CODE_DIRS]
    code, out = run(cmd)
    return [] if code == 0 else [line for line in out.split("\n") if "Clone" in line or "Found" in line] or [out.strip()[-400:]]


def check_secrets():
    problems = []
    for path, rel in walk(["*"], [".godot", ".git", "_to_delete", "node_modules", "android", "build", "godot-cpp"]):
        if path.suffix in {".ttf", ".png", ".exe", ".save"} or rel == "tools/gate.py":
            continue
        text = path.read_text(encoding="utf-8", errors="ignore")
        for pattern in SECRET_PATTERNS:
            hits = {m.group(0) for m in re.finditer(pattern, text)} - SECRET_ALLOW
            problems += [f"{rel}: matches secret pattern {pattern}" for _ in hits]
    if shutil.which("gitleaks") and (ROOT / ".git").exists():
        code, out = run(["gitleaks", "git", ".", "--redact", "--no-banner"])
        if code != 0:
            problems.append(out.strip()[-600:])
    return problems


def godot_bin():
    env = os.environ.get("GODOT")
    if env:
        return env
    for name in ["Godot_v4.7.2-stable_win64_console.exe", "Godot_v4.7.2-stable_win64.exe"]:
        candidate = ROOT.parent / name
        if candidate.exists():
            return str(candidate)
    return shutil.which("godot")


def godot_script(script, timeout):
    godot = godot_bin()
    if not godot:
        return 1, "Godot not found: set GODOT to the console executable"
    run([godot, "--headless", "--path", ".", "--import"], timeout=timeout)
    return run([godot, "--headless", "--path", ".", script.replace(".gd", ".tscn")], timeout=timeout)


def check_parse():
    code, out = godot_script("res://tests/parse_check.gd", 200)
    bad = [line for line in out.split("\n") if "PARSE_FAIL" in line or "SCRIPT ERROR" in line]
    return [] if code == 0 and "PARSE_CHECK OK" in out and not bad else bad or [out.strip()[-600:]]


def check_features():
    code, out = godot_script("res://tests/feature_check.gd", 300)
    bad = [line for line in out.splitlines() if line.startswith("FAIL") or "SCRIPT ERROR" in line]
    return [] if code == 0 and "FEATURE_CHECK OK" in out else bad or [out.strip()[-600:]]


def check_sim(update_golden):
    code, out = godot_script("res://tests/sim_check.gd", 400)
    lines = [line.strip() for line in out.split("\n") if line.startswith("seed=")]
    if code != 0 or "SIM_CHECK OK" not in out or not lines:
        return [line for line in out.split("\n") if "ERROR" in line or "MISMATCH" in line] or [out.strip()[-600:]]
    if update_golden:
        GOLDEN.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
        return []
    expected = GOLDEN.read_text(encoding="utf-8").split() if GOLDEN.exists() else []
    if " ".join(expected) != " ".join(" ".join(lines).split()):
        return ["simulation result differs from tests/sim_golden.txt", *lines, "intended change: python tools/gate.py --update-golden"]
    return []


def main():
    update_golden = "--update-golden" in sys.argv
    fast = "--fast" in sys.argv
    steps = [
        ("style", check_style),
        ("size", check_size),
        ("no-comments", check_comments),
        ("format", check_format),
        ("lint", check_lint),
        ("dupes", check_dupes),
        ("secrets", check_secrets),
    ]
    if not fast:
        steps += [("parse", check_parse), ("features", check_features), ("sim", lambda: check_sim(update_golden))]
    failed = 0
    for name, step in steps:
        problems = step()
        print(f"[{'FAIL' if problems else 'ok'}] {name}")
        for problem in problems[:40]:
            print(f"    {problem}")
        failed += bool(problems)
    print("GATE " + ("FAIL" if failed else "OK"))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
