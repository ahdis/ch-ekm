#!/usr/bin/env python3
"""Generate the table of every question of the CH EKM reporting forms.

One row per question (linkId), across all diseases:
  section and question text (en, de, fr, it), linkId, type, when it is asked, the logical-model element
  it is defined by (Questionnaire.item.definition), where it lands in the FHIR document (the
  FHIRPath of the logical model's `Mapping` rules), what an answered "unknown" and an unanswered
  question produce, and per disease whether the form asks it and whether it is on the disease's PDF form.
  After them, the parts that are only on a PDF form (ids starting with `pdf:`).

Sources (run `sushi .`, `scripts/assemble.sh` and `scripts/pdf/generate_pdf.py` first):
  input/resources/Questionnaire-ChEkmQuestionnaire<Disease>Assembled.json   the forms (one per disease
      with an extraction template) and their -de-CH / -fr-CH / -it-CH versions for the texts
  fsh-generated/resources/StructureDefinition-*.json   the logical models: the Mapping rules
      (language text/fhirpath, comment "Unknown: ..." / "Not answered: ..." for those branches) and
      ElementDefinition.meaningWhenMissing. A model that maps an element replaces the rules of its
      parent model for that element (the most specific model wins).
  input/pdf/elements/<form>-de.json   what the PDF form has of the questions (`questions`), what it leaves out and
      why (`leftOut`), and what is only on the PDF (`pdfOnly`). A disease without this file gets a plain tick.

Outputs (committed, regenerate after changing a form or a mapping):
  input/images/ch-ekm-questions.csv / .xlsx   the export (served from the IG root)
  input/includes/questions-table.md           the table on the "Questions" page (questions.md)

The CHECK (a report, it never fails the run): every FHIRPath is evaluated with
scripts/extract/evaluate-fhirpath.cjs against each disease's extracted example document
(input/resources/Bundle-ChEkmDocument<Disease>-extracted.json) and compared with the answers of the
QuestionnaireResponse it was extracted from. The report goes to stdout and to
temp/question-table-report.md.

Usage:  python3 scripts/generate-question-table.py
"""
import csv
import datetime
import glob
import html
import io
import json
import os
import re
import subprocess
import sys
import zipfile
from collections import OrderedDict

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
RES = os.path.join(ROOT, 'input', 'resources')
GEN = os.path.join(ROOT, 'fsh-generated', 'resources')
OUT_CSV = os.path.join(ROOT, 'input', 'images', 'ch-ekm-questions.csv')
OUT_XLSX = os.path.join(ROOT, 'input', 'images', 'ch-ekm-questions.xlsx')
OUT_MD = os.path.join(ROOT, 'input', 'includes', 'questions-table.md')
OUT_REPORT = os.path.join(ROOT, 'temp', 'question-table-report.md')
EVALUATOR = os.path.join(ROOT, 'scripts', 'extract', 'evaluate-fhirpath.cjs')
PDF_ELEMENTS = os.path.join(ROOT, 'input', 'pdf', 'elements')
LANGS = ['de-CH', 'fr-CH', 'it-CH']
PDF_ONLY_SECTION = {'en': 'Only on the PDF form', 'de': 'Nur auf dem PDF-Formular',
                    'fr': 'Uniquement sur le formulaire PDF', 'it': 'Solo sul modulo PDF'}
PDF_ONLY_ASKED = 'Never: the questionnaire does not ask it'
UNKNOWN = '261665006'
# A single "Ja" tick box (a `choice` bound to ChEkmYes, e.g. the previous illnesses) is checked like a
# ticked boolean: the answer is the code for "yes", the FHIRPath finds the resource it produces.
YES_TICK_BOX_VS = 'http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmYes'

