import subprocess
from pathlib import Path
def run(cmd): subprocess.run(cmd,check=True)
def render_scene(scene,image,layers,target,cfg):
    w,h,fps=cfg["width"],cfg["height"],cfg["fps"]; dur=int(scene["duration_seconds"]); frames=dur*fps
    if layers:
        bg,fg=layers
        filt=(f"[0:v]scale={w}:{h}:force_original_aspect_ratio=increase,crop={w}:{h},zoompan=z='min(zoom+0.00032,1.055)':d={frames}:s={w}x{h}:fps={fps},setsar=1[bg];"
              f"[1:v]scale={w}:{h}:force_original_aspect_ratio=decrease,pad={w}:{h}:(ow-iw)/2:(oh-ih)/2:color=black@0,format=rgba,zoompan=z='min(zoom+0.00058,1.09)':d={frames}:s={w}x{h}:fps={fps},setsar=1[fg];[bg][fg]overlay=shortest=1,format=yuv420p[v]")
        cmd=["ffmpeg","-y","-loop","1","-i",str(bg),"-loop","1","-i",str(fg),"-filter_complex",filt,"-map","[v]","-t",str(dur),"-r",str(fps),"-an","-c:v","libx264","-preset","veryfast","-crf","20",str(target)]
    else:
        motion=scene.get("camera_motion","slow_push_in"); x="iw/2-(iw/zoom/2)"; y="ih/2-(ih/zoom/2)"
        if motion=="pan_left": x="iw/2-(iw/zoom/2)+on*0.22"
        elif motion=="pan_right": x="iw/2-(iw/zoom/2)-on*0.22"
        elif motion=="tilt_up": y="ih/2-(ih/zoom/2)+on*0.18"
        z="min(zoom+0.00042,1.065)" if motion=="drift_forward" else "min(zoom+0.00030,1.045)"
        # Gentle camera travel preserves full-body framing while adding cinematic movement.
        vf=f"scale={w}:{h}:force_original_aspect_ratio=increase,crop={w}:{h},zoompan=z='{z}':x='{x}':y='{y}':d={frames}:s={w}x{h}:fps={fps},eq=saturation=1.08:contrast=1.035:brightness=0.008,setsar=1,format=yuv420p"
        cmd=["ffmpeg","-y","-loop","1","-i",str(image),"-vf",vf,"-t",str(dur),"-r",str(fps),"-an","-c:v","libx264","-preset","veryfast","-crf","20",str(target)]
    run(cmd)
def assemble(scenes,narration,bed,out,target_duration=None):
    listing=out.parent/"video_concat.txt"; listing.write_text("".join(f"file '{p.resolve()}'\n" for p in scenes))
    silent=out.parent/"film_silent.mp4"
    run(["ffmpeg","-y","-f","concat","-safe","0","-i",str(listing),"-c","copy",str(silent)])
    inputs=["-i",str(silent)]
    if narration and narration.exists(): inputs += ["-i",str(narration)]
    inputs += ["-i",str(bed)]
    if narration and narration.exists(): filt="[2:a]volume=0.18[bed];[1:a]volume=1[voice];[voice][bed]amix=inputs=2:duration=longest:dropout_transition=2[a]"
    else: filt="[1:a]volume=0.22[a]"
    cmd=["ffmpeg","-y",*inputs,"-filter_complex",filt,"-map","0:v","-map","[a]"]
    if target_duration is not None: cmd += ["-t",str(target_duration)]
    cmd += ["-c:v","copy","-c:a","aac","-b:a","160k","-shortest","-movflags","+faststart",str(out)]
    run(cmd)
