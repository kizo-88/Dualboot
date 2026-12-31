# Tutorials

- **Screen video:** [`dualboot-tutorial.mp4`](dualboot-tutorial.mp4), about 2½ minutes, 1080p: the screens you will see, in order, with captions and key presses (no voice). The screens are recreated from the scripts' real prompts and output; long waits are shown as time-lapses.
- **Slide video:** [`dualboot-slides.mp4`](dualboot-slides.mp4), about 4 minutes, made from the slides.
- **Slide images:** [`slides/`](slides/), one PNG per slide (shown in the main README).
- **Word document:** [`Dualboot-AZ-Tutorial.docx`](Dualboot-AZ-Tutorial.docx), the [A–Z tutorial](../TUTORIAL.md) with slide images.
- **Slides:** the source of the 21-slide deck is in [`deck/project/`](deck/project/): `deck.json`, `deck.css` and one HTML file per slide.

## Rebuild the screen video

Needs `playwright` (`pip install playwright`; it uses the installed `google-chrome-stable`) and `ffmpeg`. Edit [`screencast/player.html`](screencast/player.html), then:

```bash
python3 tutorial/screencast/render.py tutorial/dualboot-tutorial.mp4
```

## Rebuild the slide video

Needs `google-chrome-stable`, `ffmpeg` and `python3`. Edit `captions.json` or the slides, then:

```bash
python3 -I build.py deck dualboot-slides.mp4
```

## Rebuild the slide images

```bash
python3 -I build.py deck --stills slides
```

## Rebuild the Word document

Needs `python-docx` (`pip install python-docx`, or in a venv). From the repository root:

```bash
python3 tutorial/make_docx.py TUTORIAL.md tutorial/Dualboot-AZ-Tutorial.docx
```
