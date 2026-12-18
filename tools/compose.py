import sys
from PIL import Image
fg, bg, out = sys.argv[1:4]
f = Image.open(fg).convert("RGBA"); b = Image.open(bg).convert("RGBA").resize(f.size)
Image.alpha_composite(b, f).convert("RGB").save(out)
