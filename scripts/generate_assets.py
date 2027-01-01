#!/usr/bin/env python3
"""Fetch real Wikimedia Commons photographs for all BUCKTJRA catalog products."""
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
USER_AGENT = "BUCKTJRA-App/1.0 (https://github.com/JEFFERSON99151/BUCKTJRA-APP)"
MIN_BYTES = 15 * 1024
SIZE = (900, 900)

CATEGORY_TERMS = {
    "Academia & Fitness": ["fitness workout", "gym dumbbell", "sportswear", "water bottle"],
    "Suplementos & Vitaminas": ["protein powder", "vitamin supplement", "nutrition jar", "fitness shake"],
    "Calçados & Tênis": ["running shoes", "sneakers", "sport shoes", "footwear"],
    "Infantil & Kids": ["kids clothing", "children shoes", "school backpack", "wooden toy"],
    "Moda Masculina & Streetwear": ["mens jacket", "hoodie", "cargo pants", "t-shirt"],
    "Moda Feminina & Casual": ["womens fashion", "handbag", "sportswear women", "jacket"],
    "Eletrônicos & Tech": ["headphones", "smartwatch", "usb charger", "bluetooth speaker"],
    "Casa, Escritório & Utilidades": ["desk lamp", "thermos bottle", "office organizer", "coffee mug"],
}
GLOBAL_TERMS = ["product", "fashion", "sport", "electronics"]


def request_json(url: str) -> dict:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.loads(response.read().decode("utf-8"))


def category_for(product: dict) -> str:
    category = str(product.get("category", "")).strip()
    if category in CATEGORY_TERMS:
        return category
    lowered = category.lower()
    if any(word in lowered for word in ("suplement", "vitamina")):
        return "Suplementos & Vitaminas"
    if any(word in lowered for word in ("calçado", "tenis", "tênis")):
        return "Calçados & Tênis"
    if any(word in lowered for word in ("infantil", "kids")):
        return "Infantil & Kids"
    if "femin" in lowered:
        return "Moda Feminina & Casual"
    if any(word in lowered for word in ("mascul", "street")):
        return "Moda Masculina & Streetwear"
    if any(word in lowered for word in ("eletr", "tech")):
        return "Eletrônicos & Tech"
    if any(word in lowered for word in ("casa", "escrit")):
        return "Casa, Escritório & Utilidades"
    return "Academia & Fitness"


def search_commons(term: str) -> list[dict]:
    params = urllib.parse.urlencode({
        "action": "query",
        "generator": "search",
        "gsrnamespace": 6,
        "gsrsearch": f"filetype:bitmap {term}",
        "gsrlimit": 80,
        "prop": "imageinfo",
        "iiprop": "url",
        "iiurlwidth": 900,
        "format": "json",
    })
    data = request_json("https://commons.wikimedia.org/w/api.php?" + params)
    pages = (data.get("query") or {}).get("pages") or {}
    found = []
    for page in pages.values():
        info = (page.get("imageinfo") or [{}])[0]
        url = info.get("thumburl") or info.get("url")
        if not url:
            continue
        found.append({"title": page.get("title", ""), "url": url, "term": term})
    return found


def collect_searches(terms: list[str], label: str) -> list[dict]:
    results: list[dict] = []
    seen: set[str] = set()
    for term in terms:
        for attempt in range(2):
            try:
                found = search_commons(term)
                if not found:
                    print(f"[commons] no results for '{term}' ({label}); trying next term")
                for item in found:
                    if item["url"] not in seen:
                        seen.add(item["url"])
                        results.append(item)
                break
            except Exception as error:
                print(f"[commons] '{term}' attempt {attempt + 1}/2 failed: {error}")
                if attempt == 0:
                    time.sleep(2)
        if results:
            # Gather several different query result sets for better variety.
            continue
    return results


