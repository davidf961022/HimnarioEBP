"""Genera ícono y splash a partir de los logos de la iglesia (c:/himnarioEBP/logos)."""
import sys
from PIL import Image

LOGOS = sys.argv[1]
OUT = sys.argv[2]
GOLD = (242, 184, 75, 255)
DARK = (13, 14, 18, 255)

black = Image.open(f"{LOGOS}/LogoVectorizado.png").convert("RGBA")
white = Image.open(f"{LOGOS}/Logo_Blanco (1).png").convert("RGBA")
black = black.crop(black.getbbox())
white = white.crop(white.getbbox())


def place(logo, size, height_ratio, bg):
    canvas = Image.new("RGBA", (size, size), bg)
    h = int(size * height_ratio)
    w = int(logo.width * h / logo.height)
    l = logo.resize((w, h), Image.LANCZOS)
    canvas.alpha_composite(l, ((size - w) // 2, (size - h) // 2))
    return canvas


place(black, 1024, 0.84, GOLD).convert("RGB").save(f"{OUT}/icon.png")            # iOS + Android clásico
place(black, 1024, 0.60, (0, 0, 0, 0)).save(f"{OUT}/icon_foreground.png")          # Android adaptativo (zona segura)
place(white, 1152, 0.62, (0, 0, 0, 0)).save(f"{OUT}/splash_android12.png")         # Android 12+ (círculo)
place(white, 768, 0.92, (0, 0, 0, 0)).save(f"{OUT}/splash.png")                    # splash clásico
lw = white.copy(); lw.thumbnail((360, 540), Image.LANCZOS); lw.save(f"{OUT}/logo_white.png")   # dentro de la app
print("ok")
