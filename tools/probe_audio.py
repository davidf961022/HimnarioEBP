"""Suma la duración real de todos los mp3 (usa ffmpeg de imageio-ffmpeg)."""
import os, re, subprocess, sys, json
import imageio_ffmpeg
ff = imageio_ffmpeg.get_ffmpeg_exe()
d = sys.argv[1]; out = {}
for f in sorted(os.listdir(d)):
    if not f.lower().endswith(".mp3"): continue
    r = subprocess.run([ff, "-hide_banner", "-i", os.path.join(d, f)], capture_output=True, text=True, encoding="utf-8", errors="replace")
    m = re.search(r"Duration: (\d+):(\d+):([\d.]+).*?bitrate: (\d+)", r.stderr, re.S)
    if m:
        out[f] = {"dur": int(m[1]) * 3600 + int(m[2]) * 60 + float(m[3]), "kbps": int(m[4])}
json.dump(out, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False, indent=0)
tot = sum(v["dur"] for v in out.values())
print(len(out), "archivos;", round(tot / 3600, 1), "horas; kbps promedio", round(sum(v["kbps"] for v in out.values()) / len(out)))
for k in (32, 40, 48, 64): print(k, "kbps ->", round(tot * k / 8 / 1024), "MB")
