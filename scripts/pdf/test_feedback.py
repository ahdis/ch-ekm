#!/usr/bin/env python3
"""Test of the feedback loop: edit a generated form the way a reviewer would, and check what diff_pdf.py finds.

The edit works on the finished PDF (page content and form fields), not on the layout: a question moves with its line
and form field, a label gets another text, an answer option is removed, a new text and a red text are added.
The same with a French form: only the French layout may change. Nothing in the repository is changed.

Usage:  test_feedback.py
"""
import io
import os
import shutil
import sys
import tempfile

from pypdf import PdfReader, PdfWriter
from pypdf.generic import ArrayObject, ContentStream, FloatObject, NameObject
from reportlab.pdfgen import canvas

import diff_pdf
import form_layout
from fill_pdf import load_sidecar
from form_layout import HEIGHT, IMAGES, WIDTH
from generate_pdf import pdf_name
from read_pdf import read

FORM, LANG = "gonorrhoea", "de"
MOVE = {"canton.label": (6.0, 4.0), "canton.line": (6.0, 4.0)}
REWORDS = {"de": {"manifestationBeginDate.label": "Manifestation seit:"},
           "fr": {"manifestationBeginDate.label": "Manifestations depuis:"}}
REMOVE = ["manifestation#84387000.label", "manifestation#84387000.box"]


def edit(source, target, side):
    reword = REWORDS[side["language"]]
    ref = {e["id"]: e for e in side["elements"]}
    writer = PdfWriter(clone_from=source)
    page = writer.pages[0]
    stream = ContentStream(page.get_contents(), writer)
    done = set()

    def at(i, x, y):
        return abs(ref[i]["x"] - x) < 0.1 and abs(HEIGHT - ref[i]["y"] - y) < 0.1

    kept, text_at = [], None
    for operands, op in stream.operations:
        if op == b"Tm":
            x, y = float(operands[4]), float(operands[5])
            text_at = next((i for i in list(MOVE) + list(reword) + REMOVE if i.endswith(".label") and at(i, x, y)), None)
            if text_at in MOVE:
                operands = operands[:4] + [FloatObject(x + MOVE[text_at][0]), FloatObject(y - MOVE[text_at][1])]
                done.add(text_at)
        elif op == b"Tj" and text_at in list(reword) + REMOVE:
            done.add(text_at)
            continue
        elif op == b"re":
            box = next((i for i in REMOVE if i.endswith(".box") and at(i, float(operands[0]), float(operands[1]) + 8.5)), None)
            if box:
                done.add(box)
                operands = [FloatObject(0)] * 4
        elif op in (b"m", b"l"):
            line = next((i for i in MOVE if i.endswith(".line") and abs(HEIGHT - ref[i]["y"] - float(operands[1])) < 0.1
                         and ref[i]["x"] - 0.1 <= float(operands[0]) <= ref[i]["x"] + ref[i]["w"] + 0.1), None)
            if line:
                done.add(line)
                operands = [FloatObject(float(operands[0]) + MOVE[line][0]), FloatObject(float(operands[1]) - MOVE[line][1])]
        kept.append((operands, op))
    missing = (set(MOVE) | set(reword) | set(REMOVE)) - done
    assert not missing, f"not found in the page content: {missing}"
    stream.operations = kept
    page[NameObject("/Contents")] = writer._add_object(stream)
    annotations = ArrayObject()
    for a in page["/Annots"]:
        o = a.get_object()
        if o.get("/T") == "canton":
            r, (dx, dy) = [float(v) for v in o["/Rect"]], MOVE["canton.line"]
            o[NameObject("/Rect")] = ArrayObject(FloatObject(v) for v in (r[0] + dx, r[1] - dy, r[2] + dx, r[3] - dy))
        if o.get("/T") != "manifestation#84387000":
            annotations.append(a)
    page[NameObject("/Annots")] = annotations
    fields = writer._root_object["/AcroForm"]["/Fields"]
    for f in [f for f in fields if f.get_object().get("/T") == "manifestation#84387000"]:
        fields.remove(f)
    buffer = io.BytesIO()                                # new texts, in another font than the form
    c = canvas.Canvas(buffer, pagesize=(WIDTH, HEIGHT))
    c.setFont("Helvetica", 7.2)
    for i, text in reword.items():
        c.drawString(ref[i]["x"], HEIGHT - ref[i]["y"], text)
    c.drawString(300, HEIGHT - 310, "Neuer Hinweis unter der Manifestation")
    c.setFillColorRGB(1, 0, 0)
    c.drawString(300, HEIGHT - 325, "Vorschlag in Rot")
    c.save()
    page.merge_page(PdfReader(buffer).pages[0])
    writer.write(target)


