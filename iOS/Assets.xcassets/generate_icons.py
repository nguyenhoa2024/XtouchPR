"""Regenerate XtouchPR's opaque iOS icons with Python 3 and Pillow."""
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
ICON = ROOT / "AppIcon.appiconset"
SLOTS = {
    "iphone": {20: (2, 3), 29: (2, 3), 40: (2, 3), 60: (2, 3)},
    "ipad": {20: (1, 2), 29: (1, 2), 40: (1, 2), 76: (1, 2), 83.5: (2,)},
    "ios-marketing": {1024: (1,)},
}
INFO = {"version": 1, "author": "xcode"}


def artwork():
    # Draw at 4x the master resolution for smooth edges and round caps.
    image = Image.new("RGB", (4096, 4096), "#11204B")
    draw = ImageDraw.Draw(image)

    def disk(x, y, radius, color):
        draw.ellipse(tuple(4 * v for v in (x-radius, y-radius, x+radius, y+radius)), color)

    for side in (-1, 1):
        points = [(512 + side * offset, 512 + dy)
                  for offset, dy in ((207, -156), (365, 0), (207, 156))]
        draw.line([(4*x, 4*y) for x, y in points], "#F4FBFF", width=352)
        for x, y in points:
            disk(x, y, 44, "#F4FBFF")

    mint = "#46F4C4"
    disk(512, 512, 103, mint)
    for angle, y in ((45, 676), (225, 348)):
        draw.arc((980, 980, 3116, 3116), angle, angle + 90, mint, width=288)
        for x in (348, 676):
            disk(x, y, 36, mint)
    return image


def main():
    ICON.mkdir(exist_ok=True)
    source = artwork()
    images = []
    rendered = set()
    for idiom, sizes in SLOTS.items():
        for size, scales in sizes.items():
            for scale in scales:
                pixels = int(size * scale)
                filename = f"AppIcon-{pixels}.png"
                if pixels not in rendered:
                    source.resize((pixels, pixels), getattr(Image, "Resampling", Image).LANCZOS).save(ICON / filename)
                    rendered.add(pixels)
                images.append(dict(idiom=idiom, size=f"{size}x{size}",
                                   scale=f"{scale}x", filename=filename))
    for folder, data in [(ROOT, dict(info=INFO)), (ICON, dict(images=images, info=INFO))]:
        (folder / "Contents.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
