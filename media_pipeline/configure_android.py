#!/usr/bin/env python3
"""Apply minimal, explicit Android settings to Flutter's generated scaffold."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1] / "android_app" / "android"
manifest = root / "app" / "src" / "main" / "AndroidManifest.xml"
gradle = root / "app" / "build.gradle.kts"
if not manifest.is_file() or not gradle.is_file():
    raise SystemExit("Flutter Android scaffold is incomplete; expected manifest and build.gradle.kts")

text = manifest.read_text(encoding="utf-8")
if "android.permission.INTERNET" not in text:
    text = text.replace(
        "<application",
        '    <uses-permission android:name="android.permission.INTERNET" />\n\n    <application',
        1,
    )
manifest.write_text(text, encoding="utf-8")

build = gradle.read_text(encoding="utf-8")
if "multiDexEnabled" not in build:
    build, count = re.subn(
        r"(defaultConfig\\s*\\{)",
        r"\\1\\n        multiDexEnabled = true",
        build,
        count=1,
    )
    if count != 1:
        raise SystemExit("Could not locate defaultConfig block in app/build.gradle.kts")
gradle.write_text(build, encoding="utf-8")
print("Android scaffold configured: INTERNET permission and multidex.")
