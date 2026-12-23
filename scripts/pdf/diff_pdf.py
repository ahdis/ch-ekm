#!/usr/bin/env python3
"""Compare an adjusted PDF form with the generated one, and take position and wording over into the layout file.

The elements are found again by text and position (and by field name, if the form fields survived), so the PDF may
have been edited in any program.

  moved      taken over: `at` in the `adjust` block of input/pdf/layout/<form>.yaml
  reworded   taken over: `text`. A reworded question or answer option may also belong into the questionnaire or a value
             set; that is a decision for a person, so it is listed separately
  uncertain  the new text is not clearly the same element (another wording altogether, two options merged into one, an
             answer that moved to another row than its question). NOT taken over, because a check box under the wrong
             text would report the wrong code. Confirm with --pair, then it is taken over
  added, removed, struck out     reported only
  red text   listed: the reviewer marks proposals in red

Usage:  diff_pdf.py ADJUSTED.pdf [--form mpox --lang de] [--report OUT.md] [--pair ID=TEXT ...] [--apply]
  --form     needed when the PDF does not carry the form id in its properties any more
  --pair     the element ID is the one with this text in the adjusted PDF (repeatable)
  --apply    write position and wording into the layout file; then run generate_pdf.py and compare again
"""
import argparse
import json
import math
import os
import re
import sys
from difflib import SequenceMatcher

from fill_pdf import load_sidecar
from form_layout import PDF_DIR, Questionnaire, _load
from read_pdf import is_red, read

MARK = "# ---- adjust: written by scripts/pdf/diff_pdf.py --apply, the block must stay last ----"
FAR = 9.9


def norm(text):
    text = re.sub("[\u1d43\u1d47\u1d9c\u1d48]", "", text.lower())       # raised letters of footnotes
    return re.sub(r"\s+", " ", text).strip(" :.")


def likeness(a, b):
    """1 = same text, 0 = nothing in common; a shortened or extended text counts as at least 0.75."""
    a, b = norm(a), norm(b)
    alike = SequenceMatcher(None, a, b, autojunk=False).ratio()
    if min(len(a), len(b)) > 3 and (a in b or b in a):
        alike = max(alike, 0.75)
    return alike


def words(text):
    return set(re.findall(r"\w+", text.lower()))


def other_content(a, b):
    """True if words were replaced by different ones, not only corrected, shortened, added or left out."""
    def missing(xs, ys):
        return [x for x in xs if not any(x.startswith(y) or y.startswith(x) or SequenceMatcher(None, x, y).ratio() > 0.8
                                         for y in ys)]
    a, b = words(a), words(b)
    return bool(missing(a, b) and missing(b, a))


def assign(cost, limit):
    """Pairs (row, column) with the lowest total cost, each below the limit (Hungarian method)."""
    if not cost or not cost[0]:
        return []
    n, m = len(cost), len(cost[0])
    size = n + m                                         # everything may also stay without a partner
    c = [[cost[i][j] if i < n and j < m else (limit if i < n or j < m else 0.0) for j in range(size)] for i in range(size)]
    c = [[min(v, 1e6) for v in row] for row in c]
    for i in range(n):
        for j in range(m):
            if cost[i][j] >= limit:
                c[i][j] = 1e6
    u, v, p, way = [0.0] * (size + 1), [0.0] * (size + 1), [0] * (size + 1), [0] * (size + 1)
    for i in range(1, size + 1):
        p[0], j0 = i, 0
        low, used = [math.inf] * (size + 1), [False] * (size + 1)
        while True:
            used[j0] = True
            i0, delta, j1 = p[j0], math.inf, 0
            for j in range(1, size + 1):
                if not used[j]:
                    cur = c[i0 - 1][j - 1] - u[i0] - v[j]
                    if cur < low[j]:
                        low[j], way[j] = cur, j0
                    if low[j] < delta:
                        delta, j1 = low[j], j
            for j in range(size + 1):
                if used[j]:
                    u[p[j]] += delta
                    v[j] -= delta
                else:
                    low[j] -= delta
            j0 = j1
            if p[j0] == 0:
                break
        while j0:
            p[j0] = p[way[j0]]
            j0 = way[j0]
    return [(p[j] - 1, j - 1) for j in range(1, m + 1) if p[j] <= n and cost[p[j] - 1][j - 1] < limit]


