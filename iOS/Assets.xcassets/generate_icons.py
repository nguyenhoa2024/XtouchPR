"""Regenerate XtouchPR's opaque iOS icons and the launch screen logo with Python 3 and Pillow."""
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
ICON = ROOT / "AppIcon.appiconset"
LOGO = ROOT / "LaunchLogo.imageset"
BACK = ROOT / "LaunchBackground.colorset"
LOGO_POINTS = 160
SLOTS = {
    "iphone": {20: (2, 3), 29: (2, 3), 40: (2, 3), 60: (2, 3)},
    "ipad": {20: (1, 2), 29: (1, 2), 40: (1, 2), 76: (1, 2), 83.5: (2,)},
    "ios-marketing": {1024: (1,)},
}
INFO = {"version": 1, "author": "xcode"}


def artwork(mode="RGB", back="#11204B"):
    # Draw at 4x the master resolution for smooth edges and round caps.
    image = Image.new(mode, (4096, 4096), back)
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
    # Launch screen (UILaunchScreen in project.yml): the same mark on the icon's navy, transparent background.
    LOGO.mkdir(exist_ok=True)
    BACK.mkdir(exist_ok=True)
    mark = artwork("RGBA", (0, 0, 0, 0))
    logos = []
    for scale in (1, 2, 3):
        filename = f"LaunchLogo@{scale}x.png"
        mark.resize((LOGO_POINTS * scale,) * 2, getattr(Image, "Resampling", Image).LANCZOS).save(LOGO / filename, optimize=True)
        logos.append(dict(idiom="universal", scale=f"{scale}x", filename=filename))
    navy = {"color-space": "srgb", "components": dict(red="0x11", green="0x20", blue="0x4B", alpha="1.000")}
    for folder, data in [(ROOT, dict(info=INFO)), (ICON, dict(images=images, info=INFO)), (LOGO, dict(images=logos, info=INFO)),
                         (BACK, dict(colors=[dict(idiom="universal", color=navy)], info=INFO))]:
        (folder / "Contents.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
