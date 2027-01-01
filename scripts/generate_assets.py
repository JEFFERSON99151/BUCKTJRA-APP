#!/usr/bin/env python3
from __future__ import annotations
import argparse, hashlib, io, json, time, urllib.parse, urllib.request
from pathlib import Path
from PIL import Image, ImageOps

ROOT=Path(__file__).resolve().parents[1]
STATE=ROOT/"store_config/live_store_state.json"
UA="BUCKTJRA-BuildBot/1.0 (https://github.com/JEFFERSON99151/BUCKTJRA-APP; contact@bucktjra.app)"
MIN_BYTES=15*1024
SIZE=(900,900)
CATEGORY_TERMS={
 "Academia & Fitness":"fitness",
 "Suplementos & Vitaminas":"supplement",
 "Calçados & Tênis":"sneakers",
 "Infantil & Kids":"toys",
 "Moda Masculina & Streetwear":"jacket",
 "Moda Feminina & Casual":"handbag",
 "Eletrônicos & Tech":"headphones",
 "Casa, Escritório & Utilidades":"lamp",
}
GLOBAL_TERMS=["sport","clothing","electronics","shoes"]

def category_for(p):
 c=str(p.get("category","")).strip()
 if c in CATEGORY_TERMS: return c
 s=c.lower()
 rules=[
  (("suplement","vitamina"),"Suplementos & Vitaminas"),
  (("calçado","tenis","tênis","shoe"),"Calçados & Tênis"),
  (("infantil","kids","child"),"Infantil & Kids"),
  (("femin","woman"),"Moda Feminina & Casual"),
  (("mascul","street","men"),"Moda Masculina & Streetwear"),
  (("eletr","tech"),"Eletrônicos & Tech"),
  (("casa","escrit","home"),"Casa, Escritório & Utilidades")]
 for words,result in rules:
  if any(w in s for w in words): return result
 return "Academia & Fitness"

def search_commons(term):
 params=urllib.parse.urlencode({"action":"query","generator":"search","gsrnamespace":6,
  "gsrsearch":f"filetype:bitmap {term}","gsrlimit":50,"prop":"imageinfo",
  "iiprop":"url","iiurlwidth":900,"format":"json"})
 req=urllib.request.Request("https://commons.wikimedia.org/w/api.php?"+params,headers={"User-Agent":UA})
 with urllib.request.urlopen(req,timeout=40) as r: data=json.loads(r.read().decode())
 found=[]; seen=set()
 for page in (data.get("query") or {}).get("pages",{}).values():
  info=(page.get("imageinfo") or [{}])[0]; url=info.get("thumburl") or info.get("url")
  if url and url not in seen:
   seen.add(url); found.append({"title":page.get("title",""),"url":url,"term":term})
 return found

def download(source):
 try:
  req=urllib.request.Request(source["url"],headers={"User-Agent":UA})
  with urllib.request.urlopen(req,timeout=45) as r: raw=r.read()
  if len(raw)<=MIN_BYTES: return None
  with Image.open(io.BytesIO(raw)) as im:
   im.verify()
  with Image.open(io.BytesIO(raw)) as im:
   if im.width<450 or im.height<450: return None
  return raw
 except Exception as e:
  print(f"[photo] rejected {source.get('url','')}: {e}"); return None

def write_photo(raw,path,variant=0):
 with Image.open(io.BytesIO(raw)) as im:
  im=im.convert("RGB")
  if variant:
   w,h=im.size; scale=.965+(variant%5)*.006
   cw,ch=int(w*scale),int(h*scale)
   left=int((w-cw)*((variant*37)%101)/100) if w>cw else 0
   top=int((h-ch)*((variant*61)%101)/100) if h>ch else 0
   im=im.crop((left,top,left+cw,top+ch))
  im=ImageOps.fit(im,SIZE,method=Image.Resampling.LANCZOS)
  buf=io.BytesIO(); im.save(buf,"WEBP",quality=92,method=6)
 payload=buf.getvalue()
 if len(payload)<=MIN_BYTES: raise RuntimeError(f"WebP too small: {len(payload)} bytes")
 path.write_bytes(payload)
 with Image.open(path) as check:
  if check.format!="WEBP" or check.size!=SIZE: raise RuntimeError(f"Invalid image: {path}")

