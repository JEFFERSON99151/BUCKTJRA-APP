#!/usr/bin/env python3
"""Compatibility entry point for the BUCKTJRA V5 media pipeline."""
from pathlib import Path
import runpy
import sys

pipeline = Path(__file__).resolve().parents[1] / "media_pipeline" / "generate_assets.py"
sys.argv[0] = str(pipeline)
runpy.run_path(str(pipeline), run_name="__main__")
