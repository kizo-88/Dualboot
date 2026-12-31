"""Convert TUTORIAL.md into a Word document (tutorial/Dualboot-AZ-Tutorial.docx).

Needs python-docx (pip install python-docx). Usage, from the repository root:
    python3 tutorial/make_docx.py TUTORIAL.md tutorial/Dualboot-AZ-Tutorial.docx
Handles the Markdown this tutorial uses: headings, paragraphs, lists, check boxes,
tables, fenced code, block quotes, images, rules, and inline bold, italic, code and links.
"""
import pathlib
import re
import sys

from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

SRC = pathlib.Path(sys.argv[1])
OUT = pathlib.Path(sys.argv[2])
BASE = SRC.parent

INK = RGBColor(0x0F, 0x1B, 0x2D)
BLUE = RGBColor(0x0E, 0x6B, 0xA8)
MUTE = RGBColor(0x4A, 0x55, 0x68)
MONO = "Consolas"

doc = Document()
sec = doc.sections[0]
sec.page_width, sec.page_height = Cm(21.0), Cm(29.7)
for side in ("left_margin", "right_margin"):
    setattr(sec, side, Cm(2.0))
sec.top_margin = sec.bottom_margin = Cm(2.0)
CONTENT_W = sec.page_width - sec.left_margin - sec.right_margin

st = doc.styles
st["Normal"].font.name = "Calibri"
st["Normal"].font.size = Pt(10.5)
st["Normal"].font.color.rgb = INK
for name, size in (("Title", 26), ("Heading 1", 18), ("Heading 2", 14), ("Heading 3", 12)):
    s = st[name]
    s.font.name = "Calibri"
    s.font.size = Pt(size)
    s.font.bold = True
    s.font.color.rgb = INK if name == "Title" else BLUE


def shade(el, hex_fill):
    pr = el.get_or_add_tcPr() if el.tag.endswith("tc") else el.get_or_add_pPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), hex_fill)
    pr.append(shd)


def add_link(par, text, url):
    rid = par.part.relate_to(url, "http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink",
                             is_external=True)
    h = OxmlElement("w:hyperlink")
    h.set(qn("r:id"), rid)
    r = OxmlElement("w:r")
    rpr = OxmlElement("w:rPr")
    color = OxmlElement("w:color")
    color.set(qn("w:val"), "0E6BA8")
    u = OxmlElement("w:u")
    u.set(qn("w:val"), "single")
    rpr.extend([color, u])
    r.append(rpr)
    t = OxmlElement("w:t")
    t.text = text
    t.set(qn("xml:space"), "preserve")
    r.append(t)
    h.append(r)
    par._p.append(h)


TOKEN = re.compile(r"(\*\*[^*]+\*\*|`[^`]+`|\[[^\]]+\]\([^)]+\)|<https?://[^>]+>|\*[^*\s][^*]*\*)")


def inline(par, text, size=None, color=None):
    for part in TOKEN.split(text):
        if not part:
            continue
        if part.startswith("**"):
            run = par.add_run(part[2:-2])
            run.bold = True
        elif part.startswith("`"):
            run = par.add_run(part[1:-1])
            run.font.name = MONO
            run.font.color.rgb = BLUE
        elif part.startswith("[") and "](" in part:
            label, url = re.match(r"\[([^\]]+)\]\(([^)]+)\)", part).groups()
            if url.startswith("http"):
                add_link(par, label, url)
                continue
            run = par.add_run(label)  # in-document or repo links: keep the words only
        elif part.startswith("<http"):
            add_link(par, part[1:-1], part[1:-1])
            continue
        elif part.startswith("*"):
            run = par.add_run(part[1:-1])
            run.italic = True
        else:
            run = par.add_run(part)
        if size:
            run.font.size = size
        if color is not None:
            run.font.color.rgb = color


def code_block(lines):
    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    cell = tbl.rows[0].cells[0]
    shade(cell._tc, "0B1422")
    cell.paragraphs[0].text = ""
    for i, line in enumerate(lines):
        p = cell.paragraphs[0] if i == 0 else cell.add_paragraph()
        p.paragraph_format.space_after = Pt(0)
        run = p.add_run(line or " ")
        run.font.name = MONO
        run.font.size = Pt(9)
        run.font.color.rgb = RGBColor(0x7B, 0xD8, 0x8F) if line.lstrip().startswith("#") else RGBColor(0xE6, 0xED, 0xF3)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)


