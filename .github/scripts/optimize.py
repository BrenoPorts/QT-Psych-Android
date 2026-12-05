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
SUBTEXTURE = re.compile(r"<SubTexture\b[^>]*>")
ATTRIBUTE = re.compile(r'(\w+)="([^"]*)"')
CROP_SIZE = 4096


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


def atlas_bounds(xml: Path):
    text = xml.read_text(encoding="utf-8", errors="ignore")
    right = bottom = 0
    for tag in SUBTEXTURE.findall(text):
        values = dict(ATTRIBUTE.findall(tag))
        try:
            x, y = float(values["x"]), float(values["y"])
            w, h = float(values["width"]), float(values["height"])
        except (KeyError, ValueError):
            return None
        if values.get("rotated") == "true":
            w, h = h, w
        right = max(right, int(x + w + 0.999))
        bottom = max(bottom, int(y + h + 0.999))
    return (right, bottom) if right and bottom else None


def crop_atlas(path: Path) -> int:
    try:
        from PIL import Image
    except ImportError:
        return 0
    xml = path.with_suffix(".xml")
    if not xml.exists():
        return 0
    with Image.open(path) as image:
        width, height = image.size
        if max(width, height) < CROP_SIZE:
            return 0
        bounds = atlas_bounds(xml)
        if bounds is None:
            return 0
        right, bottom = min(width, bounds[0] + 2), min(height, bounds[1] + 2)
        if right >= width and bottom >= height:
            return 0
        image.load()
        cropped = image.crop((0, 0, right, bottom))
    before = path.stat().st_size
    cropped.save(path, optimize=False)
    print(f"cropped {path.relative_to(ROOT)}: {width}x{height} -> {right}x{bottom}")
    return before - path.stat().st_size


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

    cropped = 0
    for png in sorted(ASSETS.rglob("*.png")):
        cropped += crop_atlas(png)

    handlers = {".png": optimize_png, ".json": optimize_json, ".xml": optimize_xml}
    jobs = [(handlers[f.suffix.lower()], f) for f in ASSETS.rglob("*") if f.is_file() and f.suffix.lower() in handlers]

    saved = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=os.cpu_count() or 2) as pool:
        for result in pool.map(lambda job: job[0](job[1]), jobs):
            saved += result

    print(f"oxipng: {'found' if OXIPNG else 'missing'}")
    print(f"optimized files: {len(jobs)}")
    print(f"removed: {removed / 1048576:.2f} MB")
    print(f"cropped: {cropped / 1048576:.2f} MB")
    print(f"saved: {saved / 1048576:.2f} MB")


if __name__ == "__main__":
    main()
