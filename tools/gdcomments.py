import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".godot", "_to_delete", "create-kit", ".git", "node_modules", "android", "build", "godot-cpp"}


def gd_files():
    for pattern in ("*.gd", "*.gdshader"):
        for path in sorted(ROOT.rglob(pattern)):
            if not SKIP_DIRS.intersection(path.relative_to(ROOT).parts):
                yield path


def shader_comment_start(line, state):
    return line.find("//")


def comment_start(line, state):
    i = 0
    n = len(line)
    while i < n:
        if state["triple"]:
            end = line.find(state["triple"], i)
            if end < 0:
                return -1
            i = end + 3
            state["triple"] = None
            continue
        ch = line[i]
        if ch == "#":
            return i
        if ch in "\"'":
            if line.startswith(ch * 3, i):
                state["triple"] = ch * 3
                i += 3
                continue
            raw = i > 0 and line[i - 1] == "r"
            i += 1
            while i < n and line[i] != ch:
                i += 1 if raw or line[i] != "\\" else 2
            i += 1
            continue
        i += 1
    return -1


def strip(text, finder=comment_start):
    state = {"triple": None}
    out = []
    found = []
    for number, line in enumerate(text.split("\n"), 1):
        pos = finder(line, state)
        if pos < 0:
            out.append(line)
            continue
        found.append((number, line[pos:].strip()))
        head = line[:pos].rstrip()
        if head.strip():
            out.append(head)
    cleaned = []
    for line in out:
        if line.strip() == "" and len(cleaned) >= 2 and cleaned[-1].strip() == "" and cleaned[-2].strip() == "":
            continue
        cleaned.append(line)
    while len(cleaned) > 1 and cleaned[0].strip() == "":
        cleaned.pop(0)
    return "\n".join(cleaned), found


def main():
    fix = "--fix" in sys.argv
    total = 0
    for path in gd_files():
        text = path.read_text(encoding="utf-8")
        finder = shader_comment_start if path.suffix == ".gdshader" else comment_start
        cleaned, found = strip(text, finder)
        if not found:
            continue
        total += len(found)
        rel = path.relative_to(ROOT).as_posix()
        for number, comment in found:
            print(f"{rel}:{number}: {comment}")
        if fix:
            path.write_text(cleaned, encoding="utf-8", newline="\n")
    if total and not fix:
        print(f"no-comments: {total} comment(s) found")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
