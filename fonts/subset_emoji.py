"""Regenerate the browser's startup font with Python and FontTools."""

from pathlib import Path
import sys

from fontTools import subset
from fontTools.ttLib import TTFont


ROOT = Path(__file__).resolve().parents[1]
FONT_DIR = ROOT / "fonts"
font = TTFont(FONT_DIR / "NotoColorEmoji.ttf")
used = set()
for script in (ROOT / "scripts").rglob("*.gd"):
    used.update(map(ord, script.read_text(encoding="utf-8")))

# Keep the BMP symbols used in freely typed player names. Retain the
# OpenType layout tables so sequences of game emoji still shape correctly.
used.update(cp for cp in font.getBestCmap() if cp < 0x10000)
if "--check" in sys.argv:
    startup = TTFont(FONT_DIR / "BloomvilleEmoji.ttf")
    missing = (used & font.getBestCmap().keys()) - startup.getBestCmap().keys()
    if missing:
        raise SystemExit("Missing startup symbols " + ", ".join(f"U+{cp:04X}" for cp in sorted(missing)))
    # Don't silently discard unsupported symbols when intersecting with Noto.
    # Latin text and punctuation use the UI font. Icon ranges must have a
    # bundled glyph or be drawn by the game instead.
    icons = {cp for cp in used if 0x2190 <= cp <= 0x2BFF or 0x1F000 <= cp <= 0x1FAFF}
    absent = icons - startup.getBestCmap().keys()
    if absent:
        raise SystemExit("Unsupported game symbols " + ", ".join(f"U+{cp:04X}" for cp in sorted(absent)))
    print("Startup font covers the game icons.")
    sys.exit(0)

options = subset.Options()
options.layout_features = ["*"]
options.name_IDs = ["*"]
selector = subset.Subsetter(options=options)
selector.populate(unicodes=used)
selector.subset(font)

names = font["name"]
for record in list(names.names):
    if record.nameID in (1, 3, 4, 6, 16, 21):
        family = "BloomvilleEmoji" if record.nameID == 6 else "Bloomville Emoji"
        names.setName(family, record.nameID, record.platformID, record.platEncID, record.langID)
font.save(FONT_DIR / "BloomvilleEmoji.ttf")
