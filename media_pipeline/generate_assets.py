#!/usr/bin/env python3
"""Generate BUCKTJRA storefront hero and product image assets."""
from __future__ import annotations

import argparse
import io
import math
import shutil
from pathlib import Path
from urllib.request import Request, urlopen

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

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
}


def font(size: int) -> ImageFont.ImageFont:
    try:
        return ImageFont.truetype("DejaVuSans-Bold.ttf", size)
    except OSError:
        return ImageFont.load_default()


def make_fallback(name: str, path: Path, size: int = 2048) -> None:
    """Create a deterministic premium product illustration if download fails."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    radial = np.clip(1 - np.sqrt(((xx-size*.52)/(size*.85))**2 + ((yy-size*.38)/(size*.72))**2), 0, 1)
    pixels = np.zeros((size, size, 3), dtype=np.uint8)
    pixels[..., 0] = 7 + (radial * 27).astype(np.uint8)
    pixels[..., 1] = 9 + (radial * 25).astype(np.uint8)
    pixels[..., 2] = 17 + (radial * 42).astype(np.uint8)
    image = Image.fromarray(pixels, "RGB")
    draw = ImageDraw.Draw(image, "RGBA")
    draw.ellipse((size*.18, size*.70, size*.84, size*.87), fill=(0, 0, 0, 150))
    draw.ellipse((size*.22, size*.12, size*.78, size*.78), outline=(220, 183, 105, 65), width=5)
    cx, cy = size*.5, size*.43
    metal, dark, light = (174, 185, 199, 255), (31, 38, 49, 255), (224, 229, 235, 255)

    if name == "fone_wave_pro":
        draw.arc((cx-size*.31, cy-size*.36, cx+size*.31, cy+size*.28), 180, 360, fill=metal, width=24)
        draw.rounded_rectangle((cx-size*.36, cy-size*.12, cx-size*.20, cy+size*.27), radius=45, fill=dark, outline=metal, width=8)
        draw.rounded_rectangle((cx+size*.20, cy-size*.12, cx+size*.36, cy+size*.27), radius=45, fill=dark, outline=metal, width=8)
    elif name == "smartwatch_active":
        draw.rounded_rectangle((cx-size*.13, cy-size*.37, cx+size*.13, cy+size*.37), radius=35, fill=(46,52,61,255))
        draw.rounded_rectangle((cx-size*.23, cy-size*.18, cx+size*.23, cy+size*.18), radius=42, fill=dark, outline=metal, width=14)
        draw.rounded_rectangle((cx-size*.16, cy-size*.11, cx+size*.16, cy+size*.11), radius=24, fill=(33,75,102,255))
    elif name in ("caixa_pulse_360", "garrafa_smart_hydro"):
        draw.rounded_rectangle((cx-size*.19, cy-size*.32, cx+size*.19, cy+size*.36), radius=75, fill=dark, outline=metal, width=12)
        draw.ellipse((cx-size*.17, cy-size*.32, cx+size*.17, cy-size*.23), fill=light)
        if name == "garrafa_smart_hydro":
            draw.rounded_rectangle((cx-size*.13, cy-size*.42, cx+size*.13, cy-size*.29), radius=20, fill=metal)
    elif name == "carregador_gan_65w":
        draw.rounded_rectangle((cx-size*.22, cy-size*.24, cx+size*.22, cy+size*.24), radius=55, fill=light, outline=metal, width=12)
        draw.rounded_rectangle((cx-size*.08, cy-size*.12, cx+size*.08, cy-size*.02), radius=12, fill=(28,35,45,255))
        draw.line((cx-size*.10, cy+size*.24, cx-size*.10, cy+size*.34), fill=metal, width=18)
        draw.line((cx+size*.10, cy+size*.24, cx+size*.10, cy+size*.34), fill=metal, width=18)
    elif name == "suporte_articulado":
        draw.polygon([(cx-size*.24,cy+size*.24),(cx+size*.22,cy+size*.24),(cx+size*.13,cy+size*.31),(cx-size*.16,cy+size*.31)], fill=metal)
        draw.line((cx-size*.02,cy+size*.22,cx+size*.12,cy-size*.10), fill=metal, width=34)
        draw.rounded_rectangle((cx-size*.15,cy-size*.31,cx+size*.23,cy-size*.08), radius=25, fill=dark, outline=light, width=10)
    elif name == "luminaria_aura":
        draw.ellipse((cx-size*.27,cy+size*.25,cx+size*.27,cy+size*.34), fill=metal)
        draw.line((cx,cy+size*.26,cx+size*.11,cy-size*.17), fill=metal, width=28)
        draw.pieslice((cx-size*.08,cy-size*.34,cx+size*.36,cy+size*.02), 180, 350, fill=(226,197,135,255), outline=light)
    elif name == "tenis_velocity_x":
        draw.polygon([(cx-size*.34,cy+size*.08),(cx-size*.12,cy-size*.06),(cx+size*.06,cy+size*.05),(cx+size*.30,cy+size*.10),(cx+size*.37,cy+size*.22),(cx-size*.30,cy+size*.22)], fill=light, outline=metal)
        draw.line((cx-size*.10,cy+size*.04,cx+size*.13,cy+size*.12), fill=dark, width=12)
    elif name == "mochila_techshield":
        draw.rounded_rectangle((cx-size*.24,cy-size*.30,cx+size*.24,cy+size*.32), radius=65, fill=dark, outline=metal, width=12)
        draw.rounded_rectangle((cx-size*.17,cy+size*.02,cx+size*.17,cy+size*.25), radius=35, outline=light, width=9)
        draw.arc((cx-size*.17,cy-size*.42,cx+size*.17,cy-size*.02), 180, 360, fill=metal, width=18)
    else:
        draw.ellipse((cx-size*.35,cy-size*.12,cx-size*.02,cy+size*.10), outline=metal, width=16)
        draw.ellipse((cx+size*.02,cy-size*.12,cx+size*.35,cy+size*.10), outline=metal, width=16)
        draw.line((cx-size*.02,cy,cx+size*.02,cy), fill=metal, width=14)
        draw.line((cx-size*.35,cy-size*.03,cx-size*.46,cy-size*.10), fill=metal, width=10)
        draw.line((cx+size*.35,cy-size*.03,cx+size*.46,cy-size*.10), fill=metal, width=10)

    label = name.replace("_", " ").upper()
    bounds = draw.textbbox((0, 0), label, font=font(max(20, size // 28)))
    draw.text(((size-(bounds[2]-bounds[0]))/2, size*.91), label, font=font(max(20, size // 28)), fill=(245,242,234,235))
    image.save(path, "WEBP", quality=92, method=6)


def download_product(name: str, url: str, path: Path) -> None:
    try:
        request = Request(url, headers={"User-Agent": "Mozilla/5.0 BUCKTJRA-AssetBuilder/1.0"})
        with urlopen(request, timeout=20) as response:
            raw = response.read()
        with Image.open(io.BytesIO(raw)) as source:
            source.load()
            product = source.convert("RGB")
            side = min(product.size)
            left = (product.width - side) // 2
            top = (product.height - side) // 2
            product = product.crop((left, top, left + side, top + side)).resize((2048, 2048), Image.Resampling.LANCZOS)
            product.save(path, "WEBP", quality=90, method=6)
        print(f"[image] downloaded {name}")
    except Exception as error:
        print(f"[image] fallback {name}: {type(error).__name__}: {error}")
        make_fallback(name, path)


def make_hero(path: Path) -> None:
    width, height = 3840, 2160
    yy, xx = np.mgrid[0:height, 0:width].astype(np.float32)
    glow = np.clip(1 - np.sqrt(((xx-width*.72)/(width*.62))**2 + ((yy-height*.45)/(height*.8))**2), 0, 1)
    pixels = np.zeros((height, width, 3), dtype=np.uint8)
    pixels[..., 0] = 5 + (glow*20).astype(np.uint8)
    pixels[..., 1] = 7 + (glow*18).astype(np.uint8)
    pixels[..., 2] = 15 + (glow*34).astype(np.uint8)
    image = Image.fromarray(pixels, "RGB")
    glow_layer = Image.new("RGBA", (width, height), (0,0,0,0))
    gd = ImageDraw.Draw(glow_layer)
    gd.ellipse((width*.48, height*.05, width*1.02, height*.92), fill=(117,75,190,35), outline=(201,169,255,90), width=8)
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(55))
    image = Image.alpha_composite(image.convert("RGBA"), glow_layer)
    draw = ImageDraw.Draw(image, "RGBA")
    draw.rounded_rectangle((width*.06, height*.12, width*.94, height*.88), radius=90, outline=(214,190,255,45), width=5)
    draw.text((width*.105, height*.36), "BUCKTJRA", font=font(250), fill=(247,245,252,255), stroke_width=2, stroke_fill=(255,255,255,35))
    draw.text((width*.112, height*.52), "TECNOLOGIA • ESTILO • INOVAÇÃO", font=font(66), fill=(198,184,224,245))
    draw.text((width*.112, height*.64), "O SEU PRÓXIMO NÍVEL COMEÇA AQUI.", font=font(43), fill=(153,145,174,230))
    image.convert("RGB").save(path, "WEBP", quality=94, method=6)



def make_banners(directory: Path) -> list[Path]:
    directory.mkdir(parents=True, exist_ok=True)
    width, height = 3840, 1440
    campaigns = [
        ("OFERTAS QUE INSPIRAM", "Seleção especial para transformar sua rotina.", (75, 48, 128)),
        ("TECNOLOGIA EM DESTAQUE", "Inovação e praticidade em cada detalhe.", (35, 83, 120)),
        ("ESTILO PARA VOCÊ", "Descubra produtos que combinam com seu momento.", (120, 58, 85)),
        ("CASA COM PERSONALIDADE", "Detalhes inteligentes para viver melhor.", (42, 100, 83)),
        ("SEU PRÓXIMO FAVORITO", "Explore novidades na BUCKTJRA.", (115, 82, 42)),
    ]
    outputs = []
    for index, (headline, subtitle, accent) in enumerate(campaigns, 1):
        yy, xx = np.mgrid[0:height, 0:width].astype(np.float32)
        glow = np.clip(1 - np.sqrt(((xx-width*.76)/(width*.72))**2 + ((yy-height*.42)/(height*.95))**2), 0, 1)
        pixels = np.zeros((height, width, 3), dtype=np.uint8)
        for channel, base in enumerate((8, 10, 20)):
            pixels[..., channel] = np.clip(base + glow * (accent[channel] - base), 0, 255)
        image = Image.fromarray(pixels, "RGB").convert("RGBA")
        layer = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.ellipse((width*.64, -height*.3, width*1.1, height*1.25), outline=(*accent, 170), width=18)
        layer = layer.filter(ImageFilter.GaussianBlur(20))
        image = Image.alpha_composite(image, layer)
        draw = ImageDraw.Draw(image)
        draw.rounded_rectangle((90, 90, width-90, height-90), radius=72, outline=(220, 205, 255, 90), width=5)
        draw.text((width*.09, height*.30), "BUCKTJRA", font=font(112), fill=(220, 205, 255, 255))
        draw.text((width*.09, height*.46), headline, font=font(142), fill=(255, 255, 255, 255))
        draw.text((width*.092, height*.66), subtitle, font=font(54), fill=(220, 218, 235, 255))
        path = directory / f"promo_{index:02d}.webp"
        image.convert("RGB").save(path, "WEBP", quality=95, method=6)
        outputs.append(path)
    return outputs



def make_official_icon(path: Path, size: int = 1024) -> Image.Image:
    """Render the official BUCKTJRA metallic B launcher mark at high resolution."""
    scale = size / 1024
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    distance = np.sqrt(((xx-size*.48)/(size*.83))**2 + ((yy-size*.42)/(size*.83))**2)
    glow = np.clip(1.0-distance, 0, 1)
    pixels = np.zeros((size, size, 3), dtype=np.uint8)
    pixels[..., 0] = 7 + (glow*4).astype(np.uint8)
    pixels[..., 1] = 10 + (glow*8).astype(np.uint8)
    pixels[..., 2] = 20 + (glow*17).astype(np.uint8)
    image = Image.fromarray(pixels, "RGB").convert("RGBA")
    glow_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow_layer)
    gd.ellipse((size*.12, size*.10, size*.88, size*.86), fill=(0, 245, 212, 34))
    gd.ellipse((size*.20, size*.18, size*.80, size*.82), fill=(255, 211, 107, 24))
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(int(65*scale)))
    image = Image.alpha_composite(image, glow_layer)
    draw = ImageDraw.Draw(image, "RGBA")
    margin = int(74*scale)
    draw.rounded_rectangle((margin, margin, size-margin, size-margin), radius=int(190*scale),
                           outline=(0, 245, 212, 105), width=max(2, int(5*scale)))
    draw.rounded_rectangle((margin+int(12*scale), margin+int(12*scale), size-margin-int(12*scale), size-margin-int(12*scale)),
                           radius=int(178*scale), outline=(255, 211, 107, 80), width=max(2, int(3*scale)))
    # Faceted, dimensional monogram B: cyan rear edge, gold outer body, dark inset.
    outer = [(size*.30,size*.20),(size*.53,size*.20),(size*.69,size*.25),(size*.77,size*.36),
             (size*.75,size*.46),(size*.69,size*.50),(size*.79,size*.57),(size*.80,size*.69),
             (size*.72,size*.80),(size*.56,size*.84),(size*.30,size*.84)]
    shifted = [(x+int(12*scale), y+int(12*scale)) for x,y in outer]
    draw.polygon(shifted, fill=(0, 245, 212, 180))
    draw.polygon(outer, fill=(255, 211, 107, 255))
    inner = [(size*.39,size*.29),(size*.53,size*.29),(size*.63,size*.32),(size*.67,size*.39),
             (size*.64,size*.45),(size*.53,size*.47),(size*.39,size*.47)]
    lower = [(size*.39,size*.55),(size*.54,size*.55),(size*.66,size*.58),(size*.69,size*.66),
             (size*.65,size*.73),(size*.54,size*.75),(size*.39,size*.75)]
    draw.polygon(inner, fill=(11, 17, 30, 255))
    draw.polygon(lower, fill=(11, 17, 30, 255))
    draw.line([(size*.31,size*.20),(size*.31,size*.84)], fill=(255, 244, 204, 255), width=max(3,int(12*scale)))
    draw.line([(size*.41,size*.51),(size*.65,size*.51)], fill=(0, 245, 212, 235), width=max(2,int(8*scale)))
    image = image.convert("RGB")
    image.save(path, "PNG", optimize=True)
    return image


def generate_launcher_assets(repo_root: Path) -> None:
    output = repo_root / "media_pipeline" / "output"
    output.mkdir(parents=True, exist_ok=True)
    master_path = output / "ic_launcher.png"
    master = make_official_icon(master_path, 1024)
    res_root = repo_root / "android_app" / "android" / "app" / "src" / "main" / "res"
    sizes = {"mipmap-mdpi": 48, "mipmap-hdpi": 72, "mipmap-xhdpi": 96,
             "mipmap-xxhdpi": 144, "mipmap-xxxhdpi": 192}
    for folder, pixels in sizes.items():
        destination = res_root / folder
        destination.mkdir(parents=True, exist_ok=True)
        master.resize((pixels, pixels), Image.Resampling.LANCZOS).save(destination / "ic_launcher.png", "PNG", optimize=True)
    logo = repo_root / "android_app" / "assets" / "images" / "logo_bucktjra.png"
    logo.parent.mkdir(parents=True, exist_ok=True)
    master.save(logo, "PNG", optimize=True)
    print("[brand] generated 1024px master, five Android mipmap sizes and Flutter logo asset")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", default="media_pipeline/output")
    parser.add_argument("--launcher-only", action="store_true", help="Generate the official launcher icon and stop.")
    parser.add_argument(
        "--app-assets",
        default=None,
        help="Optional Flutter assets directory receiving the generated images.",
    )
    args = parser.parse_args()
    repo_root = Path(__file__).resolve().parents[1]
    if args.launcher_only:
        generate_launcher_assets(repo_root)
        return
    output = Path(args.output)
    generate_launcher_assets(repo_root)
    products = output / "images" / "products"
    products.mkdir(parents=True, exist_ok=True)
    output.mkdir(parents=True, exist_ok=True)
    make_hero(output / "bucktjra_hero_4k.webp")
    banners = make_banners(output / "images" / "banners")
    for name, url in PRODUCT_SOURCES.items():
        download_product(name, url, products / f"{name}.webp")

    if args.app_assets:
        app_assets = Path(args.app_assets)
        app_products = app_assets / "images" / "products"
        app_banners = app_assets / "images" / "banners"
        app_banners.mkdir(parents=True, exist_ok=True)
        for banner in banners:
            shutil.copy2(banner, app_banners / banner.name)
        app_products.mkdir(parents=True, exist_ok=True)
        shutil.copy2(output / "bucktjra_hero_4k.webp", app_assets / "images" / "bucktjra_hero_4k.webp")
        for image_path in products.glob("*.webp"):
            shutil.copy2(image_path, app_products / image_path.name)
        if len(list(app_products.glob("*.webp"))) < len(PRODUCT_SOURCES):
            raise RuntimeError("Not all ten product images were copied to Flutter assets.")

    print(f"Generated hero, {len(PRODUCT_SOURCES)} product images and {len(banners)} banners in {output}")


if __name__ == "__main__":
    main()
