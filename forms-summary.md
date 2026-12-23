# forms-summary.md — SDC Questionnaires for CH EKM

Analysis of the **Smart Forms** project (`../smart-forms`) and a plan for building the
CH EKM reporting forms as **modular FHIR SDC Questionnaires**, starting with Gonorrhoea.

---

## 1. The viewer: Smart Forms (CSIRO)

Smart Forms (`../smart-forms`) is an open-source, React/TypeScript reference
implementation of the HL7 **Structured Data Capture (SDC)** IG, FHIR **R4**. We use it as
the renderer for the CH EKM forms.

> **Two deployments — do not conflate them.** This document refers to both:
>
> | | **CSIRO's** (upstream) | **ours** |
> | --- | --- | --- |
> | Renderer / app | https://smartforms.csiro.au | https://smartforms.ahdis.ch |
> | FHIR Forms Server | `https://smartforms.csiro.au/api/fhir` | `https://smartforms.ahdis.ch/api/fhir` |
> | Server software | HAPI 8.10.0 | **HAPI 8.8.0, patched** — `hapi-fhir:8.8.0-pr8260-pr8371` (since 2026-09-09, see §9) |
> | Role | reference / playground / prototyping | demo for CH EKM questionnaires  |
>
> Statements below about HAPI's `$assemble` / `$populate` describe **CSIRO's** server; we do not use
> those operations on ours. Statements about HAPI *storing* the extraction template describe stock
> HAPI — ours carries the two fixes for exactly that (§9).
> `scripts/upload-questionnaire.sh` defaults to our server; the `$assemble` and `$populate`
> scripts do not call either one (both run the reference libraries locally).

What it gives us:
- **Renderer library** `@aehrc/smart-forms-renderer` (npm) — embeds a `Questionnaire` →
  interactive form → `QuestionnaireResponse` in any React app.
- **Hosted app/playground**: https://smartforms.csiro.au (load local questionnaires
  un-launched) and a **Storybook** of every supported item type / SDC behaviour.
- **Docs**: `../smart-forms/documentation/docs/` (also https://smartforms.csiro.au/docs).
- **SDC operation microservices** (each a TS package + an Express service + Docker image):
  | Operation | Package | Service | Purpose |
  | --- | --- | --- | --- |
  | `$assemble` | `packages/sdc-assemble` | `services/assemble-express` | merge a **modular** questionnaire + its sub-questionnaires into one |
  | `$populate` | `packages/sdc-populate` | `services/populate-express` | pre-fill answers from FHIR data |
  | `$extract`  | `packages/sdc-template-extract` | *(in-app library)* | turn a `QuestionnaireResponse` back into FHIR resources via **template-based** extraction (see §8) |

> **`extract-express` is *not* what we use.** That service implements the *StructureMap-based*
> `$extract` (it only proxies to an external `StructureMap/$transform`) and is **deprecated**
> (unmaintained after 2025‑07‑01). Template-based extraction lives in the
> `@aehrc/sdc-template-extract` npm library (`inAppExtract()` / `extract()`), which Smart Forms
> runs in-app — there is no hosted `$extract` endpoint.

Hosted endpoints (for prototyping):
- Assemble: `https://smartforms.csiro.au/api/fhir/Questionnaire/$assemble` — **no longer used
  by our build** (see the switch below); kept here as a reference/fallback endpoint.

> **`/api/fhir` is the FHIR server, the other path is the web app.** On CSIRO's deployment the
> Forms Server the renderer reads from (and that `$assemble`/`$populate` live on) is at
> **`https://smartforms.csiro.au/api/fhir`**, while the bare **`https://smartforms.csiro.au/fhir`**
> path is the **renderer single-page app** (served from S3/CloudFront) — a `PUT` there
> returns the SPA's `index.html` with HTTP 200, not a FHIR response. Ours splits the same way,
> with the app at the host root: `https://smartforms.ahdis.ch/` is the renderer,
> `https://smartforms.ahdis.ch/api/fhir` is the patched HAPI. Always upload to `/api/fhir` (see §9).
>
> **CSIRO's endpoint is HAPI, not the TS microservices.** `smartforms.csiro.au/api/fhir/metadata`
> reports **HAPI FHIR Server 8.10.0**, so *their* hosted `$assemble`/`$populate` are HAPI's
> operations, not the `sdc-assemble`/`sdc-populate` Express services in the table above (those are
> the *reference* implementations / what Smart Forms runs in-app). This matters for both
> `$assemble` (see next) and `$populate` FHIRPath support (see §10). We call **neither** operation on
> our server either — we run both locally with the reference libraries.

**We assemble LOCALLY with the SDC reference library `@aehrc/sdc-assemble`** (via
`scripts/assemble/assemble.cjs`, wrapped by `scripts/assemble-gonorrhoea.sh`) — the same engine the
Smart Forms renderer runs in-app, and a sibling of the local `$populate` / `$extract` wrappers
(`scripts/populate/`, `scripts/extract/`; all CJS for the same `fhirpath` directory-import reason,
§8/§10). The wrapper builds a `canonical → Questionnaire` index from `fsh-generated/resources` and
supplies it through the library's `fetchQuestionnaireCallback` (returning a searchset `Bundle`
whose `entry[0].resource` is the child), so **no FHIR server and no upload step are needed**.

> **Why we moved off CSIRO's hosted HAPI `$assemble` (2026-07).** HAPI requires **every**
> questionnaire it processes — the root **and every child** — to carry the `item[0].item` group
> nesting; a **groupless leaf** sub-questionnaire (top-level items not wrapped in a group) is
> rejected with `HTTP 400 — "Root questionnaire does not have a valid item."` The `@aehrc/sdc-assemble`
> reference engine is more lenient: `getCanonicalUrls` returns `[]` (no error) for a child without
> `item[0].item`, so a groupless leaf just contributes its items directly. We rely on this so the
> **person leaves stay flat** (no wrapping group) and merge into one flat group in the assembled
> form. Trade-off: the committed assembled artifact is produced offline by the reference engine
> rather than a hosted server (equivalent output, and it is the engine the renderer uses anyway).
>
> **Assembler patch (patch-package) — recursion + arbitrary-depth placeholders (2026-07).** The
> stock `@aehrc/sdc-assemble` reference engine has **three** gaps we patch, applied to `dist/index.cjs`
> + `dist/index.js` via **patch-package** (`scripts/assemble/patches/@aehrc+sdc-assemble+2.0.2.patch`,
> replayed by the `postinstall` hook) and regenerated from a matching source build in
> **`../smart-forms/packages/sdc-assemble`** (source + tests changed there too):
> 1. **Recursion write-back bug.** `assembleQuestionnaire` discarded the recursive result
>    (`for (let subquestionnaire of subquestionnaires) { … subquestionnaire = assembled }` reassigns
>    the loop variable, not the array element), so a child that is itself modular was spliced in
>    **un-assembled** — nested/recursive modular never flattened. Fixed with an index loop
>    (`subquestionnaires[i] = assembled`).
> 2. **Recursive placeholder discovery.** `getCanonicalUrls` scanned only `item[0].item` (one level)
>    and did not descend into nested groups. It now walks the whole form-item tree **depth-first**, so
>    a `subQuestionnaire` placeholder **inside a wrapper group** (e.g. a `person` group) is discovered.
> 3. **Match-based (not positional) replacement.** `propagateProperties` replaced `item[0].item`
>    **by position**, assuming every entry was a placeholder — so real (non-placeholder) content
>    interleaved among placeholders was clobbered and nested placeholders were never replaced. It now
>    rebuilds the item tree recursively, replacing **each placeholder wherever it sits (any depth)**
>    and keeping regular items and wrapper groups in place.
>
> With all three, `subQuestionnaire` placeholders work **at any depth and interleaved with regular
> content**: a disease root can hold a `person` **group** whose children are placeholders, sibling
> placeholders next to it, and recurse into modular children — all flatten in one pass. This is why
> the Gonorrhoea root now **inlines the person group directly** (no separate aggregator — see §4/§6).
>
> **Upstream:** the one-line write-back fix (part 1) is aehrc/smart-forms PR
> **[#1998](https://github.com/aehrc/smart-forms/pull/1998)**. Parts 2–3 (recursive discovery +
> match-based replacement) are additional changes on the same `sdc-assemble` source, with new
> coverage — a nested-wrapper-group assemble test, nested-`getCanonicalUrls` tests, and a strengthened
> recursion test that fails on `main` (`assemble.test.ts` / `canonical.test.ts` / `propagate.test.ts`,
> 128 passing) — to be folded into / follow that PR. Until it ships in a released
> `@aehrc/sdc-assemble`, keep the local patch; bump the version and drop it once released.
>
> **The one requirement that still holds:** every questionnaire (root and each modular child) must
> have a **top-level form group at `item[0]` with children** (`item[0].item`) — `getCanonicalUrls`
> still starts from `parentQuestionnaire.item[0].item` and errors on the root if it is absent (returns
> `[]` for a child, so a groupless leaf still contributes its items directly, see above). Placeholders
> may now sit anywhere **under** that group, at any nesting depth, mixed with real content.

> **matchbox / CSIRO's HAPI as fallbacks.** matchbox (`test.ahdis.ch/matchbox/fhir`) and CSIRO's
> HAPI both implement `Questionnaire/$assemble` and accept a nested-group root (matchbox wants
> `Content-Type: application/fhir+json` + an SDC `Parameters{questionnaire}` body; the CSIRO Express
> service wants `application/json` + a bare/wrapped `Questionnaire`). Both share HAPI's stricter
> group requirement above, so neither assembles our groupless leaves — use the local engine.

### Supported building blocks (relevant to us)
- **Item types**: `group`, `display`, `string`, `text`, `boolean`, `date`, `dateTime`,
  `integer`, `decimal`, `choice`, `open-choice`, `quantity`, `reference`, `attachment`,
  `url`, `time` (one `.mdx` per type under `documentation/docs/components/`).
- **Answer sources**: `answerOption` (inline) or `answerValueSet` (canonical → expanded by
  a terminology server). Our value sets already exist in `input/fsh/terminology/`.