class Match:
    def __init__(self, side, adjusted, confirmed=None):
        self.side = side
        self.ref = {e["id"]: e for e in side["elements"]}
        placeholders = {norm(e["text"]) for e in side["elements"] if e["kind"] == "placeholder"}
        self.new = [e for e in adjusted["elements"] if norm(e.get("text", "-")) not in placeholders]
        self.pairs = {}                                  # id -> element of the adjusted PDF
        for i, text in (confirmed or {}).items():
            hits = [e for e in self.new if self.is_text(e) and norm(e["text"]) == norm(text)]
            if i not in self.ref or len(hits) != 1:
                raise SystemExit(f"--pair {i}={text}: " + ("no such element" if i not in self.ref else f"{len(hits)} texts like this"))
            self.pairs[i] = hits[0]
        self.labels()
        self.attached("box", 30)
        self.attached("line", 60)
        self.attached("rule", 60)
        names = {e["name"]: e for e in self.new if e["kind"] == "field"}
        self.fields = {n: names.get(n) for n in side["fields"]} if names else {}
        self.extra_fields = [e for n, e in names.items() if n not in side["fields"]]

    def is_text(self, e):
        """Not a stamp, a watermark, or the raised letter of a footnote."""
        return e["kind"] == "label" and not e.get("rotated") and not (len(e["text"]) == 1 and e["size"] < 6)

    def shift(self, e):
        """How far the surroundings of an element moved: the matched neighbours, near ones and same row first."""
        sx = sy = total = 0.0
        for i, n in self.pairs.items():
            r = self.ref[i]
            d = ((r["x"] - e["x"]) / 60) ** 2 + ((r["y"] - e["y"]) / 7) ** 2
            w = 1 / (0.05 + d) ** 2
            sx, sy, total = sx + w * (n["x"] - r["x"]), sy + w * (n["y"] - r["y"]), total + w
        return (sx / total, sy / total) if total else (0.0, 0.0)

    def distance(self, r, n, shift):
        return math.hypot(n["x"] - r["x"] - shift[0], 1.5 * (n["y"] - r["y"] - shift[1]))

    def labels(self):
        ref = [e for e in self.ref.values() if self.is_text(e)]
        new = [e for e in self.new if self.is_text(e)]

        def count(es):
            out = {}
            for e in es:
                out.setdefault(norm(e["text"]), []).append(e)
            return out
        a, b = count(ref), count(new)
        done = {id(e) for e in self.pairs.values()}
        for t, es in a.items():                          # 1. a text that occurs once in both
            if len(es) == 1 and len(b.get(t, [])) == 1 and es[0]["id"] not in self.pairs and id(b[t][0]) not in done:
                self.pairs[es[0]["id"]] = b[t][0]
        rest = [e for e in ref if e["id"] not in self.pairs]
        taken = {id(e) for e in self.pairs.values()}
        free = [e for e in new if id(e) not in taken]
        cost = []                                        # 2. the others together: text and place
        for r in rest:
            s, row = self.shift(r), []
            for n in free:
                d = self.distance(r, n, s)
                alike = likeness(r["text"], n["text"])
                row.append((1 - alike) + min(d / 150, 0.6 if alike == 1 else 0.9) if alike > 0.4 or d < 8 else FAR)
            cost.append(row)
        for i, j in assign(cost, 0.95):
            self.pairs[rest[i]["id"]] = free[j]

    def before(self, e):
        """The matched label a line follows."""
        left = [r for i, r in self.ref.items() if i in self.pairs and self.is_text(r) and abs(r["y"] - e["y"]) < 4
                and r["x"] + r["w"] <= e["x"] + 2]
        return max(left, key=lambda r: r["x"], default=None)

    def attached(self, kind, limit):
        """Boxes and lines follow their label, rules their surroundings."""
        rest = [e for e in self.ref.values() if e["kind"] == kind]
        free = [e for e in self.new if e["kind"] == kind]
        cost = []
        for r in rest:
            own = r["id"].rsplit(".", 1)[0] + ".label"
            if own in self.pairs and kind == "box":
                s = (self.pairs[own]["x"] - self.ref[own]["x"], self.pairs[own]["y"] - self.ref[own]["y"])
            elif kind == "line" and self.before(r):
                left = self.before(r)
                n = self.pairs[left["id"]]
                s = (n["x"] + n["w"] - left["x"] - left["w"], n["y"] - left["y"])
            else:
                s = self.shift(r)
            cost.append([self.distance(r, n, s) + (8 if n.get("format") != r.get("format") else 0) for n in free])
        for i, j in assign(cost, limit):
            self.pairs[rest[i]["id"]] = free[j]


