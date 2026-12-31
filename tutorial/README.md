# Tutorials

- **Video:** [`dualboot-tutorial.mp4`](dualboot-tutorial.mp4), about 4 minutes, 1080p, with captions (no voice).
- **Slide images:** [`slides/`](slides/), one PNG per slide (shown in the main README).
- **Word document:** [`Dualboot-AZ-Tutorial.docx`](Dualboot-AZ-Tutorial.docx), the [A–Z tutorial](../TUTORIAL.md) with slide images.
- **Slides:** the source of the 21-slide deck is in [`deck/project/`](deck/project/): `deck.json`, `deck.css` and one HTML file per slide.

## Rebuild the video

Needs `google-chrome-stable`, `ffmpeg` and `python3`. Edit `captions.json` or the slides, then:

```bash
python3 -I build.py deck dualboot-tutorial.mp4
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
