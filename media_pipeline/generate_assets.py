#!/usr/bin/env python3
"""Generate original local marketing artwork; heavy media is never committed by default."""
from pathlib import Path
import argparse

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="output")
    parser.add_argument("--width", type=int, default=3840)
    parser.add_argument("--height", type=int, default=2160)
    args = parser.parse_args()
    out = Path(args.output)
    out.mkdir(parents=True, exist_ok=True)
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError as exc:
        raise SystemExit("Install Pillow with: python -m pip install Pillow") from exc

    image = Image.new("RGB", (args.width, args.height), "#090A10")
    draw = ImageDraw.Draw(image)
    # Procedural abstract gradient, generated at requested dimensions.
    for y in range(args.height):
        t = y / max(1, args.height - 1)
        color = (int(18 + 24*t), int(14 + 12*t), int(42 + 48*t))
        draw.line((0, y, args.width, y), fill=color)
    draw.ellipse((args.width*0.58, -args.height*0.45, args.width*1.12, args.height*0.75), fill="#38236F")
    draw.ellipse((-args.width*0.22, args.height*0.58, args.width*0.38, args.height*1.22), fill="#171F45")
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", max(36, args.width//18))
    except OSError:
        font = ImageFont.load_default()
    draw.text((args.width*0.08, args.height*0.38), "BUCKTJRA", font=font, fill="#FFFFFF")
    image.save(out / "bucktjra_hero_4k.webp", "WEBP", quality=92, method=6)
    print(f"Generated {out / 'bucktjra_hero_4k.webp'} ({args.width}x{args.height})")

if __name__ == "__main__":
    main()
