#!/usr/bin/env python3
"""Build 240 square WebP product assets locally, without external network dependencies."""
from __future__ import annotations
import argparse, json, math, random, time
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
STATE = ROOT / "store_config" / "live_store_state.json"
DEPT_ACCENTS = [(110,80,180),(42,118,145),(183,128,58),(95,142,104),(116,95,160),(174,92,133),(55,135,170),(145,116,80)]
def load_font(size):
    try: return ImageFont.truetype("DejaVuSans-Bold.ttf", size)
    except OSError: return ImageFont.load_default()
def studio_render(product, index, path, size=1200):
    rng=random.Random(product["id"])
    ci=int(product["id"].split("-")[0][1:])-1
    accent=DEPT_ACCENTS[ci]
    yy,xx=np.mgrid[0:size,0:size].astype(np.float32)
    radial=np.clip(1-np.sqrt(((xx-size*.5)/(size*.8))**2+((yy-size*.38)/(size*.75))**2),0,1)
    arr=np.zeros((size,size,3),dtype=np.uint8)
    for ch,base in enumerate((5,7,14)): arr[...,ch]=np.clip(base+radial*(accent[ch]*.35),0,255)
    image=Image.fromarray(arr,"RGB").convert("RGBA")
    light=Image.new("RGBA",(size,size),(0,0,0,0)); ld=ImageDraw.Draw(light)
    ld.ellipse((size*.15,size*.08,size*.85,size*.88),fill=(*accent,38))
    image=Image.alpha_composite(image,light.filter(ImageFilter.GaussianBlur(75)))
    draw=ImageDraw.Draw(image,"RGBA")
    draw.ellipse((size*.22,size*.70,size*.78,size*.83),fill=(0,0,0,150))
    draw.rounded_rectangle((size*.22,size*.18,size*.78,size*.72),radius=70,fill=(25,29,39,255),outline=(*accent,230),width=7)
    # Category-specific silhouette accents keep fallback visually distinct.
    if ci in (0,1):
        draw.ellipse((size*.34,size*.28,size*.66,size*.60),outline=(225,230,240,170),width=12)
        draw.line((size*.5,size*.30,size*.5,size*.58),fill=(*accent,240),width=12)
    elif ci==2:
        draw.polygon([(size*.27,size*.55),(size*.39,size*.35),(size*.56,size*.45),(size*.73,size*.55),(size*.75,size*.64),(size*.28,size*.64)],fill=(205,210,220,255),outline=(*accent,255))
    elif ci==3:
        draw.ellipse((size*.36,size*.29,size*.64,size*.58),fill=(235,190,145,255))
        draw.arc((size*.33,size*.23,size*.67,size*.58),180,360,fill=(*accent,255),width=24)
    elif ci in (4,5):
        draw.polygon([(size*.34,size*.30),(size*.66,size*.30),(size*.72,size*.68),(size*.28,size*.68)],fill=(70,75,88,255),outline=(*accent,255))
    elif ci==6:
        draw.rounded_rectangle((size*.35,size*.27,size*.65,size*.61),radius=35,fill=(35,40,52,255),outline=(220,225,235,255),width=8)
        draw.ellipse((size*.43,size*.35,size*.57,size*.49),outline=(*accent,255),width=9)
    else:
        draw.ellipse((size*.33,size*.28,size*.67,size*.62),fill=(210,215,220,255),outline=(*accent,255),width=9)
    draw.rounded_rectangle((size*.07,size*.07,size*.93,size*.93),radius=38,outline=(*accent,85),width=3)
    label=product["name"][:34].upper()
    draw.text((size*.09,size*.86),label,font=load_font(27),fill=(255,255,255,235))
    draw.text((size*.09,size*.91),"BUCKTJRA  •  STUDIO SERIES",font=load_font(17),fill=(205,205,220,210))
    image.convert("RGB").save(path,"WEBP",quality=95,method=6)
def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--output",default="media_pipeline/output")
    parser.add_argument("--app-assets",default="android_app/assets")
    args=parser.parse_args()
    state=json.loads(STATE.read_text(encoding="utf-8"))
    products=state.get("products",[])
    if len(products)!=240: raise SystemExit(f"Expected 240 products, found {len(products)}")
    output=ROOT/args.output/"images"/"products"; output.mkdir(parents=True,exist_ok=True)
    hero=ROOT/args.app_assets/"images"/"bucktjra_hero_4k.webp"
    hero.parent.mkdir(parents=True,exist_ok=True)
    if not hero.exists():
        yy,xx=np.mgrid[0:2160,0:3840].astype(np.float32)
        glow=np.clip(1-np.sqrt(((xx-2700)/2400)**2+((yy-900)/1700)**2),0,1)
        pixels=np.zeros((2160,3840,3),dtype=np.uint8)
        pixels[...,0]=5+(glow*20).astype(np.uint8); pixels[...,1]=7+(glow*18).astype(np.uint8); pixels[...,2]=15+(glow*34).astype(np.uint8)
        hero_image=Image.fromarray(pixels,"RGB"); hero_draw=ImageDraw.Draw(hero_image)
        hero_draw.text((400,760),"BUCKTJRA",font=load_font(250),fill=(247,245,252))
        hero_draw.text((420,1080),"TECNOLOGIA • ESTILO • INOVAÇÃO",font=load_font(66),fill=(198,184,224))
        hero_image.save(hero,"WEBP",quality=95,method=6)
    app=ROOT/args.app_assets/"products"; app.mkdir(parents=True,exist_ok=True)
    for i,p in enumerate(products,1):
        filename=f'{p["id"]}.webp'; dest=output/filename
        if not dest.exists() or dest.stat().st_size<12000:
            studio_render(p,i,dest)
        # Verify dimensions and re-encode any cached legacy file to required format.
        with Image.open(dest) as img:
            if img.size!=(1200,1200) or img.format!="WEBP":
                img.convert("RGB").resize((1200,1200),Image.Resampling.LANCZOS).save(dest,"WEBP",quality=95,method=6)
        target=app/filename
        if not target.exists() or target.stat().st_mtime<dest.stat().st_mtime:
            target.write_bytes(dest.read_bytes())
        if i%20==0: print(f"[assets] {i}/240")
    print(f"[assets] verified {len(products)} WebP files at 1200x1200 quality=95")
if __name__=="__main__": main()