# The shortcuts the Mapping rules are written with. FHIRPath over the document Bundle; a shortcut may
# use the ones above it. %targetDisease is set per question: its own `code`, else the code of its
# row's group (a vaccination row: the target disease; a previous-illness item: the illness).
SHORTCUTS = OrderedDict([
    ('composition', ("Bundle.entry.resource.ofType(Composition)", "The Composition of the document")),
    ('patient', ("%composition.subject.resolve()", "The affected person")),
    ('condition', ("%composition.section.where(code.coding.code = '29308-4').entry.resolve().ofType(Condition)",
                   "The diagnosis (section[diagnosis])")),
    ('diseaseSpecificResponse', ("%composition.section.where(code.coding.code = '29308-4').entry.resolve().ofType(QuestionnaireResponse)",
                                 "The answers without a FHIR target (section[diagnosis])")),
    ('exposure', ("%composition.section.where(code.coding.code = '29762-2').entry.resolve().ofType(Observation).where(code.coding.code = 'EXPAGNT')",
                  "The exposure (section[social-history])")),
    ('transgenderStatus', ("%composition.section.where(code.coding.code = '29762-2').entry.resolve().ofType(Observation).where(code.coding.code = '1384187000')",
                           "The answer 'no' to 'trans person' (section[social-history])")),
    ('encounter', ("%composition.encounter.resolve()", "The hospitalisation")),
    ('causeOfDeath', ("%composition.section.where(code.coding.code = '79378-6').entry.resolve()",
                      "The cause of death (section[cause-death])")),
    ('serviceRequest', ("%composition.section.where(code.coding.code = '30954-2').entry.resolve().ofType(ServiceRequest)",
                        "The laboratory request (section[laboratory])")),
    ('lab', ("%serviceRequest.performer.resolve()", "The analysing laboratory")),
    ('specimen', ("%serviceRequest.specimen.resolve()", "The sample")),
    ('seroconversion', ("%composition.section.where(code.coding.code = '30954-2').entry.resolve().ofType(Observation).where(code.coding.code = '1290194006')",
                        "The documented seroconversion (section[laboratory])")),
    ('physicianRole', ("%condition.recorder.resolve()",
                       "The treating physician's PractitionerRole (also when a broker is the author)")),
    ('practitioner', ("%physicianRole.practitioner.resolve()", "The treating physician")),
    ('organization', ("%physicianRole.organization.resolve()", "The treating physician's organisation")),
    ('vaccination', ("%composition.section.where(code.coding.code = '11369-6').entry.resolve()"
                     ".where((ofType(Immunization).protocolApplied.targetDisease | ofType(Observation).component.value.ofType(CodeableConcept)).coding.code contains %targetDisease)",
                     "The entry of section[immunization] for the question's vaccination row: an Immunization ('yes') "
                     "or a vaccination status Observation ('no', 'unknown', not answered). %targetDisease is the "
                     "code of the row's group in the form")),
    ('previousIllness', ("%composition.section.where(code.coding.code = '11348-0').entry.resolve().where(code.coding.code contains %targetDisease)",
                         "The previous illness of the question's row (section[past-illness]); %targetDisease is the "
                         "illness, the `code` of the question in the form")),
])
CONSTANTS = OrderedDict([
    ('dar', 'http://hl7.org/fhir/StructureDefinition/data-absent-reason'),
    ('exposureAddress', 'http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-ext-exposure-address'),
    ('codedString', 'http://hl7.org/fhir/StructureDefinition/iso21090-codedString'),
    ('citizenship', 'http://hl7.org/fhir/StructureDefinition/patient-citizenship'),
    ('genderIdentity', 'http://hl7.org/fhir/StructureDefinition/individual-genderIdentity'),
    ('department', 'http://fhir.ch/ig/ch-elm/StructureDefinition/ch-elm-ext-department'),
])


def load(path):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def ext(item, suffix):
    return [e for e in item.get('extension', []) if e.get('url', '').endswith(suffix)]


# ---------------------------------------------------------------------------------------------------
# Forms
# ---------------------------------------------------------------------------------------------------
def discover_diseases():
    """Every assembled root that carries an extraction template is a disease form."""
    out = []
    pdfs = {}
    for path in glob.glob(os.path.join(PDF_ELEMENTS, '*-de.json')):
        elements = load(path)
        pdfs[elements['questionnaire']] = elements
    for path in sorted(glob.glob(os.path.join(RES, 'Questionnaire-ChEkmQuestionnaire*Assembled.json'))):
        q = load(path)
        if 'templateExtract' not in json.dumps(q):
            continue
        key = re.match(r'ChEkmQuestionnaire(.+)Assembled$', q['id']).group(1)
        label = re.sub(r'^EKM:\s*', '', q.get('title', key)).replace(' (assembled)', '')
        texts = {}
        for lang in LANGS:
            lp = os.path.join(RES, f"Questionnaire-ChEkmQuestionnaire{key}-{lang}.json")
            texts[lang] = flatten(load(lp)) if os.path.exists(lp) else {}
        out.append({'key': key, 'label': label, 'q': q, 'items': flatten(q), 'texts': texts,
                    'pdf': pdfs.get(f'ChEkmQuestionnaire{key}')})
    return out


def pdf_state(d, link):
    """(state, note) of a question on the disease's PDF form: `field`, `free text`, `less exact`, `left out`, or
    None when that is not known (no PDF form, or an element list older than the questionnaire)."""
    pdf = d['pdf'] or {}
    if link in pdf.get('leftOut', {}):
        return 'left out', pdf['leftOut'][link]
    q = pdf.get('questions', {}).get(link)
    return (q['as'], q['note']) if q else (None, '')


def pdf_detail(d, link):
    """The cell of the PDF column in the downloads."""
    state, note = pdf_state(d, link)
    text = {None: 'not known', 'free text': "in the physician's free text"}.get(state, state) if d['pdf'] else ''
    if not note:
        return text
    return f'field ({note})' if state == 'field' else f'{text}: {note}'


