#!/usr/bin/env python3
"""Generate the BUCKTJRA hero and a verified, offline product-image bundle."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from urllib.error import URLError
from urllib.request import Request, urlopen

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

PRODUCT_SOURCES = {
    "fone_wave_pro": "https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=1600&q=88",
    "smartwatch_active": "https://zerolifestyle.co/cdn/shop/files/ad07withouttext.webp?v=1736171250&width=2000",
    "caixa_pulse_360": "https://www.gca-global.com/smart_editor/upload/202604171651362029299041.jpg",
    "carregador_gan_65w": "https://www.vonmaehlen.com/cdn/shop/files/4251483687660_6.jpg?v=1753256441&width=2500",
    "suporte_articulado": "https://www.colta.id/cdn/shop/files/18.png?v=1725269589",
    "luminaria_aura": "https://amoslighting.co.uk/cdn/shop/files/dcd2577e508bb65119d756eeb2c10b29b0a1e59c.jpg?v=1759229684&width=1214",
    "tenis_velocity_x": "https://images.unsplash.com/photo-1637437757614-6491c8e915b5?auto=format&fit=crop&w=1600&q=88",
    "mochila_techshield": "https://cdn.shopify.com/s/files/1/0557/9459/8038/files/waterproof-business-backpack-with-lock-945.webp",
    "oculos_aviador": "https://down-br.img.susercontent.com/file/br-11134207-820mb-mmc2fxhx26tj3d",
    "garrafa_smart_hydro": "https://inurum.com/imgs/smart_bottle_render.png",
}!/usr/bin/env python3
"""Generate the BUCKTJRA hero and a verified, offline product-image bundle."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from urllib.error import URLError
from urllib.request import Request, urlopen

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

PRODUCT_SOURCES = {
    "wave_pro": "https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=1600&q=88",
    "active_ultra": "https://zerolifestyle.co/cdn/shop/files/ad07withouttext.webp?v=1736171250&width=2000",
    "pulse_360": "https://www.gca-global.com/smart_editor/upload/202604171651362029299041.jpg",
    "gan_65w": "https://www.vonmaehlen.com/cdn/shop/files/4251483687660_6.jpg?v=1753256441&width=2500",
    "aluminum_stand": "https://www.colta.id/cdn/shop/files/18.png?v=1725269589",
    "aura_lamp": "https://amoslighting.co.uk/cdn/shop/files/dcd2577e508bb65119d756eeb2c10b29b0a1e59c.jpg?v=1759229684&width=1214",
    "velocity_x": "https://images.unsplash.com/photo-1637437757614-6491c8e915b5?auto=format&fit=crop&w=1600&q=88",
    "techshield": "https://cdn.shopify.com/s/files/1/0557/9459/8038/files/waterproof-business-backpack-with-lock-945.webp",
    "aviator_carbon": "https://down-br.img.susercontent.com/file/br-11134207-820mb-mmc2fxhx26tj3d",
    "smart_hydro": "https://inurum.com/imgs/smart_bottle_render.png",
}

