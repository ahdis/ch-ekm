"""Layout of a PDF form: layout file + questionnaire -> positioned elements ("atoms") and form fields.

Used by generate_pdf.py. The layout language is described in input/pdf/README.md. No drawing here.
"""
import copy
import hashlib
import json
import os
import re

import yaml
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PDF_DIR = os.path.join(ROOT, "input", "pdf")
RESOURCES = os.path.join(ROOT, "input", "resources")
IMAGES = os.path.join(ROOT, "input", "images")
LANGS = ("de", "fr", "it")
MADE_FOR = "de"                      # the fixed positions of the layout files were set for this language

WIDTH, HEIGHT = 595.28, 841.89
LEFT, RIGHT = 68.0, 578.5            # text; the rules start a little further left
RULE_X, RULE_W = 66.7, 512.1
BOTTOM = 830.0
SIZE = 7.2
BOX = 8.5
PITCH = 14.0                         # baseline to baseline
OPTIONS_X = 150.0                    # where the answers start in an automatic block
DATE = {"date": "___/___/______", "month-year": "______/______"}
MIN_SIZE = 6.5                       # smallest font a row is reduced to when its texts do not fit
MIN_TIGHT = 0.88                     # how much closer the rows may get when the page is too short
AFTER = {"label": 4, "check": 9, "line": 8}              # space behind a cell ...
LEAST = {"label": 3, "check": 5, "line": 3}              # ... and what must remain of it
MAX_OPTIONS = 14                     # an automatic block writes longer answer lists on a line

FONT, BOLD = "LiberationSans", "LiberationSans-Bold"
pdfmetrics.registerFont(TTFont(FONT, os.path.join(PDF_DIR, "fonts", "LiberationSans-Regular.ttf")))
pdfmetrics.registerFont(TTFont(BOLD, os.path.join(PDF_DIR, "fonts", "LiberationSans-Bold.ttf")))


class LayoutError(Exception):
    pass


def text_width(text, size=SIZE, bold=False):
    return pdfmetrics.stringWidth(text, BOLD if bold else FONT, size)


# --------------------------------------------------------------------------------------------------
# Questionnaire
# --------------------------------------------------------------------------------------------------

class Questionnaire:
    """The texts, answer options and structure of one per-language questionnaire."""

    def __init__(self, root, lang):
        self.path = os.path.join(RESOURCES, f"Questionnaire-{root}-{lang}-CH.json")
        with open(self.path, encoding="utf-8") as f:
            self.resource = json.load(f)
        self.items, self.parents = {}, {}
        self._index(self.resource["item"], [])

    def _index(self, items, path):
        for i in items:
            self.items[i["linkId"]] = i
            self.parents[i["linkId"]] = path
            self._index(i.get("item", []), path + [i["linkId"]])

    def text(self, link):
        return self.items[link].get("text")

    def options(self, link):
        """{code: display}; an option without display shows its code (cantons)."""
        out = {}
        for o in self.items[link].get("answerOption", []):
            c = o.get("valueCoding") or {}
            out[c.get("code") or o.get("valueString")] = c.get("display") or c.get("code") or o.get("valueString")
        return out

    def leaves(self):
        return [k for k, i in self.items.items() if i["type"] not in ("group", "display")]


# --------------------------------------------------------------------------------------------------
# Layout file
# --------------------------------------------------------------------------------------------------

def _load(name):
    with open(os.path.join(PDF_DIR, "layout", name + ".yaml"), encoding="utf-8") as f:
        return yaml.safe_load(f)


def form_names():
    return sorted(f[:-5] for f in os.listdir(os.path.join(PDF_DIR, "layout"))
                  if f.endswith(".yaml") and f != "shared.yaml")


def _substitute(node, values):
    if isinstance(node, str):
        whole = re.fullmatch(r"\$\((\w+)\)", node)
        if whole and whole.group(1) in values:
            return copy.deepcopy(values[whole.group(1)])
        return re.sub(r"\$\((\w+)\)", lambda m: str(values.get(m.group(1), m.group(0))), node)
    if isinstance(node, list):
        return [_substitute(n, values) for n in node]
    if isinstance(node, dict):
        return {_substitute(k, values): _substitute(v, values) for k, v in node.items()}
    return node


def _expand(entries, blocks):
    """Replace {block: name, with: {...}, more keys} by the shared block; more keys override its own."""
    out = []
    for e in entries:
        if "block" in e:
            if e["block"] not in blocks:
                raise LayoutError(f"unknown block '{e['block']}'")
            block = _substitute(copy.deepcopy(blocks[e["block"]]), e.get("with", {}))
            extra = {k: v for k, v in e.items() if k not in ("block", "with")}
            if isinstance(block, dict):
                block = [block]
            elif extra:
                raise LayoutError(f"block '{e['block']}' is a list of rows and takes no other keys")
            for b in _expand(block, blocks):
                out.append({**b, **extra})
        else:
            e = dict(e)
            if "rows" in e:
                e["rows"] = _expand(e["rows"], blocks)
            out.append(e)
    return out


