# 2.5D Anime Film Studio

Automated short-film pipeline for vertical cinematic anime. The complete source bundle is stored in `2.5d-animation-film-studio.zip` (download and extract to work locally).

## Quick start
1. Add GitHub Actions secret `OPENAI_API_KEY`.
2. Open Actions → **Generate 2.5D Anime Film** → Run workflow.
3. Enter a story prompt, choose 60–180 seconds and Indonesian/English narration.
4. Download the `anime-film-mp4` artifact.

Defaults: anime 2.5D, 9:16 (1080×1920), 24 fps, 96 seconds. The engine generates a screenplay, scene keyframes, TTS narration, optional foreground cut-outs for parallax, an original synthesized ambient bed, and an MP4. Image and speech generation use paid OpenAI API endpoints.

See the source bundle's README for local setup, configuration, limitations, and architecture. This uses image-based 2.5D parallax and camera motion, not full character rigging or frame-by-frame animation.
