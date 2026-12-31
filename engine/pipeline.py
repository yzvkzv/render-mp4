import argparse,json,math
from pathlib import Path
from .api import Client
from .story import screenplay
from .assets import make_assets
from .parallax import cutout
from .audio import ambient,concat_wavs
from .render import render_scene,assemble
ROOT=Path(__file__).resolve().parents[1]
def main():
    p=argparse.ArgumentParser(); p.add_argument("--story-file",default=str(ROOT/"input/story.txt")); p.add_argument("--story"); p.add_argument("--duration",type=int,default=96); p.add_argument("--language",default="Indonesian"); p.add_argument("--output",default=str(ROOT/"output")); a=p.parse_args()
    cfg=json.loads((ROOT/"config/default.json").read_text()); cfg["duration_seconds"]=max(60,min(180,a.duration))
    count=max(8,math.ceil(cfg["duration_seconds"]/cfg["scene_seconds"])); out=Path(a.output); out.mkdir(parents=True,exist_ok=True); scenes=out/"scenes"; scenes.mkdir(exist_ok=True)
    brief=a.story if a.story else Path(a.story_file).read_text()
    client=Client(cfg["max_retries"]); sp=out/"screenplay.json"
    script=json.loads(sp.read_text()) if sp.exists() else screenplay(client,cfg,brief,count,a.language)
    sp.write_text(json.dumps(script,ensure_ascii=False,indent=2))
    make_assets(client,script,cfg,out)
    voice=out/"narration.wav"
    if not voice.exists(): concat_wavs([scenes/f"scene_{s['number']:03d}.wav" for s in script["scenes"]],voice)
    bed=out/"ambience.wav"
    if not bed.exists(): ambient(bed,sum(s["duration_seconds"] for s in script["scenes"])+2)
    rendered=out/"rendered_scenes"; rendered.mkdir(exist_ok=True); clips=[]
    for s in script["scenes"]:
        n=s["number"]; img=scenes/f"scene_{n:03d}.png"; clip=rendered/f"scene_{n:03d}.mp4"
        if not clip.exists(): render_scene(s,img,cutout(img,scenes,n),clip,cfg)
        clips.append(clip)
    assemble(clips,voice if voice.exists() else None,bed,out/"film.mp4")
    print("Film ready:",out/"film.mp4",flush=True)
if __name__=="__main__": main()
