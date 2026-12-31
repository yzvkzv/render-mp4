import argparse,json,math,os
from pathlib import Path
from .audio import ambient,concat_wavs
from .render import render_scene,assemble
ROOT=Path(__file__).resolve().parents[1]

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--story-file",default=str(ROOT/"input/story.txt"))
    p.add_argument("--story")
    p.add_argument("--duration",type=int,default=60)
    p.add_argument("--language",default="Indonesian")
    p.add_argument("--output",default=str(ROOT/"output"))
    p.add_argument("--mode",choices=["offline","openai"],default=os.getenv("FILM_MODE","offline"))
    a=p.parse_args()
    cfg=json.loads((ROOT/"config/default.json").read_text())
    cfg["duration_seconds"]=max(60,min(180,a.duration))
    count=max(1,math.ceil(cfg["duration_seconds"]/8))
    out=Path(a.output); out.mkdir(parents=True,exist_ok=True)
    scenes_dir=out/"scenes"; scenes_dir.mkdir(exist_ok=True)
    brief=a.story if a.story else Path(a.story_file).read_text()
    if a.mode=="offline":
        from .offline import offline_screenplay,make_offline_assets,create_offline_voice
        script=offline_screenplay(brief,cfg["duration_seconds"],a.language,count)
        script=make_offline_assets(script,cfg,out)
        voice=out/"narration.wav"
        voice_path=create_offline_voice(scenes_dir,script["scenes"],voice,ROOT/"input"/"voice")
        if not voice_path: print("Indonesian eSpeak voice unavailable; continuing with ambient soundtrack only.",flush=True)
    else:
        from .api import Client
        from .story import screenplay
        from .assets import make_assets
        from .parallax import cutout
        client=Client(cfg["max_retries"])
        script=screenplay(client,cfg,brief,count,a.language)
        for s in script["scenes"]:
            s["duration_seconds"]=cfg["duration_seconds"]//count+(1 if s["number"]<=cfg["duration_seconds"]%count else 0)
        make_assets(client,script,cfg,out)
        voice=out/"narration.wav"
        concat_wavs([scenes_dir/f"scene_{s['number']:03d}.wav" for s in script["scenes"]],voice)
        voice_path=voice if voice.exists() else None
    (out/"screenplay.json").write_text(json.dumps(script,ensure_ascii=False,indent=2))
    bed=out/"ambience.wav"
    ambient(bed,cfg["duration_seconds"]+1)
    rendered=out/"rendered_scenes"; rendered.mkdir(exist_ok=True); clips=[]
    for s in script["scenes"]:
        n=s["number"]; img=scenes_dir/f"scene_{n:03d}.png"; clip=rendered/f"scene_{n:03d}.mp4"
        if clip.exists(): clip.unlink()
        layers=None
        if a.mode=="openai":
            from .parallax import cutout
            layers=cutout(img,scenes_dir,n)
        render_scene(s,img,layers,clip,cfg)
        clips.append(clip)
    assemble(clips,voice_path,bed,out/"film.mp4",target_duration=cfg["duration_seconds"])
    print("Film ready:",out/"film.mp4",flush=True)

if __name__=="__main__": main()