def doubts(m, confirmed):
    """{key: reason} for elements that may not be what the matching says."""
    out = {}
    lost = [r for i, r in m.ref.items() if i not in m.pairs and m.is_text(r)]
    for i, n in m.pairs.items():
        r, key = m.ref[i], i.rsplit(".", 1)[0]
        if r["kind"] != "label" or i in confirmed:
            continue
        if likeness(r["text"], n["text"]) < 0.6:
            out[key] = f"another text: '{r['text']}' or '{n['text']}'?"
        elif "#" in i and other_content(r["text"], n["text"]):
            out[key] = f"an answer option with another content: '{r['text']}' or '{n['text']}'?"
        elif "#" in i and norm(r["text"]) != norm(n["text"]):
            own = likeness(r["text"], n["text"])
            for j, x in m.ref.items():                   # "chronisch": the hepatitis or the cirrhosis?
                if j != i and x["kind"] == "label" and j.split("#")[0] == i.split("#")[0] \
                        and likeness(x["text"], n["text"]) > own - 0.1:
                    out[key] = f"'{n['text']}' fits '{r['text']}' and '{x['text']}'"
        for x in lost:
            new_words = words(x["text"]) - words(r["text"])
            if "#" in i and x["id"].split("#")[0] == i.split("#")[0] and new_words and new_words <= words(n["text"]):
                out[key] = f"'{r['text']}' and '{x['text']}' merged into '{n['text']}'?"
        q = key.split("#")[0] + ".label"
        if "#" in key and q in m.pairs and abs(m.ref[q]["y"] - r["y"]) < 1 and abs(m.pairs[q]["y"] - n["y"]) > 6:
            out[key] = "no longer on the row of its question"
    return out


def compare(side, adjusted, tolerance, layout_text, confirmed):
    """Changes as {'moved': [(id, from, to)], 'reworded': ..., 'added': ..., ...} and the entries for `adjust`."""
    m = Match(side, adjusted, confirmed)
    out = dict(uncertain=[], moved=[], reworded=[], resized=[], added=[], removed=[], struck=[], red=[], fields=[])
    adjust, unsure = {}, doubts(m, confirmed)
    for key, why in unsure.items():
        n = m.pairs[key + ".label" if key + ".label" in m.pairs else next(i for i in m.pairs if i.rsplit(".", 1)[0] == key)]
        out["uncertain"].append((key, why, (n["x"], n["y"])))
    for i, n in m.pairs.items():
        r = m.ref[i]
        if i.rsplit(".", 1)[0] in unsure:
            continue
        name = r.get("text") or i
        if n.get("struck"):
            out["struck"].append((i, n["text"]))
            continue
        entry = {}
        if max(abs(n["x"] - r["x"]), abs(n["y"] - r["y"])) > tolerance:
            out["moved"].append((i, name, (r["x"], r["y"]), (n["x"], n["y"])))
            entry["at"] = [round(n["x"], 1), round(n["y"], 1)]
        if r["kind"] == "label" and norm(n["text"]) != norm(r["text"]):
            out["reworded"].append((i, r["text"], n["text"], i.rsplit(".", 1)[0] in layout_text))
            entry["text"] = re.sub("[\u1d43\u1d47\u1d9c\u1d48]", "", n["text"]).strip()
        if r["kind"] == "line" and r["format"] == "text" and abs(n["w"] - r["w"]) > 3:
            out["resized"].append((i, r["w"], n["w"]))
            entry["w"] = round(n["w"], 1)
        if entry:
            adjust[i] = entry
        if r["kind"] == "label" and is_red(n["colour"]):
            out["red"].append((i, n["text"]))
    for i, r in m.ref.items():
        if i not in m.pairs and (m.is_text(r) or r["kind"] in ("box", "line", "rule")):
            out["removed"].append((i, r["kind"], r.get("text", ""), (r["x"], r["y"])))
    used = {id(n) for n in m.pairs.values()}
    for n in m.new:
        if id(n) not in used and (m.is_text(n) or n["kind"] in ("box", "line", "rule")):
            out["added"].append((n["kind"], n.get("text", ""), (n["x"], n["y"]), is_red(n["colour"]), n.get("struck")))
            if n["kind"] == "label" and is_red(n["colour"]):
                out["red"].append(("(added)", n["text"]))
    for name, n in m.fields.items():                     # a field that no longer sits on its box or line
        f = side["fields"][name]
        if n is None:
            out["fields"].append(f"{name}: form field removed")
            continue
        owner = m.pairs.get(f["owner"])
        o = m.ref[f["owner"]]
        dx, dy = (owner["x"] - o["x"], owner["y"] - o["y"]) if owner else (0.0, 0.0)
        if max(abs(n["x"] - f["x"] - dx), abs(n["y"] - f["y"] - dy)) > tolerance:
            out["fields"].append(f"{name}: form field moved to ({n['x']:.1f}, {n['y']:.1f}), apart from its box or line")
            adjust[name + ".field"] = {"at": [round(n["x"], 1), round(n["y"], 1)]}
    out["fields"] += [f"{e['name']}: new form field" for e in m.extra_fields]
    if not m.fields and side["fields"]:
        out["fields"].append("the PDF has no form fields any more; matched by text and position only")
    return out, adjust, m


