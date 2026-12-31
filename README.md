# 2.5D Anime Film Studio

Automated GitHub Actions pipeline for creating short vertical anime films.

## Default production profile
- Anime cinematic 2.5D
- 9:16 vertical, 1080×1920, 24 fps
- 96-second default (configurable from 60 to 180 seconds)
- Story planning → scene keyframes → Indonesian/English narration → optional subject cut-outs for parallax → original ambient bed → MP4

## Setup
1. Open repository **Settings → Secrets and variables → Actions**.
2. Add repository secret `OPENAI_API_KEY`. Image and speech generation are paid API operations.
3. Open **Actions → Generate 2.5D Anime Film → Run workflow**.
4. Enter a story prompt or leave it blank to use `input/story.txt`.
5. Select runtime and narration language.
6. Download `anime-film-mp4` from the workflow run's Artifacts section.

## Local run
Requires Python 3.11+, FFmpeg and an OpenAI API key.

```bash
pip install -r requirements.txt
export OPENAI_API_KEY="your-key"
python -m engine.pipeline --story-file input/story.txt --duration 96 --language Indonesian
```

Optional stronger parallax cut-outs: `pip install 'rembg[cpu]'`. Without it, the renderer applies animated camera moves to each keyframe.

## Structure
- `.github/workflows/generate-film.yml`: manual film production workflow
- `config/default.json`: models, style, dimensions, timing
- `input/story.txt`: starter story and character bible
- `engine/story.py`: screenplay and scene plan
- `engine/assets.py`: AI image and speech generation
- `engine/parallax.py`: optional foreground/background separation
- `engine/render.py`: FFmpeg 2.5D camera/parallax render and final assembly
- `engine/audio.py`: original generated ambient bed and narration assembly

## Technical scope
This is image-based 2.5D motion: layered foreground/background when the optional cut-out model works, plus camera push/pan and compositing. It is not full character rigging, frame-by-frame animation, or generated motion video. Character consistency is guided by a persistent character bible, but image models may still vary details. The GitHub-hosted runner is CPU-based and rendering may take time.

The workflow stores the final MP4 as a private-to-the-run GitHub Actions artifact for 14 days; it does not publish the film publicly.
