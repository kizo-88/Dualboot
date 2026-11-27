"""Render the deck's slides into a captioned tutorial video.

Each slide is rendered by headless Chrome once per reveal step (cards appear one
by one, code blocks line by line), then ffmpeg joins the frames with fades.
Usage: python3 -I build.py DECK_DIR OUT_MP4
       python3 -I build.py DECK_DIR --stills OUT_DIR   (one PNG per slide, for the README)
"""
import html
import json
import pathlib
import re
import subprocess
import sys

DECK = pathlib.Path(sys.argv[1])
OUT = pathlib.Path(sys.argv[2])
WORK = pathlib.Path(__file__).resolve().parent / "work"
WORK.mkdir(exist_ok=True)
CHROME = "google-chrome-stable"
FPS = 30

deck = json.loads((DECK / "project/deck.json").read_text())
css = (DECK / "project/deck.css").read_text()
captions = json.loads((pathlib.Path(__file__).resolve().parent / "captions.json").read_text())
fonts = "".join(f'<link rel="stylesheet" href="{f["href"]}">' for f in deck["faces"].values())
order = deck["order"]

# Match the Slides viewer: no default margins on text, tables pad cells and draw hairlines.
RESET = """
h1, h2, h3, p, ul, ol { margin: 0; }
table { border-collapse: collapse; }
th, td { padding: 0.35em 0.6em; text-align: left; border-bottom: 1px solid rgba(15,27,45,0.18); }
"""

EXTRA_CSS = """
html, body { margin: 0; width: 1920px; height: 1080px; overflow: hidden; background: #0F1B2D; }
section { width: 1920px; height: 1080px; position: relative; }
aside { display: none; }
.in { animation: none !important; }
.hide { visibility: hidden; }
.cap { position: absolute; left: 0; right: 0; bottom: 0; height: 112px; background: rgba(11,20,34,0.92);
       display: flex; align-items: center; justify-content: center; padding: 0 160px; box-sizing: border-box; }
.cap p { margin: 0; font-family: 'IBM Plex Sans', Arial, sans-serif; font-size: 32px; line-height: 1.3;
         color: #E6EDF3; text-align: center; }
.bar { position: absolute; left: 0; top: 0; height: 8px; background: #1793D1; }
"""

# Reveal units: every .in element, except code blocks reveal one line at a time.
JS = """
const units = [];
document.querySelectorAll('section .in').forEach(el => {
  const lines = el.classList.contains('code') ? el.querySelectorAll('.ln') : [];
  if (lines.length) { el.classList.add('codewrap'); lines.forEach(l => units.push(l)); }
  else units.push(el);
});
const step = parseInt(location.hash.slice(1) || '9999', 10);
units.forEach((u, i) => { if (i >= step) u.classList.add('hide'); });
document.body.dataset.steps = units.length;
"""


def page(slide_id, idx, video=True):
    body = (DECK / f"project/slides/{slide_id}.html").read_text().strip()
    if video:
        cap = html.escape(captions.get(slide_id, ""))
        progress = round(1920 * (idx + 1) / len(order))
        # put caption + progress bar inside the section so they paint on top
        body = re.sub(r"</section>\s*$", f'<div class="bar" style="width:{progress}px"></div>'
                      f'<div class="cap"><p>{cap}</p></div></section>', body)
    doc = (f"<!doctype html><html><head><meta charset='utf-8'>{fonts}"
           f"<style>{RESET}{css}{EXTRA_CSS}</style></head><body>{body}<script>{JS}</script></body></html>")
    path = WORK / f"{slide_id}.html"
    path.write_text(doc)
    return path


def chrome(*args):
    return subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                           "--no-first-run", "--window-size=1920,1080", "--virtual-time-budget=4000",
                           *args], capture_output=True, text=True, check=True).stdout


# build.py DECK --stills OUTDIR  -> one clean PNG per slide (no caption), 1280 px wide
if sys.argv[2] == "--stills":
    outdir = pathlib.Path(sys.argv[3])
    outdir.mkdir(parents=True, exist_ok=True)
    for idx, sid in enumerate(order):
        src = page(sid, idx, video=False)
        png = WORK / f"still-{sid}.png"
        chrome(f"--screenshot={png}", src.as_uri())
        dest = outdir / f"{idx + 1:02d}-{sid}.png"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(png), "-vf", "scale=1280:-1",
                        str(dest)], check=True)
        print("wrote", dest)
    sys.exit(0)

clips = []
for idx, sid in enumerate(order):
    src = page(sid, idx)
    dom = chrome("--dump-dom", src.as_uri())
    steps = int(re.search(r'data-steps="(\d+)"', dom).group(1))
    words = len(captions.get(sid, "").split())
    hold = max(4.0, words / 2.6 + 1.5)          # time to read the caption at the end
    frames = []
    for k in range(steps + 1):
        png = WORK / f"{sid}-{k:02d}.png"
        chrome(f"--screenshot={png}", f"{src.as_uri()}#{k}")
        frames.append(png)
    # 0 = empty slide (brief), then one unit per step, then hold the full slide
    durations = [0.6] + [0.45 if sid in ("live", "repair", "end", "dryrun") else 0.6] * (steps - 1) + [hold]
    lst = WORK / f"{sid}.txt"
    lst.write_text("".join(f"file '{f}'\nduration {d}\n" for f, d in zip(frames, durations))
                   + f"file '{frames[-1]}'\n")
    total = sum(durations)
    clip = WORK / f"{sid}.mp4"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst),
                    "-vf", f"fps={FPS},format=yuv420p,fade=t=in:st=0:d=0.35,fade=t=out:st={total - 0.35:.2f}:d=0.35",
                    "-t", f"{total:.2f}", "-c:v", "libx264", "-preset", "medium", "-crf", "20",
                    "-r", str(FPS), str(clip)], check=True)
    clips.append(clip)
    print(f"{sid}: {steps} steps, {total:.1f}s", flush=True)

joined = WORK / "all.txt"
joined.write_text("".join(f"file '{c}'\n" for c in clips))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(joined),
                "-c", "copy", "-movflags", "+faststart", str(OUT)], check=True)
print("wrote", OUT)
