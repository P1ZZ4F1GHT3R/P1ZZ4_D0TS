#!/usr/bin/env python3
#===============================================================================
# Wallpaper Color Indexer
# ~/.config/scripts/theme/wallpaper-color-index.py
# Description: Builds the wallpaper color metadata cache used by the
#              Quickshell WallpaperPicker (sorting + color filtering).
# Usage: wallpaper-color-index.py <wallpaper_dir> <cache.json>
# Dependencies: imagemagick (magick), python3 (stdlib only)
#===============================================================================

import colorsys
import json
import os
import shutil
import subprocess
import sys

WALL_DIR, CACHE_PATH = sys.argv[1], sys.argv[2]
EXTS = {".png", ".jpg", ".jpeg", ".webp"}
BUCKETS = ["red", "orange", "yellow", "green", "cyan", "blue", "purple", "pink"]
THUMB = 48

MAGICK = shutil.which("magick") or shutil.which("convert")


def hue_bucket(h):
    if h >= 345.0 or h < 18.0: return "red"
    if h < 42.0: return "orange"
    if h < 72.0: return "yellow"
    if h < 155.0: return "green"
    if h < 195.0: return "cyan"
    if h < 252.0: return "blue"
    if h < 295.0: return "purple"
    return "pink"


def load_pixels(path):
    # ImageMagick renders the image and emits raw 8-bit RGBA at exactly
    # THUMB x THUMB, so the pixel loop below never has to decode the file
    # itself.
    raw = subprocess.run(
        [MAGICK, path, "-resize", f"{THUMB}x{THUMB}!", "-depth", "8", "RGBA:-"],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True,
    ).stdout
    count = len(raw) // 4
    pixels = []
    for i in range(count):
        b = raw[i * 4:(i + 1) * 4]
        pixels.append((b[0], b[1], b[2]))
    return pixels


def analyze(path):
    try:
        pixels = load_pixels(path)
    except Exception:
        pixels = []
    n = len(pixels)
    if n == 0:
        return {"hue": -1.0, "sat": 0.0, "val": 0.5, "bucket": "mono",
                "buckets": ["mono"], "hex": "#808080"}
    bins = [0.0] * 36
    brgb = [[0.0, 0.0, 0.0] for _ in range(36)]
    bw = {b: 0.0 for b in BUCKETS}
    cw = 0.0; tl = 0.0; ts = 0.0
    for r, g, b in pixels:
        rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
        h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
        tl += 0.2126 * rf + 0.7152 * gf + 0.0722 * bf
        ts += s
        if s >= 0.14 and v >= 0.08:
            w = (s ** 1.35) * (0.25 + 0.75 * min(1.0, v * 1.4))
            hd = h * 360.0
            bi = int(hd // 10.0) % 36
            bins[bi] += w
            brgb[bi][0] += r * w; brgb[bi][1] += g * w; brgb[bi][2] += b * w
            cw += w
            bw[hue_bucket(hd)] += w
    al = tl / n; asat = ts / n
    if cw < 1e-6 or (cw / n) < 0.035 or asat < 0.11:
        gv = int(round(al * 255))
        return {"hue": -1.0, "sat": round(asat, 4), "val": round(al, 4),
                "bucket": "mono", "buckets": ["mono"],
                "hex": f"#{gv:02x}{gv:02x}{gv:02x}"}
    sm = [0.25 * bins[(i - 1) % 36] + 0.5 * bins[i] + 0.25 * bins[(i + 1) % 36]
          for i in range(36)]
    pk = max(range(36), key=lambda i: sm[i])
    sw = sr = sg = sb = 0.0
    for off in (-2, -1, 0, 1, 2):
        idx = (pk + off) % 36
        w = bins[idx]; sw += w
        sr += brgb[idx][0]; sg += brgb[idx][1]; sb += brgb[idx][2]
    if sw > 0:
        ar, ag, ab = sr / sw / 255.0, sg / sw / 255.0, sb / sw / 255.0
        dh, _, _ = colorsys.rgb_to_hsv(ar, ag, ab)
        hue = round(dh * 360.0, 2)
        hx = f"#{int(round(ar*255)):02x}{int(round(ag*255)):02x}{int(round(ab*255)):02x}"
    else:
        hue = pk * 10.0 + 5.0; hx = "#808080"
    pb = hue_bucket(hue)
    bs = [pb] + [b for b in BUCKETS if b != pb and cw > 0 and (bw[b] / cw) >= 0.24]
    return {"hue": hue, "sat": round(asat, 4), "val": round(al, 4),
            "bucket": pb, "buckets": bs, "hex": hx}


def main():
    if MAGICK is None:
        sys.stderr.write("wallpaper-color-index: imagemagick (magick) not found\n")
        return 1
    cache = {}
    try:
        with open(CACHE_PATH, "r") as f:
            cache = json.load(f)
    except Exception:
        cache = {}
    out = {}; changed = False
    if os.path.isdir(WALL_DIR):
        for name in sorted(os.listdir(WALL_DIR)):
            ext = os.path.splitext(name)[1].lower()
            if ext not in EXTS:
                continue
            p = os.path.join(WALL_DIR, name)
            if not os.path.isfile(p):
                continue
            try:
                st = os.stat(p)
                prev = cache.get(p)
                if prev and prev.get("mtime") == st.st_mtime and prev.get("size") == st.st_size:
                    out[p] = prev
                else:
                    info = analyze(p)
                    info["mtime"] = st.st_mtime; info["size"] = st.st_size
                    out[p] = info; changed = True
            except Exception:
                pass
    if changed or set(out.keys()) != set(cache.keys()):
        try:
            os.makedirs(os.path.dirname(CACHE_PATH), exist_ok=True)
            with open(CACHE_PATH, "w") as f:
                json.dump(out, f)
        except Exception:
            pass
    print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
