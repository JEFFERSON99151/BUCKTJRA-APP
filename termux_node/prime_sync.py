#!/usr/bin/env python3
import argparse,json,os,sqlite3
from datetime import datetime,timezone
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
DATA=Path(os.environ.get("BUCKTJRA_NODE_DATA",str(Path.home()/".bucktjra"))); DATA.mkdir(parents=True,exist_ok=True)
DB=DATA/"prime_node.sqlite3"
def gps(v):
 lat,lon=v.get("latitude"),v.get("longitude")
 if not isinstance(lat,(int,float)) or not isinstance(lon,(int,float)) or not -90<=lat<=90 or not -180<=lon<=180: raise ValueError("Valid numeric GPS coordinates required")
 with sqlite3.connect(DB) as db:
  db.execute("CREATE TABLE IF NOT EXISTS gps_events(id INTEGER PRIMARY KEY,payload TEXT,created_at TEXT)")
  db.execute("INSERT INTO gps_events(payload,created_at) VALUES(?,?)",(json.dumps(v),datetime.now(timezone.utc).isoformat()))
def backup(src,dst):
 v=json.loads(Path(src).read_text(encoding="utf-8")); out=Path(dst).expanduser(); out.parent.mkdir(parents=True,exist_ok=True); tmp=out.with_suffix(out.suffix+".tmp"); tmp.write_text(json.dumps(v,ensure_ascii=False,indent=2)+"\n",encoding="utf-8"); tmp.replace(out)
def main():
 p=argparse.ArgumentParser(); s=p.add_subparsers(dest="cmd",required=True)
 g=s.add_parser("gps-log"); g.add_argument("payload")
 b=s.add_parser("catalog-backup"); b.add_argument("--source",default=str(ROOT/"store_config/live_store_state.json")); b.add_argument("--output",default=str(DATA/"catalog-backup.json"))
 e=s.add_parser("gps-export"); e.add_argument("--output",default=str(DATA/"gps-events.json"))
 a=p.parse_args()
 if a.cmd=="gps-log": gps(json.loads(a.payload)); print("GPS event saved")
 elif a.cmd=="catalog-backup": backup(a.source,a.output); print("Catalog backup saved")
 else:
  with sqlite3.connect(DB) as db: rows=db.execute("SELECT payload,created_at FROM gps_events ORDER BY id").fetchall()
  Path(a.output).expanduser().write_text(json.dumps([{"event":json.loads(x),"created_at":t} for x,t in rows],indent=2)+"\n",encoding="utf-8"); print(f"Exported {len(rows)} events")
if __name__=="__main__": main()
