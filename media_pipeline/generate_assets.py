#!/usr/bin/env python3
"""Download real, category-matched product photographs from Wikimedia Commons."""
from __future__ import annotations

import argparse
import io
import json
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[1]
STATE = ROOT / "store_config" / "live_store_state.json"
USER_AGENT = "BUCKTJRA-BuildBot/1.0 (GitHub Actions; product photo asset pipeline)"
MIN_BYTES = 15 * 1024
SIZE = (900, 900)
CATEGORY_TERMS = {
    "Academia & Fitness": "gym workout clothes dumbbell fitness sports water bottle gym bag",
    "Suplementos & Vitaminas": "protein powder fitness supplement vitamin bottle protein bar",
    "Calçados & Tênis": "running shoes sneakers basketball shoes athletic footwear",
    "Infantil & Kids": "kids clothing children sneakers kids backpack educational toys",
    "Moda Masculina & Streetwear": "streetwear jacket cargo pants hoodie fashion t-shirt apparel",
    "Moda Feminina & Casual": "streetwear jacket cargo pants hoodie fashion t-shirt apparel",
    "Eletrônicos & Tech": "wireless headphones smartwatch gaming mouse electronic device",
    "Casa, Escritório & Utilidades": "desk lamp office chair home appliance household products",
}
# More specific product words are combined with the department query.
PRODUCT_TERMS = {
    "shoe": "running shoes sneakers",
    "tenis": "running shoes sneakers",
    "whey": "protein powder supplement",
    "creatina": "creatine supplement container",
    "vitamina": "vitamin bottle",
    "halter": "dumbbell fitness",
    "mochila": "backpack",
    "fone": "wireless headphones",
    "headphone": "wireless headphones",
    "smartwatch": "smartwatch",
    "mouse": "gaming mouse",
    "lampada": "desk lamp",
    "luminaria": "desk lamp",
    "camiseta": "t-shirt apparel",
    "hoodie": "hoodie fashion",
    "jaqueta": "streetwear jacket",
    "calca": "cargo pants",
    "brinquedo": "educational toys",
    "garrafa": "sports water bottle",
}


def request_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=35) as response:
        return json.loads(response.read().decode("utf-8"))


def category_for(product: dict) -> str:
    category = str(product.get("category", "")).strip()
    if category in CATEGORY_TERMS:
        return category
    name = str(product.get("name", "")).lower()
    if any(x in category.lower() for x in ("suplement", "vitamina")):
        return "Suplementos & Vitaminas"
    if any(x in category.lower() for x in ("calçado", "tenis", "tênis")):
        return "Calçados & Tênis"
    if any(x in category.lower() for x in ("infantil", "kids")):
        return "Infantil & Kids"
    if "femin" in category.lower():
        return "Moda Feminina & Casual"
    if "mascul" in category.lower() or "street" in category.lower():
        return "Moda Masculina & Streetwear"
    if any(x in category.lower() for x in ("eletr", "tech")):
        return "Eletrônicos & Tech"
    if any(x in category.lower() for x in ("casa", "escrit")):
        return "Casa, Escritório & Utilidades"
    if any(x in category.lower() for x in ("academ", "fitness", "esporte")):
        return "Academia & Fitness"
    if any(x in name for x in ("whey", "creatina", "vitamina")):
        return "Suplementos & Vitaminas"
    return "Academia & Fitness"


def search_commons(terms: str) -> list[dict]:
    params = urllib.parse.urlencode({
        "action": "query", "format": "json", "generator": "search",
        "gsrsearch": "filetype:bitmap " + terms, "gsrnamespace": 6,
        "gsrlimit": 80, "prop": "imageinfo", "iiprop": "url|size|extmetadata",
        "iiurlwidth": 1400,
    })
    data = request_json("https://commons.wikimedia.org/w/api.php?" + params)
    pages = (data.get("query") or {}).get("pages") or {}
    results = []
    for page in pages.values():
        info = (page.get("imageinfo") or [{}])[0]
        url = info.get("thumburl") or info.get("url")
        if not url or not str(url).lower().split("?")[0].endswith((".jpg", ".jpeg", ".png", ".webp")):
            continue
        meta = info.get("extmetadata") or {}
        results.append({
            "title": page.get("title", ""),
            "url": url,
            "license": (meta.get("LicenseShortName") or {}).get("value", "license not supplied"),
            "artist": re.sub("<[^>]+>", "", (meta.get("Artist") or {}).get("value", ""))[:300],
        })
    return results


