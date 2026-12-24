# AGENTS.md — CH EKM Implementation Guide

Orientation guide for AI agents and developers working on this repository.

## What this project is

**CH EKM (Elektronische klinische Meldung)** is a FHIR R4 Implementation Guide of the
Swiss Federal Office of Public Health (FOPH / BAG), Communicable Diseases Division. It
enables clinicians (or brokers acting on their behalf) to send **clinical findings on
notifiable communicable infectious diseases** to the FOPH electronically.

A report is a **FHIR Document** (a `Bundle` of type `document`) built around a
`Composition`. The IG is organism-specific: a generic CH EKM base layer is specialised
per disease (Gonorrhoea, Hepatitis C, Invasive Streptococcus Pneumoniae, …).

- Package id: `ch.fhir.ig.ch-ekm` · canonical `http://fhir.ch/ig/ch-ekm`
- FHIR version: **4.0.1** · status `draft` · version `0.0.1`
- Dependencies: `ch.fhir.ig.ch-core 6.0.0`, `ch.fhir.ig.ch-term 3.4.x`, `ch.fhir.ig.ch-elm 1.15.x`
  (+ `ch.fhir.ig.ch-lab-report 2.0.0`, declared only so SUSHI sees `ch-elm-patient`'s parent),
  `hl7.fhir.uv.sdc 4.0.0`, and TEMPORARILY `hl7.fhir.uv.tools.r4 1.3.1` (IG Publisher 3.0.8 adds a
  `path-image-source` parameter its bundled tools 1.3.0 does not know; remove once the Publisher ships
  1.3.1+, see TODO.md). CH Core stays on 6.0.0 because CH ELM builds on it — revisit for all
  IGs together once CH Core 7.0.0 is published (7.0.0-ballot next to CH ELM's 6.0.0 put every
  `ch-core-*` profile into the package graph twice).
- CI build: https://build.fhir.org/ig/ahdis/ch-ekm/branches/master/index.html

This IG uses **two parallel representations** of the report content:

1. **Logical models** (`input/fsh/logical/`) — one element per *form item*, mirroring the
   reporting forms (e.g. the Gonorrhoea form). They carry `Mapping` blocks that map
   each form item to the target FHIR profile. These are the **master** for the
   forms/questionnaires work (the reporting form may differ slightly from the model).
2. **FHIR profiles** (`input/fsh/profiles/`) — constrain real FHIR resources (`Bundle`,
   `Composition`, `Condition`, `Observation`, `Patient`, …) for the actual wire format.

## Repository layout

| Path | Contents |
| --- | --- |
| `input/fsh/profiles/` | Resource profiles, extensions, invariants |
| `input/fsh/logical/` | Form logical models (one element per form item) + `Mapping` to profiles |
| `input/fsh/terminology/` | `CodeSystem`s and `ValueSet`s (+ a `ConceptMap`) |
| `input/fsh/examples/` | Instance examples, grouped by organism (`Chikungunya/`, `Gonorrhoea/`, `HepatitisC/`, `InvasiveStreptococcusPneumoniae/`, `Mpox/`) and shared Patient/Practitioner/Organization examples; the per-disease questionnaire roots and `$extract` templates live here too |
| `input/fsh/questionnnaire/` | Disease-agnostic SDC sub-questionnaires + `RuleSets.fsh`; `extract/` holds the reusable `$extract` rule sets |
| `input/fsh/ALIAS.fsh` | All FSH aliases (code systems, extensions, value sets) |
| `input/pagecontent/` | Narrative IG pages (`index`, `api`, `usecase`, `guidance`, `profiles`, `terminology`, `examples`, `changelog`, `extensions`) |
| `input/pdf/` | Layout files of the PDF forms, their generated element lists and the font; see its `README.md` |
| `input/images-source/` | PlantUML sources for use-case diagrams |
| `scripts/` | Questionnaire tooling (formerly `tests/`): `$assemble` / `$populate` / `$extract` runners, the language-preview builder, `load_examples.sh`; plus `generate-overview-svgs.py` (the two overview figures on `profiles.md`) and `pdf/` (the PDF forms) |
| `sushi-config.yaml` | SUSHI / IG configuration, menu, dependencies, pages |
| `expansion-params.json` | Terminology expansion params (SNOMED CT Swiss Extension) |
| `gonorrhoea.png` | Image of the Gonorrhoea reporting form (green = sections to be turned into an SDC Questionnaire) |

## Profiles

### Document structure
- **`ChEkmDocument`** (← `CHCoreDocument`) — the report `Bundle`; entry Composition only `ChEkmComposition`.
  Obeys `ch-ekm-patient-birthdate`.
- **`ChEkmComposition`** (← `CHCoreComposition`) — `status=final`,
  `category = sct#423876004 "Clinical report"`, `type = sct#722143004 "Infectious disease
  diagnostic study note"`. Author is a `ChEkmPractitionerRole` (treating physician *or*
  broker). Sliced `section`: `diagnosis` (1..1), `laboratory`, `medication`, `immunization`,
  `risk-factors`, `social-history`, `cause-death`, `past-illness`. There is
  deliberately **no** `hospitalization` section — the hospitalisation is `Composition.encounter`
  → `ChEkmEncounter` and nothing else.
  - `section[diagnosis]` → `ChEkmCondition` (+ optional `QuestionnaireResponse`)
  - `section[laboratory]` → `ChEkmServiceRequest` (+ optional `ChEkmObservationSeroconversion`)
  - `section[past-illness]` (LOINC 11348-0, issue #53) → `ChEkmConditionPreviousIllness`, one per
    previous illness reported ("Vorangegangene Erkrankung(en)" of the vector-borne forms); `code` the
    illness (`ChEkmPreviousIllness`, extensible), `onsetDateTime` the year when given. Only "ja" is
    asked, so there is no "no"/"unknown" shape: an unticked illness produces nothing.
  - `section[social-history]` → `ChEkmExposure` (+ optional `ChEkmObservationTransgenderStatus`)

### Clinical content
- **`ChEkmCondition`** (← `CHCoreCondition`) — diagnosis + manifestations. `code` (the
  disease), `onsetDateTime` (manifestation begin, with `data-absent-reason` for unknown),
  `evidence` = manifestation.
- **`ChEkmEncounter`** (← `CHCoreEncounter`) — the hospitalisation (Verlauf). Referenced from
  `Composition.encounter` and from the diagnosis `Condition.encounter`. `class = IMP`,
  `period.start` = Eintrittsdatum, Hospitalisationsgrund in `reasonReference` (the diagnosis
  Condition) or `reasonCode`. "Hospitalisation unknown" is the only use of `hospitalization`:
  it then carries nothing but `extension[unknown]` = `data-absent-reason#asked-unknown`;
  "no" produces no Encounter at all.
- **`ChEkmObservationCauseOfDeath`** (← `Observation`) — the cause of death (Verlauf / Zustand).
  `code = loinc#79378-6`, `valueCodeableConcept` = the reported disease, `74964007` "Other" **or
  `261665006` "Unknown"** — all three answers are values, `dataAbsentReason` is `0..0` (issue #28,
  same treatment "unknown" gets in `Encounter.reasonCode`). `focus` → the diagnosis
  Condition when the reported disease is the cause. An Observation rather than a Condition because
  the form asks a closed question and `value[x]` is an answer while `Condition.code` would assert a
  diagnosis; HL7 US VRDR made the same move between STU1 and STU2.
  Referenced from `Composition.section[cause-death]`. The death itself is
  `ChEkmPatient.deceasedDateTime` (with a `data-absent-reason` slice for "died, date unknown"), so
  the fact of death is answerable from the Patient alone.
- **`ChEkmExposure`** (← `Observation`) — the "Exposition" / Exposure (how/where exposed). Mirrors
  HL7 Europe HDR *Infectious Contact*: `category` from `ChEkmExposureClass`,
  `code = EXPAGNT`, `extension[exposureAddress]` for the place (Wo — country as ISO code +
  `iso21090-codedString`, precise location as `city`, or a `data-absent-reason` when reported as
  unknown; `0..*`, several places only on the vector-borne forms, #37), `effective[x]` + `component[dateOfEntry]` /
  `component[dateOfDeparture]` (travel dates, #39) for the time (Wann). Also on the base (issue
  #44, asked by Mpox only today): `component[contactRoute]` ("Andere Übertragungswege", radio
  buttons: value from `ChEkmExposureContactRoute` — contact as medical / nursing staff or in the
  household) and `component[confirmedCaseContact]` (value from `ChEkmYesNoUnknown`, "unknown" a
  value), local `ChEkmExposureComponent` codes. Likewise `component[occupationalActivity]` (issue #48,
  "Berufliche Tätigkeit", Mpox only today): value from `ChEkmExposureOccupationalActivity` — five
  local groups of occupations by how close the contact with other people is (`ChEkmOccupationalActivity`;
  deliberately not SNOMED CT, see the comment there) or `sct#261665006` unknown. Form module
  `examples/Mpox/ChEkmQuestionnaireMpoxOccupationalActivity.fsh` (a group `occupation` with the one
  item, the last block of the Exposition), extraction
  `RuleSetComponentExposureOccupationalActivity`. The form side is the rule sets in `ChEkmQuestionnaireExposureHow.fsh`, which
  Mpox arranges in its own "Wie" module `ChEkmQuestionnaireExposureHowMpox` (the contacts sit above
  "Anderer Übertragungsweg", which `$assemble` cannot insert conditionally); extraction
  `RuleSetComponentExposureContacts`.
- **The "Impfstatus" section (issues #29, #36) — one entry per form row, but the RESOURCE TYPE
  depends on the answer.** The question is optional and pre-selected to "unknown"; a row left
  unanswered is reported exactly like "unknown" (FOPH, #36). Only `yes` describes a vaccination; `no` and `unknown` are answers to a
  closed question, and R4 `Immunization.status` has no "unknown" (an earlier draft used
  `not-done` + a modifier extension that took the assertion back — removed). Both resource types are
  referenced from `Composition.section[immunization]` (LOINC 11369-6, the section code CH VACD also
  uses), whose `entry` is sliced by profile into `immunization` / `vaccination-status`.
  Each row also asks the **source of information** (#49, "Informationsquelle: Impfausweis /
  Anamnese", single choice, optional, not gated on "yes"; per row because the Mpox form asks it per
  line, the invasive pneumococcal disease form once for its single row). It goes to the resource the
  row produces: `Immunization.reportOrigin` for `yes`, `Observation.method` for `no` / `unknown`
  (Observation has no `reportOrigin`), both bound required to `ChEkmImmunizationInformationSource`
  (HL7 `immunization-origin` `#record` / `#recall`). `primarySource` is not set.
  - **`ChEkmImmunization`** (← `CHCoreImmunization`) — `yes` only, so `status = completed (exactly)`.
    `occurrenceDateTime` = the last dose, `protocolApplied.doseNumberPositiveInt` = the total number
    of doses. The dose count is MANDATORY once "yes" is answered (#36; required form item +
    invariant `ch-ekm-immunization-dose-count`); the date is optional, so it can be valueless with a
    `data-absent-reason` `#asked-unknown`. `protocolApplied.targetDisease` names the vaccination;
    `vaccineCode` (1..1) is the picked Swiss brand code, else the SNOMED CT vaccine product for that
    target disease. `occurrence[x]` is 1..1, which is why extraction needs two mutually exclusive
    Immunization template instances (`…Dated` / `…Undated`) — see `RuleSetImmunization.fsh` and
    forms-summary.md §8.
  - **`ChEkmObservationVaccinationStatus`** (← `Observation`) — `no` and `unknown`.
    `code = sct#408864009 "Vaccination status"` (SNOMED has no pre-coordinated vaccination-status
    concept for smallpox or mpox), `value[x]` = `373067005` No or `261665006` Unknown,
    `dataAbsentReason` `0..0` — same treatment "unknown" gets in `ChEkmObservationCauseOfDeath`.
    A single mandatory `component` names the vaccination, entirely in SNOMED CT: `component.code` is
    the vaccine product of the row (the same concept `ChEkmImmunization` uses as its `vaccineCode`
    fallback) and `component.value` the target disease, so both halves of one form line answer
    "which vaccination?" identically. The two Observation template instances are static apart from
    `method` (the source of information).

- **`ChEkmObservationSeroconversion`** (← `Observation`, issue #53) — "Dokumentierte Serokonversion".
  `code = sct#1290194006` "Seroconversion (finding)", `valueCodeableConcept` from `ChEkmYesNoUnknown`
  (required; "unknown" a value, `dataAbsentReason 0..0`). Referenced from
  `section[laboratory].entry[seroconversion]`. The Chikungunya form asks ja / nein only (`ChEkmYesNo`);
  the Hepatitis C variant (+ unbekannt, + date of the last negative serology) is still open.

- **`ChEkmObservationTransgenderStatus`** (← `Observation`) — the "Nein" answer of the form question
  "trans Person" (issue #35). `code = sct#1384187000` "Identifies as transgender" (the parent of both
  trans concepts), `valueCodeableConcept` fixed to `373067005` "No", `dataAbsentReason 0..0`. The two
  trans answers are NOT here: they are the gender identity, `ChEkmPatient.extension[genderIdentity]`.
  "No" is not a gender identity (and "not trans man / trans woman" ≠ cisgender), but FOPH wants it apart
  from "not answered" — same answer-vs-assertion split as the Impfstatus. Referenced from
  `Composition.section[social-history].entry[transgender-status]`; unanswered emits neither shape.

### Person / actors
- **`ChEkmPatient`** (← `ch-elm-patient` ← `ch-lab-patient` ← `CHCorePatient`) and four
  representation variants reflecting the privacy rules (see `guidance.md`). Deriving from the CH ELM
  Patient means the lab and the clinical report send the FOPH the same Patient: name
  (`ch-elm-humanname`), identifiers (incl. the Liechtenstein `IDN`), the `home` address slice and the
  ELM invariants come from there, and `ChEkmPatient` only adds gender identity, citizenship,
  `deceasedDateTime`, the female/male `gender` binding and a mandatory country code, and closes the
  retired `ch-elm-ext-vct-code` name extension (the VCT code is an identifier, as in CH ELM). The
  forms ask the AHV number and the IDN in ONE field (`ahvn13OrIdn`, "AHV / IDN (FL)", issue #45):
  13 digits starting with 756 extract to `identifier[AHVN13]`, any other to `identifier[IDN]`;
  pre-population takes the AHV number, else the IDN (forms-summary.md §8, "Context-gating"). The variants
  cannot inherit from `ChElmPatientInitials` / `HIV` / `VCT` as well (single parent), so they repeat
  those constraints:
  - `ChEkmPatientInitials` — initials only (name-initials invariant; no address line / telecom)
  - `ChEkmPatientHIV` — masked name + 2-char HIV code extension (`ch-elm-ext-hiv-code`, from CH ELM)
  - `ChEkmPatientVCT` — VCT identifier, masked name
  - `ChEkmPatient` (full name) — for e.g. Hepatitis C
- **`ChEkmPractitionerRole / Practitioner / Organization`** (← CH Core) — treating
  physician and broker roles.
- **`ChEkmServiceRequest` / `ChEkmSpecimen`** — laboratory information.

### Disease specialisations (pattern to follow for new organisms)
For Gonorrhoea (`profiles/ChEkmGonorrhoea.fsh`):
`ChEkmDocumentGonorrhoea` → `ChEkmCompositionGonorrhoea` → constrains
`section[diagnosis]` to `ChEkmConditionGonorrhoea` (fixes `code = sct#15628003`, evidence
bound to `ChEkmGonorrhoeaManifestation`) and `section[social-history]` to
`ChEkmExposureGonorrhoea` (adds sliced components: `transmissionRoute`,
`sexualContactPartner`, `relationshipType`, `otherTransmission`).
HepatitisC and InvasiveStreptococcusPneumoniae follow the same shape.
Mpox additionally constrains `section[immunization]` to `ChEkmImmunizationMpox` (target diseases
fixed to `ChEkmMpoxImmunizationTargetDisease`, smallpox + mpox) and
`ChEkmObservationVaccinationStatusMpox` (the same two target diseases, plus the two vaccine products
in `ChEkmMpoxVaccineProduct` as the component code), and `section[diagnosis].entry[questionnaire-response]`
to `ChEkmQuestionnaireResponseDiseaseSpecificMpox` (issue #43, see "disease-specific questions" below).
Invasive pneumococcal disease does the same for
its single row: `ChEkmImmunizationInvasivePneumococcalDisease` /
`ChEkmObservationVaccinationStatusInvasivePneumococcal`, with
`ChEkmInvasivePneumococcalDiseaseImmunizationTargetDisease` (`sct#16814004`) and
`ChEkmInvasivePneumococcalDiseaseVaccineProduct` (`sct#836398006`).
Chikungunya (`profiles/ChEkmChikungunya.fsh`, issue #53) does the same for its five rows:
`ChEkmImmunizationChikungunya` / `ChEkmObservationVaccinationStatusChikungunya`, bound to the GROUP
value sets `ChEkmVectorBorneImmunizationTargetDisease` (Chikungunya, Dengue, FSME, Gelbfieber,
Japanische Enzephalitis) and `ChEkmVectorBorneVaccineProduct` — a later vector-borne disease that asks
the same rows reuses them for its own profiles.

### Storing an extracted report
- **`ChEkmDocumentReference`** (← `CHCoreDocumentReference`) — indexes a stored document Bundle and
  links it to the patient record on the server (`subject`), which a document Bundle cannot do itself.
  Same `type`/`category` as `ChEkmComposition`; `masterIdentifier` = `Bundle.identifier`,
  `content.attachment.url` = the Bundle's location, by reference only (`data` 0..0).
  `author` = the treating physician's **Practitioner** on that server (not the SMART user's
  PractitionerRole), captured at `$populate` in the hidden `physicianReference` item.
- **`ChEkmExtractTransaction`** (← `Bundle`) — the `$extract` output: a transaction of exactly the
  document Bundle (`ChEkmDocument`) + its `ChEkmDocumentReference`; invariant `ch-ekm-docref-document`
  checks the two point at each other. See forms-summary.md §8.

### Sending a report to the FOPH (API, issue #46)
- **`ChEkmPublishDocumentReference`** (← `DocumentReference`, file `profiles/Publish.fsh`) — a copy of
  CH ELM's `PublishDocumentReference` with `contained[document]` = `ChEkmDocument` (CH ELM's slice is
  typed to `ch-elm-document`, so it cannot be derived from). `POST [base]/DocumentReference`, document
  `contained`, `content.attachment.url` = `#<Bundle.id>` (invariant `ch-ekm-resolveableurl`),
  `identifier` = the Bundle's identifier. Not `ChEkmDocumentReference` (that one indexes a stored
  document by reference). The response (`PublishDocumentReferenceResponse`, `ch-ext-elm-status`) and
  the CapabilityStatement are CH ELM's, only linked from `api.md`. Example
  `ChEkmPublishDocumentReferenceGonorrhoea` contains `ChEkmBundleGonorrhoea`, with no `meta.profile`
  on any of it.

### Extensions & invariants
- Extensions (`profiles/Extensions.fsh`): `ChEkmExtExposureAddress`, and the template-only carrier
  `SdcTemplateExtractExtension`. The HIV code and the Organization department are CH ELM's
  `ch-elm-ext-hiv-code` / `ch-elm-ext-department` (aliases `$ch-elm-ext-…`), not CH EKM copies.
- Invariants (`profiles/Invariants.fsh`): `name-initials`, `ch-ekm-dateTime`,
  `ch-ekm-patient-birthdate` (on `ChEkmDocument`, taken over from CH ELM: birth date >= 1900-01-01 and
  not after `Bundle.timestamp`),
  `ch-ekm-docref-document`, `ch-ekm-docref-subject-patient`, `ch-ekm-docref-author-practitioner`,
  `ch-ekm-resolveableurl` (from CH ELM, on `ChEkmPublishDocumentReference`).

## Logical models (form models)

Located in `input/fsh/logical/`. Each is a `Logical` with `Characteristics: #can-be-target`
and one element per form item, plus a `Mapping` to the corresponding profile.

- **`ChEkmPersonForm`** → maps to `ChEkmPatient` (Person to Patient).
- **`ChEkmManifestationForm`** → maps to `ChEkmCondition`. `manifestationPresent` ("Manifestationen
  vorhanden?", #38) is for the forms with a list of manifestations; Gonorrhoea sets it 0..0.
- **`ChEkmExposureForm`** → maps to `ChEkmExposure` (the "Wo"/where part).
- **`ChEkmExposureVectorBorneForm`** (same file) → the "Wo" / "Wann" of the vector-borne forms: several
  places (`where 0..*`, #37), so it is no child of `ChEkmExposureForm`.
- **`ChEkmHospitalisationForm`** → maps to `ChEkmEncounter` (the Verlauf / Hospitalisation part).
- **`ChEkmDeathForm`** → maps to `ChEkmPatient.deceasedDateTime` + `ChEkmObservationCauseOfDeath`
  (the Verlauf / Zustand part).
- **`ChEkmImmunizationForm`** → maps to `ChEkmImmunization` (the `yes` answer) **and** to
  `ChEkmObservationVaccinationStatus` (`no` / `unknown`) — two `Mapping` blocks. Describes ONE row
  of the "Impfstatus" section (target disease, yes/no/unknown, source of information, doses, last
  dose date, product); a
  disease instantiates it once per vaccination type it asks about.
- **`ChEkmTreatingPhysicianForm`** → `Practitioner` + `Organization` form models.
- **`ChEkmLabForm`** → `ChEkmOrganizationLab` (the "Labor" block: the analysing laboratory).
  Disease-agnostic; the sibling of `ChEkmTreatingPhysicianOrganizationForm`, differing only in what
  is mandatory (here: the name alone).
- **`ChEkmLabSpecimenForm`** → `ChEkmSpecimen` (the sample: Entnahmedatum + Material), reached from
  `ChEkmServiceRequest.specimen`. Its own model because only some organisms' forms ask for it.
- **`ChEkmLabSeroconversionForm`** (in `ChEkmLabForm.fsh`) → `ChEkmObservationSeroconversion`
  ("Dokumentierte Serokonversion" ja / nein).
- **`ChEkmPreviousIllnessForm`** → `ChEkmConditionPreviousIllness`: ONE row of "Vorangegangene
  Erkrankung(en)" (the illness, "ja", the year); a disease instantiates it once per illness it asks.
- **`CHEkmGonorrhoeaForm`** — the disease-level aggregate: `person`, `exposure`,
  `manifestation`, `treatingPhysician`, each refining the generic form models for
  Gonorrhoea (e.g. `surnameInitial 1..1`, `surname 0..0`; adds the Gonorrhoea
  transmission sub-structure `transmission.sexualContactPartner / relationshipType /
  otherTransmission / unknown`).
- **`ChEkmInvasivePneumococcalDiseaseForm`** — the disease-level aggregate: its own `person`
  (initials, no gender identity), `manifestation` and one-row `immunization` sub-forms, plus the
  generic `ChEkmLabForm` / `ChEkmLabSpecimenForm`, `ChEkmHospitalisationForm`, `ChEkmDeathForm`,
  `ChEkmExposureForm` and treating-physician models.
- **`ChEkmMpoxForm`** — the disease-level aggregate: its own `person` (full name + gender identity),
  `manifestation`, `exposure` (adds the "Wie" transmission block, → `ChEkmExposureMpox`, and the
  close contact after the manifestation begin, → the disease-specific QuestionnaireResponse) and a
  two-row `immunization` (`smallpox`, `mpox`), plus the generic `ChEkmHospitalisationForm`,
  `ChEkmDeathForm`, `ChEkmLabForm` (issue #42; no sample) and treating-physician models.
- **`ChEkmHepatitisCForm`** (file `CHEkmHepatitisCForm.fsh`) — the disease-level aggregate: its own
  `person` (full name) and `manifestation` (incl. `courseOfDisease`, mapped to the
  QuestionnaireResponse the document carries), plus the generic `ChEkmLabForm`,
  `ChEkmHospitalisationForm`, `ChEkmDeathForm`, `ChEkmExposureForm` and treating-physician models.
  `ChEkmHepatitisCExposureForm` (a copy of the Gonorrhoea "Wie" block) is NOT in the aggregate — the
  Hepatitis C "Wie" is still open (TODO.md).
- **`ChEkmChikungunyaForm`** — the disease-level aggregate: its own `person` (full name, no gender
  identity), `manifestation` and five-row `immunization`, `laboratory` (`ChEkmLabForm`,
  `ChEkmChikungunyaLabSpecimenForm` — the Entnahmedatum only, `material 0..0` —,
  `ChEkmLabSeroconversionForm`), `course` (hospitalisation, death), six
  `previousIllness` rows (`ChEkmPreviousIllnessForm`), the shared `ChEkmExposureVectorBorneForm` and the
  treating-physician models.

These logical models are the **master** for building the SDC Questionnaires — see
[forms-summary.md](forms-summary.md).

## Terminology

`input/fsh/terminology/`:
- **CodeSystems**: `ChEkmExposureComponent` (internal discriminator codes for Exposure
  components), `ChEkmRelationshipType` (Art der Beziehung), `ChEkmContactRoute` (Andere
  Übertragungswege: medical / nursing staff, household — #44), `ChEkmOccupationalActivity` (Berufliche
  Tätigkeit: five groups of occupations — #48), `ChEkmReportedPathogen` (the one
  "reported pathogen" answer shared by the hospitalisation-reason and cause-of-death questions — a
  pointer to the disease this report is about, not a clinical concept).
- **ValueSets**: per-disease manifestation sets (`ChEkmGonorrhoeaManifestation`,
  `ChEkmHepatitisCManifestation`, `ChEkmInvasivePneumococcalDiseaseManifestation`,
  `ChEkmHIVManifestation`, …), the bindings of `Condition.evidence.code`; the lists the forms offer
  are the subsets `ChEkm<Disease>ManifestationFormChoice`, without "none" / "unknown", which are
  answers of `ChEkmManifestationPresence` (yes / none / unknown, #38); `ChEkmExposureClass`, `ChEkmExposureTransmissionRoute`,
  `ChEkmExposureRelationshipType`, `ChEkmExposureContactRoute`, `ChEkmExposureOccupationalActivity`, `ChEkmPatientAdministrativeSex` (female/male only — `Patient.gender`
  is bound to it, issue #32), `ChEkmExposureSexualContactPartner` (female / male / `sct#261665006` unknown —
  "other" dropped too, still open in #32; bound by the Gonorrhoea/Mpox exposure profiles), `ChEkmGenderIdentity` (trans man / trans woman, International Edition
  `1332083003` / `1332082008` — not the US Edition codes; the binding of `Patient.extension[genderIdentity]`),
  `ChEkmTransPerson` (the form item's answers: those two + `373067005` "No", issue #35),
  `ChEkmServiceRequestReason`, `ChEkmOtherNoneUnknown`,
  `ChEkmHepatitisCCourseOfDisease`, `ChEkmYesNoUnknown`, `ChEkmHospitalisationReasonChoice`,
  `ChEkmCauseOfDeathChoice`, `ChEkmMpoxImmunizationTargetDisease`,
  `ChEkmVaccinationStatusNoUnknown`, `ChEkmMpoxVaccineProduct`, `ChEkmChikungunyaManifestation`,
  `ChEkmYesNo` (the seroconversion answers), `ChEkmYes` ("ja" alone: the one option of the previous-illness tick boxes), `ChEkmVectorBorneImmunizationTargetDisease`,
  `ChEkmVectorBorneVaccineProduct`, `ChEkmPreviousIllness` (the six illnesses of the vector-borne
  forms), `ChEkmImmunizationInformationSource`
  (HL7 `immunization-origin` `#record` / `#recall`, #49; its de/fr/it labels come from the supplement
  `ChEkmImmunizationOriginLanguageSupplement`). The vaccine brand list and the
  target disease list are NOT redefined here — `ChEkmImmunization` reuses the CH VACD value sets that
  `CHCoreImmunization` already binds (`$SwissVaccinesVS`, `$TargetDiseasesVS`, both from ch-term).
- **ConceptMap**: `ChEkmSexToHl7Gender` (biological sex → administrative gender).

**Prefer an external canonical over a local wrapper.** `Specimen.type` and the "Material" form item
both bind DIRECTLY to `http://fhir.ch/ig/ch-elm/ValueSet/ch-elm-results-complete-spec` (alias
`$ch-elm-results-complete-spec`). A local `ChEkmSpecimenType` used to wrap it with nothing but
`include codes from valueset …`; it added no concepts, and the nested include made tx.fhir.ch refuse
`useSupplement` on it with HTTP 422, breaking the questionnaire language previews. A wrapper that
adds no concepts is not worth that.

**"Unknown" has two shapes on the wire, and the target element decides which**: if it can hold a
code, the answer is `sct#261665006` in `value[x]` / `reasonCode` / a component; if it is a `dateTime`
or a plain string (`Address.country`, `Address.city`), the element is left empty and carries
`extension[data-absent-reason] = asked-unknown`. The full rule, the inventory of every "unknown"
in the IG and the one case that still deviates (Hospitalisation yes/no/unknown) are in
forms-summary.md §12.

Note (per `README.md`): the production terminology (ValueSets/CodeSystems) is maintained
by the FOPH on the **ABN environment** and pulled via the ABN API into `input/resources/`.
Terminology expansion uses the SNOMED CT Swiss Extension via `expansion-params.json`.

## Conventions

- **Internal FOPH sources stay out of the repo and GitHub.** The NASURE form harmonisation (the
  FOPH Confluence pages and the "NASURE form harmonisation" dashboard) is internal: never link to it,
  or copy page names or comments from it, in the IG, commits, issues or PRs. Write the decision
  itself ("NASURE proposal: Frau / Mann / unbekannt"), not where it came from.
- **Naming**: profiles/instances are PascalCase `ChEkm…`; ids are kebab-case
  `ch-ekm-…`. (Minor inconsistency in the repo: some files use `CHEkm…` — match the
  surrounding file when editing.)
- **Aliases**: always reuse the aliases in `ALIAS.fsh` (`$sct`, `$loinc`, `$v3-ActClass`,
  `$data-absent-reason`, `$bfs-country-codes`, CH Core canonicals, …). Add new external
  references there rather than inline URLs.
- **Examples**: live under `input/fsh/examples/<Organism>/`; `setMetaProfile: never` is set
  in `sushi-config.yaml`, so examples do **not** auto-stamp `meta.profile`.
  Exception by design: the `$extract` document templates set it explicitly to the disease profile,
  so every extracted document declares which profile it is validated against.
- **Unknown / absent data**: modelled with `data-absent-reason` (e.g. unknown
  manifestation begin date, masked names).
- New organism → add: a manifestation `ValueSet`, disease `Document/Composition/Condition
  (/Exposure)` profiles, a `…Form` logical model + mappings, and an example `Bundle`.
- The table on `examples.md` is GENERATED at build time (`{% sql %}` over the Publisher's
  `package.db`): one row per profile whose base is `ch-ekm-document`, the rest found by name from
  `ChEkmDocument<Disease>` — `ChEkmCondition<Disease>` (its fixed `code`), `ChEkm<Disease>Form`,
  `ChEkmQuestionnaire<Disease>Assembled` / `-de-CH` / `-fr-CH` / `-it-CH`,
  `ChEkmDocument<Disease>-extracted`, `ChEkmBundle<Disease>`, plus every QuestionnaireResponse whose
  `questionnaire` is `…/ChEkmQuestionnaire<Disease>Assembled`. `logical.md` is generated the same way:
  per disease the aggregate `ChEkm<Disease>Form` and every logical model named `ChEkm<Disease>…Form`
  that derives from a shared `ChEkm…Form` (labelled by that parent); the shared table lists the
  logical models whose base is `Base` and that are not a disease aggregate, with the targets of their
  `Mapping`s. Keep to those names and a new organism appears on both pages without editing them.
- **Logical-model `Mapping` rules are FHIRPath** (`#text/fhirpath`) over the document Bundle,
  written with the shortcuts defined in `scripts/generate-question-table.py` (`SHORTCUTS`:
  `%patient`, `%condition`, `%exposure`, `%encounter`, `%causeOfDeath`, `%lab`, `%specimen`,
  `%practitioner`, `%organization`, `%vaccination` (the row's entry, bound by the `code` of the
  vaccination row's group = its target disease), …; `CONSTANTS`: `%dar` and other extension URLs), e.g.
  `* email -> "%practitioner.telecom.where(system = 'email').value" #text/fhirpath`. A comment starting
  with `Unknown:` marks where an answered "unknown" goes, `Not answered:` what a blank question
  produces; `^meaningWhenMissing` on the element says it in prose. A disease model that maps an
  element REPLACES its parent's rules for that element, so restate all of them (incl. `Unknown:`).
  From these, `scripts/generate-question-table.py` generates the "Questions" page
  (`input/includes/questions-table.md`) and `input/images/ch-ekm-questions.csv` / `.xlsx` (one row
  per linkId, texts in en/de/fr/it, two columns per disease: asked, and on the PDF form), and CHECKS every FHIRPath against the
  extracted example documents (report: `temp/question-table-report.md`; it never fails).
  `scripts/build.sh` runs it after the `extract-*.sh` scripts and `scripts/pdf/generate_pdf.py`; after editing only a mapping, run
  `sushi .` and the script. Commit the regenerated files.
- The two overview figures on `profiles.md` — `input/images/ekm-resource-relationships.svg` (how the
  resources reference each other, top down from the Composition) and `ekm-document-bundle.svg` (the
  document Bundle and its entries) — are GENERATED by `scripts/generate-overview-svgs.py` and
  committed. They draw the base profiles by hand-placed coordinates, not from the FSH: when a profile
  adds or changes a reference, a Composition section or an entry, edit the script, re-run
  `python3 scripts/generate-overview-svgs.py` and commit the regenerated SVGs; never edit the SVGs
  directly. Same palette as the hand-written `ekm-form-phases.svg` / `ekm-implementation-paths.svg`.

## Build & validation

**Which scripts to run, in which order, after which change: see the "Building" section of
`README.md`** (`./scripts/build.sh` runs the whole chain: assemble, extract, PDF forms, question table, IG Publisher).

SUSHI compiles `input/fsh/**` → `fsh-generated/resources/`; the HL7 **IG Publisher**
renders the IG into `output/`.

```bash
sushi .                 # compile FSH → fsh-generated/ (syntax + basic checks)

# Everything: assemble, extract, PDF forms, question table, IG Publisher. PUBLISHER_JAR names the Publisher jar;
# without it the script looks for input-cache/publisher.jar, then for the jar of the VS Code FHIR
# Tools extension.
PUBLISHER_JAR=/path/to/publisher.jar ./scripts/build.sh

./scripts/build.sh --no-publisher   # all generated files, without the IG Publisher
```

**Validate examples/profiles with the IG Publisher** (the project's preferred validator —
not the matchbox MCP). The Publisher validates all examples against their profiles during
the build; warnings to ignore are listed in `input/ignoreWarnings.txt`. Results land in
`output/qa.html` (and `output/qa.txt`) — check the error count there after a build.

## Use cases

Two reporting scenarios (`input/pagecontent/usecase.md`, diagrams in
`input/images-source/`):
1. **Treating physician** sends directly — `Composition.author` = treating physician.
2. **Broker** sends on behalf of the physician — `Composition.author` = broker,
   `Condition.recorder` = treating physician.

## Forms / SDC Questionnaires

A separate effort builds **SDC Questionnaires** from the logical models, to be rendered in
the **Smart Forms** viewer (`../smart-forms`), using a **modular questionnaire** approach
(reusable sub-questionnaires assembled per disease via `$assemble`). See
[forms-summary.md](forms-summary.md) for the full analysis and build plan.

All questionnaire tooling lives in `scripts/` (renamed from `tests/`) and runs the **SDC
reference libraries locally** — no server round-trip:

```bash
sushi .                                    # FSH -> fsh-generated/
./scripts/assemble.sh                      # sushi + $assemble for EVERY modular root
./scripts/assemble-gonorrhoea.sh           # $assemble  -> input/resources/…Assembled.json
./scripts/populate-gonorrhoea.sh           # $populate  -> pre-filled QuestionnaireResponse
./scripts/populate-mpox.sh                 # $populate, incl. the `encounter` launch context
./scripts/populate-hepatitisc.sh           # $populate, same three launch contexts as Mpox
./scripts/populate-invasivepneumococcaldisease.sh  # $populate, same three launch contexts
./scripts/populate-chikungunya.sh          # $populate, same three launch contexts
./scripts/extract-gonorrhoea.sh            # $extract   -> input/resources/Bundle-ChEkmDocument…-extracted.json (document)
                                           #               + Bundle-ChEkmTransaction…-extracted.json (document + DocumentReference)
./scripts/extract-mpox.sh                  # $extract, incl. the conditional Encounter entry
./scripts/extract-hepatitisc.sh            # $extract, the CLOSED state of both conditional entries
./scripts/extract-invasivepneumococcaldisease.sh  # $extract, hospitalisation "nein" + death without a date
./scripts/extract-chikungunya.sh           # $extract, + a second run for the CLOSED state of the new blocks
```

Five organisms have a modular root today: **Gonorrhoea**, **Mpox**, **Hepatitis C**, **invasive
pneumococcal disease** and **Chikungunya**. `scripts/assemble.sh` discovers them by the
`assemble-expectation = assemble-root` extension, so adding a sixth needs no script change.

Three of them are **starters**: they assemble only the sections whose modules and target profiles
already exist, and everything the reporting form asks on top of that is listed, with the blocking
decision for each, in an `OPEN QUESTIONS` block at the bottom of the root's FSH file and in TODO.md.
- **Hepatitis C** (`examples/HepatitisC/ChEkmQuestionnaireHepatitisC.fsh`) — open: Serokonversion,
  antivirale Therapie, Exposition "Wie", and the Labor block's "Anlass". It is also the pattern for
  **disease-specific questions without a FHIR target** (Krankheitsverlauf, Blutspende): one module
  per question, assembled both into the form (where it belongs) and into a second modular root,
  `ChEkmQuestionnaireHepatitisCDiseaseSpecific`; `$extract` copies the modules' items into a
  separate QuestionnaireResponse to that questionnaire's assembled form, and only those answers go
  there (forms-summary.md §8, "Disease-specific questions"). LinkIds: plain for a generic question
  (`blood-donation`), prefixed with the disease when its content is disease-specific
  (`hepatitisc-course-of-disease`); only the root group always carries the disease.
  **Mpox** uses the same pattern for one question (issue #43): "Nach Manifestationsbeginn: Enger
  Personenkontakt" ja / nein / unbekannt + Bemerkung, asked in the Exposition after "Wie"
  (`examples/Mpox/ChEkmQuestionnaireMpoxCloseContact.fsh`, root `ChEkmQuestionnaireMpoxDiseaseSpecific`).
  Its module is a GROUP (`close-contact-after-onset` > `close-contact`, `close-contact-note`), so the
  template's gate tests `item.answer.value.exists()`. The response sits in `section[diagnosis]` like
  the Hepatitis C one, although the question is asked under Exposition: one document, one
  disease-specific response, one place.
- **Invasive pneumococcal disease**
  (`examples/InvasiveStreptococcusPneumoniae/ChEkmQuestionnaireInvasivePneumococcalDisease.fsh`) —
  open: Risikofaktoren (a section no other organism has), Exposition "Wie", the Labor block's
  "Anlass", and *which* of the two pneumococcal manifestation value sets is authoritative. It is also
  the one form that does NOT ask the gender identity (its CSV has no such row). **Impfstatus is implemented**: one row
  (`Pneumokokkenimpfung`), the same one-row/total-doses model as Mpox, so an answered row extracts to
  exactly one `ChEkmImmunizationInvasivePneumococcalDisease` — note the example Bundle still carries
  the other, one-resource-per-dose shape. Apart from that section it reuses every shared module
  unchanged. NB the naming: the folder is `InvasiveStreptococcusPneumoniae/`, the profiles and
  instances in it are `…InvasivePneumococcalDisease`.
- **Chikungunya** (`examples/Chikungunya/ChEkmQuestionnaireChikungunya.fsh`, issue #53) — the first
  form of the **vector-borne group** (Dengue, Zika, West Nile, … share its skeleton). Full name, no
  gender identity, base `ChEkmExposure` (Wo / Wann, no "Wie"), Labor + Entnahmedatum (no Material) +
  Serokonversion, Verlauf.
  Four blocks are shared by the whole group rather than per disease: the "Wo" with SEVERAL places, the
  most likely one first (#37; `RuleSetQrExposureWhereVectorBorne(text…)` holds the repeating group and
  its disease-specific text, `ChEkmQuestionnaireExposureWhereVectorBorne` the two questions of one
  place; extraction `RuleSetExposureWhereVectorBorne`, one `extension[exposureAddress]` per place in
  the order of the form), the "Wann" with two travel dates (#39; `RuleSetQrExposureWhenVectorBorne` ->
  `ChEkmQuestionnaireExposureWhenVectorBorne`, extraction `RuleSetEffectiveExposureWhenVectorBorne`:
  three independent dates, never a data-absent-reason on `effectiveDateTime`),
  `ChEkmQuestionnairePreviousIllnessVectorBorne` ("Vorangegangene Erkrankung(en)", six fixed rows
  "ja" + Jahr, `RuleSetQrPreviousIllnessRow`; each ticked row -> one `ChEkmConditionPreviousIllness`
  in `section[past-illness]`, extraction `RuleSetPreviousIllness.fsh`) and
  `ChEkmQuestionnaireImmunizationVectorBorne` (five Impfstatus rows; extraction
  `RuleSetImmunizationEntriesVectorBorne` / `…SectionVectorBorne`, the 4 x 5 instances declared in the
  disease template, typed by its own profiles). Open: manifestation codes,
  which Impfstatus rows (#51).

Sub-questionnaires are disease-agnostic and live in `input/fsh/questionnnaire/`; the per-disease
root (`input/fsh/examples/<Organism>/ChEkmQuestionnaire<Organism>.fsh`) assembles the ones its form
needs via the `RuleSetQr…` rule sets in `input/fsh/questionnnaire/RuleSets.fsh`. The **"Impfstatus"** section is modular one level further down: SDC `$assemble` cannot parameterise a
sub-questionnaire, so the reuse lives in the FSH rule sets `RuleSetQrImmunizationRow` (form) and
`RuleSetImmunizationRow` (extraction), each inserted once per vaccination type by a per-disease child
(`examples/Mpox/ChEkmQuestionnaireImmunizationMpox.fsh` — two rows;
`examples/InvasiveStreptococcusPneumoniae/ChEkmQuestionnaireImmunizationInvasivePneumococcalDisease.fsh`
— one; `questionnnaire/ChEkmQuestionnaireImmunizationVectorBorne.fsh` — five, shared by the
vector-borne forms). Fixed rows, not a repeating group — see forms-summary.md §8 for why variable cardinality
breaks the single-Bundle-template extraction. **One row = one resource carrying the TOTAL dose
count**, never one resource per dose.
The **"Labor"** section (`RuleSetQrLaboratory` -> `ChEkmQuestionnaireLaboratory`) is a LEVEL-2
section (tab) of its own, inserted right after the Diagnose section (issue #42; it used to be nested
inside Diagnose). The rule set creates the `laboratory` group in the root and the module has no
wrapping group, so its nine items land directly in that tab; the group's linkId `laboratory` is read
by the lab address extraction. Hepatitis C, Mpox, invasive pneumococcal disease and Chikungunya
assemble it, Gonorrhoea does not. Its OPT-IN companion
`RuleSetQrLaboratorySpecimen` -> `ChEkmQuestionnaireLaboratorySpecimen` adds the two sample questions
(Entnahmedatum + Material -> `ChEkmSpecimen`) as a "Probe" sub-group of the Labor tab, and is
assembled by invasive pneumococcal disease. Its date-only alternative
`RuleSetQrLaboratorySpecimenCollectionDate` -> `ChEkmQuestionnaireLaboratorySpecimenCollectionDate`
puts the Entnahmedatum alone directly in the tab (Chikungunya: no Material); same linkId
`specimenCollectionDate`, so the extraction is shared — insert one or the other. A third opt-in,
`RuleSetQrLaboratorySeroconversion` -> `ChEkmQuestionnaireLaboratorySeroconversion`, adds
"Dokumentierte Serokonversion" as the last item of the tab (Chikungunya):
`$assemble` cannot include a child conditionally, so a form that asks more says so with one more
insert rather than by branching inside a shared module. **A form that offers a LIST of manifestations asks "Manifestationen vorhanden?" first** (issue #38):
ja / keine / unbekannt, `RuleSetQrManifestationPresent`, then the list with
`RuleSetQrManifestationWhenPresent` (shown for "ja" only, then required) and the onset with
`RuleSetQrManifestationBeginUnlessNone` (hidden for "keine"). Hepatitis C, Mpox, invasive
pneumococcal disease and Chikungunya. Gonorrhoea has no list, only symptomatic / asymptomatic, so it
does not ask the question and inserts `RuleSetQrManifestationBeginUnknown` directly. On the wire "keine"
is ONE evidence `sct#373572006` and no onset, "unbekannt" ONE evidence `sct#261665006`; "ja" is not
reported itself. The templates of these forms use `RuleSetEvidenceManifestationList` and
`RuleSetOnsetDateManifestationBeginUnlessNone`, which ignore answers a renderer keeps for hidden items.
**"Andere" in a manifestation list always comes with a free text** (issue #40): the form inserts
`RuleSetQrManifestationOther` right after its `manifestation` item (Mpox, invasive pneumococcal
disease and Chikungunya today), an item enabled while "Andere" (`sct#74964007`) is ticked; the shared
`RuleSetEvidenceManifestation` writes the text into `code.text` of the evidence coded "Other". The
text needs that code: a text-only `evidence.code` fails the required binding.
Mpox, Hepatitis C, invasive pneumococcal disease and Chikungunya
have the **"Verlauf"** section (`RuleSetQrGroupCourse` + `RuleSetQrHospitalisation` +
`RuleSetQrDeath`); Gonorrhoea has none. That section is also the only one needing a third launch context (`encounter`), which is why
it is inserted separately (`RuleSetQrLaunchContextEncounter`) rather than from the shared header.

**The per-language questionnaires are expanded against the dependencies declared in
`sushi-config.yaml`.** tx.fhir.ch also holds the unreleased CI build of the next CH Term and expands
against the newest version unless told otherwise, while the IG Publisher validates against the
declared package; unpinned, the vaccine dropdown offered codes the declared CH Term does not know
("Unknown code … in the CodeSystem … version '3.4.0'", 54 errors). `scripts/build-lang-questionnaire.py`
therefore reads the `dependencies:` block, resolves each version in the local package cache
(`~/.fhir/packages`, `3.4.x` = the highest released 3.4.*) and pins both the code systems
(`system-version`) and the value sets (the package's own ValueSet resources are sent along — tx
ignores a requested value set version). Nothing to maintain: bump the dependency and re-assemble.

The assemble scripts are **local only** by default. Publishing the per-language questionnaires
(`<RootId>-de-CH` / `-fr-CH` / `-it-CH`, titled `EKM: <Disease> (<lang>, pre-expanded)`) to the Forms
Server (https://smartforms.ahdis.ch/api/fhir) is opt-in — add `--upload` (or `EKM_UPLOAD=1`), and
point elsewhere with `EKM_FHIR_BASE`. The assembled questionnaire stays in the IG and is NOT published:
it needs a terminology server to render and would be a fourth, untranslated picker entry per disease.
The server also holds the DEMIS questionnaires (`scripts/demis-questionnaires.py`). Only FORMS are published:
a root without an extraction template — a disease-specific questionnaire such as
`ChEkmQuestionnaireHepatitisCDiseaseSpecific` — is assembled (the IG validates the documents'
disease-specific QuestionnaireResponse against it) but skipped by `--upload`, since nobody fills it in.

The documents Smart Forms extracts are validated by **matchbox** (https://test.ahdis.ch/matchboxv3/fhir,
see `../smart-forms/ARCHITECTURE.md`), which therefore needs the current CH EKM package.
`./scripts/upload-matchbox.sh` replaces it with `output/package.tgz`: `DELETE ImplementationGuide/<id>`,
then `$install-npm-package` (matchbox silently skips an uploaded package whose version is already
installed). Point elsewhere with `MATCHBOX_BASE`. `./scripts/deploy.sh` runs the whole chain:
`assemble.sh --upload` → IG Publisher → `upload-matchbox.sh`.

**Pre-population needs a local HAPI.** `%user` is the treating physician's **PractitionerRole**,
and the Practitioner/Organization fields read `%user.practitioner.resolve()` /
`%user.organization.resolve()`. FHIRPath `resolve()` does a real HTTP fetch, so both
`populate-gonorrhoea.sh` **and** the Smart Forms playground need a server holding the examples:

```bash
./scripts/start_hapi.sh              # HAPI FHIR at http://localhost:8080/fhir  (docker)
# ALWAYS pass the base URL: load_examples.sh defaults to the REMOTE Forms Server
# (https://smartforms.ahdis.ch/api/fhir), not to the local HAPI just started above.
./scripts/load_examples.sh http://localhost:8080/fhir   # PUTs Practitioner/Organization/PractitionerRole/Patient/Condition/Encounter into it
```

In the **playground** (https://smartforms.csiro.au/playground) additionally set *Source FHIR
server* to `http://localhost:8080/fhir` and pick Patient → User → **PractitionerRole**. Selecting
the PractitionerRole is what binds `%user`; picking only a "user" (a `Practitioner`) leaves the
whole treating-physician block empty. See forms-summary.md §10 for why.

## PDF forms

Each disease also has a fillable one-page PDF per language, `input/images/ch-ekm-form-<form>-<de|fr|it>.pdf`, generated by
`scripts/pdf/generate_pdf.py` from the per-language questionnaires and `input/pdf/layout/<form>.yaml`.
[input/pdf/README.md](input/pdf/README.md) describes the layout language, the commands and how an adjusted PDF is taken over.

- **A changed questionnaire can break the PDF build, on purpose**: a new question or answer option has to be placed in
  the layout file or listed under `omit` with a reason. Forms with `sections: auto` (invasive pneumococcal disease,
  Chikungunya) place it by themselves, as long as the page has room.
- All languages share one layout file and must have the same content; the generator compares them with German and fits
  longer texts by itself. After changing a text, look at the rendered French and Italian pages.
- Form fields are named after the linkId (`manifestation#386661006`, `dateOfBirth#day`), so renaming a linkId breaks PDFs that
  are already filled in. `fill_pdf.py` fills a form from a QuestionnaireResponse and reads it back.
- Requirements of the FOPH for every form: one page, no AHV number, laboratory with name, phone and sampling date
  only, physician as one free-text block, a block for the cantonal physician (not in the questionnaire).
- The stamp "ENTWURF / nicht freigegeben" stays on every form until the FOPH releases it (`--release` leaves it out). The
  federal logo is a placeholder.
- The FOPH's own PDF files do not belong in this repository, nor images or test data made from them. Tests use generated
  forms only (`scripts/pdf/test_feedback.py`).
- The "Questions" page shows which questions are on each PDF form. It reads `questions`, `leftOut` and `pdfOnly` of
  `input/pdf/elements/<form>-de.json`, so run `scripts/generate-question-table.py` after `generate_pdf.py`. The reasons
  under `omit` and the notes under `pdf-only` are published there: write them for readers of the IG.
- Commit the PDF, its file in `input/pdf/elements/`, the layout file and the regenerated question table together.