def markdown(out, m, side, path, notes):
    lines = [f"# Adjusted form: {side['form']} ({side['language']})", "", f"File: `{os.path.basename(path)}`, compared "
             f"with version `{side['id']}`.", ""] + [f"- {n}" for n in notes] + [""]
    total = sum(1 for e in m.ref.values() if m.is_text(e) or e["kind"] in ("box", "line", "rule"))
    lines += [f"{len(m.pairs)} of {total} elements found again; {len(out['moved'])} moved, {len(out['reworded'])} "
              f"reworded, {len(out['resized'])} lines with another length, {len(out['added'])} added, {len(out['removed'])} "
              f"removed, {len(out['uncertain'])} uncertain, {len(out['struck'])} struck out, {len(out['red'])} red texts.", ""]

    def table(title, head, rows):
        if rows:
            lines.extend([f"## {title}", "", "| " + " | ".join(head) + " |", "|" + " --- |" * len(head)])
            lines.extend("| " + " | ".join(str(c).replace("|", "\\|") for c in r) + " |" for r in rows)
            lines.append("")

    def at(p):
        return f"{p[0]:.1f}, {p[1]:.1f}"
    table("Uncertain (not taken over; confirm with `--pair 'ID.label=TEXT'`)", ["Element", "Doubt", "Position"],
          [(i, why, at(p)) for i, why, p in out["uncertain"]])
    table("Reworded (taken over as print label)", ["Element", "Generated", "Adjusted", "Decide"],
          [(i, a, b, "" if printed else "questionnaire text: change it there too?") for i, a, b, printed in out["reworded"]])
    table("Added (not taken over)", ["Kind", "Text", "Position", ""],
          [(k, t, at(p), " ".join(w for w, on in (("red", red), ("struck out", s)) if on)) for k, t, p, red, s in out["added"]])
    table("Removed (not taken over)", ["Element", "Kind", "Text", "Position"], [(i, k, t, at(p)) for i, k, t, p in out["removed"]])
    table("Struck out (not taken over)", ["Element", "Text"], out["struck"])
    table("Red text", ["Element", "Text"], out["red"])
    if out["fields"]:
        lines.extend(["## Form fields", ""] + [f"- {f}" for f in out["fields"]] + [""])
    table("Lines with another length (taken over)", ["Element", "Generated", "Adjusted"], [(i, f"{a:.0f}", f"{b:.0f}") for i, a, b in out["resized"]])
    by_id, rows = {i: (b[0] - a[0], b[1] - a[1]) for i, _, a, b in out["moved"]}, []
    for i, t, a, b in out["moved"]:                      # a box or line that moved with its label needs no row of its own
        own, d = by_id.get(i.rsplit(".", 1)[0] + ".label"), by_id[i]
        if i.endswith(".label") or not own or max(abs(own[0] - d[0]), abs(own[1] - d[1])) > 2.5:
            rows.append((i, t if t != i else "", at(a), at(b), f"{d[0]:+.1f}, {d[1]:+.1f}"))
    table("Moved (taken over; a box or line that moved with its label is not listed)", ["Element", "Text", "From", "To", "By"], rows)
    return "\n".join(lines) + "\n"