def make_fallback(name: str, path: Path, size: int = 1024) -> None:
    """Render a deterministic studio-style product illustration when a source fails."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    radial = np.clip(1.0 - np.sqrt(((xx-size*.52)/(size*.85))**2 + ((yy-size*.38)/(size*.72))**2), 0, 1)
    base = np.zeros((size, size, 3), dtype=np.uint8)
    base[..., 0] = 7 + (radial * 27).astype(np.uint8)
    base[..., 1] = 9 + (radial * 25).astype(np.uint8)
    base[..., 2] = 17 + (radial * 42).astype(np.uint8)
    image = Image.fromarray(base, "RGB")
    draw = ImageDraw.Draw(image, "RGBA")
    # Diffuse floor shadow and warm studio rim.
    draw.ellipse((size*.19, size*.70, size*.83, size*.86), fill=(0, 0, 0, 145))
    draw.ellipse((size*.22, size*.12, size*.78, size*.78), outline=(220, 183, 105, 65), width=5)
    cx, cy = size*.5, size*.43
    metal = (174, 185, 199, 255)
    dark = (31, 38, 49, 255)
    light = (224, 229, 235, 255)
    if "fone" in name:
        draw.rounded_rectangle((cx-size*.29, cy-size*.22, cx+size*.29, cy+size*.25), radius=int(size*.12), fill=dark, outline=metal, width=12)
        draw.arc((cx-size*.31, cy-size*.36, cx+size*.31, cy+size*.28), 180, 360, fill=metal, width=24)
        draw.rounded_rectangle((cx-size*.36, cy-size*.12, cx-size*.20, cy+size*.27), radius=45, fill=dark, outline=metal, width=8)
        draw.rounded_rectangle((cx+size*.20, cy-size*.12, cx+size*.36, cy+size*.27), radius=45, fill=dark, outline=metal, width=8)
    elif "watch" in name:
        draw.rounded_rectangle((cx-size*.13, cy-size*.37, cx+size*.13, cy+size*.37), radius=35, fill=(46,52,61,255))
        draw.rounded_rectangle((cx-size*.23, cy-size*.18, cx+size*.23, cy+size*.18), radius=42, fill=dark, outline=metal, width=14)
        draw.rounded_rectangle((cx-size*.16, cy-size*.11, cx+size*.16, cy+size*.11), radius=24, fill=(33,75,102,255))
    elif "pulse" in name or "garrafa" in name:
        draw.rounded_rectangle((cx-size*.19, cy-size*.32, cx+size*.19, cy+size*.36), radius=75, fill=dark, outline=metal, width=12)
        draw.ellipse((cx-size*.17, cy-size*.32, cx+size*.17, cy-size*.23), fill=light)
        if "garrafa" in name:
            draw.rounded_rectangle((cx-size*.13, cy-size*.39, cx+size*.13, cy-size*.29), radius=20, fill=metal)
    elif "carregador" in name:
        draw.rounded_rectangle((cx-size*.22, cy-size*.24, cx+size*.22, cy+size*.24), radius=55, fill=light, outline=metal, width=12)
        draw.rounded_rectangle((cx-size*.08, cy-size*.12, cx+size*.08, cy-size*.02), radius=12, fill=(28,35,45,255))
        draw.line((cx-size*.10, cy+size*.24, cx-size*.10, cy+size*.34), fill=metal, width=18)
        draw.line((cx+size*.10, cy+size*.24, cx+size*.10, cy+size*.34), fill=metal, width=18)
    elif "suporte" in name:
        draw.polygon([(cx-size*.24,cy+size*.24),(cx+size*.22,cy+size*.24),(cx+size*.13,cy+size*.31),(cx-size*.16,cy+size*.31)], fill=metal)
        draw.line((cx-size*.02,cy+size*.22,cx+size*.12,cy-size*.10), fill=metal, width=34)
        draw.rounded_rectangle((cx-size*.15,cy-size*.31,cx+size*.23,cy-size*.08), radius=25, fill=dark, outline=light, width=10)
    elif "luminaria" in name:
        draw.ellipse((cx-size*.27,cy+size*.25,cx+size*.27,cy+size*.34), fill=metal)
        draw.line((cx,cy+size*.26,cx+size*.11,cy-size*.17), fill=metal, width=28)
        draw.pieslice((cx-size*.08,cy-size*.34,cx+size*.36,cy+size*.02), 180, 350, fill=(226,197,135,255), outline=light)
    elif "tenis" in name:
        draw.polygon([(cx-size*.34,cy+size*.08),(cx-size*.12,cy-size*.06),(cx+size*.06,cy+size*.05),(cx+size*.30,cy+size*.10),(cx+size*.37,cy+size*.22),(cx-size*.30,cy+size*.22)], fill=light, outline=metal)
        draw.line((cx-size*.10,cy+size*.04,cx+size*.13,cy+size*.12), fill=dark, width=12)
    elif "mochila" in name:
        draw.rounded_rectangle((cx-size*.24,cy-size*.30,cx+size*.24,cy+size*.32), radius=65, fill=dark, outline=metal, width=12)
        draw.rounded_rectangle((cx-size*.17,cy+size*.02,cx+size*.17,cy+size*.25), radius=35, outline=light, width=9)
        draw.arc((cx-size*.17,cy-size*.42,cx+size*.17,cy-size*.02), 180, 360, fill=metal, width=18)
    else:
        draw.ellipse((cx-size*.35,cy-size*.12,cx-size*.02,cy+size*.10), outline=metal, width=16)
        draw.ellipse((cx+size*.02,cy-size*.12,cx+size*.35,cy+size*.10), outline=metal, width=16)
        draw.line((cx-size*.02,cy,cx+size*.02,cy), fill=metal, width=14)
        draw.line((cx-size*.35,cy-size*.03,cx-size*.46,cy-size*.10), fill=metal, width=10)
        draw.line((cx+size*.35,cy-size*.03,cx+size*.46,cy-size*.10), fill=metal, width=10)
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", max(20, size // 28))
    except OSError:
        font = ImageFont.load_default()
    label = name.replace("_", " ").upper()
    bounds = draw.textbbox((0, 0), label, font=font)
    draw.text(((size-(bounds[2]-bounds[0]))/2, size*.91), label, font=font, fill=(245,242,234,235))
    image.save(path, "WEBP", quality=92, method=6)