def pdf_only_rows(diseases):
    """[(id, {text, note}, keys of the diseases whose PDF form has it)], in the order of the layout files."""
    out = OrderedDict()
    for d in diseases:
        for link, about in (d['pdf'] or {}).get('pdfOnly', {}).items():
            out.setdefault(link, (about, []))[1].append(d['key'])
    # A form lists only its own parts: put those of a later form where they belong.
    order = []
    for d in sorted(diseases, key=lambda d: -len((d['pdf'] or {}).get('pdfOnly', {}))):
        pos = 0
        for link in (d['pdf'] or {}).get('pdfOnly', {}):
            if link not in order:
                order.insert(pos, link)
            pos = order.index(link) + 1
    return [(link, *out[link]) for link in order]


def pdf_warnings(diseases, rows):
    out = []
    for d in diseases:
        if not d['pdf']:
            out.append(f"{d['label']}: no element list of a PDF form, plain ticks")
            continue
        unknown = [r['linkId'] for r in rows if d['key'] in r['per'] and pdf_state(d, r['linkId'])[0] is None]
        if unknown:
            out.append(f"{d['label']}: {', '.join(unknown)} not in the element list, run scripts/pdf/generate_pdf.py")
    return out


def flatten(q):
    """linkId -> {item, parents (list of ancestor items, root first)}."""
    out = OrderedDict()

    def walk(items, parents):
        for it in items or []:
            out[it['linkId']] = {'item': it, 'parents': parents}
            walk(it.get('item'), parents + [it])
    walk(q.get('item'), [])
    return out


def is_question(it):
    return it.get('type') not in ('group', 'display') and not any(
        e.get('valueBoolean') for e in ext(it, 'questionnaire-hidden'))


def section_of(entry):
    """The tab: the group directly under the form's root group."""
    parents = entry['parents']
    return parents[1] if len(parents) > 1 else (parents[0] if parents else None)


def answer_label(item, answer):
    for k, v in answer.items():
        if k.startswith('answer') or k.startswith('value'):
            if isinstance(v, dict):
                return v.get('display') or v.get('code')
            return json.dumps(v) if isinstance(v, bool) else str(v)
    return '?'


def enable_when(entry, items):
    """When the question is asked: its own condition and those of the groups around it."""
    parts = [c for c in (item_condition(it, items) for it in entry['parents'] + [entry['item']]) if c]
    if len(parts) > 1:
        parts = [f"({c})" if ' or ' in c else c for c in parts]
    return ' and '.join(parts)


def item_condition(it, items):
    conds = []
    for ew in it.get('enableWhen', []):
        q = items.get(ew['question'], {}).get('item', {})
        op = ew.get('operator')
        value = answer_label(q, ew)
        label = q.get('text', ew['question'])
        if op == 'exists':
            conds.append(f"{label} {'answered' if ew.get('answerBoolean') else 'not answered'}")
        else:
            conds.append(f"{label} {'=' if op == '=' else op} {value}")
    joiner = ' or ' if it.get('enableBehavior') == 'any' else ' and '
    return joiner.join(conds)


def offers_unknown(item):
    for opt in item.get('answerOption', []):
        if (opt.get('valueCoding') or {}).get('code') == UNKNOWN:
            return True
    return False


# ---------------------------------------------------------------------------------------------------
# Logical models
# ---------------------------------------------------------------------------------------------------
class Models:
    def __init__(self):
        self.by_url = {}
        for path in glob.glob(os.path.join(GEN, 'StructureDefinition-*.json')):
            sd = load(path)
            if sd.get('kind') == 'logical':
                self.by_url[sd['url']] = sd

    def chain(self, sd):
        while sd:
            yield sd
            sd = self.by_url.get(sd.get('baseDefinition'))

    def element(self, sd, rel):
        for e in sd.get('differential', {}).get('element', []):
            if e['path'] == f"{sd['type']}{'.' + rel if rel else ''}" or e['id'] == f"{sd['name']}{'.' + rel if rel else ''}":
                return e
        return None

    def lookup(self, definition):
        """(model sd, relative path, rules, meaningWhenMissing, short) for a Questionnaire.item.definition."""
        url, _, elem = (definition or '').partition('#')
        sd = self.by_url.get(url)
        if not sd:
            return None
        rel = elem.split('.', 1)[1] if '.' in elem else ''
        rules, missing, short = None, None, None
        for model in self.chain(sd):
            e = self.element(model, rel)
            if not e:
                continue
            if rules is None and e.get('mapping'):
                rules = [{'map': m['map'], 'comment': m.get('comment', ''), 'identity': m['identity']}
                         for m in e['mapping'] if m.get('language') == 'text/fhirpath']
            missing = missing or e.get('meaningWhenMissing')
            short = short or e.get('short')
        return {'sd': sd, 'rel': rel, 'rules': rules or [], 'missing': missing, 'short': short}


