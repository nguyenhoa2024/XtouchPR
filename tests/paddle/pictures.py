# The pictures of tests/paddle/real.lua, as raw files: "width height\n", then blue, green, red, alpha for each pixel. Usage: python3 pictures.py folder
import os, sys
from PIL import Image, ImageDraw, ImageFont
out = sys.argv[1]; os.makedirs(out)
def font(size, path="/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"): return ImageFont.truetype(path, size)
def new(w, h, c=(255, 255, 255)): i = Image.new("RGB", (w, h), c); return i, ImageDraw.Draw(i)
def save(i, name): open(os.path.join(out, name), "wb").write(b"%d %d\n" % i.size + i.convert("RGBA").tobytes("raw", "BGRA"))
i, d = new(400, 120); d.text((20, 30), "HELLO 123", font=font(40), fill=0); save(i, "a")
i, d = new(750, 600)
for k, (s, t) in enumerate([(24, "The quick brown fox jumps over"), (30, "Price: $1,234.56 (USD)"), (18, "small text line number four"), (44, "Login  OK"), (28, "user@example.com"), (36, "2026-12-24 17:45")]): d.text((30 + k * 7, 20 + k * 90), t, font=font(s), fill=(10 * k, 20, 160 - 20 * k))
save(i, "b")
i, d = new(500, 500); d.text((60, 220), "ROTATED TEXT", font=font(40), fill=0); save(i.rotate(20, fillcolor=(255, 255, 255)), "d"); save(i.rotate(90, fillcolor=(255, 255, 255)), "e"); save(i.rotate(180, fillcolor=(255, 255, 255)), "f")
i, d = new(600, 300); c = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"; d.text((30, 30), "你好世界 登录", font=font(48, c), fill=0); d.text((30, 130), "验证码：8842", font=font(36, c), fill=(200, 0, 0)); d.text((30, 220), "设置 English 混合", font=font(30, c), fill=(0, 90, 0)); save(i, "g")
save(new(300, 100)[0], "h")