- **itemControl** extension: `drop-down`, `radio-button`, `check-box`, `autocomplete`.
  `choiceOrientation` controls horizontal/vertical layout.

  > **`tab-container` puts the sections in a tab strip on the left.** Put
  > `itemControl = tab-container` on the **top-level form group** (`item[0]`, the one
  > `RuleSetQrHeader` builds — rule set `RuleSetQrLevel1TabContainer`); every child of that group
  > then becomes one tab: person / manifestation-group / exposure / treatingPhysician. Only a
  > *top-level* item is inspected (`FormTopLevelItem` → `isTabContainer`), and on narrow screens the
  > same structure falls back to a collapsible accordion (`FormBodyCollapsible`).
  > Tab labels come from `sdc-questionnaire-shortText` and fall back to `item.text`
  > (`getShortText(qItem) ?? getItemTextToDisplay(qItem)`), so each section carries a short label via
  > `RuleSetQrLevel1ShortText` / `RuleSetQrLevel2ShortText` — translated the same way as `item.text`
  > and baked into the language previews by `build-lang-questionnaire.py` (`localize_short_text`).
  > **Caveat:** `$assemble` *replaces* a `subQuestionnaire` placeholder with the child's items, so a
  > section that is a placeholder (treatingPhysician) must carry its shortText on the **child's own
  > root group**, not on the placeholder.
  > `tab-container` is not in the R4 `questionnaire-item-control` code system (frozen at 4.0.1; added
  > in a later version) → the coding carries `version = 5.4.0` (the FHIR Extensions pack the IG
  > depends on), otherwise the IG Publisher reports an "Unknown code" error per questionnaire.
  > Reference: [Smart Forms storybook, tab container](https://smartforms.csiro.au/storybook/?path=/story/sdc-9-1-2-rendering-control-appearance-itemcontrol-group--tab-container)

  > **A single tick-box is a `choice`, not a `boolean`.** A `boolean` item renders as a Yes/No
  > radio pair, and even with `itemControl = check-box` the renderer puts the item **label in the
  > left label column and the box on the right** (`ItemFieldGrid` + `BooleanItem`) — nothing in the
  > questionnaire changes that. For a check-box style "☐ label" on one line, use a `choice` item
  > with `repeats = true`, `itemControl = check-box` and **one** `answerOption`, and give the item
  > **no `text`** (the option label is the visible text). `repeats` also fixes the un-tick
  > semantics: un-ticking **removes** the answer, whereas a boolean check-box leaves `false`
  > behind — so `enableWhen`/extraction can gate on `exists()` instead of `= true`.
  > Prefer `answerOption.valueString` over `valueCoding` for such form-only labels: a Coding is
  > terminology-validated, so "Schweiz/Liechtenstein (CH/LI)" on `iso3166#CH` raises a *Wrong
  > Display Name* warning per language file. Inline option labels are translated via
  > `translation` extensions on the `_valueString` sibling, baked in by
  > `scripts/build-lang-questionnaire.py` (`localize_answer_options`).
  > Live example: the Manifestationsbeginn "Unbekannt" box (the note below), with the option from
  > a value set rather than an inline `valueString`. The "Wo" group's `exposureWhereUnknown` used the
  > shape too, until the precise location was merged into a single `open-choice` item (see the next
  > note), which is the better answer when the alternative is free text.

  > **Manifestationsbeginn: the date with an "Unbekannt" tick box under it (issue #41).**
  > `ChEkmQuestionnaireManifestationBeginUnknown` replaced the separate "Manifestationsbeginn
  > unbekannt: ja / nein" question with
  > `Manifestationsbeginn [Datum]` and, directly under the field, `[ ] Unbekannt`:
  > - The box is the single-option tick box of the previous note, with the option from a value set:
  >   `choice`, `check-box`, no `text`, `answerValueSet = ChEkmUnknown` (sct#261665006, de/fr/it from
  >   the supplement, pre-expanded into one `answerOption` by the language builder). `repeats` is
  >   not needed: Smart Forms un-ticks a single-select check-box by removing the answer too. Its
  >   "Clear" link appears only once the box is ticked.
  > - The box carries `enableWhen manifestationBeginDate exists = false`: entering a date removes
  >   it, so a date and "unknown" are never answered together, without a validation message (an
  >   item-level `targetConstraint` worked but its red text under the box was rejected, §11). The
  >   gate is on the box rather than on the date so the "Manifestationsbeginn" label never goes
  >   away. The extraction lets the date win anyway (§8), in case a renderer keeps the disabled
  >   box's answer.
  > - **One line was tried and dropped.** A one-row `grid` gives
  >   `Manifestationsbeginn | [Datum] | [ ]`, but Smart Forms always draws the grid's header row
  >   (`Datum | unbekannt`, the item texts, which it also uses to match cells to columns) and shows
  >   a boolean check-box's text to screen readers only. SDC has no item control or extension that
  >   puts two questions on one line without a table (`collapsible` folds a group open/closed,
  >   nothing more). R5 `answerConstraint = optionsOrType` does not fit either: answerOption values
  >   must have the item's type, so a `date` item cannot offer a coded "unknown"; neither Smart Forms
  >   nor LHC-Forms supports it anyway. One line needs a renderer change.

  > **"Manifestationen vorhanden?" in front of a list of manifestations (issue #38).** A form gets
  > this question only when it offers a list (Hepatitis C, invasive pneumococcal disease, Mpox,
  > Chikungunya). Gonorrhoea has no list and keeps symptomatic / asymptomatic (§3).
  > - `manifestationPresent`: `choice`, radio buttons, `ChEkmManifestationPresence` (ja / keine /
  >   unbekannt), not required. As boxes of the repeating list, "Keine" and "Unbekannt" could be ticked
  >   together with a finding.
  > - `manifestation` is shown for "ja" and is `required` then; `manifestationOther` repeats that
  >   condition (`enableBehavior = all`).
  > - The onset is hidden for "keine" and stays for "ja", "unbekannt" and while the question is
  >   unanswered. Its module is shared with Gonorrhoea, so the condition sits on an unlabelled group
  >   `manifestationBegin` around the module's placeholder. "Not none" is written as
  >   `exists = false` OR `= yes` OR `= unknown`: `!=` is not met by an unanswered question.
  > - The labels "Keine" / "Aucune" / "Nessuna" of sct#373572006 are designations in the value set. tx
  >   ranks them below the supplement and the Swiss Edition ("Ohne vorliegenden klinischen Befund"),
  >   so the language builder applies a value set's own designations last; the supplement repeats them.

  > **A dropdown that also takes free text = `open-choice` (R4).** Smart Forms renders every
  > open-choice item control *other than* `autocomplete` / `check-box` / `radio-button` as `Select`
  > (`getOpenChoiceControlType`), and both Select fields — answerOption and answerValueSet — are MUI
  > `Autocomplete` with **`freeSolo`**: typing commits the text on blur, picking commits the option.
  > So a single widget covers "type a value, or choose one of these". The `openLabel` extension is a
  > *different* pattern (a separately labelled "Andere:" box beside radios/checkboxes) and is only
  > supported on those two item controls — it is not needed for, and does not apply to, the Select
  > variant. R5's `answerConstraint` is not implemented here; stay on R4 `open-choice`.
  >
  > **The predefined options must be `valueCoding`, not `valueString`.** Free text arrives as
  > `answer.valueString`, so a string option is indistinguishable from a user typing that same word.
  > With a Coding the QuestionnaireResponse splits cleanly and extraction can branch on
  > `ofType(string)` vs `ofType(Coding)`. Live example: the "Wo" group's `exposureWherePreciseLocation`
  > (free text, or `ChEkmUnknown` = sct#261665006 → a `_city` data-absent-reason). Translations come
  > from the CodeSystem supplement rather than `_valueString` translation extensions, so this also
  > sidesteps the *Wrong Display Name* warning that a hand-written Coding display would raise.
- **Behaviour**: `enableWhen` / `enableBehavior` (conditional display, e.g. show a free-text
  field only when "other" is chosen, or grey out a date when "unknown" is ticked),
  `required`, `repeats`, `readOnly`, `initial`.
- **SDC extensions** (per component docs): `enableWhenExpression`, `calculatedExpression`,
  `answerExpression`, `answerOptionsToggleExpression`, `hidden`, `preferredTerminologyServer`.
- **Pre-population** (`docs/sdc/population.mdx`): expression-based via `launchContext`,
  `x-fhir-query` `variable`, `itemPopulationContext`, `initialExpression`,
  `calculatedExpression`. Useful later to pre-fill patient data from the CIS.

---

## 2. Modular questionnaires & `$assemble`

This is the mechanism for the "modular questionnaire, assemble the final one" goal.

**Concept** (SDC *Modular Questionnaire*,
http://hl7.org/fhir/uv/sdc/modular.html):

- A **sub-questionnaire** is a normal, standalone, reusable `Questionnaire` that declares
  itself assemblable with the **assemble-expectation** extension:
  ```json
  {
    "url": "http://hl7.org/fhir/uv/sdc/StructureDefinition/sdc-questionnaire-assemble-expectation",
    "valueCode": "assemble-child"
  }
  ```
- A **root / modular** `Questionnaire` carries
  `meta.profile = http://hl7.org/fhir/uv/sdc/StructureDefinition/sdc-questionnaire-modular`
  and, wherever a sub-questionnaire's content should appear, a placeholder **`display`
  item** with the **subQuestionnaire** extension pointing at the child's canonical url
  (optionally `|version`):
  ```json
  {
    "linkId": "person",
    "type": "display",
    "text": "Sub-questionnaire ... not available. Unable to display all questions.",
    "extension": [{
      "url": "http://hl7.org/fhir/uv/sdc/StructureDefinition/sdc-questionnaire-subQuestionnaire",
      "valueCanonical": "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePerson|0.0.1"
    }]
  }
  ```
- Calling **`$assemble`** on the root replaces each placeholder with the child's `item`s
  (and merges contained resources, extensions, launchContexts), producing one flat
  **assembled** questionnaire that Smart Forms renders. The assembler fetches children via
  a `fetchQuestionnaireCallback` (our local wrapper resolves them from `fsh-generated/resources`;
  see §1), checks for duplicate `linkId`s / `enableWhen` collisions, and propagates properties —
  including a child's questionnaire-level `variable` (e.g. the Person `homeOrFirstAddress` address
  variable is moved onto the assembled form group, staying in scope for `zipCode`/`city`/`canton`).

Reference behaviour is in `packages/sdc-assemble/src/test/assemble.test.ts` and
`fetchSubquestionnaires.test.ts` — good fixtures to copy when shaping our resources. Engine notes
(see §1 for detail): with our patch-package fix, `subQuestionnaire` placeholders may sit **anywhere
under the `item[0]` form group — at any nesting depth and interleaved with real content** (recursive
discovery + match-based replacement), and **nested/recursive** modular children flatten correctly
(the discarded-recursion bug is fixed). The only remaining rule: each questionnaire needs a top-level
form group at `item[0]` with children.

**Why modular for CH EKM**: the report sections (Person, Manifestation, Exposure,
Treating physician, Laboratory) recur across organisms. Each becomes a reusable
sub-questionnaire; each disease's root questionnaire assembles the subset it needs (plus
disease-specific value-set bindings).

---

## 3. logical models, not the form layout

| Logical model | Target profile |
| --- | --- |
| `ChEkmGonorrhoeaPersonForm` (← `ChEkmPersonForm`) | `ChEkmPatientInitials` |
| `ChEkmGonorrhoeaManifestationForm` (← `ChEkmManifestationForm`) | `ChEkmConditionGonorrhoea` |
| `ChEkmGonorrhoeaExposureForm.transmission` (← `ChEkmExposureForm`) | `ChEkmExposureGonorrhoea` |
| `ChEkmTreatingPhysicianPractitionerForm` | `ChEkmPractitionerTreatingPhysician` |
| `ChEkmTreatingPhysicianOrganizationForm` | `ChEkmOrganizationTreatingPhysician` |

### Field-by-field mapping (Gonorrhoea green sections)

**Person** (`ChEkmGonorrhoeaPersonForm`):
| Item | linkId | type | Binding / note |
| --- | --- | --- | --- |
| Initiale Name | `surnameInitial` | string | required (1..1) |
| Initiale Vorname | `givennameInitial` | string | required (1..1) |
| Geburtsdatum | `dateOfBirth` | date | required |
| AHV-Nr. / IDN (FL) | `ahvn13OrIdn` | string | `regex = "^[0-9]{13}$"` (§11); one field for the AHV number and the Liechtenstein IDN (issue #45) |
| Nationalität | `nationality` | choice | `ChEkmCountryCodes` |
| PLZ/Wohnort | `zipCode`, `city` | string | |
| Land | `country` | choice | `ChEkmCountryCodes` |
| Kanton | `canton` | open-choice | eCH-0007 canton abbreviations, preferred |
| Administratives Geschlecht | `administrativeGender` | choice | `ChEkmPatientAdministrativeSex` (female/male only, #32) |
| trans Person | `genderIdentity` | choice | `ChEkmTransPerson` (Nein / trans man / trans woman, #32, #35) — trans → `Patient.extension[genderIdentity]`, Nein → `ChEkmObservationTransgenderStatus` |

> This is the harmonised **initials** person block of the FOPH form harmonisation; the sex / trans
> question is agreed (administrative sex female / male, plus "trans Person" for the NAPS pathogens
> only — invasive pneumococcal disease does not ask it). The **full-name** forms (Mpox, Hepatitis C)
> ask name and given name instead of the initials, and add street, phone and e-mail
> (`ChEkmQuestionnairePersonContact`, §4). Still open there: whether a "Herkunftsland" is asked in
> addition to the nationality, and for which pathogens.

**Manifestation** (`ChEkmGonorrhoeaManifestationForm`):
| Item | linkId | type | Binding / note |
| --- | --- | --- | --- |
| Manifestationen | `manifestation` | choice, single, radio | `ChEkmGonorrhoeaManifestationFormChoice` (2 options) |
| Manifestationsbeginn – Datum | `manifestationBeginDate` | dateTime | |
| Manifestationsbeginn – unbekannt | `manifestationBeginUnknown` | choice (`ChEkmUnknown`), `check-box`, no text | the "Unbekannt" box under the date; disabled once a date is entered (issue #41) |

> **Decision (2026-06-09) — Manifestationen reduced to 2 options.** The form shows only
> **symptomatic / asymptomatic** (radio, single-select), not the broad SNOMED list.
> A dedicated 2-concept form value set **`ChEkmGonorrhoeaManifestationFormChoice`** was
> added (`$sct#264931009 "Symptomatic (qualifier value)"` and
> `$sct#84387000 "Asymptomatic (finding)"`); `264931009` was also added to the broad
> clinical `ChEkmGonorrhoeaManifestation` so the form codes are a true **subset** of the
> profile's `Condition.evidence.code` binding. Because the form answer is itself a valid
> `evidence.code`, **no ConceptMap is required** — it is an identity pass-through. The
> previous free-text `manifestationOther` item was removed (no "other" option in scope).
> The FOPH form harmonisation confirmed symptomatic / asymptomatic for Gonorrhoea (the site of the
> swab is already a mandatory part of the lab report). Still open there: whether the
> Manifestationsbeginn is asked at all; the form asks it today.
>
> **Open:** the example [`ChEkmConditionExample-Gonorrhoea`](input/fsh/examples/Gonorrhoea/ChEkmBundleGonorrhoea.fsh)
> still uses `evidence.code = $sct#15628003` (the disease code) rather than `264931009`
> for "symptomatic". Left unchanged pending decision (semantics: `264931009` is the
> cleaner manifestation/evidence code, distinct from `Condition.code`).

**Transmission / Wie** (`ChEkmGonorrhoeaExposureForm.transmission`):
| Item | linkId | type | Binding / note |
| --- | --- | --- | --- |
| Sexualkontakt – Geschlecht | `exposureHowSexualContactPartner` | choice | `ChEkmExposureSexualContactPartner` (female / male / unknown, #32) |
| Art der Beziehung | `exposureHowRelationshipType` | choice | `ChEkmExposureRelationshipType` (fester / nicht fester Partner, Angebot / Inanspruchnahme von bezahltem Sex) |
| *Mpox only (#44):* Andere Übertragungswege | `exposureHowContactRoute` | choice (radio) | `ChEkmExposureContactRoute` (Kontakt als Medizinal- / Pflegepersonal, Kontakt im Haushalt) → `ChEkmExposure.component[contactRoute]` |
| *Mpox only (#44):* Kontakt mit laborbestätigtem Mpox-Fall | `exposureHowConfirmedCaseContact` | choice | `ChEkmYesNoUnknown` → `component[confirmedCaseContact]` |
| anderer Übertragungsweg | `exposureHowOtherTransmission` | string | |
| unbekannt | `exposureHowUnknown` | boolean | |
| *Mpox only (#48), last block of the Exposition:* Berufliche Tätigkeit > Tätigkeitsbereich | `occupation` > `occupationalActivity` | group > choice (radio, vertical) | `ChEkmExposureOccupationalActivity` (five groups of `ChEkmOccupationalActivity` + `sct#261665006` unknown) → `ChEkmExposure.component[occupationalActivity]` |

> **"Berufliche Tätigkeit" (#48) is in the model, not in the disease-specific response.** The answer
> is coded and evaluated by the FOPH, so it has a FHIR target: a component of the Exposure, like the
> #44 contacts (module `ChEkmQuestionnaireMpoxOccupationalActivity`, extraction
> `RuleSetComponentExposureOccupationalActivity`). The disease-specific QuestionnaireResponse stays
> reserved for questions without one. The five answers are LOCAL codes although SNOMED CT has
> occupations: they are groups cut by "how close is the contact with other people", SNOMED CT matches
> two of them exactly, one half-way and two not at all, and its hierarchy makes "Personal services
> occupation" the parent of "Sex worker" — see the comment on `ChEkmOccupationalActivity`.

> **The "Wie" items are rule sets (#44).** "Andere Übertragungswege" offers its two contacts as radio
> buttons (one is picked, like "Art der Beziehung"; no "unbekannt"), so the picked code of
> `ChEkmContactRoute` is the value of one component; "Kontakt mit laborbestätigtem Mpox-Fall" stays a
> ja / nein / unbekannt question of its own. `ChEkmQuestionnaireExposureHow.fsh` defines
> `RuleSetQrExposureHowSexualContact`, `RuleSetQrExposureHowContacts(form, case×4)` and
> `RuleSetQrExposureHowOtherUnknown`; the shared module inserts the first and last, Mpox's own module
> `ChEkmQuestionnaireExposureHowMpox` all three (the contacts sit in the middle of the group, which
> `$assemble` cannot do conditionally — the Impfstatus pattern). Same linkIds in both modules. The
> contacts extract via `RuleSetComponentExposureContacts` into component slices of the BASE
> `ChEkmExposure`, so another disease reuses form, slices and extraction by writing one module like
> Mpox's with its own form model and case label.

> **State of the FOPH form harmonisation (2026-10):** that "Wie" is asked is agreed, its details are
> not. The four relationship types are P&P's proposal. The partner's sex offers "unbekannt" as in
> NASURE's proposal (`sct#261665006`); whether it also offers "anderes" (P&P's alternative) is open,
> as is whether Gonorrhoea asks Exposition "Wo" at all — the form does not assemble it today.

**Treating Physician** (`ChEkmQuestionnaireGonorrhoeaTreatingPhysician`, two sub-groups). linkIds are
prefixed `physician*` / `org*` so they stay unique across the assembled form (the Person section
already uses `zipCode`/`city`; `$assemble` rejects duplicate linkIds). All items are `string`.
Pre-population reads a single `%user` launch context — the treating physician's
**PractitionerRole** — and resolves its `practitioner`/`organization` references; see §10.

| Sub-group | Item | linkId | card. | initialExpression source |
| --- | --- | --- | --- | --- |
| Practitioner | Vorname | `physicianGivenname` | 1..1 | `%user.practitioner.resolve().name.first().given.first()` |
| Practitioner | Name | `physicianSurname` | 1..1 | `%user.practitioner.resolve().name.first().family` |
| Practitioner | Adresse | `physicianStreetLine` | 0..1 | `%user.practitioner.resolve().address.where(use='work').combine(…).first().line.first()` |
| Practitioner | PLZ | `physicianZipCode` | 1..1 | …`.first().postalCode` |
| Practitioner | Ort | `physicianCity` | 1..1 | …`.first().city` |
| Practitioner | Telefon | `physicianPhone` | 1..1 | `%user.practitioner.resolve().telecom.where(system='phone').value.first()` |
| Practitioner | E-Mail | `physicianEmail` | 1..1 | `%user.practitioner.resolve().telecom.where(system='email').value.first()` |
| Practitioner | GLN | `physicianGln` | 0..1 | `%user.practitioner.resolve().identifier.where(system='urn:oid:2.51.1.3').value.first()` |
| Organization | Name | `orgName` | 1..1 | `%user.organization.resolve().name` |
| Organization | Abteilung | `orgDepartment` | 0..1 | `%user.organization.resolve().extension.where(url='…/ch-elm-ext-department').valueString` |
| Organization | Adresse | `orgStreetLine` | 0..1 | `%user.organization.resolve().address.first().line.first()` |
| Organization | PLZ | `orgZipCode` | 1..1 | `%user.organization.resolve().address.first().postalCode` |
| Organization | Ort | `orgCity` | 1..1 | `%user.organization.resolve().address.first().city` |
| Organization | Telefon | `orgPhone` | 1..1 | `%user.organization.resolve().telecom.where(system='phone').value.first()` |
| Organization | E-Mail | `orgEmail` | 0..1 | `%user.organization.resolve().telecom.where(system='email').value.first()` |
| Organization | BUR (BER) | `orgBer` | 0..1 | `%user.organization.resolve().identifier.where(system='urn:oid:2.16.756.5.45').value.first()` |
| Organization | GLN | `orgGln` | 0..1 | `%user.organization.resolve().identifier.where(system='urn:oid:2.51.1.3').value.first()` |

---

## 4. Proposed modular structure for CH EKM

Reusable **sub-questionnaires** (one per report section, generic where possible):

```
ChEkmQuestionnairePersonInitials      (assemble-child)  ← ChEkmPersonForm (name initials)
ChEkmQuestionnairePersonGeneral       (assemble-child)  ← ChEkmPersonForm (birth date, AHVN13, address, …)
ChEkmQuestionnairePersonContact       (assemble-child)  ← ChEkmPersonForm (street, phone, e-mail; full-name forms only)
ChEkmQuestionnairePersonGenderIdentity(assemble-child)  ← ChEkmPersonForm (gender identity)
ChEkmQuestionnaireManifestation       (assemble-child)  ← ChEkmManifestationForm
ChEkmQuestionnaireExposureWhere       (assemble-child)  ← ChEkmExposureForm.where         (input/fsh/questionnnaire/)
ChEkmQuestionnaireExposureWhereVectorBorne (assemble-child, ONE place) ← ChEkmExposureVectorBorneForm.where (input/fsh/questionnnaire/)
ChEkmQuestionnaireExposureWhenVectorBorne (assemble-child, plus travel dates) ← ChEkmExposureVectorBorneForm.when (input/fsh/questionnnaire/)
ChEkmQuestionnaireExposureWhen        (assemble-child)  ← ChEkmExposureForm.when          (input/fsh/questionnnaire/)
ChEkmQuestionnaireExposureHow     (assemble-child)  ← ChEkmExposureForm.transmission  (input/fsh/questionnnaire/)
ChEkmQuestionnaireTreatingPhysician   (assemble-child)  ← ChEkmTreatingPhysician{Practitioner,Organization}Form
```

> For Gonorrhoea, TreatingPhysician is the remaining disease-specific child
> `ChEkmQuestionnaireGonorrhoeaTreatingPhysician` (option (a)); it holds two sub-groups
> (Practitioner + Organization, §3).
>
> **Manifestation is inlined; Exposure/transmission is a generic child (2026-07).** The
> `manifestation-group` (the `manifestation` choice + a nested `manifestationBeginUnknown`
> `subQuestionnaire` placeholder) lives **inline** under `gonorrhoea-form` in
> `ChEkmQuestionnaireGonorrhoea`; the old `ChEkmQuestionnaireGonorrhoeaManifestation` child was
> **removed**, and assembling the root recurses into the inlined group and resolves the
> `ChEkmQuestionnaireManifestationBeginUnknown` leaf. The `transmission` group (sexualContactPartner,
> relationshipType, otherTransmission, unknown) was extracted from the old
> `ChEkmQuestionnaireGonorrhoeaExposure` into a generic leaf
> **`ChEkmQuestionnaireExposureHow`** under `input/fsh/questionnnaire/`, referenced from the root
> by an `exposure` `subQuestionnaire` placeholder. Either shape assembles to the same output
> (identical linkId set) — inline vs. a referenced child is now purely an authoring/reuse choice
> thanks to the arbitrary-depth-placeholder patch (§1).
> (`ChEkmQuestionnaireManifestationBeginUnknown` stays a separate leaf.)

> **Person is split into three generic LEAF sub-questionnaires (2026-07):**
> `ChEkmQuestionnairePersonInitials` (surname/given initials), `ChEkmQuestionnairePersonGeneral`
> (birth date, AHVN13 or IDN, nationality, address, canton, administrative gender — carries the
> questionnaire-level `homeOrFirstAddress` variable) and `ChEkmQuestionnairePersonGenderIdentity`
> (all three under `input/fsh/questionnnaire/`). Each leaf's items are **top-level (no wrapping
> group)**, so on assembly they merge into their referencing group as one flat block.
> A fourth leaf, **`ChEkmQuestionnairePersonContact`** (street, phone, e-mail — part of the
> harmonised full-name person block of the FOPH form harmonisation), is an OPT-IN companion of
> PersonGeneral: only the full-name roots (Mpox, Hepatitis C) insert it, right after
> `RuleSetQrPersonGeneral`, because `ChEkmPatientInitials` forbids `address.line` and `telecom`.
> It reads PersonGeneral's `homeOrFirstAddress` variable, so it is never assembled without it.
> Extraction mirrors the opt-in: `line` / `telecom` are NOT on the shared `ExtractedPatient` (a
> gated element still leaves a static skeleton in the template, which broke the initials templates'
> Composition slice); the full-name templates add them to their own inline Patient entry with
> `RuleSetExtractedPatientContact` (`extract/RuleSetPatientContact.fsh`).
>
> **The three leaves are inlined directly in the disease root as a `person` group (2026-07).** The
> root **`ChEkmQuestionnaireGonorrhoea`** carries, under its `gonorrhoea-form` group, a `person`
> **group** whose three children are `subQuestionnaire` placeholders to the leaves; assembling the
> root recurses into that group and produces one flat `person` group of all person fields. This
> replaces the earlier **`ChEkmQuestionnaireGonorrhoeaPerson` aggregator** (a separate
> root-or-child questionnaire holding the person group), which has been **removed** — the
> arbitrary-depth-placeholder patch (§1) makes the intermediate questionnaire unnecessary. Groupless
> leaves + nested-group placeholders + recursion are all why we assemble with the local (patched)
> `@aehrc/sdc-assemble` reference engine, not hosted HAPI (§1).

Disease-specific bindings (manifestation value set, relationship types) differ per organism.
Two options:
- **(a) Disease-specific children** — e.g. `ChEkmQuestionnaireManifestationGonorrhoea` that
  binds `manifestation` to `ChEkmGonorrhoeaManifestation`. Simplest, fully self-contained.
- **(b) Generic children + override** — keep children generic and override the
  `answerValueSet` in the root. More reuse, more complex. Recommend **(a)** to start.

**Root / modular** questionnaire assembling the Gonorrhoea green sections:

```
ChEkmQuestionnaireGonorrhoea  (meta.profile = sdc-questionnaire-modular)
  └─ group gonorrhoea-form
     ├─ group person                                              (inlined wrapper group)
     │   ├─ display → subQuestionnaire ChEkmQuestionnairePersonInitials
     │   ├─ display → subQuestionnaire ChEkmQuestionnairePersonGeneral
     │   └─ display → subQuestionnaire ChEkmQuestionnairePersonGenderIdentity
     ├─ group manifestation-group                                 (inlined)
     │   ├─ choice  manifestation
     │   └─ display → subQuestionnaire ChEkmQuestionnaireManifestationBeginUnknown
     ├─ display → subQuestionnaire ChEkmQuestionnaireExposureHow   (transmission group)
     └─ display → subQuestionnaire ChEkmQuestionnaireGonorrhoeaTreatingPhysician
```

`$assemble` → `ChEkmQuestionnaireGonorrhoea-assembled` → render in Smart Forms.

### Authoring approach
- Author the Questionnaires as **FSH `Instance`s** (`InstanceOf: Questionnaire`,
  `Usage: #example` or `#definition`) under `input/fsh/examples/<Organism>/`, following the
  existing pattern in
  `examples/HepatitisC/ChEkmQuestionnaireHepatitisCCourseOfDisease.fsh`.
- Link each questionnaire `item` back to its logical-model element with **`item.definition`**
  = `<logical-model-canonical>#<path>` (e.g.
  `http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmPersonForm#ChEkmPersonForm.dateOfBirth`)
  to keep model ↔ form traceability and enable `$extract` later.
- Reuse existing **`answerValueSet`** canonicals from `input/fsh/terminology/`.
- Use **`enableWhen`** for the "unknown"/"other" toggles (e.g. offer the `manifestationBeginUnknown`
  box only while `manifestationBeginDate` is empty; show `manifestationOther` when `manifestation`
  includes the "other" code).

### Minimal FSH skeleton (illustrative — Person sub-questionnaire)
```fsh
Instance: ChEkmQuestionnairePerson
InstanceOf: Questionnaire
Usage: #definition
Title: "EKM: Angaben zur betroffenen Person"
* url = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePerson"
* version = "0.0.1"
* status = #active
* extension[+].url = "http://hl7.org/fhir/uv/sdc/StructureDefinition/sdc-questionnaire-assemble-expectation"
* extension[=].valueCode = #assemble-child

* item[+].linkId = "surnameInitial"
* item[=].text = "Initiale Name"
* item[=].type = #string
* item[=].required = true
// ... givennameInitial, dateOfBirth, nationality (choice → bfs-country-codes), ...
```

### Root modular questionnaire (illustrative)
```fsh
Instance: ChEkmQuestionnaireGonorrhoea
InstanceOf: Questionnaire
Usage: #example
Title: "EKM: Gonorrhoea (modular)"
* url = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireGonorrhoea"
* meta.profile = "http://hl7.org/fhir/uv/sdc/StructureDefinition/sdc-questionnaire-modular"
* status = #active

// Top-level form group at item[0]. Placeholders may sit anywhere under it (any depth,
// interleaved with real content) thanks to the assembler patch (§1). Here the person section
// is an inlined wrapper GROUP holding three leaf placeholders; manifestation/exposure/…
// are placeholder siblings of that group.
* item[+].linkId = "gonorrhoea-form"
* item[=].type = #group
* item[=].text = "Meldung zum klinischen Befund: Gonorrhoea"

* item[=].item[+].linkId = "person"
* item[=].item[=].type = #group
* item[=].item[=].text = "Angaben zur betroffenen Person"
* item[=].item[=].item[+].linkId = "personInitials"
* item[=].item[=].item[=].type = #display
* item[=].item[=].item[=].extension[+].url = "http://hl7.org/fhir/uv/sdc/StructureDefinition/sdc-questionnaire-subQuestionnaire"
* item[=].item[=].item[=].extension[=].valueCanonical = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePersonInitials"
// + personGeneral + personGenderIdentity placeholders (siblings inside the person group)
// + manifestation + exposure + treatingPhysician placeholders (siblings of the person group)
```

---

## 5. Suggested workflow

1. Build the **sub-questionnaires** as FSH instances (Person, Manifestation, Exposure),
   binding to existing value sets and `item.definition` → logical model.
2. Build the **root modular** `ChEkmQuestionnaireGonorrhoea`.
3. `sushi .` to compile, then **validate with the IG Publisher** (not matchbox MCP).
4. Run **`scripts/assemble-gonorrhoea.sh`** → runs the **local** `@aehrc/sdc-assemble` reference
   engine (`scripts/assemble/assemble.cjs`; `cd scripts/assemble && npm install` once) and writes the
   assembled questionnaire to `input/resources/` (see note below); check for duplicate `linkId`s.
   No FHIR server / upload needed (see §1).
5. Run **`scripts/preview-gonorrhoea.sh`** to pre-expand the value sets and render in
   **Smart Forms** (un-launched, local).
6. `$populate` pre-fill via `scripts/populate-gonorrhoea.sh` — runs the **SDC reference**
   `@aehrc/sdc-populate` in-process (not hosted HAPI), feeding `%patient`/`%user` and
   `%organization` (the last via SMART `fhirContext`). See §10.
7. **`$extract`** the filled `QuestionnaireResponse` into a `ChEkmDocumentGonorrhoea` Bundle
   via `scripts/extract-gonorrhoea.sh` — see §8.

### The assembled questionnaire is a generated, committed artifact
`scripts/assemble-gonorrhoea.sh` writes
**`input/resources/Questionnaire-ChEkmQuestionnaireGonorrhoeaAssembled.json`** — a
predefined IG resource (already covered by `path-resource: input/resources` in
`sushi-config.yaml`, picked up automatically by SUSHI / the IG Publisher). It is given a
distinct `id`/`url`/`name` (`…GonorrhoeaAssembled`) so it does not collide with the modular
root example, and carries a *"GENERATED FILE — do not edit by hand"* `description` plus a
`meta.source` pointing at the script.

> ⚠️ **It does not regenerate during `sushi`.** Whenever a child sub-questionnaire (or the
> modular root) changes, **re-run `scripts/assemble-gonorrhoea.sh`** to refresh the committed
> assembled resource, otherwise the published artifact drifts out of sync. The render-only
> `…-preview.json` (built by `scripts/build-lang-questionnaire.py` from the assembled
> resource) stays in `fsh-generated/` and is **not** part of the IG.

---

## 6. Open questions

Still open:
1. **Disease-specific vs. generic children** (§4 (a)/(b)) — recommend (a) to start.
2. **Language**: forms are German (form labels). Single-language now, or FR/IT later?
   > **Finding (Smart Forms has no multilingual support — verified in the renderer source).**
   > - **Labels are not localized.** `getItemTextToDisplay()`
   >   (`packages/smart-forms-renderer/src/utils/itemTextToDisplay.ts`) returns `qItem.text`
   >   verbatim and does **not** read the FHIR `translation` extension on `_text`/`_prefix` — so
   >   authoring de/fr/it via `translation` extensions will **not** switch languages, and there is
   >   no display-language selector for form content.
   > - **The renderer's own UI strings are hardcoded English** (no `i18next`/`react-intl` in the
   >   package; e.g. `useDateValidation.tsx` returns literal `"Input is an invalid date."`).
   > - **Only terminology is language-aware:** `displayLanguage` exists solely as an
   >   `x-fhir-query`/`$expand` parameter, localizing **answer-option displays** from the tx server,
   >   not labels or UI.
   >
   > Practical options for CH-EKM: **(a)** one assembled questionnaire per language (parallel `text`
   > values, serve the right one) — most reliable today; **(b)** contribute i18n upstream (teach
   > `getItemTextToDisplay` the `translation` extension + add a display-language setting, and i18n the
   > UI strings); **(c)** localize only coded answers now via the tx `displayLanguage`. The
   > `translation`-extension route is **not** an option until the renderer supports it.
3. **Questionnaire `Usage`**: `#definition` (canonical artifacts) vs. `#example` — likely
   `#definition` for the reusable children so they publish as artifacts.
4. **Canton & nationality** rendering: `Kanton` as free string or eCH-0007 choice;
   `nationality`/`country` likely autocomplete (large `bfs-country-codes`).
5. **DONE (2026-07) — inline a `subQuestionnaire` group directly in the modular root.** We now put
   the `person` group (with the three person `subQuestionnaire` placeholders inside it) **directly**
   in `ChEkmQuestionnaireGonorrhoea` and dropped the separate aggregator
   `ChEkmQuestionnaireGonorrhoeaPerson`. This previously failed on two `@aehrc/sdc-assemble`
   limitations, both now fixed by the extended assembler patch (§1):
   - `getCanonicalUrls` now **descends recursively** into nested groups, so placeholders inside the
     `person` group are discovered; and
   - `propagateProperties` now replaces placeholders by **match** (not position) while rebuilding the
     item tree, so a real (non-placeholder) group interleaved among placeholders is preserved and
     nested placeholders are resolved in place.

   Verified end-to-end: `scripts/assemble-gonorrhoea.sh` produces the single flat `person` group of all
   person fields with **zero unresolved placeholders** and an identical linkId set to the previous
   aggregator-based output. Parts 2–3 of the patch (recursive discovery + match-based replacement)
   extend PR [#1998](https://github.com/aehrc/smart-forms/pull/1998); see §1.

---

## 7. Terminology expansion (preview vs. production)

A `choice` item sources its options either from inline `answerOption`s or, more commonly
here, from an `answerValueSet` canonical. At render time the Smart Forms renderer resolves
each `answerValueSet` by calling **`ValueSet/$expand`** on its configured **terminology
server** (default: the CSIRO/ontoserver tx). This has two consequences for CH EKM.

### The problem
- The renderer's default tx can expand **standard** HL7/SNOMED value sets (e.g.
  `administrative-gender`) but **not** the CH-specific ones — `bfs-country-codes`
  (ch-term), `ChEkmGenderIdentity`, `ChEkmExposureRelationshipType`,
  `ChEkmGonorrhoeaManifestationFormChoice` (ch-ekm). For those it shows
  *"There was an error fetching options from the terminology server"* and the control is
  empty.
- A public Swiss tx, **`tx.fhir.ch`**, *can* expand the ch-term + SNOMED-CH content, but it
  does not know our **ch-ekm** canonicals, so the renderer still can't resolve the
  ekm-defined sets by URL. But we can run it on localhost and provide the package direct, see ../tx2.fhir..ch

### Two questionnaire variants
The build therefore produces two artifacts (see `scripts/`):

| Artifact | Value sets | Use |
| --- | --- | --- |
| `…-assembled.json` | `answerValueSet` references (unchanged) | **Production** / spec-conformant. Render against a tx that hosts the CH value sets (ch-term + SNOMED CH + the ch-ekm package). |
| `…-preview.json` | every `answerValueSet` **pre-expanded** into inline `answerOption`s | **Render-only** local preview in Smart Forms — fully self-contained, needs **no** live tx. |

### How the preview is built (`scripts/build-lang-questionnaire.py`)
Walks the assembled questionnaire and, for each item with an `answerValueSet`, expands it
against **`tx.fhir.ch`** and replaces it with the resulting `answerOption`s. It removes **both**
`answerValueSet` and its primitive-extension sibling `_answerValueSet` (which holds the
`binding-parameter`/`useSupplement` extensions) — leaving `_answerValueSet` behind makes FHIRPath
still see an `answerValueSet` element next to the baked `answerOption`, which trips `que-4` ("a
question cannot have both `answerOption` and `answerValueSet`"). Every value set is
expanded via **`POST ValueSet/$expand`** with **`displayLanguage`** (default `de-CH`; override
with `PREVIEW_LANG=fr-CH`) and **all** local `CodeSystem-*.json` supplied as **`tx-resource`**
parameters (so internal codes *and* `content=supplement` language supplements are available):
- **ch-ekm value sets** — the local `ValueSet` (from `fsh-generated/resources` **or**
  `input/resources`, e.g. predefined `ValueSet-ChEkmCountryCodes.json`) is passed inline as the
  `valueSet` parameter; **everything else** passes the canonical as the `url` parameter.
- **Localized labels (two-pass)** — a base pass (no `displayLanguage`) gives the default displays
  and the code systems present; a localized pass re-expands with `displayLanguage` **and**
  `useSupplement` for any local supplement whose base system is present (tx does **not** auto-apply
  supplements — see *Expansion with language supplements* below). Displays merge: localized → base
  → code. This bakes German labels in for admin-gender (via the supplement),
  relationship/exposure (inline CS designations) and countries (`bfs-country-codes` designations);
  SNOMED codes without a de-CH designation on tx (genderIdentity, manifestation) stay English, and
  the eCH-7 cantons (no display in the expansion) fall back to their abbreviation.
- **`autocomplete` → `drop-down` downgrade**: an item rendered with the `autocomplete`
  itemControl only works with a *live* `answerValueSet` (server type-ahead); with inline
  options it renders nothing. So the script downgrades `autocomplete` to `drop-down`
  **only for the items it inlines** (in practice `nationality`/`country`). The production
  `…-assembled.json` keeps `autocomplete`, which is the correct UX against a real tx.

### Current expansion result (Gonorrhoea)
| Item | Value set | Options |
| --- | --- | --- |
| `nationality`, `country` | `ChEkmCountryCodes` (ch-ekm) | 195 (→ drop-down in preview) |
| `administrativeGender` | `ChEkmPatientAdministrativeSex` | 2 |
| `sexualContactPartner` | `ChEkmExposureSexualContactPartner` | 3 |
| `genderIdentity` | `ChEkmTransPerson` | 3 |
| `relationshipType` | `ChEkmExposureRelationshipType` | 4 |
| `manifestation` | `ChEkmGonorrhoeaManifestationFormChoice` | 2 |

> **Country dedup — `ChEkmCountryCodes`.** Raw `bfs-country-codes` expands to **391** entries
> because the ISO 3166 system carries both the alpha-2 (`CH`) and alpha-3 (`CHE`) code for each
> country under the same display ("Schweiz"), so every country appeared **twice** in the dropdown.
>  **Simplification (current):** We bind the **form** items to a new ch-ekm value set **`ChEkmCountryCodes`** that uses only alpha-2 letter codes.
>


### Implication for production
For a real deployment the renderer (or the system consuming the questionnaire) must point
at a terminology server that hosts **all** required content — ch-term, SNOMED CH (Swiss
extension, see `expansion-params.json`), and the **ch-ekm package** (so the ekm value sets
resolve by canonical). The pre-expanded preview is a convenience for visual QA only and is
**not** the artifact to publish.

### Expansion with language supplements (de/fr/it)

To localize **answer-option labels**, the translations live in terminology, not the questionnaire:
- **inline designations** on a ch-ekm code system (e.g. `ch-ekm-relationship-type`,
  `ch-ekm-exposure-component` carry de-CH/fr-CH/it-CH `designation`s), and
- **CodeSystem supplements** for *external* code systems we don't own (in
  `input/fsh/terminology/CodeSystemSupplements.fsh`):
  - `ChEkmAdministrativeGenderLanguageSupplement` (`supplements=http://hl7.org/fhir/administrative-gender`)
    — de/fr/it for HL7 administrative-gender.
  - `ChEkmSnomedLanguageSupplement` (`supplements=http://snomed.info/sct`) — de/fr/it for the
    explicitly listed `$sct#…` codes across all the value sets in `ValueSet.fsh` (29 concepts). These
    translations are **DRAFT** (best-effort, flagged in the file) and must be validated against the
    official SNOMED CT Swiss extension before production; where a SNOMED CH designation exists it wins.

`ValueSet/$expand` then returns the localized display when called with `displayLanguage=de-CH`.

The preview build applies these **automatically**: it discovers the code systems present in each
value set and activates any local `content=supplement` whose base system matches (so adding a new
supplement, or a new SNOMED-bound disease form, needs **no per-item wiring** — see *How the preview
is built*). Verified for Gonorrhoea: `manifestation` → Symptomatisch/Asymptomatisch, `genderIdentity`
→ "trans Mann" / "trans Frau", both via `ChEkmSnomedLanguageSupplement`.

**Two non-obvious tx behaviours (learned the hard way):**

1. **Supplements are NOT auto-applied — you must pass `useSupplement` (or supply the supplement
   inline as `tx-resource`).** `…/$expand?url=…administrative-gender&displayLanguage=de-CH` alone
   returns English; adding `&useSupplement=<supplement-canonical>` returns "männlich/weiblich/…".
   (Inline designations on a CS *are* applied automatically by `displayLanguage`; separate
   `content=supplement` resources are not.)

2. **A version-pinned `supplements` element breaks `useSupplement` by reference on FHIRsmith.**
   Symptom: `useSupplement=…ch-ekm-administrative-gender-language-supplement` →
   `[not-found] Required supplement not found`, even though the supplement is loaded and queryable
   (`GET /CodeSystem?url=…` finds it, `$lookup` on its own codes works) — while the equivalent call
   for `ch-allergyintolerance`'s supplement works. The only material difference: the working
   supplement's `supplements` is **un-versioned** (`…/allergy-intolerance-category`), ours was
   **pinned** (`…/administrative-gender|4.0.1`). Now it is pinned-none.
   

   > Inline `tx-resource` (POST) is unaffected by the pin — the supplement applies correctly when
   > supplied in the request body regardless. That is what the preview build relies on, so it works
   > against tx.fhir.ch even though the published package's `supplements` is pinned.

---

## 8. Template-based `$extract` — QuestionnaireResponse → CH EKM document Bundle

The filled `QuestionnaireResponse` is turned back into a `ChEkmDocumentGonorrhoea` Bundle with
**SDC template-based extraction** (http://hl7.org/fhir/uv/sdc/extraction.html#template-based-extraction).
No mapping language: the mapping is expressed as a **template resource** carrying FHIRPath
expressions, evaluated by the `@aehrc/sdc-template-extract` library (the same engine Smart Forms
runs in-app — there is no hosted `$extract` endpoint; cf. §1).

### One Bundle template (not four resource templates)
We use a **single Bundle template** shaped exactly like the target document Bundle, rather than
one template per resource. For Gonorrhoea's fixed cardinality (one Patient, one Condition, one
Exposure) this is the cleaner choice:
- **cross-references just work** — the Composition → Patient/Condition/Observation references and
  the entry `fullUrl`s are authored statically inside the one template, so nothing has to be
  re-wired after extraction (the reference engine does *not* rewrite inter-template `#id`
  references to generated fullUrls);
- **the document shape is authored, not reconstructed** — `type=document`, `meta.profile`,
  identifier, sections and the static Broker resources sit in the template verbatim.
- **`meta.profile` names the disease profile** (`* meta.profile = Canonical(ChEkmDocument<Disease>)` in each
  template; explicit, because sushi-config has `setMetaProfile: never`). A validator then checks the
  extracted document — standalone or as the document entry of the transaction — against e.g.
  `ch-ekm-document-gonorrhoea` even when it is only asked for the generic `ch-ekm-document`.
  Verified on matchbox: a Gonorrhoea document whose Condition carries a wrong disease code passes
  `ch-ekm-document` without `meta.profile` and fails with it.

The engine always wraps output in an outer **`transaction`** Bundle. We use that transaction as the
real output (Profile **`ChEkmExtractTransaction`**) — see *Writing the report back* below;
`scripts/extract/extract.cjs` writes both the transaction and the unwrapped document.

### Writing the report back: transaction = document + DocumentReference
A document Bundle cannot be filed under a patient on the SMART on FHIR server the form was launched
from: `Bundle` has no `subject`, and the Patient *inside* the document is the report's own copy
(masked or initials-only for some organisms), not the server's patient record. So every questionnaire
carries a **second, disease-agnostic template**, `ChEkmDocumentReferenceTemplate` (`contained[1]`,
wired in `RuleSetQrHeader`), and `$extract` returns

| entry | request | content |
| --- | --- | --- |
| 0 | `POST Bundle` | the document; `fullUrl = 'urn:uuid:' + %documentBundleId` |
| 1 | `POST DocumentReference` | `ChEkmDocumentReference`: `subject` = `QuestionnaireResponse.subject` (the launch patient), `author` = the treating physician's **Practitioner** (see below), `date` = `authored`, `content.attachment.url` = the document's fullUrl, `masterIdentifier` = the document's `Bundle.identifier` |

The two are tied by one UUID, allocated per extraction with SDC **`sdc-questionnaire-extractAllocateId`**
(`documentBundleId`, on the questionnaire root) and used four times: the `fullUrl` sub-extension of the
document's `templateExtract`, the document's `Bundle.identifier.value` (previously a static UUID, so
every extracted report carried the same identifier), and the DocumentReference's `attachment.url` and
`masterIdentifier`. When the server processes the transaction it rewrites `attachment.url` (type
`url`) to the stored Bundle's location; `masterIdentifier` (a string) keeps the document identifier.
`ChEkmExtractTransaction` checks both links with the invariant `ch-ekm-docref-document`.

**Practitioner vs. PractitionerRole.** On the launching server the SMART user (`%user`) is a
**PractitionerRole**, which references a Practitioner and an Organization on the same server (that is
what `%user.practitioner.resolve()` reads at `$populate`). The document carries its own *copies* of all
three, built from the form answers. `QuestionnaireResponse.author` is the PractitionerRole, but the
DocumentReference must point at the **Practitioner**, and at `$extract` time `%user` no longer exists.
So `ChEkmQuestionnaireTreatingPhysician` has a hidden, read-only `string` item `physicianReference`
filled at `$populate` with `%user.practitioner.reference`, and the template reads it. If it is missing,
the template falls back to `QuestionnaireResponse.author` only when that is a `Practitioner/…`; otherwise
the DocumentReference has no author, and `ChEkmDocumentReference` (`author` 1..1, Practitioner only)
rejects it. It is a `string`, not a `reference` item, because Smart Forms' `$populate` turns a Reference
result into a `valueString` of its display. Smart Forms keeps the answers of `questionnaire-hidden`
items in the response.

Verified end to end against the local HAPI: `populate-mpox.sh` → `$extract` → POST of the transaction →
`201` for both entries. HAPI rewrote `attachment.url` to `Bundle/<id>`, `masterIdentifier` equals the
stored document's identifier, and `DocumentReference?subject=Patient/<id>` finds the report.

Engine notes: the reference engine allocates a **bare** UUID, hence `'urn:uuid:' + %documentBundleId`
in every expression, and it accepts several `templateExtract` extensions on one item (both sit on the
form group). Launch-context variables (`%patient`, `%user`) are NOT available at extraction time — only
`%resource` — so the patient comes from `QuestionnaireResponse.subject`, which Smart Forms sets from
the SMART launch. A QR without a subject yields a DocumentReference without one, which the profile
rejects on purpose. The CLI pins the two random UUIDs to values derived from the QR id so the IG
examples (`Bundle-ChEkmTransaction<Disease>-extracted.json`) are stable across re-runs.

> A single Bundle template is a poor fit only when a section can **repeat with variable
> cardinality** (→ N entries): the per-instance loop applies to the whole template, not to one
> `entry`. If that ever arises (e.g. multiple manifestations), split that one resource back out
> into its own child template; the rest can stay in the Bundle.

### How the mapping is expressed (FSH)
Authored in **`input/fsh/examples/Gonorrhoea/ChEkmDocumentGonorrhoeaTemplate.fsh`** (FSH, not
hand-written JSON), as `#inline` instances assembled into the Bundle template:
- **primitive value** → `sdc-questionnaire-templateExtractValue` on the element (FSH `x.extension`
  ⇒ the `_x` sibling), e.g. `birthDate` ⇐ `%resource.descendants().where(linkId='dateOfBirth').answer.value`.
  `%resource` is the QuestionnaireResponse; `.descendants()` finds the answer regardless of group nesting.
- **Coding / CodeableConcept** → `templateExtractContext` on the CodeableConcept (sets the
  `answer.value` scope) + `templateExtractValue` `ofType(Coding)` on `coding[0]`
  (e.g. `evidence.code` ⇐ the `manifestation` answer; the exposure component values).
- **array primitive** (e.g. `name.given`) → put a `templateExtractContext` on the parent element
  so values map into `given[*]` (a standalone value path mis-targets the `_given` sibling).
- **conditionals** → an empty FHIRPath result omits the field. The data-absent-reason on
  `Condition.onsetDateTime` is context-gated on "unknown ticked and no date", so it is **omitted**
  otherwise. (Per the SDC spec note, conditionals/loops are *just* empty/multi
  FHIRPath results — verified implemented in the reference engine.)
- **static system metadata** (Broker `PractitionerRole`/`Practitioner`/`Organization`) is reused
  verbatim from the existing examples — it is supplied by the transmitting system, not the form.

### Treating physician — `recorder` → PractitionerRole → Practitioner + Organization
The `treatingPhysician` section (§3) extracts into three resources the template fully owns:
`GonExtractTreatingPractitionerRole` (static refs to the other two), `GonExtractTreatingPractitioner`
(`ChEkmPractitionerTreatingPhysician`), `GonExtractTreatingOrganization`
(`ChEkmOrganizationTreatingPhysician`). `Condition.recorder` is a **static** reference to the role,
so the consumer navigation `Condition.recorder.practitioner / .organization` resolves. Idioms used:
- **array primitives** (`name.given`, `address.line`) → `templateExtractContext` on the **parent**
  (`name[0]` / `address[0]`) scoped to the group (e.g. `…where(linkId='treatingPhysicianPractitioner')`)
  + relative `item.where(linkId=…).answer.value` paths (a standalone value path mis-targets the `_x`
  sibling). Single-valued siblings (`postalCode`, `city`, `family`) take `.first()`.
- **optional fields** (`identifier[GLN]`/`[BER]`, the Organization's `telecom[email]`; the Practitioner's
  email is mandatory since #50 and ungated like the phone) → **whole-element** context-gated
  on the answer (same as the Patient AHVN13 identifier): omitted when blank, and the static `system`
  survives when answered.
- **department** (`ch-elm-ext-department`, a **simple `valueString` extension**) → the **whole
  extension is built by one `templateExtractValue` via `%factory.Extension`** on the
  `SdcTemplateExtractExtension` carrier, gated by a `templateExtractContext`; empty ⇒ the whole
  extension is omitted, answered ⇒ `{url: ch-elm-ext-department, valueString: <department>}`. Pre-declaring
  `url = ch-elm-ext-department` with a `templateExtractContext` sub-extension makes the **template
  itself invalid** (fails `ext-1`, and the department extension allows 0 sub-extensions) — see
  *Building a whole Extension* below.

Verified (all fields answered): the extracted Practitioner/Organization carry the right
identifiers, name (`given`/`family`), `work` address, phone+email, and a clean department extension;
0 extraction warnings.

### The link lives on the questionnaire (required for the renderer)
For a renderer to offer `$extract`, the **questionnaire it loads** must carry the template. So
the modular root **`ChEkmQuestionnaireGonorrhoea`** (FSH source of truth) declares:
- `meta.profile = .../sdc-questionnaire-extr-template` (Extractable Questionnaire – Template),
- the Bundle template as `contained[0]`,
- `sdc-questionnaire-templateExtract` → `#ChEkmDocumentGonorrhoeaTemplate` on the `gonorrhoea-form` group.

`$assemble` does not propagate these (and can choke on them), so
**`scripts/assemble-gonorrhoea.sh`** strips them from the assembler input and **re-attaches** all
three onto the assembled artifact — the one the renderer actually loads. (It re-adds the
`extr-template` profile claim only when a template was actually present, so the template-less
standalone Person assembly stays valid.)

### Running it
```
sushi .                          # compiles the template + the test QuestionnaireResponse
scripts/assemble-gonorrhoea.sh     # re-attaches the template onto the assembled questionnaire
scripts/extract-gonorrhoea.sh      # runs $extract -> input/resources/Bundle-ChEkmDocumentGonorrhoea-extracted.json
```
`scripts/extract-gonorrhoea.sh` defaults to the **assembled** questionnaire (demo parity with the
renderer) and uses **`input/fsh/examples/Gonorrhoea/ChEkmQuestionnaireResponseGonorrhoea.fsh`** —
a QuestionnaireResponse reconstructed from `ChEkmBundleGonorrhoea` — as test input. The CLI
(`scripts/extract/`, a tiny CommonJS wrapper on `@aehrc/sdc-template-extract`; CJS because the
library's ESM build trips Node's loader on a `fhirpath` directory import) uses the questionnaire
**as-is**, exactly like Smart Forms.

### Result and known deviations
Produces a `type=document` Bundle (Composition, Patient, Condition, Observation, Broker ×3, and the
treating-physician PractitionerRole + Practitioner + Organization — 10 entries), 0 extraction
warnings, all template extensions stripped. One intentional difference from the
hand-written `ChEkmBundleGonorrhoea`: `evidence.code` = `$sct#264931009` ("Symptomatic", the form
code per the §3 decision) rather than the disease code `15628003`. The `onsetDateTime` /
data-absent handling (next) matches the example bundle.

### Evidence by "Manifestationen vorhanden?" (issue #38)
`RuleSetEvidenceManifestationList` keeps the one-evidence-per-context-result idiom and only changes the
context: for "ja" the answers of the list, otherwise the answer "keine" / "unbekannt" itself, so the
same template element yields n evidence entries or exactly one.

| `manifestationPresent` | `Condition.evidence` | `onsetDateTime` |
| --- | --- | --- |
| ja | one per ticked manifestation ("Andere" with its text) | as answered |
| keine | one, `sct#373572006` | absent, no data-absent-reason |
| unbekannt | one, `sct#261665006` | as answered |
| not answered | none | as answered |

The list is read for "ja" only and the onset is dropped for "keine", whatever a renderer keeps for
hidden items. The coding of "keine" is built with `%factory.Coding`, because the form's label is no
SNOMED CT term and would otherwise reach `display`.

### Conditional `data-absent-reason` on `onsetDateTime` (manifestationBeginUnknown)
Three cases, all handled and all producing a **valid** template + correct output:
- **known** → `onsetDateTime` = the answered date;
- **unknown** → no value, `_onsetDateTime.extension[data-absent-reason] = asked-unknown`;
- **neither** → `onsetDateTime` omitted entirely.

Two directives in the `_onsetDateTime.extension` array, targeting two different JSON locations:
- `extension[0]` — the **data-absent-reason**, built by one `templateExtractValue` via
  **`%factory.Extension`** on the `SdcTemplateExtractExtension` carrier (see *Building a whole
  Extension* below), gated by a `templateExtractContext`
  (`…manifestationBeginUnknown… answer.value.ofType(Coding).where(code = '261665006' and
  <no manifestationBeginDate answer>)`) so it is emitted **only** when the box is ticked and no date
  is answered (empty context → element excluded). The form never sends both (the box is disabled
  once a date is entered); if a renderer kept the disabled box's answer, the date still wins.
- `extension[1]` — the **onset value**: `…manifestationBeginDate… answer.value.first()` → the date
  when known, empty (field omitted) otherwise.

> **Why not one directive?** A `templateExtractValue` on `onsetDateTime.extension` sets the
> **primitive's value** (`onsetDateTime`), not a sibling extension — so returning an `%factory.Extension`
> there produces an illegal `onsetDateTime: {url, valueCode}` object. The data-absent-reason must land
> in `_onsetDateTime.extension`, which needs a directive whose **parent is that extension slot** — the
> carrier. Verified: unknown → `_onsetDateTime.extension=[{data-absent-reason, asked-unknown}]`;
> known → `onsetDateTime="…"`; neither → both absent.

> **Two non-obvious engine gotchas (worth knowing for any primitive + data-absent mapping):**
> 1. **Order matters.** The data-absent (context-gated) carrier extension MUST come **before** the
>    plain `onsetDateTime` value `templateExtractValue` in the `_onsetDateTime.extension` array. With
>    the reverse order the engine's array index-bookkeeping fails to delete the gated extension in the
>    "known" case. (Gated-first works for all cases.)
> 2. FHIRPath *can* navigate the `_onsetDateTime` primitive-extension element (fhirpath.js maps it),
>    so context gating under a primitive does work — it was only the ordering above that tripped it.

### Required fields that are only templated — placeholder defaults
A required element populated **only** by a `templateExtractValue` has no value in the template
itself, so the template is invalid even though extraction is fine. Give it a **placeholder default**
that the directive overwrites at extraction (the computed value replaces the static one; verified the
`_element` directive is stripped cleanly). Two in the Gonorrhoea template:
- `Patient.gender = #female` (required binding) → overwritten with the answered administrativeGender.
  Was `#unknown` until #32 bound `Patient.gender` to `ChEkmPatientAdministrativeSex` (female/male
  only), which `#unknown` fails; `administrativeGender` is a required item, so it is always overwritten.
- `Bundle.timestamp = "1900-01-01T00:00:00Z"` (a document Bundle must satisfy `bdl-10:
  timestamp.hasValue()`) → overwritten with the QuestionnaireResponse's `authored`, or the
  extraction time when the response has none (`RuleSetExtractAuthored`: Smart Forms' "Save as Final"
  extracts the unsaved response, and only sets `authored` when it saves it afterwards).

Both carry a `PLACEHOLDER DEFAULT — replaced at extraction` comment. (`Composition.date` needs **no**
default: an absent value still satisfies cardinality via the `_date` element, and Composition has no
`hasValue()` invariant.)

### Context-gating to omit an element entirely — works for plain complex types, NOT for complex extensions
To drop a whole element when an answer is blank, put a `templateExtractContext` (scoped to the
answer) **on the element itself**: empty context → the element is excluded. This works cleanly for a
plain complex type whose other fields are **normal elements**, e.g. `Patient.identifier[AHVN13]`:

```
* identifier[0].extension[0].url = templateExtractContext   // = …where(linkId='ahvn13OrIdn').answer.value.where($this.startsWith('756'))
* identifier[0].system = "urn:oid:2.16.756.5.32"            // static, survives the strip
* identifier[0].value.extension[0] = templateExtractValue ($this)   // value on the _value sibling
```

When `ahvn13OrIdn` is blank the entire identifier (incl. the static `system`) is omitted.

The same gate also **chooses between two elements** (issue #45). The form has ONE field
"AHV / IDN (FL)" for the Swiss AHV number and the Liechtenstein IDN; the template has an identifier
for each, and the two contexts are complementary filters on the one answer —
`…answer.value.where($this.startsWith('756'))` for `identifier[AHVN13]` and
`…answer.value.where($this.startsWith('756').not())` for `identifier[IDN]`
(`urn:oid:2.16.438.10.20.10.10.1.2.1`). Both are 13 digits; 756 is the AHV country prefix, and the
IDN has no check digit, so the prefix is the only thing to tell them apart by. Exactly one fires for
an answered field, none for a blank one. Pre-population is the reverse: the AHV number if the
launch Patient has one, else the IDN. Round trips: Gonorrhoea answers an IDN, the other three an
AHV number.

**It does NOT work for a complex extension** (e.g. `patient-citizenship`) whose payload is a required
**sub-extension** (`code`). There the gating context must be a *sibling* of `code` in the same
`extension` array, and the engine's array index-bookkeeping (gotcha 1 above) **corrupts the sibling
when it strips the context** — the answered output loses `code`'s `url` (`{valueCodeableConcept:…}`
with no `"url":"code"`), regardless of sibling order. So complex extensions keep the **value-level**
gate (context on the inner `valueCodeableConcept`): correct when answered, but the parent is **not**
pruned when unanswered — it emits an empty `{url: patient-citizenship, extension:[{url: code}]}`
shell. Acceptable because the form normally answers nationality; revisit if the engine fixes the
sibling-strip bug. (`genderIdentity` has the identical shape and the same caveat.)

> **The carrier + `%factory.Extension` idiom (below) is the clean way to build a *whole* extension**
> when the value can be produced in one expression — it sidesteps both the sibling-strip bug and the
> template-validity problem. `citizenship`/`genderIdentity` still use the value-level gate only because
> they pass a **live answered Coding** through (not a value assembled in one `%factory` call);
> converting them to the carrier idiom is possible future cleanup.

### Building a whole Extension in one directive — `%factory.Extension` + the `SdcTemplateExtractExtension` carrier
Some required extensions **cannot** be pre-declared in the template with their real `url` and a
`templateExtractContext`/`Value` directive hung on them: a to-be-computed value leaves the extension
with no value at authoring time (fails `ext-1`), and a `templateExtractContext` sub-extension violates
extensions that allow **0 sub-extensions** (`data-absent-reason`, `ch-elm-ext-department`). The IG
Publisher flags exactly this (`ext-1` + `Extension.extension: max allowed = 0, but found 1`).

Build the **whole** extension at extraction time instead, with a single `templateExtractValue`:
```
%factory.Extension(url, value)          // value type decides value[x]: string -> valueString, Coding -> valueCoding, …
%factory.Extension('…/data-absent-reason', %factory.code('asked-unknown'))   // -> {url, valueCode}
```
The directive sits on a neutral **carrier** extension so the *template* is valid FHIR; the
`%factory.Extension` result **deep-merges onto the carrier, overwriting the carrier `url`**, so the
*extracted* output is the clean real extension and the carrier never appears in output. The carrier is
a ch-ekm extension defined so the template validates (an undefined ch-ekm url would itself be flagged):

- **`SdcTemplateExtractExtension`** (`Id: sdc-templateExtractExtension`, alias `$sdc-templateExtractExtension`),
  defined in `input/fsh/profiles/Extensions.fsh`: `context = Element`, `value[x] 0..0`, sub-extensions
  `context 0..1` (templateExtractContext) + `value 0..*` (templateExtractValue). It is a template-only
  carrier — reuse it anywhere a value directive can't reach the target (notably a primitive's
  `_element.extension`).

Used for both `onsetDateTime`'s `data-absent-reason` and the Organization `department` (above). Placement
rule (from the reference engine): the computed value is inserted at the **parent of the `.extension[i]`
that holds the directive**, so putting the directive at `X.extension[0].extension[i]` lands the built
extension at `X.extension[0]`.

### Emitting a FIXED Coding / CodeableConcept — use the FHIRPath Type Factory (`%factory`)
When a template field must carry a **constant** coded value not present in any answer (e.g. the
Gonorrhoea exposure `component[transmissionRoute]` = `$sct#261665006 "Unknown (qualifier value)"`,
emitted only when the boolean `unknown` is ticked), you cannot assemble it field-by-field:

- **fhirpath.js has no object/complex literals** — `{system:…, code:…}`, `Coding{…}`, `select({…})`
  all fail to parse; a value expression can only return a **primitive** (or pass through an existing
  node, e.g. `ofType(Coding)` on a coded answer).
- **Field-by-field fails two ways** (confirmed in `sdc-template-extract`): *multiple* value-paths
  under one Coding get **deepmerge-concatenated** (→ `coding: [{system},{code},{display}]`, and the
  static `component.code` duplicated); a *single* value-path under `valueCodeableConcept`
  **shallow-overwrites** the whole element (`{...static, ...value}`), dropping the static
  `system`/`display`.

The clean solution is the **FHIR Type Factory API** (`%factory`,
https://hl7.org/fhir/fhirpath.html#factory), implemented in **fhirpath.js ≥ 4.11** and available
because the extract engine evaluates with the r4 model loaded:

```
%factory.Coding(system, code, display [, version])
%factory.CodeableConcept(codingCollection [, text])
%factory.Extension(url, value)                       // see "Building a whole Extension" above
%factory.<primitive>(value)                          // code, string, dateTime, boolean, uri, … (wrap a value to force value[x] type)
```

Use **one** `templateExtractValue` on `coding[0]` whose expression is `%factory.Coding(...)`. It
returns a *complete* Coding in a single result, so the engine places it whole (no concat, no
overwrite of siblings) — exactly like the `ofType(Coding)` idiom but for a constant. The element is
still gated by a `templateExtractContext` on the component (`…unknown… = true`); the value-path both
materialises the deleted element and supplies the full Coding, while the static `component.code`
survives (different key from the shallow-merged `valueCodeableConcept`). Verified: ticking `unknown`
yields `component[transmissionRoute].valueCodeableConcept.coding[0] = {system, code, display}`,
unticked omits the component.

### Travel dates of the vector-borne forms (issue #39)
The "Wann" of the vector-borne forms asks three optional dates that do not depend on each other:

| linkId | Target |
| --- | --- |
| `exposureWhenDate` | `effectiveDateTime` |
| `exposureWhenDepartureDate` | `component[dateOfDeparture]`, `ChEkmExposureComponent#date-of-departure` (SNOMED CT has no concept for it) |
| `exposureWhenEntryDate` | `component[dateOfEntry]`, `sct#161097008` |

`RuleSetEffectiveExposureWhen` (the other forms) reads an answered `exposureWhenLastEntryDate` as
"infection date unknown" and writes a data-absent-reason on `effectiveDateTime`. That does not hold here:
the entry date is asked whether or not the infection date is known. Hence a rule set and a linkId of
their own; without an infection date `effectiveDateTime` is absent. The invariant
`ch-ekm-exposure-travel-dates` (warning) reports an entry before the departure; partial dates that cannot
be compared pass. There is no check in the form.

### Building a whole *complex* extension — `%factory.Address` / `withProperty` / `withExtension` (Exposure "Wo")
The carrier idiom above is not limited to one-field extensions. The exposure address
(`extension[exposureAddress]`, a `valueAddress` with country + country Coding + city, or a
data-absent-reason when "unknown" is ticked — issue #26) is built by **one** `templateExtractValue`
because the fhirpath.js factory (`scripts/extract/node_modules/fhirpath/src/factory.js`) offers more
than `Coding`/`CodeableConcept`/`Extension`:

```
%factory.Address(lineColl, city, state, postalCode, country, use, type)   // any trailing arg may be {}
%factory.<primitive>(value, extensions)     // 2nd arg = extensions -> lands in the `_x` sibling
%factory.withProperty(instance, 'name', value)   // add/overwrite a property (carries the value's _data)
%factory.withExtension(instance, url, value)     // add an extension (into `extension` for a complex
                                                 // type, into `_x.extension` for a primitive)
%factory.create(TypeSpecifier)
```

So the address branch is:
```
%factory.Extension('…/ch-ekm-ext-exposure-address',
  %factory.withProperty(
    %factory.Address({}, <preciseLocation>),          // {} line, city
    'country',
    %factory.string(<code>, %factory.Extension('…/iso21090-codedString', <answered Coding>))))
```
→ `{url, valueAddress:{city, country, _country:{extension:[{iso21090-codedString, valueCoding}]}}}` —
including the `_country` primitive-extension slot, which **no** value directive on `country` could
reach (it would set the string itself). The unknown branch is
`%factory.withExtension(%factory.Address({}), '…/data-absent-reason', %factory.code('asked-unknown'))`.

> **A data-absent-reason on the primitive itself:** pass an **empty value** to the primitive factory —
> `%factory.withProperty(addr, 'country', %factory.string({}, %factory.Extension('…/data-absent-reason',
> %factory.code('asked-unknown'))))`. FHIRPath on its own returns
> `{country: null, _country:{extension:[{data-absent-reason}]}}`; `country` does not repeat, so the
> null is correctly dropped on serialisation and the extracted Address ends up with `_country` only —
> the canonical FHIR JSON for a value-less primitive. This is how the country dropdown's
> `sct#261665006 "Unknown"` option (`ChEkmCountryCodesInclUnknown` — needed because the field is
> mandatory) is extracted: it is filtered out of the country Coding with
> `where(system='urn:iso:std:iso:3166')` so it never becomes an ISO country string, and marks the
> country element absent instead — and the same shape expresses "precise location unknown" on
> `_city`. Note `withProperty(addr, '_country', …)` is **not** the way to do it — `ResourceNode`
> forces `_data = {}`, so that call also emits a stray `__country: {}`.
>
> **Corollary: only take the `withProperty` path when there really is an extension.** `_data` being
> forced to `{}` means `withProperty(addr, 'city', %factory.string(text, {}))` emits a stray, invalid
> `"_city": {}`. Set plain values through the type's own constructor (`%factory.Address({}, city)`,
> which also omits the field when the value is empty) and reserve `withProperty` for the
> extension-carrying branch.

**Several places (vector-borne forms, issue #37).** The group `exposureWhere` repeats, one per place, the
most likely one first. `RuleSetExposureWhereVectorBorne` uses the same value expression
(`RuleSetExposureAddress(focus, items)`), but its context returns the GROUPS that hold an answer. The
engine emits the carrier once per context result, in order, so there is one `extension[exposureAddress]`
per place and the first is the most likely one. The expression starts at `$this` and reads
`item.where(linkId=…)` instead of `%resource.descendants()`: country and precise location of one row stay
together, also when one of them is unknown or blank. `ChEkmExposure.extension[exposureAddress]` is `0..*`
for this; a disease profile can only narrow it, so the Gonorrhoea and Mpox profiles set `0..1`.
The repeating group stands in the disease root and not in the module, because its text names the
incubation period (12 days for Chikungunya) and `$assemble` cannot parameterise a child.

**Why not annotate a pre-declared `extension[exposureAddress]` field by field?** Because a whole
extension cannot be context-gated (§ above): the gate would have to be a `templateExtractContext`
*sub*-extension next to `valueAddress` — illegal (`ext-1`) and forbidden by the extension definition.
Field-level directives alone leave an invalid `{url: ch-ekm-ext-exposure-address}` shell (no value)
whenever the whole optional block is unanswered. With the carrier, the gate sits on the carrier and
nothing at all is emitted. Mutually exclusive branches (address vs. unknown) are simply **two
carriers** with complementary contexts, like the transmission-route components.

Two things to get right:
- The context must be **single-valued**. A bare collection of answers
  (`country.combine(precise)`) can hold several values, and the engine emits the
  element **once per context value** (that is exactly how one evidence entry per manifestation is
  produced). Return a sentinel instead: `iif(<unknown>, {}, iif(<any answered>, true, {}))`.
- Value expressions inside a carrier read the QR **absolutely** (`%resource.descendants()…`), so the
  context is only a gate, not a scope.
- `defineVariable` **chains** in fhirpath.js
  (`%resource.defineVariable('a', …).defineVariable('b', …).select(…)`), and a variable may hold a
  `%factory`-built value, so each answer is read once and shared by the branches — that is how "Wo"
  binds `%ctry` / `%ctryUnknown` / `%base` / `%addr`.

Verified end-to-end (`scripts/extract-mpox.sh` + hand-built QR variants). Country and precise
location are **two items, each with its own unknown answer**, so the branches combine freely: a
country answered → `country` + Coding, `Land = unknown` → no `country` + `_country`
data-absent-reason; a precise location typed → `city`, `Ort = unknown` → no `city` + `_city`
data-absent-reason; nothing answered → **no** extension at all. The precise location is optional
(FOPH form harmonisation: not a mandatory field), so "country answered, precise location blank" →
`country` + Coding and no `city` — distinct from `Ort = unknown`, which carries the `_city` DAR.

### Conditional gating with `iif` — negation and the Boolean-criterion trap
Two recurring patterns when gating a templated element (empty context → element omitted):

- **Negating a boolean answer must cover the absent case.** A naïve
  `…answer.value.where($this != true)` only matches an explicit `false` and stays **empty** when the
  answer is unanswered — so the element wrongly stays omitted for "not selected". And you cannot wrap
  in `.not()`, because a boolean result (`true`/`false`) is *always* non-empty, so the context never
  gates. Use `iif` returning empty only for the true case:
  `iif(%resource.descendants().where(linkId='exposureHowUnknown').answer.value = true, {}, true)` — emits for
  `false` **and** absent (criterion empty → `iif` falls to the otherwise branch), omits only for
  `true`. (The returned `true` is just a non-empty sentinel to materialise the element; a constant
  `%factory.Coding(...)` value-path ignores the context scope.) Chain `iif`s for fallbacks, e.g.
  *emit sexualContactPartner only when not-unknown and no otherTransmission*:
  `iif(…unknown…value = true, {}, iif(…otherTransmission…value.exists(), {}, …sexualContactPartner…value))`.

- **An `iif` criterion must be a Boolean — a bare path is NOT "truthy".** `iif(…otherTransmission…answer.value, {}, X)`
  with a *string* answer does **not** treat the present string as true; FHIRPath only honours a Boolean
  criterion, so a non-boolean falls through to the **else** branch (the component fires even when the
  value is present). Wrap presence checks in `.exists()` (or `.empty()`, `= true`, …). The asymmetry to
  remember: a bare path is fine as an `iif` **value** branch (empty path → field omitted), but as a
  **criterion** it must be Boolean.

### A CONDITIONAL Bundle entry — one context, on the entry, and it must be the LAST entry
The Hospitalisation section (Mpox "Verlauf") is the first place where a whole **resource** has to
appear or not appear: answered "yes"/"unknown" the document carries an `Encounter`, answered "no"
it must carry none. The gate therefore sits on `Bundle.entry[n]` itself — and that pulls in two hard
constraints of the reference engine, both found the hard way.

**1. No nested `templateExtractContext` below it.** `walkTemplateForContexts` registers *every*
context as its own entry in the extract-path map, while `walkTemplateForContextValues` *also* attaches
every value below an outer context to that outer context. A context nested inside another therefore
has its values evaluated twice, once against the wrong focus; and because an entry path ending in an
array index is deleted from the template and re-inserted per context result
(`populateIntoTemplates` step 5a), inner and outer re-insertions then fight over the same indices.
Observed with a gate on the entry *and* on `reasonCode[0]`: the hospitalisation **answer** was written
out as the reason code, and the Encounter lost its static `resourceType` / `status` / `class` /
`subject`. Everything below the entry gate must be a plain `templateExtractValue`, reading the answers
absolutely via `%resource` and ending in `.first().select(%factory.…)` — `select()` on an empty
collection returns empty, so "not applicable" and "no element emitted" become the same thing without
an `iif`, and no half-built element can survive.

**2. The first value inserted decides what survives — write `fullUrl` first.** The engine seeds a
context-gated array element from the static template with a **shallow** spread,
`{...staticEntry, ...firstValue}` (`combineStaticTemplateData`); only *subsequent* values are
deep-merged. So the first value whose path starts at `resource.…` replaces the entire static
`resource` — `resourceType` included, which is not even addressable by a value directive. The fix is
an identity `templateExtractValue` on `entry[n].fullUrl` (a literal equal to the static fullUrl):
`fullUrl` precedes `resource` in the serialised entry, so it is walked first, and that first spread
overwrites `fullUrl` with itself, leaving the static resource intact for the rest to merge into.

**3. Conditional entries must be the LAST entries.** When the context is empty nothing is
re-inserted, so every *later* entry has shifted down by one while the extract paths recorded for
those entries still carry their original index. With the Encounter at `entry[4]`, answering "no"
produced a phantom eighth entry holding a half-built `Organization`. Moving it to the end of the
template's `entry` list removes the problem entirely (a document Bundle only fixes the position of
the Composition, which is first).

**Several conditional entries are fine, as long as they are all at the end.** The Mpox template now
has two — the hospitalisation `Encounter` and the cause-of-death `Observation`. Both are deleted in
step 5a and re-inserted per context result, and `entryPathPositionMap` / `getStartingIndex` track how
many were actually inserted at the shared base path `Bundle.entry`, so a dropped Encounter correctly
shifts the Observation down instead of leaving a hole. That bookkeeping exists only *between* gated
entries; a static entry after a gated one still breaks, which is the whole reason for the ordering
rule. Verified with "not hospitalised + died": seven static entries, no Encounter, and the cause-of-
death Observation last and intact.

### A 1..1 primitive that is sometimes a value and sometimes a data-absent-reason (Impfstatus, issue #29)
The vaccination rows are the first place where a **required** primitive has to be an answered value on
one branch and a `data-absent-reason` on another: `Immunization.occurrence[x]` and
`protocolApplied.doseNumber[x]` are both 1..1, and the last-dose date and the dose count were both
optional once the answer is "yes". Three engine/SUSHI facts collide here, all found the hard way:

> **Since issue #36 only the date splits the row.** FOPH (22.10.2026) made the dose count MANDATORY
> once "yes" is answered (a `required` item, enableWhen-gated, so the question itself stays
> optional), and decided that an UNANSWERED row is recorded as "unknown". So per row there are now
> four instances — `…Dated` / `…Undated` Immunizations and the `…No` / `…Unknown` Observations —
> and the "unknown" gate is "neither yes nor no" (`%resource.where(...)`), so it fires for an
> explicit "unknown", a cleared answer and a row absent from the response alike. Every row therefore
> reaches the wire, and `section[immunization]` is always present (it keeps an always-true gate,
> `%resource`, only to stay a gated element after the gated cause-of-death section). A "yes" without
> a dose count — impossible on the completed form — matches no gate and emits nothing rather than
> the dose sentinel. The form pre-selects "unknown"; the language previews bake that `initial` into
> `answerOption.initialSelected` (`que-11`).

> **Since issue #29 this bites on the "yes" branch only.** "No" and "unknown" no longer produce an
> Immunization at all — they are answers, and they go to `ChEkmObservationVaccinationStatus.value[x]`
> (see chapter 12). That halved the split: four Immunization instances for the 2 x 2 combinations of
> "which optional detail was answered" (two since #36), plus two entirely static Observations with
> no date and no dose count to be absent. The engine lessons below are unchanged.
>
> **FOPH form harmonisation (2026-10, not yet decided):** the proposal is one row per vaccination —
> "ja" with doses, date of the last dose and brand, or "Nein/Unbekannt" as ONE answer — and drops
> "Gemäss Impfausweis / Anamnese" (which this IG never asked). The merge is contested (it matters for
> vaccine breakthroughs, e.g. FSME), so the model keeps "nein" and "unbekannt" apart for now. If they
> merge, only the value set of `ChEkmObservationVaccinationStatus.value[x]` shrinks; the yes-only
> Immunization and its template instances are unaffected. (#36 then confirmed: "No" and "Unknown"
> stay apart.) Kept apart either way: the two Mpox
> rows (smallpox, mpox).

> **Issue #49 added the source of information back** ("Informationsquelle: Impfausweis / Anamnese"),
> asked per row and for every answer. It does not touch the split: it is in no gate, and each of the
> four instances carries ONE plain `templateExtractValue` on `reportOrigin` (Immunization) or `method`
> (Observation) that builds the whole CodeableConcept from the answered Coding. The element holds a
> static placeholder (`immunization-origin#record`) so the template validates against the required
> binding; the directive always runs, so an answer REPLACES the placeholder and no answer DELETES
> the element — the placeholder cannot survive. (`RuleSetImmunizationSourceAnswered`.)

**1. A required primitive that is sometimes a value and sometimes a data-absent-reason cannot live in
one template.** An element carrying only `templateExtractValue` artifacts is reported by SUSHI as
`occurrence[x] has minimum cardinality 1 but occurs 0 time(s)`, so the template needs real static
content — and whichever shape you pick is wrong on one branch: a sentinel value survives next to a
computed data-absent-reason, and a static data-absent-reason survives next to a computed value.
**The validator catches neither** — R4 has no invariant forbidding a value beside a
data-absent-reason — so a fabricated date would ship silently past QA.

**The resolution is to split the row** into mutually exclusive template instances (the obs-6 pattern
below), one per combination of "which optional details were answered", so that within each instance
an element is either statically absent or *always* answered — which is also what makes a sentinel
safe, since its directive can no longer return empty.

**And SUSHI's acceptance is not the last word: check the IG Publisher.** 

**2. Two carriers on one primitive fight over array indices.** `parseFhirPathToWritableSegments`
splices a trailing `extension[n]` off a directive's path, so `_x.extension[0].extension[0]` writes to
`_x.extension[0]` and a bare `_x.extension[0]` writes to `x` itself. When the *first* carrier yields
empty it is deleted, everything shifts, and the second carrier's recorded index now points at the
wrong slot — the observed symptom is the raw `valueString` directive leaking into the extracted
output next to the correctly built extension. **Use exactly one carrier per primitive**, and branch
*inside* its expression with a three-argument `iif`.

**3. A value directive targeting `array[0].field` used to APPEND instead of merging — FIXED in the
engine.** `protocolApplied[0].doseNumberPositiveInt` came out as a *second* `protocolApplied` entry
holding only the dose, leaving `targetDisease` in the first and violating `protocolApplied 1..1`.
The cause was in `walkTemplateAndInsertValue`: when both the existing node and the evaluated value
are objects it calls `deepmerge`, whose **default array strategy is concatenation**, so an array
nested inside the merged object was appended to rather than merged by index. Fixed by passing an
index-wise `arrayMerge`, applied here via `patch-package`
(`scripts/extract/patches/@aehrc+sdc-template-extract+1.0.15.patch`, auto-applied on `npm install`)
and submitted upstream. Note this only bites under a `templateExtractContext` — a gated array
element is re-seeded from the static template and then deep-merged; without a gate the value is
assigned directly and the bug does not appear.

**Corollary for the section.** `Composition.section[immunization]` needs one `entry` per row, so it
carries two value directives. Before the engine fix the gated section was re-seeded once per
directive and the static `code.coding` array was concatenated, emitting the LOINC coding twice; the
index-wise `arrayMerge` fixes that too.

### Mutually exclusive ELEMENTS force mutually exclusive TEMPLATE INSTANCES (obs-6)
> **No longer applies to the cause of death** — issue #28 decided that "unknown" is the *answer*
> `sct#261665006` in `valueCodeableConcept`, not a `dataAbsentReason` (the same shape
> `Encounter.reasonCode` already had for an unknown hospitalisation reason). All three answers now
> go to one element, so ONE template instance and ONE gated Bundle entry cover the whole question,
> and `ChEkmObservationCauseOfDeath.dataAbsentReason` is `0..0`. Kept here because the engine lesson
> is general and the next mutually-exclusive pair will hit it.

The cause-of-death Observation used to write `valueCodeableConcept` for a known cause and
`Observation.dataAbsentReason` for "unknown". Only one of them ever survives extraction — but a
single template instance has to carry BOTH carriers, and the IG Publisher validates the template as
a real Observation, where `obs-6` ("dataAbsentReason SHALL only be present if Observation.value[x] is
not present") makes that an error. It also cascades: the Composition referencing an invalid
Observation stops conforming, and the Bundle then reports `Slice 'Bundle.entry:Composition': a
matching slice is required, but not found`.

The `%factory` carrier idiom cannot help — it hides an *extension* from the template, and
`dataAbsentReason` is an element. Nor is suppression an option: `input/ignoreWarnings.txt` does not
actually suppress these (the `tab-container` entry is listed there and its errors are still counted).

The workaround was two template instances — `ExtractedCauseOfDeath` (value + focus) and
`ExtractedCauseOfDeathUnknown` (dataAbsentReason) — on two Bundle entries whose gates are mutually
exclusive, so exactly one materialises and each is a valid Observation on its own. The Composition's
`section[cause-death].entry` then had to be *computed* (pointing at whichever instance fired) rather
than static.

Generalises to: **any two elements a profile or invariant declares mutually exclusive need one
template instance each**, because a template is validated as an instance even though it never
behaves as one. And the cheaper way out, where the model allows it: **do not split one question
across two elements** — an explicit "unknown" answer is data, and belongs in `value[x]` with the
others.

**A gated element needs at least one value path to fire at all** — `evaluateAndInsertIntoPath` loops
over the context's `valuePathMap`, so a context with no values inserts nothing, however true its
expression is. `section[cause-death]` (0..1, `entry` 1..1) is gated on the person having died, and
its value path is the `entry` reference. Its target is always the same Observation since #28, but it
stays a computed value for exactly this reason (and it is the reference that must not dangle).

**How deep that value sits decides whether the identity trick is needed.** The shallow
`{...staticElement, ...firstValue}` spread replaces whole top-level keys: a value at depth 1
(`section.entry`) leaves the static `title` and `code` untouched, so nothing extra is required, while
a value under `resource.…` on a gated Bundle entry wipes out the entire static resource — hence the
identity `fullUrl` value there. Worth checking rather than assuming: an identity value added for a
depth-1 case is dead weight.

Verified for all four hospitalisation combinations: "yes" + reported pathogen (Encounter with
`period.start` and `reasonReference`), "yes" + other (`reasonCode`), "unknown" (Encounter with
nothing but `hospitalization.extension[data-absent-reason]`), "no" (no Encounter, and no `encounter`
reference on either the Composition or the Condition); and for all four death combinations: not
deceased (no Observation, no section, no `deceasedDateTime`), deceased without a date
(`_deceasedDateTime` data-absent-reason), cause = other (`valueCodeableConcept` verbatim, no
`focus`), cause = unknown (`valueCodeableConcept = sct#261665006` verbatim, no `focus`, no
`dataAbsentReason` — re-verified after #28).

> ✅ **The template artifacts now validate with 0 errors** (verified via the IG Publisher). This
> needed: the carrier + `%factory.Extension` idiom for `onsetDateTime`/`department` (whole extension
> built at extraction, so the template carries no half-built extension), and placeholder defaults for
> `Patient.gender` / `Bundle.timestamp` (required fields otherwise only templated). A few benign
> `WARNING`/`INFORMATION` remain (e.g. the carrier extension's `context = Element` advisory) — those
> are expected for a template.

### One question, two targets: "trans Person" = Nein (issue #35)

The question has three answers (`ChEkmTransPerson`), but only two of them are gender identities.
`trans Mann` / `trans Frau` go to `Patient.extension[genderIdentity]` (`individual-genderIdentity`,
bound to `ChEkmGenderIdentity`); `Nein` cannot — "gender identity = No" is not a statement, SNOMED CT
has no "cisgender"/"not transgender" concept, and dropping it would make "Nein" look like "not
answered", which FOPH wants kept apart. So `Nein` is extracted as a
`ChEkmObservationTransgenderStatus` (`code` `sct#1384187000` "Identifies as transgender", `value`
`373067005` "No"), the same answer-vs-assertion split as the Impfstatus. On the extraction side:

- `ExtractedPatient` filters the answer with `where(code != '373067005')` before building the
  extension, so "Nein" emits no extension.
- `RuleSetTransgenderStatus.fsh` holds the static Observation, its gated Bundle entry
  (`RuleSetTransgenderStatusEntry`, LAST, like every conditional entry) and the gated reference
  `section[1].entry[1]` in the social-history section (`RuleSetTransgenderStatusSectionEntry(1)`),
  inserted by Gonorrhoea, Mpox and Hepatitis C. Invasive pneumococcal disease does not ask it.
- Round trips: Gonorrhoea answers "Nein" (Observation, no extension), Mpox "trans Mann" (extension,
  no Observation), Hepatitis C leaves it unanswered (neither).

"Nein" is not pre-populated: the launch context is the Patient, which cannot carry it.

### Disease-specific questions: a separate QuestionnaireResponse (Hepatitis C, Mpox)

Not every form question has a resource to be extracted into, and there will be many more of them
than the forms modelled so far suggest (therapies, clinical judgements, risk behaviour, contact
tracing). Inventing a Condition, Observation or local code for each would bake a guess into the
profiles. Hepatitis C has two such questions today, the "Krankheitsverlauf" (akut / chronisch /
Zirrhose / Hepatokarzinom / General wellbeing) and "Diagnose im Rahmen einer Blutspende" (ja / nein /
unbekannt, from the wish-list of the earlier mapping sheet). Their answers travel as a
**separate, disease-specific QuestionnaireResponse** in
`Composition.section[diagnosis].entry[questionnaire-response]`, and every other answer of the form
goes into a resource and is not repeated there.

> The answer lists are not final. The FOPH form harmonisation now proposes the Krankheitsverlauf as
> akut / chronisch / virämisch / avirämisch, with Zirrhose and Hepatokarzinom moving to the
> manifestation; the blood-donation question is not on its list yet. Either change touches only the
> module's answers (`ChEkmHepatitisCCourseOfDisease`), not the mechanism described here.

| | |
| --- | --- |
| Questions | one MODULE each: `ChEkmQuestionnaireHepatitisCBloodDonation` (`blood-donation`), `ChEkmQuestionnaireHepatitisCCourseOfDisease` (`hepatitisc-course-of-disease`); each contributes ONE top-level item |
| Reporting form | `ChEkmQuestionnaireHepatitisC` assembles each module where it belongs: blood donation first in the Diagnose section, Krankheitsverlauf after the Manifestationsbeginn |
| Disease-specific questionnaire | `ChEkmQuestionnaireHepatitisCDiseaseSpecific` assembles the SAME modules into one group `hepatitisc-disease-specific`, in an order of its own; its `$assemble` output `ChEkmQuestionnaireHepatitisCDiseaseSpecificAssembled` is what the response names and is validated against |
| Extraction | none into resources; the template copies each module's item out of the form's response into the disease-specific response |
| Document entry | `ExtractedQuestionnaireResponseHepatitisC`, `questionnaire` = `…/ChEkmQuestionnaireHepatitisCDiseaseSpecificAssembled\|0.0.1`; CONDITIONAL — emitted (with its `section[diagnosis]` reference) only when at least one module was answered |
| Guarantee | `ChEkmQuestionnaireResponseDiseaseSpecificHepatitisC` + invariant `ch-ekm-qr-hepatitisc-questionnaire` (names the disease-specific questionnaire); `entry[questionnaire-response]` stays `0..1` on `ChEkmCompositionHepatitisC`, because both questions are optional on the form |

**Mpox (issue #43)** has one such question, decided in the meeting of 2.11.2026 to travel as a
QuestionnaireResponse with "unbekannt" as an answer: "Nach Manifestationsbeginn: Enger
Personenkontakt" (ja / nein / unbekannt, `ChEkmYesNoUnknown`) plus a free-text "Bemerkung", the last
question of the Exposition. Same construction, three differences:

- the module (`ChEkmQuestionnaireMpoxCloseContact`) asks two things, so its one top-level item is a
  GROUP, `close-contact-after-onset` > `close-contact`, `close-contact-note`. The context and the gates
  therefore test the group's children, `where(linkId = 'close-contact-after-onset' and
  item.answer.value.exists())`; the value copies the whole group. A remark without an answer to the
  contact question still opens the gate;
- linkIds plain: the question and its answers are not Mpox-specific;
- the response is referenced from `section[diagnosis].entry[questionnaire-response]` like the
  Hepatitis C one, although the question sits under Exposition: a document carries ONE disease-specific
  response for the questions of all sections, so a consumer looks for it in one place.

Profile `ChEkmQuestionnaireResponseDiseaseSpecificMpox` + invariant `ch-ekm-qr-mpox-questionnaire`;
`scripts/extract-mpox.sh` checks the open state (byte-identical copy), the closed state (no response,
no reference, every other entry unchanged) and the remark-only case.

**Why a second questionnaire, and why it is not a copy.** The response holds only the
disease-specific items, so it cannot name the reporting form: validated against the form, every
required question elsewhere would be reported missing. It needs a questionnaire of exactly its own
items. That questionnaire is not written by hand: it is a second modular root over the same modules,
so each question is defined once and both questionnaires are generated from it. `$assemble` only
resolves sub-questionnaires nested in a group, hence the one group.

**The copy is ONE context-gated placeholder for all modules.** Inside the template's group:

```
* item[0].item[0].linkId.extension[0].url = $sdc-templateExtractValue
* item[0].item[0].linkId.extension[0].valueString = "{}"
* item[0].item[0].extension[0].url = $sdc-templateExtractContext
* item[0].item[0].extension[0].valueString = "%resource.descendants().where((linkId = 'blood-donation' or linkId = 'hepatitisc-course-of-disease') and answer.value.exists())"
* item[0].item[0].extension[1].url = $sdc-templateExtractValue
* item[0].item[0].extension[1].valueString = "$this.where(linkId = 'blood-donation' or linkId = 'hepatitisc-course-of-disease')"
```

The context finds the answered items of the modules wherever the form placed them; the engine
inserts one element per context result at consecutive indices (as for `Condition.evidence`, one per
manifestation), and the value replaces each with the form's item, answers and children included.
The engine inserts a value only when the result has **exactly one** element (`getValueFromResult` in
`@aehrc/sdc-template-extract`), hence one top-level item per module. An unanswered module yields no
context result and therefore no item. The items come in the order of the form's response, which has
to agree with the disease-specific questionnaire's order, because QuestionnaireResponse validation
checks it.

**The whole response is conditional.** When **no** module was answered, the response would hold
nothing but the empty `hepatitisc-disease-specific` group, so its Bundle entry and its
`section[diagnosis]` reference are gated on "at least one module answered", and the document then
carries no response at all (`extract-hepatitisc.sh` checks both states). There is deliberately no
invariant demanding an answer: an earlier `ch-ekm-qr-hepatitisc-course` required the
Krankheitsverlauf, although neither the logical model (`courseOfDisease 0..*`) nor the form makes it
mandatory, and every report that left it empty failed validation.

That gate puts the placeholder's context **inside** another context, which the reference engine
does not handle cleanly (see `RuleSetEncounter.fsh`), and the shape above is what is left:

- every value below the entry gate is also evaluated against the gate's focus (`true`): a bare
  `$this` inserts `true` as an extra item, `$this.where(linkId = …)` is empty there;
- the gate re-inserts the entry from the static template, placeholder included, and the copies are
  spliced in before it, so the placeholder must have **no static content** (it is then an empty
  object, which the engine's final clean-up drops). Its `linkId` is therefore value-less, a carrier
  extension with the never-inserting expression `{}`, so that the template keeps its mandatory
  `linkId`;
- **one** placeholder, not one per module: two value-less linkIds are equal for `que-2` (+5 errors).
  And a placeholder with a static `linkId` and a plain value instead of a context is deleted while
  the engine strips the template, which shifts the next placeholder's index so that its extension
  is never stripped.

**Adding a disease-specific question** = a new module, its insert in the form (where it belongs) and
in the disease-specific root (at the same relative position), and its linkId in the placeholder's
two `where()` filters and in the two gates (Bundle entry, `section[diagnosis]` reference).

**Naming the linkIds.** A linkId only has to be unique within its questionnaire, and the response
names the disease-specific questionnaire, so the disease is already known. Therefore:

- only the **root group** carries the disease (`hepatitisc-form`, `hepatitisc-disease-specific`), as
  in every form of this IG;
- a **generic question** keeps a plain linkId (`blood-donation`: yes / no / unknown). The same
  question asked for another disease uses the same linkId, and the module can then move to
  `input/fsh/questionnnaire/` and be shared, like the hospitalisation module;
- a question whose **content is disease-specific** — usually its answer list — is prefixed with the
  disease (`hepatitisc-course-of-disease`, bound to `ChEkmHepatitisCCourseOfDisease`). A plain linkId
  must mean the same question in every disease, or anyone analysing the responses across diseases
  would mix different answer lists under one name. DEMIS does the same: in `rki.demis.disease` only
  15 of 419 linkIds carry the disease code (Gonorrhoea: `clinicalFindingNEGD`, `hivPrEPStatusNEGD`,
  `stiProphylaxisStatusNEGD`, `partnerNotifiedNEGD`), the others are plain and reused across diseases.

`scripts/extract-hepatitisc.sh` asserts the round trip: every copied item must be byte-identical to
the same linkId's item in the form's response, no placeholder may survive, and a response answering
neither question must extract to a document without a QuestionnaireResponse.

#### Three validator traps, in the order they were hit

Embedding a QuestionnaireResponse in a template that is itself `contained` in a Questionnaire is
squeezed between rules that were not written with each other in mind. All three were measured with
the IG Publisher against a 20-error baseline.

**1. A placeholder may not reuse the form's linkIds (+5 errors).** `que-2` is
`descendants().linkId.isDistinct()` evaluated on the Questionnaire, and `descendants()` walks into
`contained` — i.e. into the extraction template. A placeholder called `hepatitisc-form` therefore
reads as a duplicate of the form's own root item, on the root, the assembled and all three language
questionnaires. It cannot be suppressed: `input/ignoreWarnings.txt` does not apply to errors in this
Publisher, and the pre-existing `tab-container` line in that file is the standing proof — those 20
baseline errors are listed there and still counted.

**2. …but an invented linkId is only safe if the template names no questionnaire (+12 errors).** A
QuestionnaireResponse may only use linkIds that exist in the questionnaire it names, so an invented
placeholder gives "LinkId 'x' not found in questionnaire" — and because that makes the response
non-conformant, the diagnosis entry stops matching its slice, which takes the Composition out of
conformance and with it the Bundle's required `entry:Composition` slice. The escape is that the check
only runs when there *is* a questionnaire: the template's `questionnaire` carries the value
expression and **no value** (`_questionnaire` alone — the same value-less-carrier idiom
`Composition.date` uses), so the linkId check is skipped with an INFORMATION and the invented linkId
is free. This is why the profile leaves `questionnaire` at 0..1 rather than 1..1.

**3. The invariant must guard on `hasValue()`, not `exists()` (+1 error).** With `questionnaire`
value-less, `questionnaire.exists()` is still **true** — the element node is there, only the value is
missing — so a guard written that way opens on the template and the template fails its own
invariant. And it fails *silently*: the profile is reached through the `$this.resolve()` slice
discriminator, so the only symptom is the same "Slice 'Bundle.entry:Composition': a matching slice is
required, but not found" as trap 2, with nothing said about the response. The invariant is therefore:

```
questionnaire.hasValue() implies questionnaire.matches('^http://fhir[.]ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireHepatitisCDiseaseSpecific(Assembled|-(de|fr|it)-CH)([|].*)?$')
```

**What the guard costs.** A response that omits `questionnaire` escapes the check. Every real
response names the form it answers — the extracted one gets it from `%resource.questionnaire` — so
the guard is open for all of them, but this is a weaker statement than an unconditional invariant
with `questionnaire 1..1`. That stronger pair is a one-line change; it costs the 5 `que-2` errors of
trap 1, because the template would then have to reuse the form's linkIds to satisfy it.

**One more ordering rule.** The entry is ungated and therefore declared BEFORE the conditional
entries. Appending it after the Encounter / cause-of-death entries silently produces an *empty*
QuestionnaireResponse as soon as one of those gates does not fire — the index-shift failure
documented above, and the first thing to check if the copy ever comes back blank.


---


## 9. Uploading the questionnaire to our Forms Server

**`scripts/upload-questionnaire.sh`** PUTs the assembled questionnaire to the Smart Forms Forms
Server so it shows up in the hosted renderer's picker, without launching:

```
sushi .
scripts/assemble-questionnaire.sh ChEkmQuestionnaireGonorrhoea
scripts/upload-questionnaire.sh   ChEkmQuestionnaireGonorrhoea   # PUT Questionnaire/<id> -> /api/fhir
```

`scripts/upload-{gonorrhoea,mpox}.sh` are thin wrappers over it.

- Target base defaults to **`https://smartforms.ahdis.ch/api/fhir`** — the *FHIR server*, not the
  web app at the host root (see §1). Both the base and the questionnaire file are overridable.
- Uses **PUT by id** (upsert) so re-runs update the existing resource instead of creating
  duplicates; **`Content-Type: application/json`** as with the other Smart Forms scripts.
- The artifact goes up **verbatim** — contained extraction template and all `templateExtract`
  directives intact, so the server copy *is* the file in `input/resources/`.
- After upload it prints the canonical and a ready-to-open renderer link, and verifies the stored
  copy by diffing it against the artifact and counting directives.
- **Only forms are published.** `assemble-questionnaire.sh --upload` (and so `scripts/assemble.sh --upload`)
  skips a root whose assembled questionnaire has no extraction template: the disease-specific
  questionnaires (`ChEkmQuestionnaireHepatitisCDiseaseSpecific`, §8 "Disease-specific questions").
  Nobody fills them in; they exist so the IG can validate the disease-specific QuestionnaireResponse
  in each document, so they are published in the IG only and stay out of the renderer's picker.
  `upload-questionnaire.sh` called directly on such a file still uploads it — the rule lives in
  the assemble step, which is what publishes in bulk.

### Why the Forms Server runs a patched HAPI (since 2026-09-09)

Stock HAPI cannot store our questionnaires: the contained extraction template trips two independent
defects, both reported upstream:

- **[hapifhir/hapi-fhir#8238](https://github.com/hapifhir/hapi-fhir/issues/8238) — `HAPI-2223` NPE,
  write rejected.** A resource whose `contained[]` holds a **Bundle** with an `extension` on one of
  that Bundle's **root-level primitives** fails with `HTTP 500 HAPI-2223: Cannot invoke
  "BaseRuntimeChildDefinition.getElementName()" because "this.myDef" is null`. In our template that
  is exactly one spot: `_timestamp`, carrying `templateExtractValue = %resource.authored`.

  Bisected against HAPI 8.10.0 and hapi.fhir.org 8.11.16-SNAPSHOT. It is **not** search-parameter
  indexing (an earlier reading of this section said so — `Bundle.implicitRules`, which is a search
  parameter nowhere in R4, fails identically, while a **top-level** Bundle carrying the same
  extension stores fine), and **not** the directives in general (anything below the Bundle root —
  `meta`, `link`, `entry`, `entry.resource.*` — is fine). It is the **encoder**, not the indexer:
  matchbox (hapi-fhir 8.8.0) accepts the write and then serves a truncated, invalid body on every
  read, and `$validate` never surfaces it.

  This cannot be authored around: SDC requires the directive on `Bundle.timestamp` itself, and
  `Bundle` derives from `Resource`, not `DomainResource`, so it has **no `extension` element** —
  every attachment point at a Bundle root is a primitive `_x`, and all of them trip the bug. The
  `%factory.Extension` carrier (§8) needs a real `extension` slot and so does not apply.

- **[hapifhir/hapi-fhir#8370](https://github.com/hapifhir/hapi-fhir/issues/8370) /
  [FHIR/sushi#1631](https://github.com/FHIR/sushi/issues/1631) — extensions silently dropped.**
  SUSHI emits a value-less directive on a *repeating* primitive as `_x` alone, with no null-padded
  sibling `x` array (`HumanName.given`, `Address.line`). HAPI parses that as an unanchored extension
  and drops it: `201`, no `OperationOutcome`, 3 of 39 `templateExtractValue` directives (Gonorrhoea, at
  the time) simply gone from the stored copy. The FHIR R4 JSON rules call for `"given": [null]`, and SUSHI already emits
  that correctly as soon as one entry has a value — it only omits the array when *every* value is
  absent. Fixing it there makes the published IG artifacts conformant too.

**What runs instead.** `smartforms.ahdis.ch/api/fhir` is hapi-fhir-jpaserver-starter on **HAPI 8.8.0 plus
the two fixes**, built from the ahdis fork branch
[`ahdis/hapi-fhir@v8.8.0-pr8260-pr8371`](https://github.com/ahdis/hapi-fhir/tree/v8.8.0-pr8260-pr8371)
and deployed as `europe-west6-docker.pkg.dev/ahdis-ch/ahdis/hapi-fhir:8.8.0-pr8260-pr8371`
(manifests in `k8s-fhir.ch/ahdis-infomaniak/smartforms-ahdis-ch`, `hapi.yaml`; the EHR HAPI behind the
SMART launcher, `ehr-hapi.yaml`, runs the same image):

| Fix | Upstream status | Effect for us |
| --- | --- | --- |
| [hapifhir/hapi-fhir#8260](https://github.com/hapifhir/hapi-fhir/pull/8260) — null guard in `BaseParser$CompositeChildElement.shouldBeEncoded()` | PR **open**, in no HAPI release | the questionnaire with its contained template is stored instead of `HAPI-2223` |
| [hapifhir/hapi-fhir#8371](https://github.com/hapifhir/hapi-fhir/pull/8371) — keep extensions on a valueless repeating primitive (`"_line": [ {...} ]`) | merged, ships with HAPI **8.14.0** | the `given` / `line` directives are no longer dropped |

Until #8260 is in a HAPI release, **any** stock HAPI — CSIRO's Forms Server, hapi.fhir.org, matchbox
(which embeds HAPI and cannot even install the CH EKM package, [ahdis/matchbox#625](https://github.com/ahdis/matchbox/issues/625))
— rejects these questionnaires, and so would a HAPI rebuilt without the fork patch. Moving the Forms
Server to a newer HAPI means re-applying #8260 to it (and #8371, if older than 8.14.0).

**History.** The server ran stock HAPI first (the upload then stripped the template), then
**Blaze 1.10.1** from 2026-08-10, which stores resources as given and round-tripped the questionnaires
byte-identically, and has run the patched HAPI since 2026-09-09. The CH EKM build does not depend on the server's
operations either way: `$assemble`, `$populate` and `$extract` run locally, and validation is the IG
Publisher's job.

**After a database reset** the CH EKM examples are gone, and pre-population silently comes back empty
for the treating physician (`%user.practitioner.resolve()` has nothing to resolve). Reload them:
`./scripts/load_examples.sh https://smartforms.ahdis.ch/api/fhir`.

Because the template now survives upload, the server copy also keeps `%resource.authored` on
`Bundle.timestamp` rather than the 1900 placeholder (§8, "placeholder defaults"). Local `$extract`
is unaffected either way — it reads the file, not the server.

---

## 10. Pre-population (`$populate`) — engine choice, launch contexts, FHIRPath gotchas

Pre-population is wired with `sdc-questionnaire-initialExpression` (text/fhirpath) on the items,
reading from launch-context variables (`%patient`, `%user`) declared via the modular root's
`launchContext` extensions and propagated onto the assembled questionnaire.

### Engine: the SDC reference library (in-process), NOT hosted HAPI
`scripts/populate-gonorrhoea.sh` runs the **SDC reference `$populate`** (`@aehrc/sdc-populate`, the
same engine Smart Forms runs in-app) through a small local CommonJS wrapper
**`scripts/populate/populate.cjs`** (mirrors `scripts/extract/`; CJS for the same `fhirpath` directory-import
reason — §8). We **switched off the hosted HAPI `Questionnaire/$populate`** (smartforms.csiro.au,
HAPI 8.10.0 per §1) because:

- **HAPI does not resolve item/group-level `variable` extensions.** The Person section's
  `zipCode`/`city`/`country`/`canton` read a `person`-group `variable` (`%homeOrFirstAddress` =
  `%patient.address.where(use='home').combine(%patient.address).first()`); on HAPI these came back
  **empty even though the Patient has an address** (no error). The reference engine resolves them.
  Two ways to cope: keep the group `variable` (works on the reference engine, what the renderer
  uses) **or** inline the full path per item (portable across both engines). The treating-physician
  Practitioner/Organization fields inline the path (`%user.practitioner.resolve().…`,
  `%user.organization.resolve().…`) for the same reason; the Person section keeps its group
  `variable`.
- It matches what the **Smart Forms renderer** actually does.

> The HAPI-specific gotchas below are kept because a *deployed* host may still use HAPI; the
> initialExpressions are written to work on both engines.

### `%user` is a PractitionerRole, delivered via `fhirContext` — Organization is derived via `resolve()`
The modular root declares **two** launch contexts (propagated onto the assembled questionnaire):

| `launchContext` name | type | variable | how the test feeds it | SMART launch delivery |
| --- | --- | --- | --- | --- |
| `patient` | Patient | `%patient` | `patient` param | top-level launch context |
| `user` | **PractitionerRole** | `%user` (treating physician's role) | **`fhirContext`** entry (see below — NOT the `user` param) | token-response `fhirContext` (or `fhirUser` resolved to one) |

**First attempt vs. current design.** The first version declared a *third*, custom launch context
(`organization`, via a new CodeSystem `ChEkmLaunchContext`) delivered through SMART App Launch's
**`fhirContext`** (token-response mechanism,
https://build.fhir.org/ig/HL7/smart-app-launch/scopes-and-launch-context.html#fhircontext-exp) —
spec-justified since SDC's launchContext value set (`patient|encounter|location|user|study`) has no
Organization code and is extensible, but it meant wiring (and keeping in sync) two separate resources
for "the physician" and "their organization", plus a bespoke CodeSystem.

The current design instead types `%user` as a **PractitionerRole** — which is also what a real SMART
launch commonly hands back as `fhirUser`/`user` for clinical users — and lets the Practitioner and
Organization fields **resolve** `PractitionerRole.practitioner` / `PractitionerRole.organization`
themselves (`%user.practitioner.resolve()…`, `%user.organization.resolve()…`, see §3). One launch
context instead of two; the Organization can never drift from the physician's actual affiliation; no
custom CodeSystem.

**Gotcha: the PractitionerRole must still go through `fhirContext`, not the engine's `user`
parameter.** `@aehrc/sdc-populate`'s `createLaunchContextParam()` only binds its dedicated `user`
input to `%user` when the launchContext's declared type is **literally `Practitioner`** (hardcoded
check; confirmed in `inAppPopulation/utils/inputParameters.ts`, and the demo app's own copy is even
marked `// FIXME need to eventually extend this to other resources`). For any other declared type —
our `PractitionerRole` — that path is skipped, and `%user` is instead populated from a **`fhirContext`
entry**, looked up by `resourceType` (`resolvedFhirContextReferences[resourceType]`) but bound to the
FHIRPath variable under the launchContext's **`name`** (`user`). This is exactly the pattern documented
in the real renderer's `packages/smart-forms-renderer/src/stores/smartConfigStore.ts` (comment:
*"resolvedFhirContextReferences, keyed by resource type e.g. `{ "PractitionerRole": <PractitionerRole> }`"*)
— so it is not a workaround specific to our test harness. `scripts/populate/populate.cjs` therefore
passes `fhirContext: [{ role: 'launch', type: 'PractitionerRole', reference: 'PractitionerRole/<id>' }]`
and nothing on `user`; `fetchResourceCallback` resolves that reference (fetched from the local HAPI
instance), and `%user` ends up bound to the PractitionerRole exactly as the renderer would deliver it.

**The trade-off: `resolve()` needs a real, reachable FHIR server — it bypasses `fetchResourceCallback`
entirely.** Confirmed by reading the reference engine source: FHIRPath's `resolve()` is implemented
natively in `fhirpath.js` (`additional.js engine.resolveFn` → `requestResourceByUrl`), which does a
plain HTTP `fetch` against `<fhirServerUrl>/<type>/<id>` using `ctx.processedVars.fhirServerUrl`. That
value comes from `fetchResourceRequestConfig.sourceServerUrl`, which `@aehrc/sdc-populate` threads
into **every** FHIRPath evaluation (questionnaire-level `variable`s, `initialExpression`s,
`itemPopulationContext` — see `createFhirPathContext.ts` / `evaluateExpressions.ts`). It does **not**
go through the library's own `fetchResourceCallback` hook (that hook only resolves `fhirContext`
entries and reference/batch-context launch parameters — the old Organization-via-`fhirContext`
mechanism). Consequences:
- **In production** (Smart Forms, real SMART launch): `sourceServerUrl` is set to the launch `iss`
  (see `apps/demo-renderer-app/src/components/PrePopButton.tsx`), a FHIR server the app already has
  token-scoped read access to — so `resolve()` just works, no extra wiring.
- **In our offline CLI test**: there is no FHIR server unless we run one. `scripts/populate.cjs` now
  takes a `fhirServerUrl` (default `http://localhost:8080/fhir`) and passes it as
  `fetchResourceRequestConfig.sourceServerUrl`; `scripts/populate-gonorrhoea.sh` requires the **local
  HAPI instance** to be running first:
  ```
  ./scripts/start_hapi.sh              # HAPI FHIR at http://localhost:8080/fhir
  ./scripts/load_examples.sh   # PUTs Practitioner/Organization/PractitionerRole/Patient examples into it
  ```
  `load_examples.sh` loads the resources in dependency order (Practitioner, Organization, then the
  `ChEkmPractitionerRoleTreatingPhysicianExample` that references both) so `resolve()` can find them
  by relative reference.

### Pre-population in the Smart Forms playground requires a local HAPI

In the hosted playground (https://smartforms.csiro.au/playground) `%patient` pre-populates out of the
box, but the treating-physician / organization fields stay **empty by default**. That is not a bug in
the questionnaire — it is the same `%user`-is-a-PractitionerRole + `resolve()` design described above,
and the playground has to be pointed at a server that actually holds our examples. Two independent
reasons it fails against the playground default (`https://hapi.fhir.org/baseR4`):

1. **Picking a "user" alone does nothing.** The playground's user picker yields a **`Practitioner`**,
   passed on the engine's `user` parameter — which `createLaunchContextParam()` only binds when the
   declared launchContext type is literally `Practitioner`. Ours is `PractitionerRole`, so it is
   skipped, and `%user` stays unbound unless a **PractitionerRole is also picked** (the playground puts
   that one into `fhirContext`, exactly as our `populate.cjs` does).
2. **Even a bound `%user` resolves against the playground's source server.** `resolve()` fetches
   `<sourceFhirServerUrl>/Practitioner/<id>` and `/Organization/<id>`, so the referenced resources must
   live on that same server.

**Setup (once per browser):**

```
./scripts/start_hapi.sh              # HAPI FHIR at http://localhost:8080/fhir
./scripts/load_examples.sh   # PUTs Practitioner/Organization/PractitionerRole/Patient into it
```

Then in the playground:

1. **Settings → Source FHIR server** → `http://localhost:8080/fhir`. Browsers treat `http://localhost`
   as a potentially-trustworthy origin, so this is *not* blocked as mixed content from the HTTPS page.
2. Pick **Patient** `ChEkmPatientInitialsExample`.
3. Pick **User** `ChEkmPractitionerTreatingPhysicianExample` — the PractitionerRole picker is scoped to
   the selected user (`/PractitionerRole?practitioner=<userId>`), so the user must be chosen first.
4. Pick **PractitionerRole** `ChEkmPractitionerRoleTreatingPhysicianExample`. **This step is the one
   that binds `%user`** — without it the whole treating-physician block stays empty.
5. Load the assembled questionnaire and run **Pre-populate**.

All 28 answers (10 patient, 8 physician, 10 organization) should appear — the same result
`scripts/populate-gonorrhoea.sh` produces on the CLI, which is the quicker way to verify the
expressions without the browser.

> To demo without a local server, run `./scripts/load_examples.sh https://hapi.fhir.org/baseR4` and
> leave the playground on its default source server; the ids are stable, so steps 2–5 are unchanged.

### FHIRPath gotchas (HAPI-specific, but the expressions satisfy both engines)
Two non-obvious rules emerged getting `nationality` and `genderIdentity` (both read from Patient
**extensions**) to populate against HAPI:

- **Use `extension.where(url = 'xyz')`, NOT the `extension('xyz')` shortcut.** HAPI's FHIRPath
  engine does **not** implement the `extension(url)` shortcut function. With `%patient.extension('…
  patient-citizenship')…` the answer comes back **empty** (no error); rewriting to
  `%patient.extension.where(url = '…patient-citizenship')…` populates it. (Both forms are
  equivalent and both work in fhirpath.js with the R4 model — this is HAPI-specific.) The
  `nationality` initialExpression in `ChEkmQuestionnairePersonGeneral.fsh` and `genderIdentity` in
  `ChEkmQuestionnairePersonGenderIdentity.fsh` use the `.where(url=)` form for this reason; the
  organization `department` extension is read the same way.
- **Use the explicit typed accessor `.valueCodeableConcept`, not polymorphic `.value`.** The
  polymorphic `value` accessor only resolves when the FHIR model is loaded; `.valueCodeableConcept`
  works with or without it, so it is the safer choice in an initialExpression.

Putting both together, the working pattern for "read a CodeableConcept out of a (possibly nested)
extension" is:

```
%patient.extension.where(url = '<outer-extension-url>').extension.where(url = '<sub-name>').valueCodeableConcept.coding.first()
```

---

## 11. Item validation — `regex` vs. `targetConstraint`

Two ways to validate an answer in these forms; the choice is forced by what the renderer reads.

**`regex` extension (`http://hl7.org/fhir/StructureDefinition/regex`) — genuinely item-scoped.**
Smart Forms reads it directly off the item (`getRegexString` in
`packages/smart-forms-renderer/src/utils/extensions.ts`, applied in `validate.ts`) and surfaces
inline validation. It even unwraps a `matches('…')` wrapper, but a bare pattern works too. Use it
for pure **format/length** checks. Example — `ahvn13OrIdn` ("AHV / IDN (FL)") in
`ChEkmQuestionnairePersonGeneral.fsh` carries `regex = "^[0-9]{13}$"` (+ `maxLength = 13`): 13
digits is what the AHV number (ch-core `ahvn13-length`: 756 + 10 digits) and the Liechtenstein IDN
(ch-elm `idn-length`) have in common. A regex **cannot** express the AHV digit-check
(`ahvn13-digit-check`) — that, and the length invariant, are still enforced by the IG Publisher on
the extracted Patient; the form regex is only a UX guard.

**`targetConstraint` (`http://hl7.org/fhir/StructureDefinition/targetConstraint`) — on the ITEM it
checks.** Its `Context` is `Questionnaire` **and** `Questionnaire.item`. Smart Forms reads both:
`extractTargetConstraints()`
(`packages/smart-forms-renderer/src/utils/questionnaireStoreUtils/extractTargetConstraint.ts`) takes
the root's extensions and recurses into every `item[*].extension`, recording the item's linkId so the
`human` message renders under that field (a `location` FHIRPath overrides it). This section used to
say "root only"; an item-level constraint is rendered too (verified, see below). Put it on the item:
`$assemble` keeps an item's extensions but drops a sub-questionnaire's root extensions (§10), so a
root-level constraint only works on the modular root.

**Polarity: the `expression` is TRUE when the answers are VALID.** The renderer sets
`isInvalid = !result` (FHIR invariant semantics). The `human` message is plain text: the language previews do not translate it yet.

Verified in the Smart Forms playground (1.5.0) with an item-level constraint on
`manifestationBeginUnknown` (issue #41, "date and unknown, not both"):
`(…manifestationBeginUnknown… .where($this = true).exists() and …manifestationBeginDate… .exists()).not()`
(at the time the box was still a boolean)
showed its message under the box. It was replaced by an `enableWhen` (§1, the Manifestationsbeginn note), so no
targetConstraint is live in the IG today.

TODO: currently commented out
// Birthdate validation: dateOfBirth (defined in the Person sub-questionnaire) must be in
// [1900-01-01, today()]. Authored as a Questionnaire-level targetConstraint here on the modular
// root so it propagates onto the assembled form the renderer loads ($assemble drops a child's
// root extensions but keeps the root's). Smart Forms binds it to the item via the `location`
// FHIRPath; the `expression` evaluates TRUE when the value is INVALID (out of range), so the
// renderer would show `human` and (severity=error) blocks submission. `today()` is the dynamic bound.
// see issue https://github.com/aehrc/smart-forms/issues/1971
// * extension[+].url = $targetConstraint
// * extension[=].extension[+].url = "key"
// * extension[=].extension[=].valueId = "dateOfBirthRange"
// * extension[=].extension[+].url = "severity"
// * extension[=].extension[=].valueCode = #error
// * extension[=].extension[+].url = "expression"
// * extension[=].extension[=].valueExpression.language = #text/fhirpath
// * extension[=].extension[=].valueExpression.expression = "%resource.descendants().where(linkId='dateOfBirth').answer.value.where($this < @1900-01-01 or $this > today()).exists()"
// * extension[=].extension[+].url = "human"
// * extension[=].extension[=].valueString = "Geburtsdatum muss zwischen dem 01.01.1900 und heute liegen."
// * extension[=].extension[+].url = "location"
// * extension[=].extension[=].valueString = "Questionnaire.descendants().where(linkId='dateOfBirth')"



The commented-out `dateOfBirthRange` above predates this: its expression is TRUE when the date is
INVALID (wrong polarity for the renderer) and it sits on the root. Re-enable it as an item-level
constraint on `dateOfBirth` with the expression negated.

**Rule of thumb:** item-local format/length → **`regex`** on the item; cross-field or
expression/range validation, or anything needing a translated `human` message → **`targetConstraint`
on the item** it reports on.

---

## 12. "Unknown" — when it is a value and when it is a data-absent-reason

Nearly every group of these forms offers the reporting physician some form of "unknown" ("unbekannt"
on the German form), and the
same word ends up on the wire in two very different shapes. This chapter is the rule that decides
which, written down after issue
[#28](https://github.com/ahdis/ch-ekm/issues/28) moved the cause of death from one shape to the
other.

### The rule: the TARGET ELEMENT decides, not the question

> **Can the target element hold a code?**
> **Yes** → write `sct#261665006 "Unknown (qualifier value)"` as the value, like any other answer.
> **No** (it is a `dateTime`, an ISO-3166 `string`, a free-text `string`) → leave the element without
> a value and attach `extension[data-absent-reason] = asked-unknown`.

"Unknown" is an **answer**: the physician was asked and responded. `dataAbsentReason` says
something weaker and different — *no value was recorded* — and it hides the answer in a place a
consumer has to look for separately. So the value shape is the default, and the data-absent-reason
is the fallback used only where the element's type makes a code impossible.

The same rule stated from the consumer's side: **one question, one element, one shape, whatever the
answer.** A question whose answer sometimes lands in `value[x]` and sometimes in `dataAbsentReason`
forces every reader to check two places, and — as `obs-6` proved for the cause of death (section 8)
— it forces the extraction template to carry two mutually exclusive instances of the same resource.

### Where each shape is used

**Value (`sct#261665006` in a CodeableConcept):**

| Form item | On the wire |
| --- | --- |
| `hospitalisationReason` (Hospitalisationsgrund) | `Encounter.reasonCode` — `RuleSetEncounterHospitalisation` |
| `manifestationPresent` = unknown (Manifestationen vorhanden?) | `Condition.evidence.code` — `RuleSetEvidenceManifestationList` (#38) |
| `deathCause` (Todesursache) | `Observation.valueCodeableConcept` — `RuleSetObservationCauseOfDeath` (#28) |
| `exposureHowUnknown` (Übertragungsweg unbekannt) | `ChEkmExposure.component[transmissionRoute].valueCodeableConcept` — `RuleSetComponentExposure` |
| `exposureHowSexualContactPartner` = unknown (Sexualkontakt – Geschlecht) | `ChEkmExposure.component[sexualContactPartner].valueCodeableConcept` — `RuleSetComponentExposure` (#32) |
| `exposureHowConfirmedCaseContact` = unknown (Mpox, Kontakt mit laborbestätigtem Fall) | `ChEkmExposure.component[confirmedCaseContact].valueCodeableConcept` — `RuleSetComponentExposureContacts` (#44) |
| `immunizationStatus…` = No / Unknown / unanswered (Impfstatus) | `ChEkmObservationVaccinationStatus.valueCodeableConcept` — `RuleSetVaccinationStatusNo` / `…Unknown` (#29, #36) |

Note the third: the form item is a **boolean check-box**, yet extraction materialises the SNOMED
code via `%factory.Coding(...)`, and `ChEkmMpox` / `ChEkmGonorrhoea` *bind* that component to
`ChEkmExposureTransmissionRoute`, which contains `261665006`. A "yes/no" widget in the form says
nothing about the shape on the wire — the profile does.

**Data-absent-reason (the element type leaves no choice):**

| Form item | On the wire | Why not a value |
| --- | --- | --- |
| `exposureWhereCountry` = unknown | `Address.country` absent, `_country` DAR | `Address.country` is an ISO 3166 string; `261665006` is not a country code |
| `exposureWherePreciseLocation` = unknown | `Address.city` absent, `_city` DAR | `Address.city` is free text |
| `manifestationBeginUnknown` ticked | `Condition.onsetDateTime` absent + DAR | `dateTime` primitive |
| `deathDate` left blank (with `deceased` ticked) | `Patient.deceasedDateTime` absent + DAR | `dateTime` primitive |

All four are built with the carrier + `%factory.Extension(...)` idiom described in section 8 — a
data-absent-reason cannot be pre-declared in a template, because a to-be-computed `valueCode` leaves
the extension valueless and fails `ext-1`.

**Each "unknown" sits on the element it belongs to.** The exposure address asks two independent
questions, so the DAR goes on `Address.country` or on `Address.city` — never on the Address as a
whole. That keeps "country unknown, precise location Zurich" and "country CH, precise location
unknown" both
reportable. `ChEkmExtExposureAddress` used to declare an Address-level
`valueAddress.extension[unknown]` slice, from the earlier assumption of a single "unknown" box on
the reporting form (issue #26); extraction never emitted it and it has been removed.

### The one place that still differs: Hospitalisation yes/no/**unknown**

`hospitalisationStatus` answered "unknown" produces an `Encounter` carrying nothing but
`hospitalization.extension[unknown] = asked-unknown` (`ChEkmEncounter`,
`RuleSetEncounterHospitalisation`). This is the only case where the DAR shape is a **modelling
choice** rather than a consequence of the element's type, and it is worth understanding before it is
copied:

* The same instance can carry both idioms at once — `reasonCode = sct#261665006` (a value) next to
  the `hospitalization` DAR (an absence), two encodings of "unknown" in one Encounter.
* `Encounter.hospitalization` is FHIR's admission/discharge backbone (`admitSource`,
  `dischargeDisposition`, `reAdmission`). A DAR there reads "the admission/discharge details are
  unknown", not "whether there was a hospitalisation is unknown". The profile comment concedes the
  element is there only because an empty BackboneElement would violate `ele-1`.
* To say "we do not know whether the person was hospitalised", the document nonetheless emits an
  Encounter with `class = IMP "inpatient encounter"`, referenced from `Composition.encounter` and
  `Condition.encounter` — it asserts the stay in `class` while denying knowledge of it in
  `hospitalization`.

Hospitalisation is now the **only remaining deviation**. The other place where the *fact itself*,
not one of its details, can be unknown is the Impfstatus row, and issue #29 moved it onto exactly
the shape this chapter prescribes: the answer is a value in
`ChEkmObservationVaccinationStatus.value[x]`, and the resource that asserts the fact — the
`Immunization` — is emitted only for "yes". (The death group deliberately has no "unknown" on "Ist
die Person verstorben?": a reporting physician either knows of a death or does not report one. Its
"unknown" lives one level down, on the cause.)

The vaccination row is worth reading as the template for fixing the hospitalisation, because the two
problems were identical. `Immunization.status` is a required 1..1 code with no "unknown" concept,
exactly like `Encounter` having no CodeableConcept for "was there a stay?". The first attempt at
#29 did what the Encounter still does: it kept the resource and bolted the correction on — `status =
not-done` plus a **modifier** extension saying "actually, unknown". That is strictly worse than a
plain DAR, because the resource now asserts something false in a modifier element and relies on the
consumer honouring a second one to take it back. Splitting by answer removed the contradiction
instead of annotating it. The Encounter can take the same route: an Observation carrying
yes/no/unknown, with the Encounter emitted only for "yes" — a modelling change, not a rename, and
still open. It will not go away on the form side: the harmonised standard of the FOPH form
harmonisation keeps Hospitalisation **Ja / Nein / Unbekannt** (with Eintrittsdatum and
Hospitalisationsgrund) for every pathogen that asks it, so "unknown" stays a real answer.

### Two smaller things worth knowing

**A blank field is not the same as an answered "unknown".** `manifestationBeginUnknown` is an
explicit check-box; `deathDate` is simply left empty. Both end as `asked-unknown`, but only the
first actually distinguishes "asked, not known" from "skipped". The death date gets away with it
because the item is `enableWhen`-gated on `deceased` — the reporter has already asserted the death,
so an empty date under a ticked box is a deliberate blank.

**The German label comes from the supplement, not from the code display.** All value sets carry
`261665006 "Unknown (qualifier value)"`; `Unbekannt` / `Inconnu` / `Sconosciuto` come from
`ch-ekm-snomed-language-supplement` via the `useSupplement` binding parameter on the item's
`answerValueSet`. The display that reaches the wire is whatever the renderer put in the answer, so
extracted instances legitimately show either.