def table(rows):
    cells = [[c.strip() for c in r.strip().strip("|").split("|")] for r in rows]
    head, body = cells[0], [r for r in cells[2:]]
    tbl = doc.add_table(rows=1 + len(body), cols=len(head))
    tbl.style = "Table Grid"
    for j, h in enumerate(head):
        c = tbl.rows[0].cells[j]
        shade(c._tc, "0F1B2D")
        c.paragraphs[0].text = ""
        inline(c.paragraphs[0], h, Pt(9.5), RGBColor(0xF4, 0xF1, 0xEA))
        for r in c.paragraphs[0].runs:
            r.bold = True
    for i, row in enumerate(body, start=1):
        for j in range(len(head)):
            c = tbl.rows[i].cells[j]
            c.paragraphs[0].text = ""
            inline(c.paragraphs[0], row[j] if j < len(row) else "", Pt(9.5))
            if i % 2 == 0:
                shade(c._tc, "F4F1EA")
    doc.add_paragraph().paragraph_format.space_after = Pt(2)


def image(alt, path):
    f = (BASE / path).resolve()
    if not f.exists():
        return
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run().add_picture(str(f), width=int(CONTENT_W * 0.92))
    cap = doc.add_paragraph()
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    inline(cap, alt, Pt(9), MUTE)


lines = SRC.read_text().splitlines()
i = 0
first_h1 = True
while i < len(lines):
    line = lines[i]
    s = line.strip()
    if s.startswith("```"):
        indent = len(line) - len(line.lstrip())
        block = []
        i += 1
        while i < len(lines) and not lines[i].strip().startswith("```"):
            block.append(lines[i][indent:] if lines[i][:indent].strip() == "" else lines[i])
            i += 1
        code_block(block)
    elif s.startswith("|"):
        rows = []
        while i < len(lines) and lines[i].strip().startswith("|"):
            rows.append(lines[i])
            i += 1
        table(rows)
        continue
    elif m := re.match(r"(#{1,3}) (.*)", s):
        level, text = len(m.group(1)), m.group(2)
        if level == 1 and first_h1:
            doc.add_paragraph(text, style="Title")
            first_h1 = False
        else:
            if level == 2 and not text.startswith(("A.", "B.")) and re.match(r"[A-Q]\. ", text):
                doc.add_page_break()
            doc.add_heading(text, level=level - 1 if level > 1 else 1)
    elif m := re.match(r"!\[([^\]]*)\]\(([^)]+)\)", s):
        image(m.group(1), m.group(2))
    elif s == "---":
        pass
    elif s.startswith(">"):
        p = doc.add_paragraph()
        shade(p._p, "FBEFE4")
        p.paragraph_format.left_indent = Cm(0.4)
        inline(p, s.lstrip("> ").strip())
    elif m := re.match(r"(\s*)- \[ \] (.*)", line):
        p = doc.add_paragraph()
        p.paragraph_format.left_indent = Cm(0.6)
        p.add_run("☐  ")
        inline(p, m.group(2))
    elif m := re.match(r"(\s*)[-*] (.*)", line):
        p = doc.add_paragraph(style="List Bullet 2" if len(m.group(1)) >= 2 else "List Bullet")
        inline(p, m.group(2))
    elif m := re.match(r"(\s*)(\d+)\. (.*)", line):
        p = doc.add_paragraph()  # plain numbers: Word's List Number would not restart per list
        p.paragraph_format.left_indent = Cm(0.9)
        p.paragraph_format.first_line_indent = Cm(-0.6)
        p.paragraph_format.space_after = Pt(2)
        p.add_run(m.group(2) + ".  ").bold = True
        inline(p, m.group(3))
    elif s:
        p = doc.add_paragraph()
        inline(p, s)
    i += 1

OUT.parent.mkdir(parents=True, exist_ok=True)
doc.core_properties.title = "Arch Linux + Windows Dual Boot: A-Z tutorial"
doc.core_properties.author = "kizo-88"
doc.save(OUT)
print("wrote", OUT)
