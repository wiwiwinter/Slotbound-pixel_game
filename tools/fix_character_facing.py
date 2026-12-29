"""Flip each frame of any left-facing hero 4-frame sheet so all heroes strictly face RIGHT."""
from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
WARLOCK = ROOT / "assets" / "sprites" / "characters" / "classes" / "class_warlock_idle.png"


def flip_4frame_sheet_horiz(path: Path) -> None:
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    fw = w // 4
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for i in range(4):
        frame = im.crop((i * fw, 0, (i + 1) * fw, h))
        flipped = ImageOps.mirror(frame)
        out.paste(flipped, (i * fw, 0))
    out.save(path, "PNG")
    print(f"Mirrored 4 frames in {path.relative_to(ROOT)} ({w}x{h})")


if __name__ == "__main__":
    flip_4frame_sheet_horiz(WARLOCK)
