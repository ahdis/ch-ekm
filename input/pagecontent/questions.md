This page lists every question of the reporting forms in one table: which diseases ask it, which element of the [logical models](logical.html) defines it, where its answer ends up in the [FHIR document](document.html), what happens when the answer is "unknown" or when the question is left unanswered, and whether the question is on the [PDF form](questionnaire.html#pdf-forms) of the disease.

**Download:** [Excel (ch-ekm-questions.xlsx)](ch-ekm-questions.xlsx) · [CSV (ch-ekm-questions.csv)](ch-ekm-questions.csv). The downloads have the question and section texts in English, German, French and Italian, and two columns per disease: whether the form asks the question, and how it is on the PDF form. The Excel file also lists the shortcuts.

### How to read the table

* **Question**: the question text in English (the downloads have it in all four languages), its `linkId` in the [Questionnaires](questionnaire.html), and the condition under which the form asks it, where there is one. The table has one row per `linkId`. A question that several diseases ask has one row, with a mark in each disease's column.
* **Logical model element**: the element in `Questionnaire.item.definition`. Where a disease has its own model for a section (for example its own manifestation list), the element is given per disease.
* **FHIRPath**: where an answer is found in the FHIR document. The expressions start at the document Bundle and use the shortcuts below. A question can have more than one target, for example the AHV number or the IDN in the same field, or a vaccination row that is an Immunization for "yes" and an Observation for "no".
* **Answer "unknown"**: where an answered "unknown" goes, for questions whose form offers it. One rule applies throughout: if the target element can hold a code, "unknown" is the value `sct#261665006` "Unknown", like any other answer. If it cannot (a date, a country code, a free text), the element has no value and carries a [data-absent-reason](https://hl7.org/fhir/R4/extension-data-absent-reason.html) `asked-unknown`. The one exception is the hospitalisation: "unknown" there produces an Encounter whose `hospitalization` carries only a data-absent-reason.
* **Not answered**: what the document contains when the question is left blank. For most questions nothing is sent. The exceptions are stated, for example a vaccination row without an answer, which is reported as "unknown".
* **Disease columns**: whether the form of the disease (its Questionnaire) asks the question, and whether the question is on the disease's PDF form:
  * ✓: asked in the form and on the PDF form. This includes questions the PDF form has only in part, for example in the physician's block of free text, or with month and year only.
  * <span class="qt-no-pdf">(✓)</span>: asked in the form, not on the PDF form.
  * empty: not asked.
  * PDF: only on the PDF form, not a question of the Questionnaire. These parts, for example the signature, are listed at the end of the table.

The PDF forms are **drafts that the FOPH has not released**, see [PDF forms](questionnaire.html#pdf-forms). The downloads say for each question how it is on the PDF form, and why it is left out.

### Where the table comes from

The table is generated. The FHIRPath and the "unknown" and "not answered" texts are the `Mapping` rules of the logical models (language `text/fhirpath`). An answered "unknown" is a rule whose comment starts with `Unknown:`, an unanswered question one whose comment starts with `Not answered:`, and `ElementDefinition.meaningWhenMissing` says what a blank answer means. The logical models' *Mappings* tab shows the same rules.

Every FHIRPath is checked against the extracted example document of each disease (see [Examples](examples.html)): the answers of the example QuestionnaireResponse must be found where the expression points.

<style>
  .qt-table { font-size: 0.85em; }
  .qt-table td, .qt-table th { vertical-align: top; }
  .qt-table code { white-space: normal; word-break: break-word; }
  .qt-table .qt-note { color: #555; font-size: 0.95em; }
  .qt-no-pdf { color: #666; white-space: nowrap; }
  .qt-table .qt-section { background-color: #eef3f8; }
  /* Keep the table inside the content column: it is far wider than the column otherwise, and the
     page's own horizontal scrollbar sits at the very bottom of a long page. The text columns may
     wrap anywhere (dotted names prefer the <wbr> after each dot), and the disease columns are narrow
     tick columns with their names set vertically. */
  .qt-table td:nth-child(-n+5) { overflow-wrap: anywhere; }
  .qt-table th:nth-child(n+6) { vertical-align: bottom; padding: 6px 4px; }
  .qt-table .qt-vertical { display: inline-block; writing-mode: vertical-rl; transform: rotate(180deg);
    max-height: 9.5em; text-align: left; }
  .qt-table td:nth-child(n+6) { text-align: center; }
  /* Fixed heading, like a frozen first row in Excel: the header cells stick to the top of the window
     while the table scrolls under them (no ancestor of the table clips its overflow, which sticky
     needs). The disease names wrap onto several vertical lines (max-height above) to keep the sticky
     row low; the inset shadow draws the header's bottom border, which a collapsed table border would
     leave behind. Only the span inside a disease header is turned, not the cell, so the shadow sits
     at the bottom of every header cell alike. */
  .qt-table thead th { position: sticky; top: 0; z-index: 2; background-color: #fff; box-shadow: inset 0 -2px 0 #888; }
</style>

{% include questions-table.md %}
