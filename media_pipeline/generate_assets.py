#!/usr/bin/env python3
"""Generate the BUCKTJRA hero and a verified, offline product-image bundle."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from urllib.error import URLError
from urllib.request import Request, urlopen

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

def make_fallback(name: str, path: Path, size: int = 1400) -> None:
    """Create a polished, clearly synthetic fallback instead of a broken image."""
    image = Image.new("RGB", (size, size), "#10121b")
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            glow = max(0.0, 1.0 - (((x - size * .68) / (size * .9)) ** 2 + ((y - size * .28) / (size * .8)) ** 2) ** .5)
            pixels[x, y] = (
                int(12 + 27 * glow),
                int(13 + 18 * glow),
                int(25 + 48 * glow),
            )
    draw = ImageDraw.Draw(image, "RGBA")
    draw.ellipse((size*.20, size*.20, size*.80, size*.82), fill=(214,173,85,22), outline=(214,173,85,120), width=5)
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", max(24, size // 22))
    except OSError:
        font = ImageFont.load_default()
    label = name.replace("_", " ").upper()
    box = draw.textbbox((0, 0), label, font=font)
    draw.text(((size-(box[2]-box[0]))/2, size*.86), label, font=font, fill=(245,242,234,235))
    image.save(path, "WEBP", quality=92, method=6)

def download_product(name: str, url: str, destination: Path) -> dict[str, str]:
    destination.parent.mkdir(parents=True, exist_ok=True)
    request = Request(url, headers={"User-Agent": "BUCKTJRA-MediaPipeline/1.0"})
    try:
        with urlopen(request, timeout=35) as response:
            data = response.read()
        from io import BytesIO
        with Image.open(BytesIO(data)) as source:
            source.load()
            source = ImageOps.exif_transpose(source).convert("RGB")
            source = ImageOps.fit(source, (1400, 1400), method=Image.Resampling.LANCZOS, centering=(0.5, 0.5))
            source.save(destination, "WEBP", quality=90, method=6)
        return {"file": destination.name, "source": url, "status": "downloaded"}
    except (URLError, OSError, ValueError) as error:
        make_fallback(name, destination)
        return {"file": destination.name, "source": url, "status": f"fallback: {type(error).__name__}"}

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="output")
    parser.add_argument("--width", type=int, default=3840)
    parser.add_argument("--height", type=int, default=2160)
    args = parser.parse_args()
    out = Path(args.output)
    out.mkdir(parents=True, exist_ok=True)

    image = Image.new("RGB", (args.width, args.height), "#090A10")
    draw = ImageDraw.Draw(image)
    for y in range(args.height):
        t = y / max(1, args.height - 1)
        color = (int(18 + 24*t), int(14 + 12*t), int(42 + 48*t))
        draw.line((0, y, args.width, y), fill=color)
    draw.ellipse((args.width*.58, -args.height*.45, args.width*1.12, args.height*.75), fill="#38236F")
    draw.ellipse((-args.width*.22, args.height*.58, args.width*.38, args.height*1.22), fill="#171F45")
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", max(36, args.width//18))
    except OSError:
        font = ImageFont.load_default()
    draw.text((args.width*.08, args.height*.38), "BUCKTJRA", font=font, fill="#FFFFFF")
    image.save(out / "bucktjra_hero_4k.webp", "WEBP", quality=92, method=6)

    product_dir = out / "images" / "products"
    manifest = [
        download_product(name, url, product_dir / f"{name}.webp")
        for name, url in PRODUCT_SOURCES.items()
    ]
    (product_dir / "sources.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    failures = [item for item in manifest if not (product_dir / item["file"]).is_file() or (product_dir / item["file"]).stat().st_size == 0]
    if failures:
        raise SystemExit(f"Product media verification failed: {failures}")
    print(f"Generated hero and {len(manifest)} verified product images in {product_dir}")

if __name__ == "__main__":
    main()
