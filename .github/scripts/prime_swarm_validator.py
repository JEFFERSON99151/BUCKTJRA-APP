#!/usr/bin/env python3
from pathlib import Path
import json, sys
root=Path(__file__).resolve().parents[2]
required=["android_app/lib/seller_ecosystem/data/seller_repository.dart","android_app/lib/navigation_core/navigation_profile.dart","android_app/lib/innovation_lab/decision_engines.dart","termux_node/termux_bridge.py"]
errors=[f"missing or empty: {p}" for p in required if not (root/p).is_file() or (root/p).stat().st_size==0]
state=root/"store_config/live_store_state.json"
if state.exists():
 try:
  if not isinstance(json.loads(state.read_text(encoding="utf-8")),dict): errors.append("live store state is not an object")
 except (OSError,json.JSONDecodeError) as exc: errors.append(str(exc))
if errors:
 print("PRIME VALIDATION FAILED"); print("\n".join(errors)); sys.exit(1)
print("PRIME VALIDATION PASSED")
