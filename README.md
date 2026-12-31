# Render MP4

Project khusus render MP4 via GitHub Actions.
Credit: Yusup Supyana (YZVKZV) & Muse

## Render 2D Animation Fast (utama)

Workflow: `.github/workflows/render-2d.yml`

- Langsung render: tab **Actions → Render 2D Animation Fast → Run workflow** (default `animasi-oyen.html`, 10 detik, 24 fps), atau otomatis saat `animasi-oyen.html` / `scripts/render-2d.mjs` / workflow-nya berubah di `main`.
- Cepat karena memakai Chrome + ffmpeg bawaan runner GitHub lewat CDP langsung (`scripts/render-2d.mjs`): tanpa Playwright, tanpa `npm install`, tanpa `apt-get`. Frame JPEG dirender 4 tab paralel, lalu di-encode libx264 `veryfast`.
- Syarat file HTML: punya `window.seekTo(detik)` deterministik (contoh: `animasi-oyen.html`, canvas 720x1280).
- Hasil: artifact **animasi-2d-mp4** (14 hari). Upload Google Drive otomatis bila secret `RCLONE_CONFIG` sudah diset di Settings → Secrets and variables → Actions; tanpa secret, langkah Drive dilewati dan workflow tetap hijau. Jangan kirim secret lewat chat.

## Workflow lama

`.github/workflows/render.yml` — Render Video & Upload to Google Drive (matrix per shot).
