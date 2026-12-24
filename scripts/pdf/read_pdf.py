#!/usr/bin/env python3
"""Read the page of a form PDF into a list of elements.

Works on any PDF that has text (a generated form, a form edited in another program, an older form),
so everything is recognised by its look, not by names. Only form fields carry a name.

An element is a dict; coordinates are points from the TOP LEFT of the page:
  kind    label   text; x = left edge, y = BASELINE, w = width, size, bold, colour, struck, rotated
          box     check box (square of 6 to 13 pt); x, y = top left corner
          line    write-in line, drawn or made of underscores; y = the line; format = text | date | month-year
          rule    horizontal line over most of the page, between two sections
          frame   rectangle
          field   form field; name, type (text | check), value
  id      only in the sidecar files written by generate_pdf.py

Usage:  read_pdf.py FORM.pdf [--json OUT.json]     without --json: a summary and the list
"""
import argparse
import json
import re
import statistics

from pdfminer.converter import PDFPageAggregator
from pdfminer.layout import LTChar, LTCurve, LTFigure, LTLine, LTRect
from pdfminer.pdfinterp import PDFPageInterpreter, PDFResourceManager
from pdfminer.pdfpage import PDFPage
from pypdf import PdfReader

BLANKS = re.compile(r"[_/ ]*_{2,}[_/ ]*")      # a run of underscores, with the slashes of a date
MIN_RULE = 300                                 # pt: a longer horizontal line separates sections


def colour(c):
    """PDF colour (grey, RGB, CMYK, as number or tuple) as #rrggbb."""
    if c is None:
        return "#000000"
    v = list(c) if isinstance(c, (tuple, list)) else [c]
    if not all(isinstance(x, (int, float)) for x in v):
        return "#000000"
    if len(v) == 1:
        v = v * 3
    elif len(v) == 4:
        v = [(1 - x) * (1 - v[3]) for x in v[:3]]
    return "#" + "".join(f"{round(max(0, min(1, x)) * 255):02x}" for x in v[:3])


def is_red(c):
    r, g, b = (int(c[i:i + 2], 16) for i in (1, 3, 5))
    return r > 150 and g < 90 and b < 90


def _bold(char):
    return "bold" in char.fontname.lower()


def _walk(node):
    for child in node:
        if isinstance(child, LTFigure):
            yield from _walk(child)
        else:
            yield child


def _labels(chars, height):
    """Group characters into labels, and turn underscores into write-in lines."""
    runs, diagonal = {}, []
    for c in chars:
        a, b, _, d, e, f = c.matrix
        rotated = abs(b) > 0.01
        if rotated and abs(a) > 0.01:                    # a stamp across the page
            diagonal.append(c)
            continue
        base = e if rotated else height - f
        runs.setdefault((rotated, round(base * 2)), []).append(c)
    labels, lines = [], []
    if diagonal:
        labels.append(dict(kind="label", text="".join(c.get_text() for c in diagonal).strip(), x=diagonal[0].x0,
                           y=height - diagonal[0].y0, w=diagonal[-1].x1 - diagonal[0].x0,
                           size=round(diagonal[0].size, 1), bold=False, struck=False, rotated=True,
                           colour=colour(diagonal[0].graphicstate.ncolor)))
    for (rotated, _), cs in runs.items():
        if rotated:
            cs.sort(key=lambda c: c.y0)
            text = "".join(c.get_text() for c in cs).strip()
            if text:
                labels.append(dict(kind="label", text=text, x=cs[0].x0, y=height - cs[0].y0, w=cs[0].width,
                                   size=round(cs[0].size, 1), bold=False, colour=colour(cs[0].graphicstate.ncolor),
                                   struck=False, rotated=True))
            continue
        cs.sort(key=lambda c: (c.x0, c.x1))
        seen, part = [], []

        def flush():
            while part and not part[-1].get_text().strip():
                part.pop()
            while part and not part[0].get_text().strip():
                part.pop(0)
            if part:
                _split(part, height, labels, lines)
            part.clear()

        blanks = 0
        for c in cs:
            t = c.get_text()
            if any(s.get_text() == t and abs(s.x0 - c.x0) < 0.6 for s in seen[-4:]):
                continue                                 # the same text drawn twice
            seen.append(c)
            if t.strip():
                if part:
                    last = next((p for p in reversed(part) if p.get_text().strip()), part[-1])
                    mixed = abs(c.size - last.size) > 1.5
                    mixed = mixed or (c.x0 - last.x1 > 0.45 * c.size and _bold(c) != _bold(last))
                    if c.x0 - last.x1 > 0.75 * c.size or blanks >= 3 or mixed:
                        flush()
                blanks = 0
            else:
                blanks += 1
            part.append(c)
        flush()
    return labels, lines


def _split(chars, height, labels, lines):
    text = "".join(c.get_text() for c in chars)
    assert len(text) >= len(chars)
    index = [c for c in chars for _ in c.get_text()]     # a ligature has several letters
    pos = 0
    for m in list(BLANKS.finditer(text)) + [None]:
        end = m.start() if m else len(text)
        a, b = pos, end
        while a < b and text[a].isspace():
            a += 1
        while b > a and text[b - 1].isspace():
            b -= 1
        if a < b:
            cs = index[a:b]
            size = statistics.median(c.size for c in cs)
            labels.append(dict(
                kind="label", text=re.sub(r"\s+", " ", text[a:b]), x=cs[0].x0, y=height - cs[0].matrix[5],
                w=cs[-1].x1 - cs[0].x0, size=round(size, 1), bold=_bold(cs[0]),
                colour=colour(cs[0].graphicstate.ncolor), struck=False, rotated=False))
        if m:
            cs = [c for c in index[m.start():m.end()] if c.get_text().strip()]
            slashes = m.group().count("/")
            lines.append(dict(kind="line", x=cs[0].x0, y=height - cs[0].matrix[5] + 1, w=cs[-1].x1 - cs[0].x0,
                              format={0: "text", 1: "month-year"}.get(slashes, "date"),
                              colour=colour(cs[0].graphicstate.ncolor)))
            pos = m.end()


