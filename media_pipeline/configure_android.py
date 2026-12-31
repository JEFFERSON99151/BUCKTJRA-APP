#!/usr/bin/env python3
"""Apply explicit Android memory and networking settings to Flutter scaffold."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1] / "android_app" / "android"
manifest = root / "app" / "src" / "main" / "AndroidManifest.xml"
gradle = root / "app" / "build.gradle.kts"
if not manifest.is_file() or not gradle.is_file():
    raise SystemExit("Flutter Android scaffold is incomplete; expected manifest and build.gradle.kts")

xml = manifest.read_text(encoding="utf-8")
xml, label_count = re.subn(r'android:label="[^"]*"', 'android:label="BUCKTJRA APP"', xml, count=1)
if label_count != 1:
    raise SystemExit("Could not set the official BUCKTJRA APP label in AndroidManifest.xml")
for permission in (
    "android.permission.INTERNET",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.REQUEST_INSTALL_PACKAGES",
    "com.termux.permission.RUN_COMMAND",
):
    if permission not in xml:
        xml = xml.replace(
            "<application",
            f'    <uses-permission android:name="{permission}" />\n\n    <application',
            1,
        )
xml = re.sub(
    r'(<application\b[^>]*?)\s+android:largeHeap="[^"]*"',
    r'\1',
    xml,
    count=1,
)
xml = re.sub(
    r"<application\b",
    '<application android:largeHeap="true"',
    xml,
    count=1,
)
manifest.write_text(xml, encoding="utf-8")

build = gradle.read_text(encoding="utf-8")
if "multiDexEnabled" not in build:
    build, count = re.subn(
        r"(defaultConfig\s*\{)",
        r"\1\n        multiDexEnabled = true",
        build,
        count=1,
    )
    if count != 1:
        raise SystemExit("Could not locate defaultConfig block in app/build.gradle.kts")
gradle.write_text(build, encoding="utf-8")
print("Android scaffold configured: network, location, package install, Termux command, largeHeap and multidex.")