def classify(rule):
    c = rule['comment']
    if c.startswith('Unknown:'):
        return 'unknown', c[len('Unknown:'):].strip()
    if c.startswith('Not answered:'):
        return 'missing', c[len('Not answered:'):].strip()
    return 'value', c


# ---------------------------------------------------------------------------------------------------
# Rows
# ---------------------------------------------------------------------------------------------------
def merged_order(diseases):
    """All question linkIds: the biggest form's order, the others' questions inserted after their
    predecessor (a form's first questions, which have none, at the top)."""
    order = []
    for d in sorted(diseases, key=lambda d: -len(d['items'])):
        pos = 0
        for link, entry in d['items'].items():
            if not is_question(entry['item']):
                continue
            if link not in order:
                order.insert(pos, link)
            pos = order.index(link) + 1
    return order


def build_rows(diseases, models):
    rows = []
    for link in merged_order(diseases):
        row = {'linkId': link, 'per': OrderedDict()}
        for d in diseases:
            entry = d['items'].get(link)
            if not entry or not is_question(entry['item']):
                continue
            it = entry['item']
            info = models.lookup(it.get('definition'))
            sec = section_of(entry)
            group = entry['parents'][-1] if entry['parents'] else {}
            row['per'][d['key']] = {
                'item': it, 'info': info,
                'required': bool(it.get('required')),
                'enableWhen': enable_when(entry, d['items']),
                'targetDisease': ((it.get('code') or group.get('code') or [{}])[0]).get('code'),
                'texts': {'en': it.get('text', '')} | {l: d['texts'][l].get(link, {}).get('item', {}).get('text', '') for l in LANGS},
                'section': {'en': (sec or {}).get('text', '')} | {
                    l: d['texts'][l].get((sec or {}).get('linkId'), {}).get('item', {}).get('text', '') for l in LANGS},
                'offersUnknown': any(offers_unknown(d['texts'][l].get(link, {}).get('item', {})) for l in LANGS) or offers_unknown(it),
            }
        if row['per']:
            rows.append(row)
    # One block per section, in the order the sections first appear: a question only one form asks
    # can otherwise land after the next section of a form that does not ask it.
    sections = []
    for row in rows:
        sec = first(row, 'section')['en']
        if sec not in sections:
            sections.append(sec)
    rows.sort(key=lambda row: sections.index(first(row, 'section')['en']))
    return rows


def first(row, key):
    return next(iter(row['per'].values()))[key]


def element_label(info):
    if not info:
        return ''
    return f"{info['sd']['name']}{'.' + info['rel'] if info['rel'] else ''}"


def rule_lines(rules, kind):
    out = []
    for r in rules:
        k, text = classify(r)
        if k == kind:
            out.append((r['map'], text))
    return out


def summarise(row, diseases):
    """The cells that are the same for every disease asking the question, or per disease when not."""
    per = row['per']

    def uniform(fn):
        values = OrderedDict()
        for key, p in per.items():
            values.setdefault(fn(p), []).append(key)
        return values

    labels = {d['key']: d['label'] for d in diseases}
    elements = uniform(lambda p: element_label(p['info']))
    values = uniform(lambda p: tuple(rule_lines(p['info']['rules'] if p['info'] else [], 'value')))
    unknown = uniform(lambda p: tuple(rule_lines(p['info']['rules'] if p['info'] else [], 'unknown')))
    missing = uniform(lambda p: (p['required'], (p['info'] or {}).get('missing'),
                                 tuple(rule_lines(p['info']['rules'] if p['info'] else [], 'missing'))))
    asked = uniform(lambda p: p['enableWhen'])
    return {'labels': labels, 'elements': elements, 'values': values, 'unknown': unknown,
            'missing': missing, 'asked': asked}


def missing_text(required, meaning, rules):
    if required:
        return 'Required: the form cannot be completed without it.'
    parts = [meaning] if meaning else []
    if not parts and not rules:
        parts.append('Nothing is sent for this question.')
    return ' '.join(parts)


# ---------------------------------------------------------------------------------------------------
# Check against the examples
# ---------------------------------------------------------------------------------------------------
def answers_by_link(qr):
    out = {}

    def walk(items):
        for it in items or []:
            if it.get('answer'):
                # a repeating group (several places of exposure) has the same linkId once per group
                out.setdefault(it['linkId'], []).extend(it['answer'])
            walk(it.get('item'))
            for a in it.get('answer', []):
                walk(a.get('item'))
    walk(qr.get('item'))
    return out