def _drawings(shapes, height):
    out = []
    for s in shapes:
        x, y, w, h = s.x0, height - s.y1, s.width, s.height
        col = colour(s.stroking_color if s.stroke else s.non_stroking_color)
        if col == "#ffffff":
            continue
        if h < 2 and w > 8:
            out.append(dict(kind="rule" if w > MIN_RULE else "line", x=x, y=y + h / 2, w=w, colour=col))
            if w <= MIN_RULE:
                out[-1]["format"] = "text"
        elif 6 <= w <= 13 and abs(w - h) < 1.5 and (isinstance(s, LTRect) or len(s.pts) in (4, 5)):
            out.append(dict(kind="box", x=x, y=y, w=w, h=h, colour=col))
        elif isinstance(s, LTRect) and s.stroke and w > 40 and h > 20 and w < 500:
            out.append(dict(kind="frame", x=x, y=y, w=w, h=h, colour=col))
    unique = []
    for e in out:                                        # fill and outline are often two objects
        if not any(u["kind"] == e["kind"] and all(abs(u[k] - e[k]) < 1.2 for k in ("x", "y", "w")) for u in unique):
            unique.append(e)
    return unique


def _fields(path, page_no, height):
    page = PdfReader(path).pages[page_no]
    for ref in page.get("/Annots") or []:
        a = ref.get_object()
        if a.get("/Subtype") != "/Widget":
            continue
        name, ftype, value, node = [], None, None, a
        while node is not None:
            if "/T" in node:
                name.insert(0, str(node["/T"]))
            ftype = ftype or node.get("/FT")
            value = node.get("/V") if value is None else value
            node = node["/Parent"].get_object() if "/Parent" in node else None
        x0, y0, x1, y1 = (float(v) for v in a["/Rect"])
        yield dict(kind="field", name=".".join(name), type="check" if ftype == "/Btn" else "text",
                   x=min(x0, x1), y=height - max(y0, y1), w=abs(x1 - x0), h=abs(y1 - y0),
                   value=None if value is None else str(value))


def read(path, page_no=0):
    """{'pages': n, 'width':, 'height':, 'info': {...}, 'elements': [...]} of one page."""
    with open(path, "rb") as f:
        pages = list(PDFPage.get_pages(f))
        manager = PDFResourceManager()
        device = PDFPageAggregator(manager, laparams=None)
        PDFPageInterpreter(manager, device).process_page(pages[page_no])
        page = device.get_result()
    nodes = list(_walk(page))
    labels, blanks = _labels([n for n in nodes if isinstance(n, LTChar)], page.height)
    drawn = _drawings([n for n in nodes if isinstance(n, (LTLine, LTRect, LTCurve))], page.height)
    kept = []
    for d in drawn:                                      # a line through the middle of a text strikes it out
        struck = [t for t in labels if d["kind"] in ("line", "rule") and not t["rotated"]
                  and 0.15 * t["size"] < t["y"] - d["y"] < 0.55 * t["size"]
                  and min(d["x"] + d["w"], t["x"] + t["w"]) - max(d["x"], t["x"]) > 0.6 * min(d["w"], t["w"])]
        for t in struck:
            t["struck"] = True
        if not struck:
            kept.append(d)
    elements = labels + blanks + kept + list(_fields(path, page_no, page.height))
    for e in elements:
        for k in ("x", "y", "w", "h"):
            if k in e:
                e[k] = round(float(e[k]), 2)
    elements.sort(key=lambda e: (round(e["y"] / 4), e["x"]))
    info = {k.lstrip("/"): str(v) for k, v in (PdfReader(path).metadata or {}).items()}
    return dict(pages=len(pages), width=round(page.width, 2), height=round(page.height, 2), info=info,
                elements=elements)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("pdf")
    ap.add_argument("--json")
    args = ap.parse_args()
    r = read(args.pdf)
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump(r, f, ensure_ascii=False, indent=1)
    kinds = {}
    for e in r["elements"]:
        kinds[e["kind"]] = kinds.get(e["kind"], 0) + 1
    red = sum(1 for e in r["elements"] if e["kind"] == "label" and is_red(e["colour"]))
    struck = sum(1 for e in r["elements"] if e.get("struck"))
    print(f"{args.pdf}: {r['pages']} page(s), " + ", ".join(f"{n} {k}" for k, n in sorted(kinds.items()))
          + f"; red labels {red}, struck out {struck}")
    if not args.json:
        for e in r["elements"]:
            print(f"  {e['kind']:5} x={e['x']:6.1f} y={e['y']:6.1f} w={e['w']:6.1f} "
                  f"{e.get('text') or e.get('name') or e.get('format') or ''}"
                  + (" [red]" if e["kind"] == "label" and is_red(e["colour"]) else "")
                  + (" [struck out]" if e.get("struck") else ""))


if __name__ == "__main__":
    main()
