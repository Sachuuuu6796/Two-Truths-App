"""
Generates the Two Truths app icon (concept D: two overlapping petals,
sun-gold and storm-blue, echoing the app's own appreciation/grievance
weather metaphor) as high-res PNGs, supersampled 4x for clean edges.

Outputs:
  icon_full.png        - 1024x1024, opaque kPaper background, full-bleed
                          artwork. Used as the legacy/Play Store icon source.
  icon_foreground.png  - 1024x1024, transparent background, artwork scaled
                          down and centered inside Android's adaptive-icon
                          safe zone. Used as the adaptive icon foreground.

Run once, then flutter_launcher_icons turns these into every density.
"""

from PIL import Image, ImageDraw
import os

SIZE = 1024
SS = 4  # supersample factor for anti-aliased edges
CANVAS = SIZE * SS

SUN = (227, 168, 87, 255)     # kSun
STORM = (72, 87, 122, 235)    # kStorm, slightly translucent so the overlap blends
PAPER = (244, 245, 239, 255)  # kPaper

OUT_DIR = os.path.dirname(os.path.abspath(__file__))


def rotated_ellipse(cx, cy, rx, ry, angle_deg, fill):
    pad = int(max(rx, ry) * 2.6)
    layer = Image.new("RGBA", (pad * 2, pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([pad - rx, pad - ry, pad + rx, pad + ry], fill=fill)
    rotated = layer.rotate(angle_deg, resample=Image.BICUBIC, expand=True)
    return rotated, cx - rotated.width // 2, cy - rotated.height // 2


def build(out_name, bg, rx_frac, ry_frac, offset_frac):
    img = Image.new("RGBA", (CANVAS, CANVAS), bg)
    cx, cy = CANVAS // 2, CANVAS // 2
    rx, ry = int(CANVAS * rx_frac), int(CANVAS * ry_frac)
    offset = int(CANVAS * offset_frac)

    petal1, x1, y1 = rotated_ellipse(cx - offset, cy, rx, ry, -28, SUN)
    img.alpha_composite(petal1, (x1, y1))

    petal2, x2, y2 = rotated_ellipse(cx + offset, cy, rx, ry, 28, STORM)
    img.alpha_composite(petal2, (x2, y2))

    img = img.resize((SIZE, SIZE), Image.LANCZOS)
    path = os.path.join(OUT_DIR, out_name)
    img.save(path)
    print("wrote", path)


# Full-bleed version: opaque background, generous size — this is what
# Play Store / legacy launchers show, edge to edge.
build("icon_full.png", PAPER, rx_frac=0.30, ry_frac=0.19, offset_frac=0.12)

# Adaptive-icon foreground: transparent background, artwork pulled in
# so it survives circle/squircle/rounded-square masks without clipping.
build("icon_foreground.png", (0, 0, 0, 0), rx_frac=0.19, ry_frac=0.12, offset_frac=0.075)

# 512x512 Play Store listing icon (uploaded separately in Play Console).
full = Image.open(os.path.join(OUT_DIR, "icon_full.png"))
full.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT_DIR, "icon_playstore_512.png"))
print("wrote", os.path.join(OUT_DIR, "icon_playstore_512.png"))
