"""
Generates the Play Store feature graphic (1024x500, opaque, no alpha) —
reuses the two-petal icon motif on the app's kPaper background, with the
app name and tagline set in Georgia to match the app's quiet, plain voice.

Output: feature_graphic.png (1024x500, RGB, no alpha)
"""

from PIL import Image, ImageDraw, ImageFont
import os

W, H = 1024, 500
SS = 4  # supersample factor for anti-aliased edges
CW, CH = W * SS, H * SS

SUN = (227, 168, 87, 255)
STORM = (72, 87, 122, 235)
PAPER = (244, 245, 239, 255)
INK = (58, 58, 54, 255)  # dark warm-grey for text, softer than pure black

OUT_DIR = os.path.dirname(os.path.abspath(__file__))
FONT_DIR = "C:/Windows/Fonts"


def rotated_ellipse(cx, cy, rx, ry, angle_deg, fill):
    pad = int(max(rx, ry) * 2.6)
    layer = Image.new("RGBA", (pad * 2, pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([pad - rx, pad - ry, pad + rx, pad + ry], fill=fill)
    rotated = layer.rotate(angle_deg, resample=Image.BICUBIC, expand=True)
    return rotated, cx - rotated.width // 2, cy - rotated.height // 2


img = Image.new("RGBA", (CW, CH), PAPER)

# Petals, positioned left third, vertically centered
icon_cx, icon_cy = int(CW * 0.18), CH // 2
rx, ry = int(CH * 0.30), int(CH * 0.19)
offset = int(CH * 0.12)

petal1, x1, y1 = rotated_ellipse(icon_cx - offset, icon_cy, rx, ry, -28, SUN)
img.alpha_composite(petal1, (x1, y1))
petal2, x2, y2 = rotated_ellipse(icon_cx + offset, icon_cy, rx, ry, 28, STORM)
img.alpha_composite(petal2, (x2, y2))

# Text, right two-thirds
draw = ImageDraw.Draw(img)
title_font = ImageFont.truetype(os.path.join(FONT_DIR, "georgiab.ttf"), int(CH * 0.20))
tagline_font = ImageFont.truetype(os.path.join(FONT_DIR, "georgiai.ttf"), int(CH * 0.075))

text_x = int(CW * 0.36)
max_text_w = CW - text_x - int(CW * 0.03)

title = "Two Truths"
title_bbox = draw.textbbox((0, 0), title, font=title_font)
title_h = title_bbox[3] - title_bbox[1]

tagline = "Keep small things small."
tagline_bbox = draw.textbbox((0, 0), tagline, font=tagline_font)
while tagline_bbox[2] - tagline_bbox[0] > max_text_w:
    size = tagline_font.size - 4
    tagline_font = ImageFont.truetype(os.path.join(FONT_DIR, "georgiai.ttf"), size)
    tagline_bbox = draw.textbbox((0, 0), tagline, font=tagline_font)
tagline_h = tagline_bbox[3] - tagline_bbox[1]

gap = int(CH * 0.06)
block_h = title_h + gap + tagline_h
start_y = (CH - block_h) // 2

draw.text((text_x, start_y - title_bbox[1]), title, font=title_font, fill=INK)
draw.text(
    (text_x, start_y + title_h + gap - tagline_bbox[1]),
    tagline,
    font=tagline_font,
    fill=(58, 58, 54, 200),
)

img = img.convert("RGB").resize((W, H), Image.LANCZOS)
out_path = os.path.join(OUT_DIR, "feature_graphic.png")
img.save(out_path)
print("wrote", out_path, img.size, img.mode)
