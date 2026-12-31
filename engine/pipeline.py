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
    p=argparse.ArgumentParser(); p.add_argument("--story-file",default=str(ROOT/"input/story.txt")); p.add_argument("--story"); p.add_argument("--duration",type=int,default=60); p.add_argument("--language",default="Indonesian"); p.add_argument("--output",default=str(ROOT/"output")); a=p.parse_args()
    cfg=json.loads((ROOT/"config/default.json").read_text()); cfg["duration_seconds"]=max(60,min(180,a.duration))
    count=max(1,math.ceil(cfg["duration_seconds"]/cfg["scene_seconds"]))
    base,extra=divmod(cfg["duration_seconds"],count)
    scene_durations=[base+(1 if i<extra else 0) for i in range(count)]
    out=Path(a.output); out.mkdir(parents=True,exist_ok=True); scenes=out/"scenes"; scenes.mkdir(exist_ok=True)
    brief=a.story if a.story else Path(a.story_file).read_text()
    client=Client(cfg["max_retries"]); sp=out/"screenplay.json"
    # Always regenerate the screenplay so a previous run cannot leak into a new film.
    script=screenplay(client,cfg,brief,count,a.language)
    for scene,duration in zip(script["scenes"],scene_durations):
        scene["duration_seconds"]=duration
    sp.write_text(json.dumps(script,ensure_ascii=False,indent=2))
    make_assets(client,script,cfg,out)
    voice=out/"narration.wav"
    concat_wavs([scenes/f"scene_{s['number']:03d}.wav" for s in script["scenes"]],voice)
    bed=out/"ambience.wav"
    ambient(bed,cfg["duration_seconds"]+1)
    rendered=out/"rendered_scenes"; rendered.mkdir(exist_ok=True); clips=[]
    for s in script["scenes"]:
        n=s["number"]; img=scenes/f"scene_{n:03d}.png"; clip=rendered/f"scene_{n:03d}.mp4"
        if clip.exists(): clip.unlink()
        render_scene(s,img,cutout(img,scenes,n),clip,cfg)
        clips.append(clip)
    assemble(clips,voice if voice.exists() else None,bed,out/"film.mp4",target_duration=cfg["duration_seconds"])
    print("Film ready:",out/"film.mp4",flush=True)
if __name__=="__main__": main()