def main():
    side = load_sidecar(FORM, LANG)
    source = os.path.join(IMAGES, pdf_name(FORM, LANG))
    failures = []

    def check(what, got, wanted):
        print(("ok    " if got == wanted else "FAIL  ") + what + ("" if got == wanted else f": {got}, expected {wanted}"))
        if got != wanted:
            failures.append(what)

    out, adjust, _ = diff_pdf.compare(side, read(source), 0.75, set(), {})
    check("unchanged form: nothing to report", (adjust, [k for k, v in out.items() if v]), ({}, []))
    with tempfile.TemporaryDirectory() as tmp:
        target = os.path.join(tmp, "adjusted.pdf")
        edit(source, target, side)
        adjusted = read(target)
        if len(sys.argv) > 1:
            os.replace(target, sys.argv[1])
    check("the form id survives", adjusted["info"].get("Subject"), side["id"])
    out, adjust, _ = diff_pdf.compare(side, adjusted, 0.75, set(), {})
    ref = {e["id"]: e for e in side["elements"]}
    check("moved", {m[0] for m in out["moved"]}, set(MOVE))
    check("new position", {i: adjust[i]["at"] for i in MOVE},
          {i: [round(ref[i]["x"] + d[0], 1), round(ref[i]["y"] + d[1], 1)] for i, d in MOVE.items()})
    check("reworded", {r[0]: r[2] for r in out["reworded"]}, REWORDS[LANG])
    check("removed", {r[0] for r in out["removed"]}, set(REMOVE))
    check("added", sorted(a[1] for a in out["added"]), ["Neuer Hinweis unter der Manifestation", "Vorschlag in Rot"])
    check("red text", [r[1] for r in out["red"]], ["Vorschlag in Rot"])
    check("form field removed, no other field change", out["fields"], ["manifestation#84387000: form field removed"])
    check("only what is certain is taken over", set(adjust), set(MOVE) | set(REWORDS[LANG]))

    # An answer option under a text that fits another option as well, or that means something else, is never taken over.
    side = load_sidecar("hepatitisc", LANG)
    adjusted = read(os.path.join(IMAGES, pdf_name("hepatitisc", LANG)))
    texts = {"Leberzirrhose infolge chronischer Hepatitis C": "chronisch", "Ikterus": "Fieber", "Akute Hepatitis C": "akut"}
    for e in adjusted["elements"]:
        if e.get("text") in texts:
            e["text"] = texts[e["text"]]
    out, adjust, _ = diff_pdf.compare(side, adjusted, 0.75, set(), {})
    check("doubtful options are uncertain", sorted(u[0] for u in out["uncertain"]),
          ["hepatitisc-course-of-disease#831000119103", "manifestation#18165001"])
    check("a shortened option is taken over", {i: e.get("text") for i, e in adjust.items()},
          {"hepatitisc-course-of-disease#235866006.label": "akut"})

    # An adjusted French form changes the French form only. Applied to a copy of the layout files.
    side, before = load_sidecar(FORM, "fr"), {lang: form_layout.Compiler(FORM, lang).sidecar() for lang in form_layout.LANGS}
    kept = form_layout.PDF_DIR
    with tempfile.TemporaryDirectory() as tmp:
        target = os.path.join(tmp, "adjusted.pdf")
        edit(os.path.join(IMAGES, pdf_name(FORM, "fr")), target, side)
        out, adjust, _ = diff_pdf.compare(side, read(target), 0.75, set(), {})
        shutil.copytree(os.path.join(kept, "layout"), os.path.join(tmp, "layout"))
        try:
            form_layout.PDF_DIR = diff_pdf.PDF_DIR = tmp
            diff_pdf.write_adjust(FORM, "fr", adjust)
            after = {lang: form_layout.Compiler(FORM, lang).sidecar() for lang in form_layout.LANGS}
        finally:
            form_layout.PDF_DIR = diff_pdf.PDF_DIR = kept
    ref = {e["id"]: e for e in side["elements"]}
    new = {e["id"]: e for e in after["fr"]["elements"]}
    check("French: moved and reworded, nothing else taken over", set(adjust), set(MOVE) | set(REWORDS["fr"]))
    check("French: new positions on the form", {i: (round(new[i]["x"], 1), round(new[i]["y"], 1)) for i in MOVE},
          {i: (round(ref[i]["x"] + d[0], 1), round(ref[i]["y"] + d[1], 1)) for i, d in MOVE.items()})
    check("French: new text on the form", new["manifestationBeginDate.label"]["text"], "Manifestations depuis:")
    check("French: all other elements as before", {i for i in ref if ref[i] != new[i]}, set(MOVE) | set(REWORDS["fr"]))
    check("French: German and Italian unchanged", [after[lang] == before[lang] for lang in ("de", "it")], [True, True])
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
