"""Render player.html into an MP4 screen-recording style tutorial.

Needs playwright (pip install playwright; it uses the installed google-chrome-stable,
no browser download) and ffmpeg. Usage: python3 render.py OUT.mp4 [--fps 30] [--at SECONDS PNG]
"""
import argparse
import pathlib
import shutil
import subprocess

from playwright.sync_api import sync_playwright

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("--fps", type=int, default=30)
ap.add_argument("--at", nargs=2, action="append", metavar=("SECONDS", "PNG"), help="only save stills")
args = ap.parse_args()
page_url = (pathlib.Path(__file__).resolve().parent / "player.html").as_uri()

with sync_playwright() as p:
    browser = p.chromium.launch(executable_path=shutil.which("google-chrome-stable"))
    page = browser.new_page(viewport={"width": 1920, "height": 1080})
    page.goto(page_url, wait_until="networkidle")
    page.evaluate("document.fonts.ready")
    total = page.evaluate("TOTAL")
    if args.at:
        for sec, png in args.at:
            page.evaluate(f"render({float(sec)})")
            page.screenshot(path=png)
        print(f"total {total:.1f}s")
        raise SystemExit
    ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", str(args.fps),
                           "-c:v", "mjpeg", "-i", "-", "-c:v", "libx264", "-preset", "medium", "-crf", "20",
                           "-pix_fmt", "yuv420p", "-movflags", "+faststart", args.out], stdin=subprocess.PIPE)
    last_state, last_img = None, None
    n = int(total * args.fps)
    for f in range(n):
        state = page.evaluate(f"render({f / args.fps})")
        if state != last_state:
            last_img = page.screenshot(type="jpeg", quality=92)
            last_state = state
        ff.stdin.write(last_img)
        if f % (args.fps * 20) == 0:
            print(f"{f / args.fps:6.1f}s / {total:.1f}s", flush=True)
    ff.stdin.close()
    ff.wait()
    browser.close()
print("wrote", args.out, f"({total:.1f}s)")
