#!/usr/bin/env python3
"""Fill a generated PDF form from a QuestionnaireResponse, and read a filled form back into one.

  fill_pdf.py fill RESPONSE.json -o FILLED.pdf [--form gonorrhoea] [--lang de]
  fill_pdf.py extract FILLED.pdf -o RESPONSE.json
  fill_pdf.py roundtrip RESPONSE.json [-o FILLED.pdf]    fill, read back, compare answer by answer

A form field is named after the linkId: `surname`, `dateOfBirth#day`, `manifestation#386661006` (check box of one
answer option), `exposureWhereCountry@2` (second repetition). Fields starting with `pdf:` are not in the questionnaire.
What the form does not say clearly (two boxes for one answer, a country that is not in the list) is never guessed:
it is left out of the QuestionnaireResponse and reported.
"""
import argparse
import datetime
import json
import os
import re
import sys
import tempfile

from pypdf import PdfReader, PdfWriter
from reportlab.pdfbase.pdfmetrics import stringWidth

from form_layout import IMAGES, PDF_DIR, Questionnaire, form_names, _load
from generate_pdf import pdf_name

NO_BREAK = "\u00a0"


def load_sidecar(form, lang):
    with open(os.path.join(PDF_DIR, "elements", f"{form}-{lang}.json"), encoding="utf-8") as f:
        return json.load(f)


def form_of(response):
    root = response["questionnaire"].split("|")[0].rsplit("/", 1)[-1]
    root = re.sub(r"(Assembled|-(de|fr|it)-CH)$", "", root)
    for name in form_names():
        if _load(name)["questionnaire"] == root:
            return name
    raise SystemExit(f"no PDF form for questionnaire {root}")


def answers_of(response, questionnaire):
    """{linkId or linkId@n: [answer, ...]}; n counts the repetitions of a repeating group."""
    out = {}

    def walk(items, suffix):
        count = {}
        for i in items:
            link = i["linkId"]
            count[link] = count.get(link, 0) + 1
            s = suffix
            q = questionnaire.items.get(link, {})
            if q.get("type") == "group" and q.get("repeats") and count[link] > 1:
                s = f"@{count[link]}"
            if i.get("answer"):
                out.setdefault(link + s, []).extend(i["answer"])
            walk(i.get("item", []), s)
    walk(response.get("item", []), "")
    return out


def value(answer):
    return next(v for k, v in answer.items() if k.startswith("value"))


def code(answer):
    v = value(answer)
    if isinstance(v, dict):
        return v.get("code")
    return "true" if v is True else "false" if v is False else str(v)


def shown(answer, questionnaire, link):
    """The text of an answer in the language of the form."""
    v, link = value(answer), link.split("@")[0]
    if isinstance(v, dict):
        return questionnaire.options(link).get(v.get("code")) or v.get("display") or v.get("code") or ""
    return str(v)


# --------------------------------------------------------------------------------------------------
# Fill
# --------------------------------------------------------------------------------------------------

def physician_block(answers, covers, compact):
    """Physician and organisation as text; `compact`: name and address on one line, for a low field."""
    def a(k):
        return str(value(answers[k][0])) if k in covers and answers.get(k) else ""

    def join(*parts, sep=" "):
        return sep.join(p for p in parts if p)
    lines = [join(a("physicianGivenname"), a("physicianSurname")),
             join(a("physicianStreetLine"), join(a("physicianZipCode"), a("physicianCity")), sep=", "),
             join(a("physicianPhone"), a("physicianEmail"), sep=", "),
             join(a("orgName"), a("orgDepartment"), sep=", "),
             join(a("orgStreetLine"), join(a("orgZipCode"), a("orgCity")), sep=", "),
             join(a("orgPhone"), a("orgEmail"), sep=", ")]
    if compact:
        lines = [join(*lines[0:2], sep=", "), lines[2], join(*lines[3:5], sep=", "), lines[5]]
    return "\n".join(dict.fromkeys(line for line in lines if line))


