#!/usr/bin/env python3
"""Generate the one-page PDF forms from the per-language questionnaires and input/pdf/layout/<form>.yaml.

Per form and language:
  input/images/ch-ekm-form-<form>-<lang>.pdf     the fillable form (served from the IG root)
  input/pdf/elements/<form>-<lang>.json          sidecar: every element with id, text and position, and the
                                                 form fields with their linkId; read by fill_pdf.py and diff_pdf.py

It FAILS, without writing the PDF, when the content does not fit one page, when elements overlap or lie outside the
margins, and when a question or answer option is neither on the form nor listed under `omit` with a reason.

Without --lang it writes German, French and Italian. A French or Italian form is only written when it has the same
questions, form fields and reasons as the German one.

Usage:  generate_pdf.py [FORM ...] [--lang de fr it] [--release] [--out DIR] [--guide]
  --release   without the "draft" stamp
  --out DIR   write PDF and sidecar there instead of into the IG
  --guide     print the elements left out and those only on the PDF
"""
import argparse
import functools
import json
import os
import sys

from reportlab.lib.colors import HexColor
from reportlab.pdfgen import canvas

from form_layout import (BOLD, BOX, DATE, FONT, HEIGHT, IMAGES, LANGS, PDF_DIR, WIDTH, Compiler, LayoutError, MADE_FOR,
                         form_names)

BLACK, GREY = HexColor("#000000"), HexColor("#b4b4b4")


def pdf_name(form, lang):
    return f"ch-ekm-form-{form}-{lang}.pdf"


def draw_background(c, compiler, release):
    h = compiler.header
    c.saveState()                                        # the watermark of the FOPH's forms, for filled forms
    word = compiler.words(h["confidential"], "confidential")
    size = 100
    width = c.stringWidth(word, BOLD, size)
    t = c.beginText()
    c.translate(60, HEIGHT - 815)
    c.rotate(90)
    c.scale(700 / width, 0.62)
    t.setTextRenderMode(1)
    t.setFont(BOLD, size)
    c.setStrokeColor(HexColor("#bdbdbd"))
    c.setLineWidth(0.9)
    t.textOut(word)
    c.drawText(t)
    c.restoreState()
    if not release:
        c.saveState()
        word = compiler.words(h["stamp"], "stamp")
        c.setFillColor(HexColor("#dedede"))
        c.translate(WIDTH / 2 + 25, HEIGHT / 2 - 20)
        c.rotate(52)
        size = 46 * min(1, 640 / c.stringWidth(word, BOLD, 46))
        c.setFont(BOLD, size)
        c.drawCentredString(0, 0, word)
        c.restoreState()


def draw_atom(c, a):
    y = HEIGHT - a["y"]
    c.setFillColor(HexColor(a.get("colour", "#000000")))
    c.setStrokeColor(BLACK)
    kind = a["kind"]
    if kind == "label":
        c.setFont(BOLD if a["bold"] else FONT, a["size"])
        if a.get("rotated"):
            c.saveState()
            c.translate(a["x"], y)
            c.rotate(90)
            c.drawString(0, 0, a["text"])
            c.restoreState()
        else:
            c.drawString(a["x"], y, a["text"])
    elif kind == "box":
        c.setLineWidth(0.7)
        c.rect(a["x"], y - a["h"], a["w"], a["h"])
    elif kind == "rule":
        c.setLineWidth(1.0)
        c.line(a["x"], y, a["x"] + a["w"], y)
    elif kind == "line" and a["format"] in DATE:
        c.setFont(FONT, a["size"])
        c.drawString(a["x"], y + 1.0, DATE[a["format"]])
    elif kind == "line":
        c.setLineWidth(0.4)
        c.line(a["x"], y, a["x"] + a["w"], y)
    elif kind == "frame":
        c.setLineWidth(0.8)
        c.setDash(3, 2)
        c.rect(a["x"], y - a["h"], a["w"], a["h"])
        c.setDash()
    elif kind == "placeholder":
        c.setStrokeColor(GREY)
        c.setLineWidth(0.5)
        c.rect(a["x"], y - a["h"], a["w"], a["h"])
        c.setFillColor(HexColor("#808080"))
        c.setFont(FONT, 7)
        c.drawCentredString(a["x"] + a["w"] / 2, y - a["h"] / 2 - 2, a["text"])


def tooltip(compiler, f):
    """The accessible name of a field: the question, and the answer option of a check box."""
    q, atoms = compiler.q, compiler.atoms
    link = f["linkId"].split("@")[0]
    owner = f["owner"].rsplit(".", 1)[0]
    text = q.text(link) if link in q.items else None
    if link in q.items and not text:
        text = q.text(q.parents[link][-1])
    if not text:
        label = atoms.get(f["linkId"] + ".label") or atoms.get(owner + ".label")
        text = label["text"] if label else f["linkId"]
    if f["type"] == "check" and owner + ".label" in atoms:
        text = f"{text.rstrip(':')}: {atoms[owner + '.label']['text'].rstrip(':')}"
    part = {"day": {"de": "Tag", "fr": "jour", "it": "giorno"}, "month": {"de": "Monat", "fr": "mois", "it": "mese"},
            "year": {"de": "Jahr", "fr": "année", "it": "anno"}}.get(f.get("part"))
    return f"{text} ({part[compiler.lang]})" if part else text