def expected_values(answers):
    vals = set()
    for a in answers:
        for k, v in a.items():
            if not k.startswith('value'):
                continue
            if isinstance(v, dict):
                if v.get('code'):
                    vals.add(str(v['code']))
            elif isinstance(v, bool):
                vals.add('true' if v else 'false')
            else:
                vals.add(str(v))
    return vals


def result_values(result):
    vals = set()
    for r in result:
        if isinstance(r, dict):
            for c in r.get('coding', []) if 'coding' in r else [r]:
                if c.get('code'):
                    vals.add(str(c['code']))
            if r.get('text'):
                vals.add(r['text'])
            if r.get('reference'):
                vals.add(r['reference'])
        else:
            vals.add(str(r).lower() if isinstance(r, bool) else str(r))
    return vals


def run_check(diseases, rows):
    report = []
    totals = {'match': 0, 'differs': 0, 'missing': 0, 'not-answered': 0, 'unexpected': 0, 'no-mapping': 0,
              'error': 0, 'no-unknown-rule': 0}
    for d in diseases:
        key = d['key']
        bundle = os.path.join(RES, f'Bundle-ChEkmDocument{key}-extracted.json')
        qr_path = os.path.join(GEN, f'QuestionnaireResponse-ChEkmQuestionnaireResponse{key}.json')
        if not (os.path.exists(bundle) and os.path.exists(qr_path)):
            report.append(f"\n## {d['label']}\n\nNo example document to check against.\n")
            continue
        answers = answers_by_link(load(qr_path))
        jobs = []
        for row in rows:
            p = row['per'].get(key)
            if not p or not p['info']:
                continue
            for i, r in enumerate(p['info']['rules']):
                jobs.append({'id': f"{row['linkId']}|{i}", 'expr': r['map'],
                             'vars': {'targetDisease': p['targetDisease'] or ''}})
        proc = subprocess.run(['node', EVALUATOR], input=json.dumps({
            'bundle': bundle, 'shortcuts': {k: v[0] for k, v in SHORTCUTS.items()},
            'constants': CONSTANTS, 'jobs': jobs}), capture_output=True, text=True, cwd=ROOT)
        if proc.returncode != 0:
            sys.exit(f"evaluate-fhirpath.cjs failed (run `npm install` in scripts/extract):\n{proc.stderr}")
        results = json.loads(proc.stdout)
        lines = []
        for row in rows:
            link = row['linkId']
            p = row['per'].get(key)
            if not p:
                continue
            if not p['info'] or not p['info']['rules']:
                totals['no-mapping'] += 1
                lines.append(('no-mapping', link, 'no FHIRPath mapping on ' + (element_label(p['info']) or p['item'].get('definition', 'no definition'))))
                continue
            if p['offersUnknown'] and not rule_lines(p['info']['rules'], 'unknown'):
                totals['no-unknown-rule'] += 1
                lines.append(('no-unknown-rule', link, 'the form offers "unknown", but no mapping rule says where it goes'))
            per_rule = []
            for i, r in enumerate(p['info']['rules']):
                res = results.get(f'{link}|{i}', [])
                if isinstance(res, dict) and 'error' in res:
                    totals['error'] += 1
                    lines.append(('error', link, f"`{r['map']}`: {res['error']}"))
                    res = []
                per_rule.append((classify(r)[0], r, res))
            got = set().union(*[result_values(res) for _, _, res in per_rule]) if per_rule else set()
            exp = expected_values(answers.get(link, []))
            if exp and exp != {'false'}:
                unknown_hits = set().union(*[result_values(res) for k, _, res in per_rule if k == 'unknown']) if per_rule else set()
                ticked = exp == {'true'} or (exp == {'373066001'} and p['item'].get('answerValueSet') == YES_TICK_BOX_VS)
                if ticked and got:
                    status, note = 'match', 'ticked, present'
                elif exp & got:
                    status, note = 'match', ', '.join(sorted(exp & got))
                elif exp == {UNKNOWN} and unknown_hits:
                    status, note = 'match', 'unknown -> ' + ', '.join(sorted(unknown_hits))
                elif got:
                    status, note = 'differs', f"answered {sorted(exp)}, document has {sorted(got)[:4]}"
                else:
                    status, note = 'missing', f"answered {sorted(exp)}, but no FHIRPath finds anything"
            else:
                value_hits = set().union(*[result_values(res) for k, _, res in per_rule if k == 'value']) if per_rule else set()
                missing_hits = set().union(*[result_values(res) for k, _, res in per_rule if k == 'missing']) if per_rule else set()
                if value_hits and not (p['info']['missing'] or missing_hits):
                    status, note = 'unexpected', f"not answered, but the document has {sorted(value_hits)[:4]}"
                else:
                    status, note = 'not-answered', ('not answered: ' + ', '.join(sorted(missing_hits))) if missing_hits else 'not answered'
            totals[status] += 1
            lines.append((status, link, note))
        counts = {s: sum(1 for l in lines if l[0] == s) for s in totals}
        report.append(f"\n## {d['label']}\n\nExample `{os.path.basename(qr_path)}` -> `{os.path.basename(bundle)}`: "
                      + ', '.join(f"{v} {k}" for k, v in counts.items() if v) + '\n')
        for status in ['missing', 'unexpected', 'error', 'no-mapping', 'no-unknown-rule', 'differs', 'not-answered', 'match']:
            sel = [l for l in lines if l[0] == status]
            if sel:
                report.append(f"\n**{status}** ({len(sel)})\n")
                for _, link, note in sel:
                    report.append(f"- `{link}`: {note}")
    head = ['# Question table: mapping check', '',
            'Every FHIRPath of the logical models, evaluated against the extracted example document of each disease and '
            'compared with the answers of the QuestionnaireResponse it was extracted from.', '',
            '- **match**: the answered value is in the document where the FHIRPath points',
            '- **differs**: the FHIRPath finds something, but not the answered value (expected where extraction translates '
            'the answer, e.g. a SNOMED CT "yes" into an Encounter class)',
            '- **missing**: answered, but the FHIRPath finds nothing (a wrong path, or extraction lost the answer)',
            '- **unexpected**: not answered, but the FHIRPath finds something and no "not answered" rule or '
            'meaningWhenMissing explains it',
            '- **not-answered**: not answered in the example, so not checked',
            '- **no-mapping** / **no-unknown-rule**: the logical model lacks a FHIRPath mapping, or the form offers '
            '"unknown" without a rule saying where it goes', '',
            'Totals: ' + ', '.join(f"{v} {k}" for k, v in totals.items() if v)]
    return '\n'.join(head + report) + '\n', totals