def field_values(response, side, q):
    answers = answers_of(response, q)
    values, boxed = {}, set()
    for name, f in side["fields"].items():
        if f["type"] != "check":
            continue
        link = f["linkId"]
        if "when" in f:
            on = any(answers.get(k) for k in f["when"])
        elif link.startswith("pdf:"):
            continue                                     # incl. `when-line`, see below
        else:
            hits = [a for a in answers.get(link, []) if code(a) in f["codes"]]
            on = bool(hits)
            boxed.update((link, code(a)) for a in hits)
            for other in f.get("also", []):
                k, _, c = other.partition("#")
                if any(code(a) == c for a in answers.get(k, [])):
                    on = True
                    boxed.add((k, c))
        values[name] = on
    for name, f in side["fields"].items():
        link = f["linkId"]
        if f["type"] == "area" and "covers" in f:
            values[name] = physician_block(answers, f["covers"], f["h"] < 60)
            continue
        if f["type"] == "check":
            continue
        if f.get("from") == "authored":
            text = response.get("authored", "")[:10]
        else:
            open_answers = [a for a in answers.get(link, []) if (link, code(a)) not in boxed]
            text = ", ".join(shown(a, q, link) for a in open_answers)
        if "part" in f:
            parts = dict(zip(("year", "month", "day"), text.split("-")))
            text = parts.get(f["part"], "")
        values[name] = text
    for name, f in side["fields"].items():               # a box in front of a line ("abroad, country: ___")
        if "when-line" in f:
            values[name] = bool(values.get(f["when-line"]))
    return values


def font_size(text, field):
    """The largest font size, 8 to 5 pt, at which the text fits its field; and whether it fits at all."""
    lines, size = text.split("\n"), 8.0 if field["type"] == "area" else 7.5
    while size >= 5:
        wide = max(stringWidth(line, "Helvetica", size) for line in lines) <= field["w"] - 4
        high = field["type"] != "area" or len(lines) * size * 1.4 <= field["h"] - 2
        if wide and high or "part" in field:
            return size, True
        size -= 0.5
    return 5.0, False


def fill(response, form, lang, target):
    side = load_sidecar(form, lang)
    q = Questionnaire(side["questionnaire"], lang)
    values = field_values(response, side, q)
    writer = PdfWriter(clone_from=os.path.join(IMAGES, pdf_name(form, lang)))
    page = writer.pages[0]
    data = {}
    for name, v in values.items():
        if isinstance(v, bool):
            if v:
                data[name] = "/Yes"
        elif v:
            size, fits = font_size(v, side["fields"][name])
            data[name] = (v, "/Helv", size)
            if not fits:
                print(f"  {name}: longer than the field, cut off on the printed form (the field holds all of it): {v!r}")
    writer.update_page_form_field_values(page, data, auto_regenerate=False)
    writer.write(target)
    return side, q, values


# --------------------------------------------------------------------------------------------------
# Extract
# --------------------------------------------------------------------------------------------------

def read_fields(path):
    reader = PdfReader(path)
    raw = reader.get_fields() or {}
    return (reader.metadata or {}).get("/Subject", ""), {
        n: "" if f.get("/V") is None else str(f["/V"]).replace("\r", "\n").replace(NO_BREAK, " ").strip()
        for n, f in raw.items()}


def coding(q, link, wanted):
    """The valueCoding of an option by its code or, if unique, by its display."""
    hits = []
    for o in q.items[link].get("answerOption", []):
        c = o.get("valueCoding") or {}
        if wanted in (c.get("code"),):
            return dict(c)
        if (c.get("display") or "").lower() == wanted.lower():
            hits.append(dict(c))
    return hits[0] if len(hits) == 1 else None


def date_from(parts, notes, link):
    y, m, d = (parts.get(k, "").strip() for k in ("year", "month", "day"))
    if not (y or m or d):
        return None
    text = "-".join([y] + ([m.zfill(2)] if m else []) + ([d.zfill(2)] if d else []))
    try:
        if not re.fullmatch(r"\d{4}(-\d{2}(-\d{2})?)?", text) or (d and not m):
            raise ValueError
        datetime.date(int(y), int(m or 1), int(d or 1))
    except ValueError:
        notes.append(f"{link}: '{d}/{m}/{y}' is not a date")
        return None
    return text