def draw_field(c, compiler, f):
    form, y = c.acroForm, HEIGHT - f["y"] - f["h"]
    common = dict(name=f["name"], tooltip=tooltip(compiler, f), x=f["x"], y=y, borderWidth=0,
                  fillColor=None, borderColor=None, textColor=BLACK, forceBorder=False)
    if f["type"] == "check":
        form.checkbox(size=BOX, buttonStyle="cross", fieldFlags="", **common)
        return
    flags = "multiline" if f["type"] == "area" else ""
    limit = {"day": 2, "month": 2, "year": 4}.get(f.get("part"))
    form.textfield(width=f["w"], height=f["h"], fontName="Helvetica", fontSize=7.5 if f["type"] != "area" else 8,
                   maxlen=limit, fieldFlags=flags, **common)


def write_pdf(compiler, path, release=False):
    side = compiler.sidecar()
    c = canvas.Canvas(path, pagesize=(WIDTH, HEIGHT), invariant=1, lang=f"{compiler.lang}-CH")
    title = compiler.words(compiler.layout["title"], "title")
    c.setTitle(f"{title}: {compiler.words(compiler.header['subtitle'], 'subtitle')}")
    c.setSubject(side["id"])                             # ties an adjusted PDF to the sidecar it came from
    c.setAuthor("CH EKM Implementation Guide")
    draw_background(c, compiler, release)
    for a in compiler.atoms.values():
        draw_atom(c, a)
    order = {n: i for i, n in enumerate(compiler.fields)}
    for f in sorted(compiler.fields.values(), key=lambda f: order[f["name"]]):
        draw_field(c, compiler, f)
    c.showPage()
    c.save()
    return side


@functools.lru_cache
def reference(form):
    return Compiler(form, MADE_FOR)


def differences(compiler, other):
    """What two languages of a form do not have in common: questions, parts only on the PDF, form fields, reasons.
    Only texts and positions may differ."""
    def content(c):
        return {"question": {k: q["as"] for k, q in c.questions.items()}, "left out": c.left_out,
                "only on the PDF": {k: None for k in c.only_on_pdf},
                "form field": {n: {k: v for k, v in f.items() if k not in ("x", "y", "w", "h", "span")}
                               for n, f in c.fields.items()}}
    if other.errors:
        return [f"the {other.lang} form has errors"]
    a, b, out = content(compiler), content(other), []
    for kind in a:
        for k in sorted(a[kind].keys() | b[kind].keys()):
            if k not in a[kind] or k not in b[kind]:
                out.append(f"{kind} {k}: only in {compiler.lang if k in a[kind] else other.lang}")
            elif a[kind][k] != b[kind][k]:
                out.append(f"{kind} {k}: {a[kind][k]} instead of {b[kind][k]}")
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("form", nargs="*")
    ap.add_argument("--lang", nargs="+", default=list(LANGS), choices=LANGS)
    ap.add_argument("--release", action="store_true")
    ap.add_argument("--out")
    ap.add_argument("--guide", action="store_true")
    args = ap.parse_args()
    failed = False
    for name in args.form or form_names():
        for lang in args.lang:
            try:
                compiler = Compiler(name, lang)
            except LayoutError as e:
                print(f"ERROR {name} ({lang}): {e}")
                failed = True
                continue
            for w in compiler.warnings:
                print(f"  warning: {w}")
            if compiler.errors:
                failed = True
                print(f"ERROR {name} ({lang}): not generated")
                for e in compiler.errors:
                    print(f"  {e}")
                continue
            different = differences(compiler, reference(name)) if lang != MADE_FOR else []
            if different:
                failed = True
                print(f"ERROR {name} ({lang}): not generated, not the same content as the {MADE_FOR} form")
                for d in different:
                    print(f"  {d}")
                continue
            pdf = os.path.join(args.out or IMAGES, pdf_name(name, lang))
            side = write_pdf(compiler, pdf, args.release)
            target = os.path.join(args.out or os.path.join(PDF_DIR, "elements"), f"{name}-{lang}.json")
            with open(target, "w", encoding="utf-8") as f:
                json.dump(side, f, ensure_ascii=False, indent=1)
                f.write("\n")
            leaves = compiler.q.leaves()
            whole = [k for k in compiler.left_out if "#" not in k]
            pdf_only = [n for n, f in compiler.fields.items() if f["linkId"].startswith("pdf:")]
            print(f"OK {name} ({lang}): 1 page, ends at {compiler.end:.0f} of 830 pt; {len(leaves)} questions, "
                  f"{len(leaves) - len(whole)} on the form, {len(whole)} left out, {len(compiler.left_out) - len(whole)} "
                  f"options left out; {len(compiler.fields)} form fields, {len(pdf_only)} of them only on the PDF; smallest font {compiler.smallest():.1f} pt")
            if args.guide:
                for k, why in compiler.left_out.items():
                    print(f"  left out: {k}: {why}")
                for k in pdf_only:
                    print(f"  only on the PDF: {k}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