# ---------------------------------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------------------------------
COLUMNS = (['Section (en)', 'Section (de)', 'Section (fr)', 'Section (it)',
            'Question (en)', 'Question (de)', 'Question (fr)', 'Question (it)',
            'linkId', 'Type', 'Asked when', 'Logical model element', 'FHIRPath',
            'Answer "unknown"', 'Not answered'])


def per_disease_text(groups, render, labels, total):
    """One value for all diseases, else 'Disease: value' lines."""
    if len(groups) == 1:
        return render(next(iter(groups)))
    return '\n'.join(f"{', '.join(labels[k] for k in keys)}: {render(v)}" for v, keys in groups.items())


def export_rows(rows, diseases):
    out = []
    for row in rows:
        s = summarise(row, diseases)
        labels, total = s['labels'], len(row['per'])
        p0 = next(iter(row['per'].values()))
        fp = lambda lines: '\n'.join(f"{m}" + (f"  ({c})" if c else '') for m, c in lines) or '–'
        values = {
            'Section (en)': p0['section']['en'], 'Section (de)': p0['section']['de-CH'],
            'Section (fr)': p0['section']['fr-CH'], 'Section (it)': p0['section']['it-CH'],
            'Question (en)': p0['texts']['en'], 'Question (de)': p0['texts']['de-CH'],
            'Question (fr)': p0['texts']['fr-CH'], 'Question (it)': p0['texts']['it-CH'],
            'linkId': row['linkId'],
            'Type': p0['item'].get('type', '') + (' (repeats)' if p0['item'].get('repeats') else ''),
            'Asked when': per_disease_text(s['asked'], lambda v: v or 'always', labels, total),
            'Logical model element': per_disease_text(s['elements'], lambda v: v, labels, total),
            'FHIRPath': per_disease_text(s['values'], fp, labels, total),
            'Answer "unknown"': per_disease_text(s['unknown'], fp, labels, total),
            'Not answered': per_disease_text(s['missing'], lambda v: '\n'.join(
                [missing_text(v[0], v[1], v[2])] + [f"{m}  ({c})" for m, c in v[2]]).strip(), labels, total),
        }
        for d in diseases:
            p = row['per'].get(d['key'])
            values[d['label']] = 'x' if p else ''
            values[f"PDF form: {d['label']}"] = pdf_detail(d, row['linkId']) if p else ''
        out.append(values)
    for link, about, keys in pdf_only_rows(diseases):
        values = {f'Section ({l})': t for l, t in PDF_ONLY_SECTION.items()}
        values |= {f'Question ({l})': t for l, t in about['text'].items()}
        values |= {'linkId': link, 'Asked when': PDF_ONLY_ASKED}
        note = about.get('note', '').replace('`', '')
        for d in diseases:
            if d['key'] in keys:
                values[f"PDF form: {d['label']}"] = 'only on the PDF form' + (f': {note}' if note else '')
        out.append(values)
    return out, COLUMNS + [d['label'] for d in diseases] + [f"PDF form: {d['label']}" for d in diseases]