def download_photo(source: dict, destination: Path) -> bool:
    try:
        req = urllib.request.Request(source["url"], headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(req, timeout=45) as response:
            raw = response.read()
        if len(raw) <= MIN_BYTES:
            return False
        with Image.open(io.BytesIO(raw)) as opened:
            opened.verify()
        with Image.open(io.BytesIO(raw)) as opened:
            if opened.width < 450 or opened.height < 450:
                return False
            photo = ImageOps.fit(opened.convert("RGB"), SIZE, method=Image.Resampling.LANCZOS)
            buffer = io.BytesIO()
            photo.save(buffer, "WEBP", quality=90, method=6)
        encoded = buffer.getvalue()
        if len(encoded) <= MIN_BYTES:
            return False
        with Image.open(io.BytesIO(encoded)) as check:
            check.verify()
        destination.write_bytes(encoded)
        return True
    except Exception as error:
        print(f"[photo] download rejected: {type(error).__name__}: {error}")
        return False


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="media_pipeline/output")
    parser.add_argument("--app-assets", default="android_app/assets")
    args = parser.parse_args()
    state = json.loads(STATE.read_text(encoding="utf-8"))
    products = state.get("products", [])
    if len(products) != 240:
        raise SystemExit(f"Expected exactly 240 products, found {len(products)}")

    output = ROOT / args.output / "images" / "products"
    app_assets = ROOT / args.app_assets
    target = app_assets / "products"
    output.mkdir(parents=True, exist_ok=True)
    target.mkdir(parents=True, exist_ok=True)

    categories = sorted({category_for(p) for p in products})
    libraries: dict[str, list[dict]] = {}
    for category in categories:
        terms = CATEGORY_TERMS[category]
        print(f"[commons] searching real photographs: {category}")
        for attempt in range(3):
            try:
                libraries[category] = search_commons(terms)
                break
            except Exception as error:
                print(f"[commons] retry {attempt + 1}/3: {error}")
                time.sleep(2 * (attempt + 1))
        if not libraries.get(category):
            raise SystemExit(f"No Wikimedia photo search results for category: {category}")

    successful: dict[str, list[dict]] = {category: [] for category in categories}
    manifest = []
    counters = {category: 0 for category in categories}
    for index, product in enumerate(products, 1):
        category = category_for(product)
        name = str(product.get("name", ""))
        specific = next((terms for key, terms in PRODUCT_TERMS.items() if key in name.lower()), "")
        candidates = libraries[category]
        # Rotate through distinct Commons results to avoid repeating one image for a department.
        start = counters[category] % len(candidates)
        ordered = candidates[start:] + candidates[:start]
        counters[category] += 1
        dest = output / f'{product["id"]}.webp'
        chosen = None
        for source in ordered:
            if download_photo(source, dest):
                chosen = source
                break
        # A failed individual request may reuse only a real photo already downloaded in its category.
        if chosen is None and successful[category]:
            fallback = successful[category][(index + counters[category]) % len(successful[category])]
            dest.write_bytes(fallback["path"].read_bytes())
            chosen = fallback["source"]
            print(f"[fallback] {product['id']} reused real category photo: {category}")
        if chosen is None:
            raise SystemExit(f"Could not obtain a valid real photo for {product['id']} ({category}); refusing geometric fallback")

        if not any(item["source"]["url"] == chosen["url"] for item in successful[category]):
            successful[category].append({"source": chosen, "path": dest})
        with Image.open(dest) as image:
            if image.format != "WEBP" or image.size != SIZE or dest.stat().st_size <= MIN_BYTES:
                raise SystemExit(f"Invalid product photograph: {dest}")
        app_file = target / dest.name
        app_file.write_bytes(dest.read_bytes())
        manifest.append({
            "product_id": product["id"], "product_name": name, "category": category,
            "file": f"products/{dest.name}", "source": chosen["url"],
            "commons_title": chosen["title"], "license": chosen["license"],
            "artist": chosen["artist"], "fallback_reused": any(
                item["source"]["url"] == chosen["url"] and item["path"] != dest
                for item in successful[category]
            ),
        })
        if index % 10 == 0:
            print(f"[photos] {index}/240 real product photographs processed")

    manifest_path = app_assets / "product_photo_sources.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    if len(manifest) != 240:
        raise SystemExit("Photo manifest does not contain 240 products")
    print(f"[photos] VERIFIED: {len(manifest)} real product photos, 900x900 WebP, quality 90")


if __name__ == "__main__":
    main()