def extract(path):
    subject, raw = read_fields(path)
    m = re.fullmatch(r"([\w-]+)-(de|fr|it)-[0-9a-f]{12}", subject)
    if not m:
        raise SystemExit("this PDF was not generated by generate_pdf.py (no form id in its properties)")
    form, lang = m.group(1), m.group(2)
    side = load_sidecar(form, lang)
    q, notes, pdf_only = Questionnaire(side["questionnaire"], lang), [], {}
    if side["id"] != subject:
        notes.append(f"the PDF is another version of the form ({subject}) than the current one ({side['id']})")
    for n in side["fields"]:
        if n not in raw:
            notes.append(f"form field {n} is missing in the PDF")
    ticked = {n for n, f in side["fields"].items() if f["type"] == "check" and raw.get(n, "") not in ("", "/Off", "Off")}
    result, dates, shared = {}, {}, []
    for name, f in side["fields"].items():
        link, base, text = f["linkId"], f["linkId"].split("@")[0], raw.get(name, "")
        if f["type"] == "check":
            if name not in ticked:
                continue
            if link.startswith("pdf:"):
                pdf_only[name] = True
                if "when-line" in f and not raw.get(f["when-line"]):
                    notes.append(f"{name}: ticked, but {f['when-line']} is empty")
                if "when" in f and not any(k.split("#")[0] in f["when"] and v not in ("", "/Off") for k, v in raw.items()):
                    notes.append(f"{name}: ticked, but none of {', '.join(f['when'])} is answered")
            elif len(f["codes"]) > 1:
                notes.append(f"{name}: stands for {' or '.join(f['codes'])}, the form does not say which")
            elif f["codes"] == ["true"]:
                result.setdefault(link, []).append({"valueBoolean": True})
            else:
                result.setdefault(link, []).append({"valueCoding": coding(q, base, f["codes"][0])})
                shared += [(o, link) for o in f.get("also", [])]
        elif not text:
            continue
        elif "part" in f:
            dates.setdefault(link, {})[f["part"]] = text
        elif link.startswith("pdf:"):
            pdf_only[name] = text
        elif "covers" in f:
            notes.append(f"{name}: free text, not split into {len(f['covers'])} questions: {text!r}")
        else:
            kind = q.items[base]["type"]
            if kind in ("choice", "open-choice"):
                c = coding(q, base, text)
                if c:
                    result.setdefault(link, []).append({"valueCoding": c})
                elif kind == "open-choice":
                    result.setdefault(link, []).append({"valueString": text})
                else:
                    notes.append(f"{name}: '{text}' is not in the answer list")
            elif kind == "integer":
                if re.fullmatch(r"\d+", text):
                    result.setdefault(link, []).append({"valueInteger": int(text)})
                else:
                    notes.append(f"{name}: '{text}' is not a whole number")
            else:
                result.setdefault(link, []).append({"valueString": text})
    authored = None
    for link, parts in dates.items():
        d = date_from(parts, notes, link)
        if d and link.startswith("pdf:"):
            pdf_only[link], authored = d, d if link == "pdf:reportDate" else authored
        elif d:
            result[link] = [{"valueDate": d}]
    for other, _ in shared:                              # one box for several questions (source of the vaccinations)
        k, _, c = other.partition("#")
        result.setdefault(k, []).append({"valueCoding": coding(q, k, c)})
    for f in side["fields"].values():                    # ... counts only where the vaccination itself is answered
        for k in [f["linkId"]] + [o.split("#")[0] for o in f.get("also", [])] if "also" in f else []:
            group = [s["linkId"] for s in q.items[q.parents[k][-1]]["item"] if s["linkId"] != k]
            if k in result and not any(s in result for s in group):
                del result[k]
    for i in side["implied"]:
        k, _, c = i["set"].partition("#")
        if any(w in result for w in i["when"]):
            if k in result and code(result[k][0]) == c and len(result[k]) == 1:
                continue
            if k in result:
                notes.append(f"{k}: '{coding(q, k, c)['display']}' follows from {i['when'][0]}, but "
                             f"'{result[k][0]['valueCoding'].get('display')}' is ticked as well; question left out")
                del result[k]
            else:
                result[k] = [{"valueCoding": coding(q, k, c)}]
    for link in list(result):
        if len(result[link]) > 1 and not q.items[link.split("@")[0]].get("repeats"):
            notes.append(f"{link}: {len(result[link])} answers for a question with one answer, left out")
            del result[link]

    def build(items, suffix):
        out = []
        for i in items:
            link = i["linkId"]
            if i["type"] == "group":
                copies = {k.partition("@")[2] for k in result if "@" in k and link in q.parents[k.split("@")[0]]}
                suffixes = [suffix] + ([f"@{n}" for n in sorted(copies)] if i.get("repeats") else [])
                for s in suffixes:
                    children = build(i.get("item", []), s)
                    if children:
                        out.append({"linkId": link, "item": children})
            elif result.get(link + suffix):
                out.append({"linkId": link, "answer": result[link + suffix]})
        return out
    response = {"resourceType": "QuestionnaireResponse", "questionnaire": q.resource["url"], "status": "completed",
                "item": build(q.resource["item"], "")}
    if authored:
        response["authored"] = authored
    return response, side, q, notes, pdf_only