def main():
 successful_by_category={cat:[] for cat in CATEGORY_TERMS}
 global_pool=[]
 ap=argparse.ArgumentParser()
 ap.add_argument("--output",default="media_pipeline/output")
 ap.add_argument("--app-assets",default="android_app/assets")
 args=ap.parse_args()
 products=json.loads(STATE.read_text(encoding="utf-8")).get("products",[])
 if len(products)!=240: raise RuntimeError(f"Expected 240 products, found {len(products)}")
 output=ROOT/args.output/"images/products"; target=ROOT/args.app_assets/"products"
 output.mkdir(parents=True,exist_ok=True); target.mkdir(parents=True,exist_ok=True)

 category_candidates={}
 for i,(cat,term) in enumerate(CATEGORY_TERMS.items()):
  print(f"[commons] {cat}: single search '{term}', gsrlimit=50")
  try: category_candidates[cat]=search_commons(term)
  except Exception as e:
   print(f"[commons] primary search failed for {cat}: {e}"); category_candidates[cat]=[]
  if i<len(CATEGORY_TERMS)-1: time.sleep(.6)

 needs_fallback=any(len({x["url"] for x in category_candidates[c]})<30 for c in CATEGORY_TERMS)
 fallback=[]
 if needs_fallback:
  for i,term in enumerate(GLOBAL_TERMS):
   print(f"[commons] broad fallback '{term}'")
   try: fallback.extend(search_commons(term))
   except Exception as e: print(f"[commons] fallback failed '{term}': {e}")
   if i<len(GLOBAL_TERMS)-1: time.sleep(.6)

 unique={}
 for items in category_candidates.values():
  for x in items: unique.setdefault(x["url"],x)
 for x in fallback: unique.setdefault(x["url"],x)
 downloaded={}
 for source in unique.values():
  raw=download(source)
  if raw is not None:
   digest=hashlib.sha256(raw).hexdigest()
   downloaded.setdefault(digest,(raw,source))
   global_pool.append((raw,source))
  time.sleep(.15)
 # Remove duplicate byte-identical files from the global pool.
 global_pool=list({hashlib.sha256(raw).hexdigest():(raw,src) for raw,src in global_pool}.values())
 if not global_pool: raise RuntimeError("No valid real Wikimedia photos could be downloaded; refusing synthetic fallback.")

 for cat,candidates in category_candidates.items():
  by_url={x["url"]:x for x in candidates}; pool=[]; seen=set()
  for raw,src in global_pool:
   if src["url"] in by_url:
    digest=hashlib.sha256(raw).hexdigest()
    if digest not in seen: seen.add(digest); pool.append((raw,src))
  if len(pool)<30:
   for raw,src in global_pool:
    digest=hashlib.sha256(raw).hexdigest()
    if digest not in seen: seen.add(digest); pool.append((raw,src))
    if len(pool)>=30: break
  successful_by_category[cat]=pool or global_pool
  print(f"[commons] {cat}: {len(successful_by_category[cat])} real unique sources available")

 cursors={cat:0 for cat in CATEGORY_TERMS}; manifest=[]
 for i,p in enumerate(products,1):
  cat=category_for(p); pool=successful_by_category[cat]
  pos=cursors[cat]; raw,src=pool[pos%len(pool)]
  dest=output/f"{p['id']}.webp"; appdest=target/dest.name
  write_photo(raw,dest,pos//len(pool)); appdest.write_bytes(dest.read_bytes())
  cursors[cat]+=1
  manifest.append({"product_id":str(p["id"]),"product_name":str(p.get("name","")),
   "category":cat,"file":f"products/{dest.name}","source":src["url"],
   "commons_title":src.get("title",""),"search_term":src.get("term",""),
   "fallback_reused":pos>=len(pool)})
  if i%10==0: print(f"[photos] {i}/240")
 (ROOT/args.app_assets/"product_photo_sources.json").write_text(
  json.dumps(manifest,ensure_ascii=False,indent=2),encoding="utf-8")
 if len(manifest)!=240: raise RuntimeError(f"Manifest entries: {len(manifest)}")
 for path in target.glob("*.webp"):
  if path.stat().st_size<=MIN_BYTES: raise RuntimeError(f"Image too small: {path}")
  with Image.open(path) as im:
   if im.format!="WEBP" or im.size!=SIZE: raise RuntimeError(f"Invalid image: {path}")
 print("[photos] VERIFIED: 240 WebP files, 900x900, >15 KB, manifest valid")

if __name__=="__main__": main()