def write_csv(records, columns):
    with open(OUT_CSV, 'w', encoding='utf-8', newline='') as f:
        w = csv.DictWriter(f, fieldnames=columns, lineterminator='\n')
        w.writeheader()
        for r in records:
            w.writerow(r)


def write_xlsx(records, columns):
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Font, PatternFill
    from openpyxl.utils import get_column_letter
    wb = Workbook()
    ws = wb.active
    ws.title = 'Questions'
    ws.append(columns)
    for r in records:
        ws.append([r.get(c, '') for c in columns])
    widths = {'Section': 18, 'Question': 34, 'linkId': 26, 'Type': 12, 'Asked when': 28,
              'Logical model element': 40, 'FHIRPath': 60, 'Answer': 40, 'Not answered': 40, 'PDF form': 30}
    for i, c in enumerate(columns, 1):
        ws.column_dimensions[get_column_letter(i)].width = next(
            (w for k, w in widths.items() if c.startswith(k)), 12)
    for cell in ws[1]:
        cell.font = Font(bold=True, color='FFFFFF')
        cell.fill = PatternFill('solid', fgColor='2F5F8A')
    for row in ws.iter_rows(min_row=2):
        for cell in row:
            cell.alignment = Alignment(wrap_text=True, vertical='top')
    ws.freeze_panes = 'J2'
    ws.auto_filter.ref = ws.dimensions
    sc = wb.create_sheet('Shortcuts')
    sc.append(['Shortcut', 'FHIRPath (from the document Bundle)', 'Meaning'])
    for k, (expr, meaning) in SHORTCUTS.items():
        sc.append([f'%{k}', expr, meaning])
    for k, url in CONSTANTS.items():
        sc.append([f'%{k}', f"'{url}'", 'Extension URL'])
    for col, w in zip('ABC', (22, 90, 60)):
        sc.column_dimensions[col].width = w
    for cell in sc[1]:
        cell.font = Font(bold=True)
    buf = io.BytesIO()
    wb.save(buf)
    # Reproducible bytes: fixed timestamps in docProps/core.xml and in the zip entries, so an
    # unchanged table does not show up as a changed file in git.
    fixed = '2026-01-01T00:00:00Z'
    src = zipfile.ZipFile(io.BytesIO(buf.getvalue()))
    with zipfile.ZipFile(OUT_XLSX, 'w', zipfile.ZIP_DEFLATED) as dst:
        for info in src.infolist():
            data = src.read(info.filename)
            if info.filename == 'docProps/core.xml':
                data = re.sub(rb'(<dcterms:(created|modified)[^>]*>)[^<]*', lambda m: m.group(1) + fixed.encode(), data)
            zi = zipfile.ZipInfo(info.filename, date_time=(2026, 1, 1, 0, 0, 0))
            zi.compress_type = zipfile.ZIP_DEFLATED
            dst.writestr(zi, data)


def md_cell(text):
    return html.escape(text).replace('|', '&#124;').replace('\n', '<br/>')


def wbr_dots(cell):
    """A break opportunity after every dot, so long dotted names (ChEkmPersonForm.surnameInitial,
    %patient.name.family) wrap at a dot in the narrow table columns rather than mid-word."""
    return cell.replace('.', '.<wbr>')


def code_lines(lines):
    return '<br/>'.join(f"<code>{wbr_dots(md_cell(m))}</code>" + (f"<br/><span class='qt-note'>{md_cell(c)}</span>" if c else '')
                        for m, c in lines) or '–'


def mark(symbol, meaning, css=''):
    """A mark with its meaning as tooltip and for screen readers."""
    return f'<span role="img" title="{meaning}" aria-label="{meaning}"{css}>{symbol}</span>'


def asked_mark(d, link):
    state, _ = pdf_state(d, link)
    if state is None:
        return mark('&#10003;', 'Asked in the form')
    if state == 'left out':
        return mark('(&#10003;)', 'Asked in the form, not on the PDF form', ' class="qt-no-pdf"')
    return mark('&#10003;', 'Asked in the form and on the PDF form')