# --------------------------------------------------------------------------------------------------
# Compare
# --------------------------------------------------------------------------------------------------

def compare(before, after, side, q):
    """Per answer of the first response: kept, partly kept, or lost with the reason."""
    a, b = answers_of(before, q), answers_of(after, q)
    covered = {k for f in side["fields"].values() for k in f.get("covers", [])}
    ambiguous = {(f["linkId"], c) for f in side["fields"].values() if len(f.get("codes", [])) > 1 for c in f["codes"]}
    shared = {k.split("#")[0] for f in side["fields"].values() if "also" in f for k in [f["linkId"]] + f["also"]}
    rows = []
    for link, answers in a.items():
        base = link.split("@")[0]
        got = {code(x) for x in b.get(link, [])}
        for x in answers:
            c = code(x)
            if c in got or shown(x, q, base) in got:
                rows.append(("kept", link, c, ""))
            elif shown(x, q, base) in {shown(y, q, base) for y in b.get(link, [])}:
                rows.append(("kept, text now coded", link, c, f"the text is an entry of the answer list: {', '.join(got)}"))
            elif base in side["leftOut"]:
                rows.append(("not on the form", link, c, side["leftOut"][base]))
            elif base in covered:
                rows.append(("in the free-text block", link, c, "on the PDF, not read back"))
            elif any(c.startswith(g + "-") for g in got if re.match(r"\d{4}", g)):
                rows.append(("less precise", link, c, f"read back as {', '.join(got)}"))
            elif (link, c) in ambiguous:
                rows.append(("ambiguous", link, c, "one check box stands for several codes"))
            elif link in shared:
                rows.append(("ambiguous", link, c, "one check box for several questions; read back only for those answered"))
            elif c == "false":
                rows.append(("not on the form", link, c, "an unticked box is no answer"))
            elif f"{base}@" in link and link not in {f["linkId"] for f in side["fields"].values()}:
                rows.append(("not on the form", link, c, "more repetitions than the form has"))
            else:
                rows.append(("LOST", link, c, f"read back as {sorted(got) or 'nothing'}"))
    for link, answers in b.items():
        for x in answers:
            if not a.get(link):
                if link in shared:
                    rows.append(("added", link, code(x), "one check box for several questions"))
                    continue
                rows.append(("ADDED", link, code(x), "not in the original"))
    return rows


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("command", choices=["fill", "extract", "roundtrip"])
    ap.add_argument("input")
    ap.add_argument("-o", "--output")
    ap.add_argument("--form")
    ap.add_argument("--lang", default="de")
    args = ap.parse_args()
    if args.command == "extract":
        response, _, _, notes, pdf_only = extract(args.input)
        text = json.dumps(response, ensure_ascii=False, indent=2)
        if args.output:
            with open(args.output, "w", encoding="utf-8") as f:
                f.write(text + "\n")
        else:
            print(text)
        for n in notes:
            print("note:", n, file=sys.stderr)
        for k, v in pdf_only.items():
            print(f"only on the PDF: {k} = {v!r}", file=sys.stderr)
        return 0
    with open(args.input, encoding="utf-8") as f:
        response = json.load(f)
    form = args.form or form_of(response)
    target = args.output
    if args.command == "fill" and not target:
        raise SystemExit("fill needs -o FILLED.pdf")
    if not target:
        target = os.path.join(tempfile.mkdtemp(), "filled.pdf")
    side, q, values = fill(response, form, args.lang, target)
    print(f"{target}: {sum(1 for v in values.values() if v)} of {len(side['fields'])} fields filled")
    if args.command == "fill":
        return 0
    back, _, _, notes, _ = extract(target)
    rows = compare(response, back, side, q)
    summary = {}
    for r in rows:
        summary[r[0]] = summary.get(r[0], 0) + 1
    print(f"round trip {form} ({args.lang}): {len([r for r in rows if r[0].lower() != 'added'])} answers: "
          + ", ".join(f"{n} {k}" for k, n in summary.items()))
    for kind, link, c, why in rows:
        if kind != "kept":
            print(f"  {kind}: {link} = {c} ({why})")
    for n in notes:
        print(f"  note: {n}")
    return 1 if any(r[0] in ("LOST", "ADDED") for r in rows) else 0


if __name__ == "__main__":
    sys.exit(main())
