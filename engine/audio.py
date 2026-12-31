import math, wave, subprocess
import numpy as np
from pathlib import Path
def ambient(path,duration,rate=24000):
    t=np.arange(int(duration*rate),dtype=np.float32)/rate
    x=.22*np.sin(2*math.pi*110*t)+.12*np.sin(2*math.pi*164.81*t+.3*np.sin(2*math.pi*.07*t))+.08*np.sin(2*math.pi*220*t)
    env=np.minimum(1,t/4)*np.minimum(1,(duration-t)/5); pcm=(np.clip(x*env*.18,-1,1)*32767).astype("int16")
    with wave.open(str(path),"wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate); w.writeframes(pcm.tobytes())
def concat_wavs(files,target):
    files=[p for p in files if p.exists() and p.stat().st_size>44]
    if not files: return
    listing=target.parent/"audio_concat.txt"; listing.write_text("".join(f"file '{p.resolve()}'\n" for p in files))
    subprocess.run(["ffmpeg","-y","-f","concat","-safe","0","-i",str(listing),"-ar","24000","-ac","1",str(target)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.STDOUT)
