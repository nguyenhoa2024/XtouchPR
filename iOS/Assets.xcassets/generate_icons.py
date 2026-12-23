"""Regenerate the iOS icons and the launch screen logo from docs/brand/*.svg. Python 3 with Pillow, pycairo and the GObject bindings of librsvg (python3-gi, gir1.2-rsvg-2.0)."""
import io
import json
from pathlib import Path

import cairo
import gi
from PIL import Image

gi.require_version("Rsvg", "2.0")
from gi.repository import Rsvg

ROOT = Path(__file__).resolve().parent
BRAND = ROOT.parents[1] / "docs/brand"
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
LAUNCH = {"light": (0xF1, 0xFB, 0xFA), "dark": (0x0C, 0x14, 0x17)}


def draw(name, pixels):
    # Drawn at four times the size (at most 4096) and reduced: smooth edges in the small icons.
    big = min(4096, max(1024, pixels * 4))
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, big, big)
    context = cairo.Context(surface)
    context.scale(big / 1024, big / 1024)
    Rsvg.Handle.new_from_file(str(BRAND / name)).render_cairo(context)
    data = io.BytesIO()
    surface.write_to_png(data)
    return Image.open(data).resize((pixels, pixels), getattr(Image, "Resampling", Image).LANCZOS)


def main():
    ICON.mkdir(exist_ok=True)
    images = []
    rendered = set()
    for idiom, sizes in SLOTS.items():
        for size, scales in sizes.items():
            for scale in scales:
                pixels = int(size * scale)
                filename = f"AppIcon-{pixels}.png"
                if pixels not in rendered:
                    draw("icon.svg", pixels).convert("RGB").save(ICON / filename, optimize=True)      # opaque: iOS cuts the corners
                    rendered.add(pixels)
                images.append(dict(idiom=idiom, size=f"{size}x{size}", scale=f"{scale}x", filename=filename))
    # Launch screen (UILaunchScreen in project.yml): the mark alone on the page colour of the app.
    LOGO.mkdir(exist_ok=True)
    BACK.mkdir(exist_ok=True)
    logos = []
    for scale in (1, 2, 3):
        filename = f"LaunchLogo@{scale}x.png"
        draw("mark.svg", LOGO_POINTS * scale).save(LOGO / filename, optimize=True)
        logos.append(dict(idiom="universal", scale=f"{scale}x", filename=filename))

    def colour(rgb):
        return {"color-space": "srgb", "components": dict(zip(("red", "green", "blue"), ("0x%02X" % v for v in rgb)), alpha="1.000")}
    back = [dict(idiom="universal", color=colour(LAUNCH["light"])),
            dict(idiom="universal", appearances=[dict(appearance="luminosity", value="dark")], color=colour(LAUNCH["dark"]))]
    for folder, data in [(ROOT, dict(info=INFO)), (ICON, dict(images=images, info=INFO)), (LOGO, dict(images=logos, info=INFO)),
                         (BACK, dict(colors=back, info=INFO))]:
        (folder / "Contents.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
