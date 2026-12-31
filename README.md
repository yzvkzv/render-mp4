# 2.5D Anime Film Studio

A GitHub Actions pipeline for short vertical anime-style films, with a **default offline mode that requires no API key**.

## Run without an API key (recommended)

1. Open **Actions → Generate 2.5D Anime Film (No API Key)**.
2. Select **Run workflow**.
3. Keep **Mode = offline**.
4. Enter a story or leave it blank to use `input/story.txt`.
5. Select the runtime (60–180 seconds) and language.
6. Wait for the workflow to finish, then download `anime-film-mp4` from the run's Artifacts section.

Offline mode uses original procedural anime-style illustrations drawn locally with Pillow, FFmpeg camera movement and composition, a locally synthesized ambient soundtrack, and eSpeak NG narration when an Indonesian voice is available. It does not contact OpenAI or require secrets.

## Optional OpenAI mode

Choose **Mode = openai** only if you have an OpenAI API key and API billing enabled. Add `OPENAI_API_KEY` under repository **Settings → Secrets and variables → Actions**. This mode uses OpenAI for screenplay, image, and speech generation.

## Technical scope

- 9:16 vertical, 1080×1920 output, 24 fps.
- 60–180 second runtime.
- Offline visual output is a sequence of original illustrated keyframes with animated camera moves and compositing. It is not frame-by-frame character animation or AI-generated video.
- Offline speech depends on the availability of an Indonesian eSpeak NG voice on the runner; if unavailable, the film still renders with ambient audio.
- The MP4 is stored as a GitHub Actions artifact for 14 days; it is not published publicly.

## Structure

- `.github/workflows/generate-film.yml`: offline-first production workflow
- `engine/offline.py`: API-free story, illustration and local narration
- `engine/pipeline.py`: production orchestration
- `engine/render.py`: FFmpeg camera motion and MP4 assembly
- `engine/audio.py`: ambient audio and narration assembly
- `input/story.txt`: starter story
- `config/default.json`: render profile
