#!/usr/bin/env python3
"""Renders PNG app icons from the geometry in branding/logo-mark.svg.

Pure Pillow (no SVG renderer needed). Outputs:
  apps/mobile/assets/brand/app_icon_1024.png        full icon (iOS/Android legacy)
  apps/mobile/assets/brand/app_icon_foreground.png  adaptive foreground (transparent, safe zone)
  apps/website/public/icon-512.png, apple-touch-icon.png, favicon-32.png
Run: python3 scripts/generate_brand_assets.py
"""
import pathlib
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent.parent
PRIMARY, SECONDARY, ACCENT = (0x63, 0x5B, 0xFF), (0x8B, 0x5C, 0xF6), (0x22, 0xC7, 0xA9)
SS = 4  # supersampling for smooth edges


def gradient(size):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(PRIMARY, SECONDARY))
    return img


def glyph(draw, scale, ox=0, oy=0):
    def r(v):
        return round(v * scale)
    for x, y, w, h in [(322, 402, 88, 220), (468, 282, 88, 460), (614, 362, 88, 300)]:
        draw.rounded_rectangle([r(x) + ox, r(y) + oy, r(x + w) + ox, r(y + h) + oy], radius=r(44), fill="white")
    cx, cy, rad = 744, 282, 54
    draw.ellipse([r(cx - rad) + ox, r(cy - rad) + oy, r(cx + rad) + ox, r(cy + rad) + oy], fill=ACCENT)


def full_icon(size, rounded=False):
    big = size * SS
    bg = gradient(256).resize((big, big), Image.BICUBIC).convert("RGBA")
    d = ImageDraw.Draw(bg)
    glyph(d, big / 1024)
    if rounded:
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=round(232 * big / 1024), fill=255)
        bg.putalpha(mask)
    return bg.resize((size, size), Image.LANCZOS)


def foreground(size=1024):
    # Adaptive icons crop to the inner ~61% (safe zone); shrink glyph to 66%.
    big = size * SS
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    s = 0.66
    off = round(big * (1 - s) / 2)
    glyph(ImageDraw.Draw(img), big * s / 1024, off, off)
    return img.resize((size, size), Image.LANCZOS)


def main():
    brand = ROOT / "apps/mobile/assets/brand"
    brand.mkdir(parents=True, exist_ok=True)
    full_icon(1024).convert("RGB").save(brand / "app_icon_1024.png")  # iOS: no alpha
    foreground().save(brand / "app_icon_foreground.png")
    web = ROOT / "apps/website/public"
    web.mkdir(parents=True, exist_ok=True)
    full_icon(512, rounded=True).save(web / "icon-512.png")
    full_icon(180).convert("RGB").save(web / "apple-touch-icon.png")
    full_icon(32, rounded=True).save(web / "favicon-32.png")
    print("brand assets written")


if __name__ == "__main__":
    main()