def write_adjust(form, lang, entries):
    """Merge the entries into the `adjust` block, the last part of the layout file. The rest of the file,
    with its comments, is not touched."""
    path = os.path.join(PDF_DIR, "layout", form + ".yaml")
    with open(path, encoding="utf-8") as f:
        text = f.read()
    adjust = _load(form).get("adjust") or {}
    mine = adjust.setdefault(lang, {})
    for i, e in entries.items():
        mine[i] = {**mine.get(i, {}), **e}
    head = text.split(MARK)[0].rstrip()
    if MARK not in text and re.search(r"^adjust:", text, re.M):
        raise SystemExit(f"{path}: has an `adjust` block without the marker line; move it to the end below\n{MARK}")
    lines = [head, "", MARK, "adjust:"]
    for code in sorted(adjust):
        lines.append(f"  {code}:")
        for i, e in sorted(adjust[code].items()):
            body = ", ".join(f"{k}: {json.dumps(e[k], ensure_ascii=False)}" for k in ("at", "w", "size", "text") if k in e)
            lines.append(f"    {json.dumps(i, ensure_ascii=False)}: {{{body}}}")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    return path


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("pdf")
    ap.add_argument("--form")
    ap.add_argument("--lang", default="de")
    ap.add_argument("--report")
    ap.add_argument("--pair", action="append", default=[], metavar="ID=TEXT")
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--tolerance", type=float, default=0.75)
    args = ap.parse_args()
    adjusted, notes = read(args.pdf), []
    subject = adjusted["info"].get("Subject", "")
    known = re.fullmatch(r"([\w-]+)-(de|fr|it)-[0-9a-f]{12}", subject)
    form, lang = args.form, args.lang
    if not form:
        if not known:
            raise SystemExit("the PDF carries no form id; name the form with --form and --lang")
        form, lang = known.groups()
    side = load_sidecar(form, lang)
    if not known:
        notes.append("the PDF carries no form id: it was not generated here, or the program dropped it")
    elif subject != side["id"]:
        notes.append(f"WARNING: the PDF was made from another version ({subject}); check out that version of the sidecar first")
    if adjusted["pages"] != 1:
        notes.append(f"the PDF has {adjusted['pages']} pages, only the first is compared")
    confirmed = {}
    for pair in args.pair:
        m = re.match(r"(.+?\.(?:label|title|version))=(.+)", pair)
        if not m:
            raise SystemExit(f"--pair {pair}: write it as ID.label=TEXT")
        confirmed[m.group(1)] = m.group(2)
    # keys whose print label is set in the layout: rewording them does not concern the questionnaire
    q = Questionnaire(side["questionnaire"], lang)
    printed = set()
    for e in side["elements"]:
        if e["kind"] == "label":
            key = e["id"].rsplit(".", 1)[0]
            link, _, c = key.partition("#")
            own = q.options(link).get(c) if c and link in q.items and c != "true" else q.text(link) if link in q.items else None
            if own is None or norm(own) != norm(e["text"]):
                printed.add(key)
    out, adjust, m = compare(side, adjusted, args.tolerance, printed, confirmed)
    report = markdown(out, m, side, args.pdf, notes)
    if args.report:
        with open(args.report, "w", encoding="utf-8") as f:
            f.write(report)
        print("\n".join(notes + [next(line for line in report.split("\n") if "found again" in line), f"report: {args.report}"]))
    else:
        print(report)
    if args.apply:
        if known and subject != side["id"]:
            raise SystemExit("not applied: the PDF belongs to another version of the form")
        print(f"{len(adjust)} entries written to {write_adjust(form, lang, adjust)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
