def make_assets(client,script,cfg,out):
    from pathlib import Path
    folder=Path(out)/"scenes"; folder.mkdir(parents=True,exist_ok=True)
    bible=script.get("character_bible","")
    for s in script["scenes"]:
        n=s["number"]; img=folder/f"scene_{n:03d}.png"; wav=folder/f"scene_{n:03d}.wav"
        prompt=f"One polished vertical anime film keyframe. {cfg['style']}. Character continuity: {bible}. Scene: {s['visual_description']}. Strong foreground, middle distance and background depth planes. Main character readable, away from bottom subtitle-safe area. No words, watermark, logo, captions or UI."
        if not img.exists(): print(f"Generating keyframe {n}",flush=True); client.image(cfg["image_model"],prompt,cfg["image_size"],cfg["image_quality"],img)
        if not wav.exists() and s.get("narration"): print(f"Generating narration {n}",flush=True); client.speech(cfg["speech_model"],cfg["speech_voice"],s["narration"],wav)
