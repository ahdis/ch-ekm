# PDF forms

`scripts/pdf/generate_pdf.py` makes a fillable one-page PDF per disease in German, French and Italian from the per-language questionnaire
(`input/resources/Questionnaire-*-{de,fr,it}-CH.json`) and the layout file of this folder.

| Path | Content |
| --- | --- |
| `layout/<form>.yaml` | one form: title, sections, questions left out, adjustments |
| `layout/shared.yaml` | header, blocks used by several forms, questions left out on all forms |
| `elements/<form>-<lang>.json` | generated: every element with id, text and position, and the form fields with their linkId. Needed to read a filled or an adjusted PDF, and for the "Questions" page (`questions`, `leftOut`, `pdfOnly`); commit it together with the PDF |
| `fonts/` | Liberation Sans (SIL Open Font License), same widths as Arial |
| `../images/ch-ekm-form-<form>-<lang>.pdf` | generated: the form, served from the root of the IG |

Install once: `python3 -m venv .venv && .venv/bin/pip install -r scripts/pdf/requirements.txt`.

## Commands

```bash
.venv/bin/python scripts/pdf/generate_pdf.py                 # all forms and languages; --lang fr for one, --guide lists what is left out and why
.venv/bin/python scripts/pdf/generate_pdf.py mpox --release --out /tmp   # without the draft stamp
.venv/bin/python scripts/pdf/fill_pdf.py fill RESPONSE.json -o filled.pdf
.venv/bin/python scripts/pdf/fill_pdf.py extract filled.pdf -o response.json
.venv/bin/python scripts/pdf/fill_pdf.py roundtrip RESPONSE.json          # what the form keeps and what it cannot hold
.venv/bin/python scripts/pdf/test_feedback.py                # test of the comparison below
```

The generator writes no PDF when the content does not fit one page, when elements overlap or leave the margins, or when
a question or answer option of the questionnaire is neither on the form nor listed under `omit` with a reason.

## Languages

A form has one layout file for all languages. Its positions were set for German; where a French or Italian text is
longer, the generator makes the row fit, in this order:

1. what follows is moved to the right; rows of the same section that use the same `x` move with it
2. from the right margin back to the left, and write-in lines are shortened (not below 60 % or 30 pt)
3. a smaller font for the row, from 7.2 pt down to 6.5 pt
4. the rest of the row continues on a new line
5. if the page is then too long, all rows move closer, down to 88 % of their distance

In German a row is only changed when elements would touch, so that reviewed positions stay. What still does not fit
is an error.

A French or Italian form is only written when it has the same questions, parts left out, reasons, form fields and
`pdf:` parts as the German one. A filled form is read back with the questionnaire of its own language.

Texts that are not in the questionnaires are in the layout files as `{de: , fr: , it: }`. The French and Italian ones
follow the FOPH's published forms (https://www.bag.admin.ch/infreporting) where those have the same text; the others are
draft translations. Put `"no"` in quotes: YAML reads it as false otherwise.

## Taking over an adjusted PDF

A reviewer may move and reword elements in any PDF editor. Then:

1. `diff_pdf.py adjusted.pdf --report /tmp/diff.md` and read the report. If the PDF no longer carries the id of the
   form, add `--form mpox --lang de`.
2. Elements under "Uncertain" are not taken over: a check box under the wrong text would report the wrong code. Confirm
   one with `--pair 'manifestation#95324001.label=text in the adjusted PDF'`.
3. The same command with `--apply` writes position and wording into the `adjust` block of the layout file.
4. `generate_pdf.py`, then `diff_pdf.py` again: nothing moved or reworded should be left.

An adjusted French or Italian PDF changes that language only: its entries go under `fr` or `it` in the `adjust` block.

Added and removed elements are reported only. A reworded question or answer changes the PDF, not the questionnaire;
the report marks those texts, because the questionnaire or a value set may have to follow.
Compare with the version the PDF was made from: if the layout has changed since, check out the older `elements` file.

## Layout language

Positions are points from the top left of the page (A4: 595 x 842); `y` of a text is its baseline.

- **Section**: `id`, `title`, `rows`; optional `y` (fixed position of its rule), `after` (space below), `beside` (cells next to
  the title). `sections: auto` builds all sections from the questionnaire, with shared blocks where there are any.
- **Row**: `cells`; optional `h` (distance to the row above), `y`, `wrap: true` (continue on the next line). `area` is a
  free-text field with `height`, and `stretch: true` lets it take the space that is left. `{auto: linkId}` places the
  questions of a group by general rules.
- **Cell**, with optional `x`:
  - `{label: linkId}`: the question text; `text` replaces it on the PDF
  - `{check: "linkId#code"}`: check box and text of an answer option (`#true` for a boolean). `codes` = one box for
    several codes, `also` = the same box for other questions, `when` / `when-line` = a box ticked because of another answer
  - `{line: linkId, w: 100}` or `to: 578`: write-in line; `format: date` or `month-year`; `split` = one line for several
    questions
- **Block**: `{block: name, with: {...}}` inserts a block of `shared.yaml` and fills in its `$(...)`.
- **Texts** come from the questionnaire. Texts that are only on the PDF have `{de: , fr: , it: }`.
- Keys starting with `pdf:` are not in the questionnaire (cantonal physician, signature date, ...). They can be filled in, but
  they are not part of a QuestionnaireResponse.
- `pdf-only`: name (en, de, fr, it) and optional `note` of every `pdf:` part, for the "Questions" page. Required.
- `omit`: linkId or `linkId#code` with the reason, which the downloads of the "Questions" page show. `implied`: an answer that follows from others.
- `adjust`: per language and element id, `at: [x, y]`, `text`, `w`. Written by `diff_pdf.py`, may be corrected by hand; it must
  stay the last block of the file.