def write_md(rows, diseases):
    out = ['<!-- GENERATED by scripts/generate-question-table.py: do not edit, re-run the script. -->', '']
    out.append('#### Shortcuts')
    out.append('')
    out.append('| Shortcut | FHIRPath (from the document Bundle) | Meaning |')
    out.append('| --- | --- | --- |')
    for k, (expr, meaning) in SHORTCUTS.items():
        out.append(f"| `%{k}` | <code>{md_cell(expr)}</code> | {md_cell(meaning)} |")
    for k, url in CONSTANTS.items():
        out.append(f"| `%{k}` | `'{url}'` | Extension URL |")
    out.append('')
    out.append('#### Questions')
    out.append('')
    short = {d['key']: d['label'] for d in diseases}
    head = ['Question', 'Logical model element', 'FHIRPath', 'Answer "unknown"', 'Not answered']
    # The disease names are set vertically by their inner span (see questions.md): turning the span
    # rather than the cell keeps the cell's borders where the other headers have theirs.
    out.append('<table class="grid qt-table"><thead><tr>' + ''.join(f'<th>{md_cell(h)}</th>' for h in head)
               + ''.join(f'<th><span class="qt-vertical">{md_cell(short[d["key"]])}</span></th>' for d in diseases)
               + '</tr></thead><tbody>')
    section = None
    for row in rows:
        s = summarise(row, diseases)
        labels = s['labels']
        p0 = next(iter(row['per'].values()))
        if p0['section']['en'] != section:
            section = p0['section']['en']
            out.append(f'<tr><td colspan="{len(head) + len(diseases)}" class="qt-section"><b>{md_cell(section)}</b></td></tr>')

        def per(groups, render):
            if len(groups) == 1:
                return render(next(iter(groups)))
            return '<br/>'.join(f"<i>{md_cell(', '.join(labels[k] for k in keys))}</i>: {render(v)}" for v, keys in groups.items())
        # English only on the page; the CSV / Excel downloads carry the texts in all four languages.
        q = f"{md_cell(p0['texts']['en'])}<br/><code>{md_cell(row['linkId'])}</code>"
        asked = per(s['asked'], lambda v: md_cell(v) if v else '')
        if asked.strip():
            q += f"<br/><span class='qt-note'>Asked when: {asked}</span>"
        elem = per(s['elements'], lambda v: wbr_dots(md_cell(v)))
        values = per(s['values'], lambda v: code_lines(v))
        unknown = per(s['unknown'], lambda v: code_lines(v))
        missing = per(s['missing'], lambda v: md_cell(missing_text(v[0], v[1], v[2])) + (('<br/>' + code_lines(v[2])) if v[2] else ''))
        flags = [asked_mark(d, row['linkId']) if d['key'] in row['per'] else '' for d in diseases]
        out.append('<tr>' + ''.join(f'<td>{c}</td>' for c in [q, elem, values, unknown, missing] + flags) + '</tr>')
    only = pdf_only_rows(diseases)
    if only:
        out.append(f'<tr><td colspan="{len(head) + len(diseases)}" class="qt-section"><b>{PDF_ONLY_SECTION["en"]}</b>: '
                   'these parts are not questions of the Questionnaire.</td></tr>')
    for link, about, keys in only:
        q = f"{md_cell(about['text']['en'])}<br/><code>{md_cell(link)}</code>"
        if about.get('note'):
            q += "<br/><span class='qt-note'>" + re.sub(r'`([^`]+)`', r'<code>\1</code>', md_cell(about['note'])) + '</span>'
        flags = [mark('PDF', 'Only on the PDF form, not asked in the form') if d['key'] in keys else '' for d in diseases]
        out.append('<tr>' + ''.join(f'<td>{c}</td>' for c in [q] + ['–'] * (len(head) - 1) + flags) + '</tr>')
    out.append('</tbody></table>')
    with open(OUT_MD, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out) + '\n')


def main():
    diseases = discover_diseases()
    models = Models()
    rows = build_rows(diseases, models)
    records, columns = export_rows(rows, diseases)
    os.makedirs(os.path.dirname(OUT_MD), exist_ok=True)
    write_csv(records, columns)
    write_xlsx(records, columns)
    write_md(rows, diseases)
    report, totals = run_check(diseases, rows)
    os.makedirs(os.path.dirname(OUT_REPORT), exist_ok=True)
    with open(OUT_REPORT, 'w', encoding='utf-8') as f:
        f.write(report)
    print(f"{len(rows)} questions, {len(diseases)} forms: {', '.join(d['label'] for d in diseases)}")
    print(f"wrote {os.path.relpath(OUT_CSV, ROOT)}, {os.path.relpath(OUT_XLSX, ROOT)}, {os.path.relpath(OUT_MD, ROOT)}")
    for d in diseases:
        states = [pdf_state(d, r['linkId'])[0] for r in rows if d['key'] in r['per']]
        print(f"  {d['label']}: {len(states)} asked, {sum(s not in (None, 'left out') for s in states)} on the PDF form, "
              f"{states.count('left out')} not on it")
    for w in pdf_warnings(diseases, rows):
        print(f'  warning: {w}')
    print('check: ' + ', '.join(f"{v} {k}" for k, v in totals.items() if v) + f"  (details: {os.path.relpath(OUT_REPORT, ROOT)})")


if __name__ == '__main__':
    main()