def download_photo(source: dict, destination: Path) -> bool:
    try:
        request = urllib.request.Request(source["url"], headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(request, timeout=40) as response:
            raw = response.read()
        if len(raw) <= MIN_BYTES:
            return False
        with Image.open(io.BytesIO(raw)) as image:
            image.verify()
        with Image.open(io.BytesIO(raw)) as image:
            if image.width < 450 or image.height < 450:
                return False
            converted = ImageOps.fit(
                image.convert("RGB"), SIZE, method=Image.Resampling.LANCZOS
            )
            output = io.BytesIO()
            converted.save(output, "WEBP", quality=90, method=6)
        payload = output.getvalue()
        if len(payload) <= MIN_BYTES:
            return False
        with Image.open(io.BytesIO(payload)) as check:
            check.verify()
        destination.write_bytes(payload)
        return True
    except Exception as error:
        print(f"[photo] rejected {source.get('url', '')}: {type(error).__name__}: {error}")
        return False


def valid_existing_photo(path: Path) -> bool:
    try:
        if not path.is_file() or path.stat().st_size <= MIN_BYTES:
            return False
        with Image.open(path) as image:
            return image.format == "WEBP" and image.size == SIZE
    except Exception:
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
    target = ROOT / args.app_assets / "products"
    output.mkdir(parents=True, exist_ok=True)
    target.mkdir(parents=True, exist_ok=True)

    categories = sorted({category_for(product) for product in products})
    category_libraries: dict[str, list[dict]] = {}
    global_candidates: list[dict] = []
    global_seen: set[str] = set()

    for category in categories:
        print(f"[commons] searching English terms for category: {category}")
        found = collect_searches(CATEGORY_TERMS[category], category)
        category_libraries[category] = found
        for item in found:
            if item["url"] not in global_seen:
                global_seen.add(item["url"])
                global_candidates.append(item)

    # Global fallback searches run whenever category searches collectively provide no photos.
    if not global_candidates:
        print("[commons] category searches were empty; trying global English fallback terms")
        global_candidates = collect_searches(GLOBAL_TERMS, "global fallback")

    # Include only known-valid existing WebP assets in the reusable pool.
    global_pool: list[dict] = []
    for path in sorted(target.glob("*.webp")):
        if valid_existing_photo(path):
            global_pool.append({"path": path, "source": {"url": "existing-verified-photo", "title": path.name}})

    successful_by_category: dict[str, list[dict]] = {category: [] for category in categories}
    manifest: list[dict] = []
    category_cursor = {category: 0 for category in categories}
    global_cursor = 0

    for index, product in enumerate(products, 1):
        category = category_for(product)
        product_id = str(product["id"])
        destination = output / f"{product_id}.webp"
        app_destination = target / destination.name
        candidates = category_libraries.get(category, [])
        chosen: dict | None = None

        # Try several distinct real Commons photographs before considering reuse.
        if candidates:
            start = category_cursor[category] % len(candidates)
            ordered = candidates[start:] + candidates[:start]
            category_cursor[category] += 1
            for source in ordered[:12]:
                if download_photo(source, destination):
                    chosen = source
                    successful_by_category[category].append(
                        {"path": destination, "source": source}
                    )
                    global_pool.append({"path": destination, "source": source})
                    break

        # Category failure reuses a previously downloaded real photo from that category.
        reused = False
        if chosen is None and successful_by_category[category]:
            item = successful_by_category[category][
                category_cursor[category] % len(successful_by_category[category])
            ]
            destination.write_bytes(item["path"].read_bytes())
            chosen = item["source"]
            reused = True

        # If this category never yielded a photo, use a real photo from the global pool.
        if chosen is None and global_pool:
            item = global_pool[global_cursor % len(global_pool)]
            global_cursor += 1
            destination.write_bytes(item["path"].read_bytes())
            chosen = item["source"]
            reused = True
            print(f"[fallback] {product_id}: reused verified global photograph")

        # Last resort: download from the global Commons search results, never draw an image.
        if chosen is None and global_candidates:
            for offset in range(len(global_candidates)):
                source = global_candidates[(global_cursor + offset) % len(global_candidates)]
                if download_photo(source, destination):
                    chosen = source
                    global_cursor += offset + 1
                    global_pool.append({"path": destination, "source": source})
                    reused = False
                    break

        if chosen is None:
            raise RuntimeError(
                f"No real Commons photograph could be obtained for {product_id}. "
                "All category/global searches and downloads failed; no synthetic fallback was created."
            )

        if not valid_existing_photo(destination):
            raise RuntimeError(f"Invalid real product photograph generated: {destination}")
        app_destination.write_bytes(destination.read_bytes())

        manifest.append({
            "product_id": product_id,
            "product_name": str(product.get("name", "")),
            "category": category,
            "file": f"products/{destination.name}",
            "source": chosen["url"],
            "commons_title": chosen.get("title", ""),
            "search_term": chosen.get("term", ""),
            "fallback_reused": reused,
        })
        if index % 10 == 0:
            print(f"[photos] {index}/240 real photographs processed")

    manifest_path = ROOT / args.app_assets / "product_photo_sources.json"
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    if len(manifest) != 240:
        raise RuntimeError(f"Expected 240 photo manifest entries, found {len(manifest)}")
    print("[photos] VERIFIED: 240 real 900x900 WebP product images, quality 90")


if __name__ == "__main__":
    main()
