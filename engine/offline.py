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
    # Draw at the full 9:16 master canvas first; resize only after composition.
    # This prevents fixed-coordinate artwork from being clipped at render resolution.
    W, H = 720, 1280
    im=_gradient((W,H),(112,190,224),(245,211,160))
    d=ImageDraw.Draw(im,"RGBA")
    # Sun, soft clouds and layered green foothills.
    d.ellipse((520,105,635,220),fill=(255,232,166,220))
    for cx,cy,scale in [(130,205,1),(390,275,.72),(610,345,.55)]:
        d.ellipse((cx-75*scale,cy-22*scale,cx+75*scale,cy+25*scale),fill=(255,255,255,105))
        d.ellipse((cx-40*scale,cy-38*scale,cx+45*scale,cy+25*scale),fill=(255,255,255,100))
    d.polygon([(0,610),(0,490),(100,390),(210,500),(330,340),(470,500),(590,385),(720,510),(720,690)],fill=(72,126,105,255))
    d.polygon([(0,690),(100,550),(225,625),(370,480),(510,625),(650,520),(720,590),(720,760)],fill=(48,105,83,255))
    for x in range(0,W,34):
        y=565+int(18*math.sin(x*.04))
        d.ellipse((x-24,y-45,x+24,y+20),fill=(39,104,75,150))
    # River, visible banks and stones.
    d.polygon([(0,730),(720,680),(720,1280),(0,1280)],fill=(69,151,166,255))
    d.polygon([(0,690),(210,710),(350,790),(300,900),(0,865)],fill=(95,126,76,255))
    d.polygon([(720,670),(560,730),(490,820),(570,920),(720,900)],fill=(102,133,78,255))
    for j in range(34):
        x=(j*83+idx*29)%W; y=770+(j*47)%470
        d.line((x,y,x+35+(j%4)*10,y-2),fill=(193,232,219,135),width=3)
    for x,y,r in [(115,835,28),(225,890,18),(445,825,24),(625,940,30),(330,1040,20)]:
        d.ellipse((x-r,y-r*.45,x+r,y+r*.45),fill=(125,139,126,255),outline=(70,91,82,255),width=3)
    # Tree framing the scene.
    d.rectangle((52,390,90,760),fill=(86,64,43,255))
    for cx,cy,r in [(55,405,88),(115,445,76),(35,495,66),(120,535,62)]:
        d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=(43,111,70,245))
    # Story beats change the staging so each keyframe communicates a new action.
    beat=(idx-1)%8
    if beat==0: # wide establishing shot; Raka is small in the landscape
        x,ground=430,800; scale=.78
    elif beat in (1,2,3):
        x,ground=365,790; scale=1.0
    elif beat in (4,5):
        x,ground=335,790; scale=1.08
    else:
        x,ground=390,790; scale=.94
    # Raka's full silhouette: head, torso, legs and sandals all stay inside frame.
    def pt(a,b): return (int(x+a*scale),int(ground+b*scale))
    skin=(206,151,111,255); dark=(35,35,35,255)
    # legs and feet
    d.line((*pt(-12,100),*pt(-28,205)),fill=(42,48,57,255),width=int(27*scale))
    d.line((*pt(17,100),*pt(35,205)),fill=(42,48,57,255),width=int(27*scale))
    d.ellipse((*pt(-56,190),*pt(-10,215)),fill=(52,44,38,255))
    d.ellipse((*pt(12,190),*pt(60,215)),fill=(52,44,38,255))
    d.rounded_rectangle((*pt(-48,-15),*pt(48,125)),radius=int(25*scale),fill=(35,78,118,255))
    d.rectangle((*pt(-14,-45),*pt(16,-5)),fill=skin)
    d.ellipse((*pt(-42,-112),*pt(43,-32)),fill=skin)
    d.pieslice((*pt(-48,-125),*pt(47,-40)),180,360,fill=(32,35,32,255))
    d.ellipse((*pt(-23,-77),*pt(-15,-69)),fill=dark); d.ellipse((*pt(15,-77),*pt(23,-69)),fill=dark)
    smile=(beat in (3,6,7))
    d.arc((*pt(-15,-74),*pt(16,-47)),8,172,fill=(110,55,45,255),width=4 if smile else 2)
    d.line((*pt(-31,5),*pt(-8,88)),fill=(79,126,158,190),width=max(2,int(3*scale)))
    d.line((*pt(30,12),*pt(12,95)),fill=(18,55,91,170),width=max(2,int(3*scale)))
    # Fishing rod and line; actions evolve from preparing to casting and landing a fish.
    if beat==1: # baiting hook
        d.line((*pt(28,5),*pt(105,-35)),fill=(83,55,34,255),width=8)
        d.ellipse((*pt(90,-44),*pt(108,-26)),fill=(204,137,72,255))
    elif beat==2: # casting
        d.line((*pt(28,5),*pt(100,-150)),fill=(83,55,34,255),width=8)
        d.line((*pt(100,-150),*pt(300,-205)),fill=(48,48,42,255),width=4)
        d.line((*pt(300,-205),*pt(330,105)),fill=(245,239,215,220),width=2)
    elif beat in (4,5): # pulling a fish
        d.line((*pt(28,5),*pt(100,-150)),fill=(83,55,34,255),width=8)
        d.line((*pt(100,-150),*pt(260,-245)),fill=(48,48,42,255),width=5)
        d.line((*pt(260,-245),*pt(310,90)),fill=(245,239,215,220),width=2)
    else:
        d.line((*pt(28,5),*pt(95,-150)),fill=(83,55,34,255),width=8)
        d.line((*pt(95,-150),*pt(265,-210)),fill=(48,48,42,255),width=4)
        d.line((*pt(265,-210),*pt(305,100)),fill=(245,239,215,220),width=2)
    # Bucket and fish accumulation, fully inside the image.
    bx,by=(545,865) if beat!=7 else (510,850)
    d.polygon([(bx,by),(bx+105,by),(bx+92,by+118),(bx+13,by+118)],fill=(105,105,105,255),outline=(45,55,58,255))
    d.arc((bx,by-12,bx+105,by+18),180,360,fill=(220,220,210,255),width=6)
    fish_count=[0,0,0,1,1,2,4,5][beat]
    for k in range(fish_count):
        fx=bx+12+(k%3)*29; fy=by+8-(k//3)*23
        d.ellipse((fx,fy,fx+29,fy+14),fill=(210,169,104,255))
        d.polygon((fx+26,fy+7,fx+41,fy-2,fx+41,fy+16),fill=(190,145,83,255))
        d.ellipse((fx+6,fy+4,fx+9,fy+7),fill=(25,25,25,255))
    if beat in (4,5,6):
        sx,sy=515,900
        d.arc((sx-55,sy-48,sx+55,sy+42),190,350,fill=(230,255,245,245),width=7)
        d.ellipse((sx-22,sy-10,sx+22,sy+10),fill=(205,164,101,255))
        for ox,oy in [(0,-35),(-35,-5),(35,-15)]:
            d.line((sx+ox,sy+oy,sx+ox-8,sy+oy-18),fill=(230,255,255,230),width=4)
    # Foreground grass frames the bottom without covering Raka's feet or bucket.
    for j in range(42):
        gx=(j*47)%W; gy=1080+(j*29)%170
        d.line((gx,gy,gx-8+(j%17),gy-30-(j%23)),fill=(47,99,62,220),width=3)
    # Painterly atmosphere: distant haze and varied water reflections.
    haze=Image.new("RGBA",(W,H),(0,0,0,0)); hd=ImageDraw.Draw(haze,"RGBA")
    hd.rectangle((0,500,W,760),fill=(220,232,196,24))
    for j in range(95):
        xx=(j*71+idx*37)%W; yy=735+(j*53)%500; ww=10+(j%7)*7
        hd.line((xx,yy,xx+ww,yy-1),fill=(220,248,238,35+(j%4)*10),width=1+(j%3))
    im=Image.alpha_composite(im.convert("RGBA"),haze)
    vignette=Image.new("L",(W,H),0); vd=ImageDraw.Draw(vignette)
    vd.ellipse((-130,-120,W+130,H+160),fill=185)
    vignette=vignette.filter(ImageFilter.GaussianBlur(105))
    shade=Image.new("RGBA",(W,H),(24,36,35,0)); shade.putalpha(Image.eval(vignette,lambda v: 70-int(v*0.28)))
    im=Image.alpha_composite(im,shade).convert("RGB")
    im=im.filter(ImageFilter.GaussianBlur(0.35))
    if (w,h)!=(W,H): im=im.resize((w,h),Image.Resampling.LANCZOS)
    im.save(path)

def make_offline_assets(script, cfg, out):
    folder=Path(out)/"scenes"; folder.mkdir(parents=True,exist_ok=True)
    for s in script["scenes"]:
        n=s["number"]; img=folder/f"scene_{n:03d}.png"
        _draw_scene(img,n,len(script["scenes"]),cfg["width"]//2,cfg["height"]//2)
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
    listing.write_text("".join("file '" + str(p.resolve()) + "'\n" for p in files))
    subprocess.run(["ffmpeg","-y","-f","concat","-safe","0","-i",str(listing),"-ar","24000","-ac","1",str(output)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.STDOUT)
    return output
