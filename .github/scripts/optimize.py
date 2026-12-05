import concurrent.futures
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
CACHE = Path(os.environ.get("OPTIMIZE_CACHE", Path.home() / ".cache" / "qt-optimize"))
OXIPNG = shutil.which("oxipng")
ASSETS = ROOT / "assets"
REMOVED_EXTENSIONS = {".pdn", ".fla", ".psd", ".mp3"}
XML_GAPS = re.compile(rb">\s+<")


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def optimize_png(path: Path) -> int:
    original = path.read_bytes()
    cached = CACHE / "png" / (digest(original) + ".png")
    if cached.exists():
        shutil.copyfile(cached, path)
    elif OXIPNG:
        subprocess.run([OXIPNG, "-o", "3", "--strip", "safe", "--alpha", "-q", str(path)], check=True)
        cached.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, cached)
    return len(original) - path.stat().st_size


def optimize_json(path: Path) -> int:
    original = path.read_bytes()
    try:
        data = json.loads(original.decode("utf-8-sig"))
    except (ValueError, UnicodeDecodeError):
        return 0
    result = json.dumps(data, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    if len(result) < len(original):
        path.write_bytes(result)
        return len(original) - len(result)
    return 0


def optimize_xml(path: Path) -> int:
    original = path.read_bytes()
    result = XML_GAPS.sub(b"><", original.strip())
    if len(result) < len(original):
        path.write_bytes(result)
        return len(original) - len(result)
    return 0


def main() -> None:
    removed = 0
    exclude = ASSETS / "exclude"
    if exclude.exists():
        removed += sum(f.stat().st_size for f in exclude.rglob("*") if f.is_file())
        shutil.rmtree(exclude)

    files = [f for f in ASSETS.rglob("*") if f.is_file()]
    for f in files:
        if f.suffix.lower() in REMOVED_EXTENSIONS:
            removed += f.stat().st_size
            f.unlink()

    handlers = {".png": optimize_png, ".json": optimize_json, ".xml": optimize_xml}
    jobs = [(handlers[f.suffix.lower()], f) for f in ASSETS.rglob("*") if f.is_file() and f.suffix.lower() in handlers]

    saved = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=os.cpu_count() or 2) as pool:
        for result in pool.map(lambda job: job[0](job[1]), jobs):
            saved += result

    print(f"oxipng: {'found' if OXIPNG else 'missing'}")
    print(f"optimized files: {len(jobs)}")
    print(f"removed: {removed / 1048576:.2f} MB")
    print(f"saved: {saved / 1048576:.2f} MB")


if __name__ == "__main__":
    main()
