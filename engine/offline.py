import json, math, subprocess, wave
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

def _lerp(a,b,t): return tuple(int(a[i]*(1-t)+b[i]*t) for i in range(3))
def _gradient(size, top, bottom):
    w,h=size; im=Image.new("RGB",size); px=im.load()
    for y in range(h):
        c=_lerp(top,bottom,y/max(1,h-1))
        for x in range(w): px[x,y]=c
    return im

def _draw_scene(path, idx, total, w=720, h=1280):
    # Original procedural anime-style illustration; no external model or asset.
    im=_gradient((w,h),(112,190,224),(245,211,160))
    d=ImageDraw.Draw(im,"RGBA")
    # warm sun and atmospheric clouds
    d.ellipse((500,100,625,225),fill=(255,232,166,210))
    for cx,cy,scale in [(140,190,1),(400,270,.7),(610,350,.55)]:
        d.ellipse((cx-75*scale,cy-22*scale,cx+75*scale,cy+25*scale),fill=(255,255,255,105))
        d.ellipse((cx-40*scale,cy-38*scale,cx+45*scale,cy+25*scale),fill=(255,255,255,100))
    # layered foothills
    d.polygon([(0,610),(0,490),(100,390),(210,500),(330,340),(470,500),(590,385),(720,510),(720,690)],fill=(72,126,105,255))
    d.polygon([(0,690),(100,550),(225,625),(370,480),(510,625),(650,520),(720,590),(720,760)],fill=(48,105,83,255))
    # distant tree texture
    for x in range(0,w,34):
        y=565+int(18*math.sin(x*.04))
        d.ellipse((x-24,y-45,x+24,y+20),fill=(39,104,75,150))
    # river and banks
    d.polygon([(0,730),(720,680),(720,1280),(0,1280)],fill=(69,151,166,255))
    d.polygon([(0,690),(210,710),(350,790),(300,900),(0,865)],fill=(95,126,76,255))
    d.polygon([(720,670),(560,730),(490,820),(570,920),(720,900)],fill=(102,133,78,255))
    # water glints
    for j in range(34):
        x=(j*83+idx*29)%w; y=770+(j*47)%470
        d.line((x,y,x+35+(j%4)*10,y-2),fill=(193,232,219,115),width=3)
    # tree at left
    d.rectangle((52,390,90,760),fill=(86,64,43,255))
    for cx,cy,r in [(55,405,88),(115,445,76),(35,495,66),(120,535,62)]:
        d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=(43,111,70,245))
    # Raka position, consistent silhouette, activity varies by scene
    x=365; ground=790
    # legs
    d.line((x-12,ground+100,x-28,ground+205),fill=(42,48,57,255),width=27)
    d.line((x+17,ground+100,x+35,ground+205),fill=(42,48,57,255),width=27)
    d.ellipse((x-56,ground+190,x-10,ground+215),fill=(52,44,38,255))
    d.ellipse((x+12,ground+190,x+60,ground+215),fill=(52,44,38,255))
    # torso and neck/head
    d.rounded_rectangle((x-48,ground-15,x+48,ground+125),radius=25,fill=(35,78,118,255))
    d.rectangle((x-14,ground-45,x+16,ground-5),fill=(190,132,94,255))
    d.ellipse((x-42,ground-112,x+43,ground-32),fill=(206,151,111,255))
    d.pieslice((x-48,ground-125,x+47,ground-40),180,360,fill=(32, thirty if False else 35, 32,255))
    # face details
    d.ellipse((x-23,ground-77,x-15,ground-69),fill=(35,35,35,255))
    d.ellipse((x+15,ground-77,x+23,ground-69),fill=(35,35,35,255))
    d.arc((x-12,ground-72,x+13,ground-49),10,160,fill=(110,55,45,255),width=3)
    # fishing rod and line, action changes as fish caught
    rod_end=(x+215,ground-250 if idx<3 else ground-170)
    d.line((x+30,ground-10,x+95,ground-150),fill=(83,55,34,255),width=8)
    d.line((x+95,ground-150,rod_end[0],rod_end[1]),fill=(48,48,42,255),width=4)
    d.line((rod_end[0],rod_end[1],rod_end[0]+40,900),fill=(245,239,215,210),width=2)
    # bucket on shore; fish count visibly grows
    bx,by=540,840
    d.polygon([(bx,by),(bx+95,by),(bx+82,by+105),(bx+12,by+105)],fill=(105,105,105,255),outline=(45,55,58,255))
    d.arc((bx,by-12,bx+95,by+18),180,360,fill=(220,220,210,255),width=6)
    for k in range(max(1,min(5,idx-1))):
        fx=bx+16+(k%3)*25; fy=by+5-(k//3)*22
        d.ellipse((fx,fy,fx+28,fy+13),fill=(210,169,104,255))
        d.polygon([(fx+25,fy+6),(fx+39,fy-3),(fx+39,fy+15)],fill=(190,145,83,255))
        d.ellipse((fx+5,fy+3,fx+8,fy+6),fill=(25,25,25,255))
    # splash / fish action in later scenes
    if idx in (2,3,4,5):
        sx=rod_end[0]+35; sy=890
        d.arc((sx-45,sy-35,sx+45,sy+35),190,350,fill=(230,255,245,240),width=6)
        d.ellipse((sx-20,sy-8,sx+20,sy+8),fill=(205,164,101,255))
    # foreground grasses
    for j in range(50):
        gx=(j*47)%w; gy=900+(j*29)%370
        d.line((gx,gy,gx-8+(j%17),gy-30-(j%23)),fill=(47,99,62,220),width=3)
    # subtle film grain and vignette
    im=im.filter(ImageFilter.GaussianBlur(0.25))
    im.save(path)

def make_offline_assets(script, cfg, out):
    folder=Path(out)/"scenes"; folder.mkdir(parents=True,exist_ok=True)
    for s in script["scenes"]:
        n=s["number"]; img=folder/f"scene_{n:03d}.png"
        if not img.exists(): _draw_scene(img,n,len(script["scenes"]),cfg["width"]//2,cfg["height"]//2)
        s["narration"] = s.get("narration","")
    return script

def offline_screenplay(brief, duration, language, count):
    moments=[
      ("Pagi di Kaki Bukit","Raka tiba di tepi sungai yang jernih saat matahari pagi menyinari perbukitan."),
      ("Menyiapkan Pancing","Ia memasang umpan dengan teliti, lalu memilih tempat yang tenang di tepi sungai."),
      ("Pelampung Bergerak","Tak lama kemudian pelampung bergoyang. Raka menarik pancing dengan penuh semangat."),
      ("Tangkapan Pertama","Seekor ikan besar muncul dari air. Raka tersenyum bangga melihat hasil tangkapannya."),
      ("Rezeki Mengalir","Ia kembali melempar kail. Satu demi satu ikan menyambar umpan di sungai."),
      ("Ikan Bertambah","Ember Raka mulai penuh. Air sungai berkilau dan suasana terasa semakin meriah."),
      ("Hasil Melimpah","Raka mengangkat ember berisi banyak ikan, puas dengan pengalaman memancing hari itu."),
      ("Pulang Bahagia","Dengan hati gembira, Raka menikmati pemandangan bukit sebelum pulang membawa hasil tangkapan.")
    ]
    scenes=[]
    for i in range(count):
        title,narr= moments[min(i,7)]
        scenes.append({"number":i+1,"title":title,"duration_seconds":duration//count+(1 if i<duration%count else 0),
          "narration":narr,"visual_description":title,"camera_motion":["slow_push_in","pan_left","pan_right","drift_forward"][i%4],"mood":"hangat"})
    return {"title":"Raka dan Sungai Penuh Ikan","logline":"Petualangan memancing Raka di sungai kaki bukit.","character_bible":"Raka, pemuda Indonesia berambut hitam pendek, kemeja biru tua, celana gelap dan sandal; konsisten di semua adegan.","scenes":scenes}

def create_offline_voice(scenes_dir, scenes, output, custom_voice_dir=None):
    # Optional manually generated dialogue from Text-2-Speech can override each scene.
    # Accepted files: input/voice/scene_001.wav or scene_001.mp3 (one mixed clip per scene).
    files=[]
    custom_voice_dir=Path(custom_voice_dir) if custom_voice_dir else None
    for s in scenes:
        number=s["number"]
        target=Path(scenes_dir)/f"scene_{number:03d}.wav"
        custom=None
        if custom_voice_dir:
            for ext in (".wav",".mp3",".m4a",".ogg"):
                candidate=custom_voice_dir/f"scene_{number:03d}{ext}"
                if candidate.exists() and candidate.stat().st_size>0:
                    custom=candidate
                    break
        if custom:
            subprocess.run(["ffmpeg","-y","-i",str(custom),"-ar","24000","-ac","1",str(target)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.STDOUT)
            files.append(target)
            continue
        if target.exists(): files.append(target); continue
        try:
            subprocess.run(["espeak-ng","-v","id","-s","145","-w",str(target),s["narration"]],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
            files.append(target)
        except (FileNotFoundError,subprocess.CalledProcessError):
            return None
    if not files: return None
    listing=Path(output).parent/"voice_concat.txt"
    listing.write_text("".join(f"file '{p.resolve()}'\\n" for p in files))
    subprocess.run(["ffmpeg","-y","-f","concat","-safe","0","-i",str(listing),"-ar","24000","-ac","1",str(output)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.STDOUT)
    return output