def _automatic_sections(q, layout):
    """Sections for a questionnaire without a hand-made layout: a shared block where there is one for
    the section, the generic rules of Compiler.automatic for the others."""
    blocks = {"laboratory": "laboratory", "course": "course", "treatingPhysician": "physician"}
    out = []
    for group in q.resource["item"][0]["item"]:
        link = group["linkId"]
        if link == "person":
            out.append({"block": "person-initials" if "surnameInitial" in q.items else "person"})
        elif link in blocks:
            out.append({"block": blocks[link], "with": {"pathogen": layout.get("pathogen", layout["title"])}})
        else:
            out.append({"id": link, "title": {"item": link}, "rows": [{"auto": link, "copies": layout.get("copies", {})}]})
    return out + [{"block": "canton"}, {"block": "footnotes"}]


# --------------------------------------------------------------------------------------------------
# Placement
# --------------------------------------------------------------------------------------------------

class Compiler:
    def __init__(self, name, lang):
        self.name, self.lang = name, lang
        self.layout = _load(name)
        shared = _load("shared")
        self.q = Questionnaire(self.layout["questionnaire"], lang)
        sections = self.layout.get("sections", "auto")
        if sections == "auto":
            sections = _automatic_sections(self.q, self.layout)
        self.sections = _expand(sections, shared["blocks"])
        self.header = {**shared["header"], **self.layout.get("header", {})}
        self.omit_shared = shared.get("omit", {})
        self.omit = self.layout.get("omit") or {}
        self.pdf_only_texts = {**shared.get("pdf-only", {}), **(self.layout.get("pdf-only") or {})}
        self.implied = [i for i in shared.get("implied", []) + self.layout.get("implied", [])
                        if i["set"].split("#")[0] in self.q.items]
        self.adjust = (self.layout.get("adjust") or {}).get(lang) or {}
        self.errors, self.warnings = [], []
        self.placed = set()           # linkIds and linkId#code
        self.stretch, self.section = {}, None
        self.columns, self.tight = {}, 1.0
        self.compile()

    # ---- texts

    def words(self, spec, where):
        """A text of the layout file in the language of the form."""
        if isinstance(spec, dict) and "item" in spec:
            return self.q.text(spec["item"]) or ""
        if isinstance(spec, dict):
            if self.lang not in spec:
                self.errors.append(f"{where}: no {self.lang} text")
                return spec.get("de", "?")
            if isinstance(spec[self.lang], bool):        # YAML reads an unquoted `no` as false
                self.errors.append(f"{where}: put the {self.lang} text in quotes")
            return str(spec[self.lang])
        return str(spec)

    # ---- atoms

    def add(self, atom_id, **atom):
        if atom_id in self.atoms:
            self.errors.append(f"{atom_id}: placed twice")
        self.atoms[atom_id] = {"id": atom_id, **atom}
        return self.atoms[atom_id]

    def label(self, atom_id, text, x, y, size=SIZE, bold=False, **more):
        return self.add(atom_id, kind="label", text=text, x=x, y=y, w=text_width(text, size, bold), size=size,
                        bold=bold, **more)

    def field(self, name, owner, **spec):
        if name in self.fields:
            self.errors.append(f"{name}: two form fields with this name")
        self.fields[name] = dict(name=name, owner=owner, **spec)

    def known(self, key):
        """linkId, code of a key; reports a key the questionnaire does not have."""
        link, _, code = key.partition("#")
        base = link.split("@")[0]
        if link.startswith("pdf:"):
            return link, code
        if base not in self.q.items:
            self.errors.append(f"{key}: not in the questionnaire")
        elif code and code != "true" and code not in self.q.options(base):
            self.errors.append(f"{key}: no such answer option")
        return link, code

    def mark(self, key):
        self.placed.add(re.sub(r"@\d+", "", key))

    def exists(self, cell):
        """An `optional` cell or row is dropped when the questionnaire does not ask the question."""
        if not cell.get("optional"):
            return True
        keys = [cell.get(k) for k in ("label", "check", "line") if cell.get(k)]
        if "cells" in cell:
            return any(self.exists({**c, "optional": True}) for c in cell["cells"] if "label" in c or "check" in c)
        return all(k.startswith("pdf:") or k.split("#")[0].split("@")[0] in self.q.items for k in keys)

    # ---- rows

    def cell(self, c, x, y):
        """Place one cell at x; returns the x for the next one."""
        x = c.get("x", x)
        size, bold = c.get("size", SIZE), c.get("bold", False)
        if "gap" in c:
            return x + c["gap"]
        if "label" in c:
            key = c["label"]
            if "text" in c:
                text = self.words(c["text"], key)
            else:
                self.known(key)
                text = self.q.text(key.split("@")[0]) if key.split("@")[0] in self.q.items else key
                text = text or ""
                text += "" if text.endswith((":", "?", ".")) else ":"
            a = self.label(key + ".label", text, x, y, size, bold)
            return self.note(c, key, a) + 4
        if "check" in c:
            key = c["check"]
            link, code = self.known(key)
            codes = c.get("codes", [code])
            for k in codes:
                if not link.startswith("pdf:"):
                    self.known(f"{link}#{k}")
                self.mark(f"{link}#{k}")
            for other in c.get("also", []):
                self.known(other)
                self.mark(other)
            self.add(key + ".box", kind="box", x=x, y=y - 6.6, w=BOX, h=BOX)
            base = link.split("@")[0]
            if "text" in c:
                text = self.words(c["text"], key)
            elif code == "true":
                text = self.q.text(base)
            else:
                text = self.q.options(base).get(code, "?") if base in self.q.items else "?"
            a = self.label(key + ".label", text, x + BOX + 3.5, y, size, bold)
            spec = dict(type="check", linkId=link, codes=codes)
            spec.update({k: c[k] for k in ("also", "when", "when-line") if k in c})
            self.field(key, key + ".box", **spec)
            return self.note(c, key, a) + 9
        if "line" in c:
            key, fmt = c["line"], c.get("format", "text")
            if "split" in c:                             # one line for several questions, with their share of it
                w = c["to"] - x if "to" in c else c.get("w", 100)
                self.add(key + ".line", kind="line", format="text", x=x, y=y + 1.0, w=w, size=size)
                start = 0.0
                for link, share in c["split"].items():
                    self.known(link)
                    self.mark(link)
                    self.field(link, key + ".line", type="text", linkId=link, span=[round(start, 3), share])
                    start += share
                return x + w + 8
            link, _ = self.known(key)
            self.mark(link)
            for k in c.get("covers", []):
                self.mark(k)
            if fmt in DATE:
                w = text_width(DATE[fmt], size)
            else:
                w = c["to"] - x if "to" in c else c.get("w", 100)
            self.add(key + ".line", kind="line", format=fmt, x=x, y=y + 1.0, w=w, size=size)
            if c.get("field", True):
                parts = {"date": ("day", "month", "year"), "month-year": ("month", "year")}.get(fmt)
                spec = dict(type="text", linkId=link)
                spec.update({k: c[k] for k in ("from",) if k in c})
                for p in parts or (None,):
                    self.field(f"{key}#{p}" if p else key, key + ".line", **spec, **({"part": p} if p else {}))
            return x + w + 8
        raise LayoutError(f"cell without label, check, line or gap: {c}")

    def note(self, c, key, atom):
        end = atom["x"] + atom["w"]
        if "note" in c:
            n = self.label(key + ".note", c["note"], end + 0.5, atom["y"] - 2.6, 5.0)
            end = n["x"] + n["w"]
        return end

    def cell_width(self, c):
        return self.cell_end({k: v for k, v in c.items() if k != "x"}, 0)

    def cell_end(self, c, x):
        keep = self.atoms, self.fields, self.errors, self.placed
        self.atoms, self.fields, self.errors, self.placed = {}, {}, [], set()
        end = self.cell(c, x, 0)
        self.atoms, self.fields, self.errors, self.placed = keep
        return end

    def row(self, r, y, first):
        """Place one row below y (the last baseline); returns its last baseline."""
        if "auto" in r:
            for generated in self.automatic(r):
                y = self.row(generated, y, False)
            return y
        if not self.exists(r):
            return y
        y = r["y"] if "y" in r else y + (r.get("h", PITCH) * self.tight if not first else 0)
        if "area" in r:
            key = r["area"]
            link, _ = self.known(key)
            self.mark(link)
            for k in r.get("covers", []):
                if k in self.q.items:
                    self.mark(k)
            h = r["height"] + (self.stretch.get(self.section, 0) if r.get("stretch") else 0)
            x = r.get("x", LEFT)
            self.add(key + ".area", kind="area", x=x, y=y - 6, w=r.get("w", RIGHT - x), h=h, section=self.section)
            self.field(key, key + ".area", type="area", linkId=link,
                       **({"covers": [k for k in r["covers"] if k in self.q.items]} if "covers" in r else {}))
            return y - 6 + h
        cells = [c for c in r.get("cells") or [] if self.exists(c)]
        x, start, behind = r.get("x", LEFT), None, None
        if not r.get("wrap"):
            for n, line in enumerate(self.fit(cells, x)):
                y += PITCH - 1 if n else 0
                for c in line:
                    x = self.cell(c, x, y)
            return y
        for c in cells:
            if r.get("wrap"):
                if "x" in c:
                    c = {**c, "x": self.column(c["x"], behind)}
                x0 = c.get("x", x)
                if start is None and "check" in c:
                    start = x0
                if start is not None and x0 + self.cell_width(c) - 9 > RIGHT:
                    c = {k: v for k, v in c.items() if k != "x"}
                    x, y = start, y + r.get("pitch", 13)
            x = self.cell(c, x, y)
            behind = self.behind(c, x)
        return y

    # ---- fitting: the texts of one language can be longer than the columns of the layout file

    @staticmethod
    def kind(c):
        return next((k for k in AFTER if k in c), None)

    def behind(self, c, x):
        """(end of the cell, first place for the next one), from what cell() returned."""
        k = self.kind(c)
        return (x - AFTER[k], x - AFTER[k] + LEAST[k]) if k else (x, x)

    def column(self, x, behind):
        """Where a cell with the fixed position x starts: moved right if the cell before it reaches into it. The
        other rows of the section that use the same position move with it."""
        key = (self.section, x)
        at = self.columns.get(key, x)
        if behind and at < (behind[0] + 1.5 if self.lang == MADE_FOR else behind[1] - 0.01):
            at = behind[1]
            self.columns[key] = at
        return at

    def fit(self, cells, x):
        """The cells as one or more lines that fit: moved right behind a longer text, moved back from the right margin,
        lines shortened, a smaller font (not below MIN_SIZE), at last continued on a new line. Cells that fit as they
        are stay untouched."""
        placed, behind, at, fits = [], None, x, True
        for c in cells:
            if "x" in c:
                moved = self.column(c["x"], behind)
                fits = fits and moved == c["x"]
                c = {**c, "x": moved}
            start = c.get("x", at)
            at = self.cell_end(c, start)
            behind = self.behind(c, at)
            placed.append(c)
        if not cells or behind[0] <= RIGHT + 3.5 and (fits or all(self.length(c) is None or self.length(c) >= self.least(c) for c in placed)):
            return [placed if not fits else cells]
        size = SIZE
        while size >= MIN_SIZE - 0.01:
            line = self.squeeze(placed, x, size)
            if line:
                return [line]
            size -= 0.1
        for n in range(len(cells) - 1, 0, -1):           # continue on a new line, under the first answer
            if self.kind(cells[n]) != "line" and (head := self.squeeze(placed[:n], x, SIZE)):
                first = next((c["x"] for c in head if "check" in c), OPTIONS_X)
                rest = [{**cells[n], "x": first}] + [{k: v for k, v in c.items() if k not in ("x", "to")} for c in cells[n + 1:]]
                return [head] + self.fit(rest, first)
        return [placed]                                  # does not fit: check_geometry reports it

    @staticmethod
    def length(c):
        """The length of a write-in line that may be shortened; None for anything else."""
        if "line" not in c or c.get("format", "text") in DATE:
            return None
        return c["to"] - c["x"] if "to" in c and "x" in c else c.get("w", 100)

    @staticmethod
    def least(c):
        """The shortest a write-in line may get."""
        return 30 if "to" in c else min(30, c.get("w", 100))

    def squeeze(self, cells, x, size):
        """The cells in this font size between x and the right margin, or None."""
        cells = [c if c.get("size", SIZE) < size else {**c, "size": size} if size < SIZE else c for c in cells]
        spans, at = [], x                                # [start, end, shortest length, least space behind]
        for c in cells:
            if spans and "x" in c:
                at = max(c["x"], spans[-1][1] + spans[-1][3])
            elif "x" in c:
                at = c["x"]
            k = self.kind(c)
            length = self.length({**c, "x": at} if "to" in c else c)
            if length is not None:
                length = max(length, self.least(c))
                spans.append([at, at + length, max(self.least(c), 0.6 * length), LEAST[k]])
            else:
                end = self.cell_end({**c, "x": at}, at) - AFTER[k]
                spans.append([at, end, end - at, LEAST[k]])
            at = spans[-1][1] + AFTER[k]
        limit = RIGHT + 1
        for s in reversed(spans):
            if s[1] > limit:
                over = s[1] - limit
                shorter = min(over, s[1] - s[0] - s[2])
                s[1] = limit
                s[0] -= over - shorter
            limit = s[0] - LEAST["check"]
        if spans[0][0] < cells[0].get("x", x) - 0.01:
            return None
        return [{**{k: v for k, v in c.items() if k != "to"}, "x": round(s[0], 2),
                 **({"w": round(s[1] - s[0], 2)} if self.length({**c, "x": s[0]}) is not None else {})}
                for c, s in zip(cells, spans)]

    # ---- automatic rows

    def automatic(self, spec):
        """Rows for the questions of a group, by general rules: short answer lists as check boxes, the rest as
        write-in lines, questions packed next to each other while they fit."""
        copies = spec.get("copies", {})
        rows, line, used = [], [], 0.0

        def flush():
            nonlocal line, used
            if line:
                rows.append({"cells": line})
            line, used = [], 0.0

        def put(cells):
            nonlocal used
            width = sum(self.cell_width(c) for c in cells)
            if line and LEFT + used + width > RIGHT:
                flush()
            if used:
                cells[0] = {**cells[0], "x": LEFT + used}
            line.extend(cells)
            used += width + 4

        def walk(items, suffix):
            for i in items:
                link = i["linkId"]
                key = link + suffix
                if link in self.omit or link in self.omit_shared:
                    continue
                if i["type"] == "group":
                    flush()
                    n = copies.get(link, 1)
                    if i.get("text"):                    # a short heading starts the first row of its questions
                        heading = [{"label": key}]
                        if self.cell_width(heading[0]) < 140 and i.get("item"):
                            put(heading)
                        else:
                            rows.append({"cells": heading})
                    if i.get("repeats") and link not in copies:
                        self.warnings.append(f"{link}: may repeat, one copy on the form (set `copies`)")
                    for k in range(1, n + 1):
                        walk(i.get("item", []), suffix if k == 1 else f"@{k}")
                        flush()
                    continue
                opts = self.q.options(link)
                head = [{"label": key}] if i.get("text") else []
                if i["type"] == "boolean":
                    put([{"check": key + "#true"}])
                elif i["type"] in ("choice", "open-choice") and 0 < len(opts) <= MAX_OPTIONS:
                    cells = head + [{"check": f"{key}#{c}"} for c in opts]
                    if i["type"] == "open-choice":
                        cells.insert(len(head), {"line": key, "w": 110})
                    if sum(self.cell_width(c) for c in cells) > RIGHT - LEFT:
                        flush()
                        w = self.cell_width(head[0]) if head else 0
                        if LEFT + w < OPTIONS_X:
                            cells[len(head)]["x"] = OPTIONS_X
                        rows.append({"cells": cells, "wrap": True})
                    else:
                        put(cells)
                else:
                    fmt = "date" if i["type"] == "date" else "text"
                    w = 28 if i["type"] == "integer" else 120
                    put(head + [{"line": key, "format": fmt, "w": w}])

        walk(self.q.items[spec["auto"]].get("item", []), "")
        flush()
        return rows

    # ---- page

    def place_header(self):
        h = self.header
        self.add("header.logo", kind="placeholder", x=37, y=28, w=160, h=38, text=self.words(h["logo"], "logo"))
        for n, (key, y, bold) in enumerate([("department", 35.7, False), ("office", 48.7, True), ("division", 57.7, False)]):
            self.label(f"header.{key}", self.words(h[key], key), 242.3, y, 7.5, bold)
        self.add("header.office-use", kind="frame", x=453.3, y=27.4, w=124.7, h=44.2, dashed=True)
        self.label("header.year", str(h["year"]), 443, 52, 9, colour="#808080", rotated=True)
        word = self.words(h["leave-empty"], "leave-empty")
        self.label("header.leave-empty", word, 450.5, max(58, 25 + text_width(word, 6)), 6, rotated=True)
        title, subtitle = self.words(self.layout["title"], "title"), self.words(h["subtitle"], "subtitle")
        room = 453.3 - 8 - text_width(subtitle, 10) - 10 - 66.6
        self.label("header.title", title, 66.6, 98.5, min(20, max(11, 20 * room / text_width(title, 20, True))), True)
        x = max(242.1, self.atoms["header.title"]["x"] + self.atoms["header.title"]["w"] + 10)
        self.label("header.subtitle", subtitle, x, 98.5, 10)
        lines = self.words(self.layout.get("deadline", h["deadline"]), "deadline").split("\n")
        size = min(8, 8 * (RIGHT - 453.3) / max(text_width(line, 8) for line in lines))
        for n, line in enumerate(lines):
            a = self.label(f"header.deadline-{n + 1}", line, 453.3, 84 + 9.7 * n, size)
        self.label("header.deadline.note", "a", a["x"] + a["w"] + 0.5, a["y"] - 3.4, 5.5)

    def place(self):
        self.atoms, self.fields, self.placed = {}, {}, set()
        self.errors, self.warnings = [], []
        self.place_header()
        y = self.header.get("body", 110.0)
        self.section_ends = []
        for s in self.sections:
            self.section = s["id"]
            if "y" in s:
                if y > s["y"] + 0.5:
                    self.errors.append(f"section {s['id']}: starts at {s['y']}, the section above ends at {y:.1f}")
                y = s["y"]
            top = y
            if s.get("rule", True):
                self.add(f"{s['id']}.rule", kind="rule", x=RULE_X, y=y, w=RULE_W)
            y += s.get("title-offset", 9.8)
            first = True
            if "title" in s:
                a = self.label(f"{s['id']}.title", self.words(s["title"], s["id"]), LEFT, y, SIZE, True)
                x = a["x"] + a["w"] + 8
                for c in s.get("beside", []):
                    x = self.cell(c, x, y)
                first = False
            for r in s.get("rows", []):
                y = self.row(r, y, first)
                first = False
            y += s.get("after", 5.0)
            self.section_ends.append((s["id"], top, y))
        self.label("footer.version", str(self.layout.get("version", self.header["year"])), 578.5, 836.0, 6, align="right")
        a = self.atoms["footer.version"]
        a["x"] -= a["w"]
        return y

    def settle(self):
        """Place everything, again until no column has to move any more."""
        for _ in range(12):
            before = dict(self.columns)
            end = self.place()
            if self.columns == before:
                break
        return end

    def compile(self):
        end = self.settle()
        while end > BOTTOM and self.tight > MIN_TIGHT:   # rows a little closer, before giving up on one page
            self.tight = round(self.tight - 0.01, 2)
            end = self.settle()
        free = []                     # sections with a `stretch` area: fill up to the next section with a fixed y,
        for i, s in enumerate(self.sections):                               # or share what is left on the page
            following = [n for n in self.sections[i + 1:] if "y" in n]
            if any(r.get("stretch") for r in s.get("rows", [])):
                if following and following[0] is self.sections[i + 1]:
                    self.stretch[s["id"]] = max(0, following[0]["y"] - self.section_ends[i][2])
                elif not following:
                    free.append(s["id"])
        for section in free:
            self.stretch[section] = max(0, min((BOTTOM - end) / len(free), 40.0))
        if self.stretch:
            end = self.place()
        self.end = end
        if end > BOTTOM + 0.5:
            self.errors.append(f"the content does not fit one page: it ends at {end:.1f} pt, the limit is {BOTTOM:.0f} "
                               f"({end - BOTTOM:.0f} pt or {(end - BOTTOM) / PITCH:.1f} rows too many)")
        self.apply_adjustments()
        self.place_fields()
        self.check_coverage()
        self.check_geometry()
        self.questions = {} if self.errors else self.on_form()
        self.only_on_pdf = self.pdf_only()

    def apply_adjustments(self):
        """`adjust`: what was taken over from an adjusted PDF, by atom id, for this language."""
        tops = {a["id"]: a["y"] for a in self.atoms.values() if a["kind"] == "rule"}
        before = {i: (a["x"], a["y"], a["w"]) for i, a in self.atoms.items()}
        for atom_id, change in self.adjust.items():
            if atom_id.endswith(".field"):
                continue
            a = self.atoms.get(atom_id)
            if a is None:
                self.errors.append(f"adjust: {atom_id} is not on the form any more")
                continue
            if "text" in change:
                a["text"] = change["text"]
            if "size" in change:
                a["size"] = change["size"]
            if "text" in change or "size" in change:
                a["w"] = text_width(a["text"], a["size"], a.get("bold", False))
            if "at" in change:
                a["x"], a["y"] = change["at"]
            if "w" in change:
                a["w"] = change["w"]
            a["adjusted"] = True
        for i, a in self.atoms.items():                  # the raised letter of a footnote follows its text
            left = i.endswith(".mark.label")
            owner = (i.replace(".mark.label", ".label") if left else "header.deadline-3" if i == "header.deadline.note"
                     else i[:-5] + ".label" if i.endswith(".note") else None)
            if owner in self.atoms and i not in self.adjust:
                (x, y, w), o = before[owner], self.atoms[owner]
                a["x"] += o["x"] - x + (0 if left else o["w"] - w)
                a["y"] += o["y"] - y
        for a in self.atoms.values():                    # a free-text area has no drawing a reviewer could move: it
            rule = f"{a.get('section')}.rule"            # follows its section and ends above the next element
            if a["kind"] != "area" or a.get("adjusted") or not (self.adjust.get(rule) or {}).get("at"):
                continue
            a["y"] += self.atoms[rule]["y"] - tops[rule]
            below = [b["y"] - (b["size"] if b["kind"] == "label" else 0) for b in self.atoms.values()
                     if b["kind"] in ("label", "box", "rule") and b["y"] > a["y"] + 10
                     and b["x"] < a["x"] + a["w"] and b["x"] + b["w"] > a["x"]]
            a["h"] = min(below, default=BOTTOM) - 2 - a["y"]

    def place_fields(self):
        for name, f in self.fields.items():
            a = self.atoms[f["owner"]]
            if a["kind"] == "box":
                box = (a["x"], a["y"], a["w"], a["h"])
            elif a["kind"] == "area":
                box = (a["x"], a["y"], a["w"], a["h"])
            elif "part" in f:
                pattern = DATE[a["format"]]
                groups = [m.span() for m in re.finditer("_+", pattern)]
                parts = ("day", "month", "year") if a["format"] == "date" else ("month", "year")
                s, e = groups[parts.index(f["part"])]
                x0 = a["x"] + text_width(pattern[:s], a["size"])
                box = (x0, a["y"] - 9.5, text_width(pattern[s:e], a["size"]), 10)
            else:
                start, share = f.get("span", (0, 1))
                box = (a["x"] + start * a["w"], a["y"] - 9.5, share * a["w"], 10)
            f["x"], f["y"], f["w"], f["h"] = box
            change = self.adjust.get(name + ".field")
            if change:
                f["x"], f["y"] = change["at"]
        for atom_id in self.adjust:
            if atom_id.endswith(".field") and atom_id[:-6] not in self.fields:
                self.errors.append(f"adjust: {atom_id} is not on the form any more")

    # ---- checks

    def check_coverage(self):
        """Every question and every answer option is on the form, implied, or left out with a reason."""
        for i in self.implied:
            self.known(i["set"])
            self.mark(i["set"])
        for key in self.omit:
            self.known(key)
            if key in self.placed:
                self.errors.append(f"omit: {key} is on the form")
        omitted = {**self.omit_shared, **self.omit}
        self.left_out = {}
        for link in self.q.leaves():
            opts = self.q.options(link)
            with_codes = [c for c in opts if f"{link}#{c}" in self.placed]
            if link in self.placed or f"{link}#true" in self.placed:
                continue
            if with_codes:
                for c, display in opts.items():
                    if c in with_codes:
                        continue
                    if f"{link}#{c}" in omitted:
                        self.left_out[f"{link}#{c}"] = omitted[f"{link}#{c}"]
                    else:
                        self.errors.append(f"{link}#{c} ({display}): answer option neither on the form nor in `omit`")
            elif link in omitted:
                self.left_out[link] = omitted[link]
            else:
                self.errors.append(f"{link} ({self.q.text(link)}): question neither on the form nor in `omit`")

    def check_geometry(self):
        rects = []
        for a in self.atoms.values():
            if a.get("rotated") or a["kind"] in ("placeholder", "frame", "area"):
                continue
            if a["kind"] == "label":
                for ch in a["text"]:
                    if ord(ch) not in pdfmetrics.getFont(FONT).face.charToGlyph:
                        self.errors.append(f"{a['id']}: the font has no '{ch}'")
                r = (a["x"], a["y"] - 0.72 * a["size"], a["x"] + a["w"], a["y"] + 0.1 * a["size"])
            elif a["kind"] == "box":
                r = (a["x"], a["y"], a["x"] + a["w"], a["y"] + a["h"])
            else:
                r = (a["x"], a["y"] - 0.3, a["x"] + a["w"], a["y"] + 0.3)
            if r[0] < 30 or r[2] > RIGHT + 3.5 or r[1] < 15 or r[3] > HEIGHT - 4:
                self.errors.append(f"{a['id']}: outside the page margins (x {r[0]:.0f} to {r[2]:.0f}, y {r[3]:.0f})")
            rects.append((a, r))
        self.check_fields([(a, r) for a, r in rects if a["kind"] in ("label", "box")])
        rects.sort(key=lambda t: t[1][1])
        for i, (a, r) in enumerate(rects):
            for b, s in rects[i + 1:]:
                if s[1] >= r[3]:
                    break
                dx, dy = min(r[2], s[2]) - max(r[0], s[0]), min(r[3], s[3]) - max(r[1], s[1])
                if dx > 0.8 and dy > 0.8:
                    msg = f"{a['id']} and {b['id']} overlap"
                    # A position the reviewer chose is taken as it is, but reported.
                    (self.warnings if a.get("adjusted") or b.get("adjusted") else self.errors).append(msg)

    def check_fields(self, drawn):
        """No form field covers another one, a text or the check box of another field, or leaves the margins."""
        fields = [(n, f, (f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])) for n, f in self.fields.items()]

        def overlap(r, s):
            return min(r[2], s[2]) - max(r[0], s[0]) > 0.8 and min(r[3], s[3]) - max(r[1], s[1]) > 0.8
        for i, (n, f, r) in enumerate(fields):
            owner = self.atoms[f["owner"]]
            found = [f"field {n} and field {m} overlap" for m, _, s in fields[i + 1:] if overlap(r, s)]
            found += [f"field {n} and {a['id']} overlap" for a, s in drawn if a is not owner and overlap(r, s)]
            if r[0] < 30 or r[2] > RIGHT + 3.5 or r[1] < 15 or r[3] > HEIGHT - 4:
                found.append(f"field {n}: outside the page margins")
            (self.warnings if self.adjust else self.errors).extend(found)

    def smallest(self):
        """The smallest font of the texts, without the raised letters of footnotes."""
        return min(a["size"] for a in self.atoms.values() if a["kind"] == "label" and len(a["text"]) > 1)

    # ---- result

    def on_form(self):
        """{linkId: {as, note}} of every question on the form: as a `field`, as `free text` (part of a block of text) or
        `less exact` than the questionnaire asks it (the note says how). Read by generate-question-table.py."""
        out, fields = {}, list(self.fields.values())
        for link in self.q.leaves():
            if link in self.left_out:
                continue
            own = [f for f in fields if f["linkId"].split("@")[0] == link]
            boxes = [f for f in fields if any(k.split("#")[0] == link for k in f.get("also", []))]
            less, notes = [], []
            if not own and not boxes:
                block = [f for f in fields if link in f.get("covers", [])]
                if block:
                    out[link] = {"as": "free text", "note": ""}
                else:
                    self.errors.append(f"{link}: on the form, but no form field holds its answer")
                continue
            parts = {f["part"] for f in own if "part" in f}
            if parts and "day" not in parts:
                less.append("month and year only")
            others = sorted({k.split("#")[0] for f in own for k in f.get("also", [])} | {f["linkId"] for f in boxes})
            if others:
                less.append(f"one check box for this question and {', '.join(others)}")
            for codes in dict.fromkeys(tuple(f["codes"]) for f in own if len(f.get("codes", [])) > 1):
                less.append(f"one check box for {' and '.join(codes)}")
            missing = [k.split("#")[1] for k in self.left_out if k.startswith(link + "#")]
            if missing:
                less.append(f"without the answer options {', '.join(missing)}")
            for i in self.implied:
                k, _, c = i["set"].partition("#")
                if k == link and not any(c in f.get("codes", []) for f in own):
                    display = next(o["valueCoding"].get("display", c) for o in self.q.items[k]["answerOption"]
                                   if o.get("valueCoding", {}).get("code") == c)
                    notes.append(f"no check box for '{display}', it follows from {' or '.join(i['when'])}")
            if any(self.q.items[p].get("repeats") for p in self.q.parents[link]):
                places = len({f["linkId"] for f in own})
                notes.append(f"room for {places} {'entry' if places == 1 else 'entries'}")
            out[link] = {"as": "less exact" if less else "field", "note": "; ".join(less + notes)}
        return out

    def pdf_only(self):
        """{pdf: id: {text, note}} of what can be filled in on the PDF and is not in the questionnaire."""
        ids = {f["linkId"] for f in self.fields.values()}
        ids |= {i.rsplit(".", 1)[0] for i, a in self.atoms.items() if a["kind"] == "line"}      # signature: no form field
        ids = {i for i in ids if i.startswith("pdf:")}
        for i in sorted(ids - set(self.pdf_only_texts)):
            self.errors.append(f"{i}: only on the PDF, but not described under `pdf-only` in the layout file")
        return {i: d for i, d in self.pdf_only_texts.items() if i in ids}

    def sidecar(self):
        elements = []
        for a in self.atoms.values():
            elements.append({k: round(v, 2) if isinstance(v, float) else v for k, v in a.items() if k != "adjusted"})
        fields = {}
        for name, f in self.fields.items():
            fields[name] = {k: round(v, 2) if isinstance(v, float) else v for k, v in f.items() if k != "name"}
        body = dict(form=self.name, language=self.lang, questionnaire=self.layout["questionnaire"],
                    implied=self.implied, elements=elements, fields=fields, leftOut=self.left_out)
        digest = hashlib.sha256(json.dumps(body, ensure_ascii=False, sort_keys=True).encode()).hexdigest()[:12]
        # Outside the digest: they describe the form for the question table and do not change the PDF.
        return {"id": f"{self.name}-{self.lang}-{digest}", **body, "questions": self.questions, "pdfOnly": self.only_on_pdf}
