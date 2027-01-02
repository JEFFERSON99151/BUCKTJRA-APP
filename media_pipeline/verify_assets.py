#!/usr/bin/env python3
"""Validate generated BUCKTJRA product photos, source manifest and UI sounds."""
from __future__ import annotations

import json
import sys
import traceback
import wave
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PRODUCTS = ROOT / "android_app/assets/products"
MANIFEST = ROOT / "android_app/assets/product_photo_sources.json"
SOUNDS = ROOT / "android_app/assets/sounds"
EXPECTED_SOUNDS = (
    "tap.wav", "menu.wav", "cart_add.wav", "cart_add_chime.wav",
    "success.wav", "alert.wav", "checkout_success.wav",
    "color_whoosh.wav", "ui_tap.wav",
)
MIN_BYTES = 15 * 1024


def fail(path: Path, reason: str) -> None:
    print(f"[ASSET VERIFY] FAIL: {path}: {reason}", file=sys.stderr, flush=True)
    raise RuntimeError(f"{path}: {reason}")


def main() -> int:
    print(f"[ASSET VERIFY] Product directory: {PRODUCTS}", flush=True)
    if not PRODUCTS.is_dir():
        fail(PRODUCTS, "directory does not exist")
    photos = sorted(PRODUCTS.glob("*.webp"))
    if len(photos) != 240:
        fail(PRODUCTS, f"expected exactly 240 .webp files, found {len(photos)}")

    for path in photos:
        try:
            size = path.stat().st_size
            if size <= MIN_BYTES:
                fail(path, f"file size {size} bytes is not greater than {MIN_BYTES}")
            with Image.open(path) as image:
                if image.format != "WEBP":
                    fail(path, f"expected WEBP format, found {image.format}")
                if image.size != (900, 900):
                    fail(path, f"expected 900x900 dimensions, found {image.size}")
                image.verify()
        except Exception as exc:
            if isinstance(exc, RuntimeError):
                raise
            fail(path, f"cannot decode/verify image: {type(exc).__name__}: {exc}")
    print("[ASSET VERIFY] PASS: 240 real product WebP images, 900x900, >15 KB", flush=True)

    print(f"[ASSET VERIFY] Manifest: {MANIFEST}", flush=True)
    if not MANIFEST.is_file():
        fail(MANIFEST, "manifest file is missing")
    try:
        manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    except Exception as exc:
        fail(MANIFEST, f"invalid JSON: {type(exc).__name__}: {exc}")
    if not isinstance(manifest, list) or len(manifest) != 240:
        fail(MANIFEST, f"expected a JSON list with 240 entries; found {len(manifest) if isinstance(manifest, list) else type(manifest).__name__}")
    for index, item in enumerate(manifest):
        if not isinstance(item, dict):
            fail(MANIFEST, f"entry {index} is not an object")
        for key in ("product_id", "source", "commons_title", "file"):
            if not item.get(key):
                fail(MANIFEST, f"entry {index} missing required field {key!r}")
        if not str(item["source"]).startswith("https://"):
            fail(MANIFEST, f"entry {index} source is not HTTPS: {item['source']!r}")
        expected = f"products/{Path(str(item['file'])).name}"
        if item["file"] != expected:
            fail(MANIFEST, f"entry {index} file must be a products/<filename>.webp path, got {item['file']!r}")
        if not (PRODUCTS / Path(str(item["file"])).name).is_file():
            fail(MANIFEST, f"entry {index} references missing image: {PRODUCTS / Path(str(item['file'])).name}")
    print("[ASSET VERIFY] PASS: manifest contains 240 valid Wikimedia source records", flush=True)

    print(f"[ASSET VERIFY] Sound directory: {SOUNDS}", flush=True)
    if not SOUNDS.is_dir():
        fail(SOUNDS, "directory does not exist")
    for filename in EXPECTED_SOUNDS:
        path = SOUNDS / filename
        if not path.is_file():
            fail(path, "required WAV file is missing")
        if path.stat().st_size <= 44:
            fail(path, f"WAV file is empty or truncated ({path.stat().st_size} bytes)")
        try:
            with wave.open(str(path), "rb") as audio:
                if audio.getnchannels() != 1:
                    fail(path, f"expected mono audio, found {audio.getnchannels()} channels")
                if audio.getsampwidth() != 2 or audio.getframerate() != 44100:
                    fail(path, f"expected 16-bit PCM at 44100 Hz; got sample width {audio.getsampwidth()} and rate {audio.getframerate()}")
                if audio.getnframes() <= 0:
                    fail(path, "WAV contains no audio frames")
        except Exception as exc:
            if isinstance(exc, RuntimeError):
                raise
            fail(path, f"invalid WAV: {type(exc).__name__}: {exc}")
    print("[ASSET VERIFY] PASS: all 9 required WAV files are valid", flush=True)
    print("[ASSET VERIFY] SUCCESS: all product assets are ready for Flutter.", flush=True)
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except SystemExit:
        raise
    except Exception as exc:
        print(f"[ASSET VERIFY] FATAL: {type(exc).__name__}: {exc}", file=sys.stderr, flush=True)
        traceback.print_exc()
        raise SystemExit(1)
