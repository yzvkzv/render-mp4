SYSTEM="""You are a professional anime short-film screenwriter. Return valid JSON only. Maintain visual continuity and coherent story structure. Each scene needs a concise Indonesian narration line and a detailed filmable image prompt. No text in images."""
def screenplay(client,cfg,brief,count,language):
    prompt=f"""Create exactly {count} scenes for a short {language} anime film with total runtime {cfg['duration_seconds']} seconds. Style: {cfg['style']}. Story and character bible:\n{brief}\nReturn JSON: title, logline, character_bible, scenes[]. Each scene: number, title, duration_seconds (the pipeline will set exact durations), narration (15-35 words), visual_description (detailed English image prompt), camera_motion (slow_push_in, pan_left, pan_right, tilt_up, drift_forward), mood. Make each scene a distinct chronological moment, with consistent characters and locations. Avoid markdown."""
    d=client.json_story(cfg["story_model"],SYSTEM,prompt)
    if len(d.get("scenes",[]))!=count: raise ValueError("Screenplay scene count mismatch")
    for i,s in enumerate(d["scenes"],1):
        s["number"]=i; s["duration_seconds"]=int(s.get("duration_seconds") or cfg["scene_seconds"])
    return d
