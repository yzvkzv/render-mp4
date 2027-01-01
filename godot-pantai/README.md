# Pantai Raka dan Sinta — Godot 1 Menit

Eksperimen visual only 60 detik, portrait 720x1280, 24 fps, tanpa VO/subtitle.
Raka dan Sinta berjalan bergandengan di tepi pantai, duduk di tikar, bermain
di buih ombak, lalu menatap matahari terbenam berdua.

Render per segmen (semua gerakan fungsi waktu absolut, sambungan mulus):

```bash
xvfb-run -a -s "-screen 0 1280x1400x24" Godot_v4.8-stable_linux.x86_64 \
  --path . --rendering-driver opengl3 --resolution 720x1280 \
  --write-movie seg1.avi --fixed-fps 24 -- --mulai=0 --akhir=10
```

Workflow GitHub Actions `godot-pantai.yml` merender 6 segmen 10 detik secara
paralel lalu menggabungkannya menjadi `pantai-raka-sinta-1menit.mp4`
(artifact `pantai-raka-sinta-final`). Batas waktu job render 8 menit;
kalau run melewati sekitar 10 menit tanpa selesai, batalkan run.

Yusup Supyana (YZVKZV) & Muse
