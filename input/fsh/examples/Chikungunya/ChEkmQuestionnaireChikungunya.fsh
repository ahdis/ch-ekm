// Modular ROOT questionnaire for the Chikungunya fever clinical findings report (issue #53).
//
// Built from the disease-agnostic sub-questionnaires in input/fsh/questionnnaire/, so
// `./scripts/assemble.sh` picks it up automatically (discovered by its
// `assemble-expectation = assemble-root` extension, no script edit needed).
//
// STARTER, like Hepatitis C and invasive pneumococcal disease: the NASURE draft of the form is
// from December 2026 and still in discussion. Everything on the draft is assembled; what is still
// open is listed under OPEN QUESTIONS at the bottom of this file and in TODO.md.
//
// The FIRST disease of the vector-borne group. Two of its blocks are the same on every vector-borne
// page and are therefore SHARED modules, written once for the group:
//   * Vorangegangene Erkrankung(en)  ChEkmQuestionnairePreviousIllnessVectorBorne  (six illnesses)
//   * Impfstatus                     ChEkmQuestionnaireImmunizationVectorBorne     (five rows)
// Dengue, Zika, West Nile, ... insert the same two rule sets.
//
// Sources reconciled here:
//   * logical model  input/fsh/logical/ChEkmChikungunyaForm.fsh   (the master, per AGENTS.md)
//   * profiles       input/fsh/profiles/ChEkmChikungunya.fsh
//   * reporting form the NASURE draft of the Chikungunya form (December 2026)

Instance: ChEkmQuestionnaireChikungunya
InstanceOf: Questionnaire
Usage: #example
Title: "EKM: Chikungunya (modular)"
Description: "Modular root questionnaire for the Chikungunya fever clinical findings report. Use Questionnaire/$assemble to produce the renderable form."
* url = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireChikungunya"
* name = "ChEkmQuestionnaireChikungunya"
* title = "EKM: Chikungunya (modular)"

* insert RuleSetQrHeader("chikungunya-form", "Clinical findings report: Chikungunya", "Meldung zum klinischen Befund: Chikungunya", "Déclaration de résultat clinique : chikungunya", "Notifica del referto clinico: chikungunya", ChEkmDocumentChikungunyaTemplate)
// Render the sections below as tabs on the left
* insert RuleSetQrLevel1TabContainer

// --- Angaben zur betroffenen Person (Vollname) --------------------------------------------------
// FULL NAME, like Mpox and Hepatitis C: ChEkmCompositionChikungunya's subject is the un-masked
// ChEkmPatient. NO Geschlechtsidentität: the trans-person question is asked for the STI pathogens
// only, as for invasive pneumococcal disease.
* insert RuleSetQrGroupPerson
* insert RuleSetQrPersonName
* insert RuleSetQrPersonGeneral
* insert RuleSetQrPersonContact

// --- Diagnose und Manifestation -----------------------------------------------------------------
// "Manifestationen vorhanden?" ja / keine / unbekannt (issue #38), then for "ja" the list: multiple
// choice, check boxes, ChEkmChikungunyaManifestationFormChoice (Fieber, Gelenkschmerzen,
// Muskelschmerzen, Hautausschlag, hämorrhagische Zeichen, Kopfschmerzen, Andere). The
// Manifestationsbeginn is hidden for "keine".
* insert RuleSetQrGroupManifestation
* insert RuleSetQrManifestationPresent
* insert RuleSetQrLevel3Item("manifestation", "Manifestations", "Manifestationen", "Manifestations", "Manifestazioni")
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmChikungunyaManifestationForm#ChEkmChikungunyaManifestationForm.manifestation"
* item[=].item[=].item[=].type = #choice
* item[=].item[=].item[=].repeats = true
* item[=].item[=].item[=].extension[+].url = $choiceOrientation
* item[=].item[=].item[=].extension[=].valueCode = #vertical
* item[=].item[=].item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmChikungunyaManifestationFormChoice"
* item[=].item[=].item[=].answerValueSet.extension[+].url = $binding-parameter
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "name"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueCode = #useSupplement
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "expression"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueString = "http://fhir.ch/ig/ch-ekm/CodeSystem/ch-ekm-snomed-language-supplement"
* item[=].item[=].item[=].extension[+].url = $questionnaire-itemControl
* item[=].item[=].item[=].extension[=].valueCodeableConcept = $item-control#check-box
* insert RuleSetQrManifestationWhenPresent
// The list offers "Andere", so the free text comes with it (issue #40)
* insert RuleSetQrManifestationOther

* insert RuleSetQrManifestationBeginUnlessNone

// --- Labor ---------------------------------------------------------------------------------------
// The draft asks "Labor: Name/Tel." and "Entnahmedatum" in the Diagnose block; here, as on every
// form, the Labor is a tab of its own right after Diagnose (issue #42). Decided for Chikungunya: the
// Labor block, the Entnahmedatum and the Serokonversion, but NOT the Material. The shared module
// asks the name (required) and the phone among its nine fields; the date comes from the date-only
// sample module, directly in the tab without a "Probe" heading.
* insert RuleSetQrLaboratory
* insert RuleSetQrLaboratorySpecimenCollectionDate
// "Dokumentierte Serokonversion" ja / nein — the last question of the Labor tab.
* insert RuleSetQrLaboratorySeroconversion

// --- Verlauf (Hospitalisation + Zustand) ---------------------------------------------------------
// The draft refers to the cross-cutting proposal and only asks whether the block is relevant for
// Chikungunya; nobody objected, so both shared modules are assembled.
* insert RuleSetQrGroupCourse
* insert RuleSetQrHospitalisation
* insert RuleSetQrDeath

// --- Vorangegangene Erkrankung(en) ---------------------------------------------------------------
// Dengue, Japanische Enzephalitis, FSME, West-Nil-Fieber, Hepatitis C, Zika — each "ja, Jahr".
// A tab of its own (level-2 placeholder; the shared child's root group becomes the tab).
* insert RuleSetQrGroupPreviousIllnessVectorBorne

// --- Impfstatus (issue #29) ----------------------------------------------------------------------
// FIVE rows (Chikungunya, Dengue, FSME, Gelbfieber, Japanische Enzephalitis), each a
// RuleSetQrImmunizationRow: "ja" + total doses -> one ChEkmImmunizationChikungunya; "nein" /
// "unbekannt" / unanswered -> a ChEkmObservationVaccinationStatusChikungunya. Whether all five rows
// are relevant for Chikungunya is still asked on the draft — OPEN QUESTIONS #4.
* insert RuleSetQrGroupImmunizationVectorBorne

// --- Exposition (Wo / Wann) ----------------------------------------------------------------------
// Wo before Wann, as on the reporting form (issue #26). The draft has no "Wie".
// Wo: several places, the most likely one first (issue #37). The 12 days are the incubation period of
// Chikungunya; another vector-borne form passes its own text.
* insert RuleSetQrGroupExposure
* insert RuleSetQrExposureWhereVectorBorne("What are the most probable places of infection in the 12 days before the onset of the manifestation? Please enter the most probable place first.", "Was sind die wahrscheinlichsten Orte der Ansteckung in den 12 Tagen vor Manifestationsbeginn? Bitte den wahrscheinlichsten Ort zuerst angeben.", "Quels sont les lieux de contamination les plus probables dans les 12 jours précédant le début des manifestations ? Veuillez indiquer d'abord le lieu le plus probable.", "Quali sono i luoghi di contagio più probabili nei 12 giorni precedenti l'inizio delle manifestazioni? Indicare per primo il luogo più probabile.")
* insert RuleSetQrExposureWhen

* insert RuleSetQrGroupTreatingPhysician

// Third launch context (patient + user come from RuleSetQrHeader): the hospitalisation Encounter
// read by the Hospitalisation sub-questionnaire. Questionnaire-level, hence at the END of the root.
* insert RuleSetQrLaunchContextEncounter


// =================================================================================================
// OPEN QUESTIONS — Chikungunya (issue #53). Mirrored in TODO.md.
//
//  1. MANIFESTATION CODES. Two of the draft's codes are used as given but do not quite match their
//     labels: 35678005 is "Pain of multiple joints" (polyarthralgia) while the label says
//     "Gelenkschmerzen (Polyarthritis)", and 131148009 "Bleeding" is broad for "hämorrhagische
//     Zeichen". "Muskelschmerzen" (68962001) shows as "Myalgie" in German, the label Mpox gave that
//     code in the shared language supplement (one designation per code and language).
//
//  2. "KEINE" / "UNBEKANNT" — DECIDED (#38): not in the list but answers of the question in front of
//     it, "Manifestationen vorhanden?", as on every form with a list of manifestations.
//
//  3. LABOR — DECIDED: the Labor block (the shared nine fields, name required), the Entnahmedatum
//     and the Serokonversion; no Material (ChEkmQuestionnaireLaboratorySpecimenCollectionDate).
//
//  4. IMPFSTATUS, WHICH ROWS? The draft lists five rows and asks for each whether it is relevant for
//     Chikungunya; nobody has commented yet. All five are assembled (decided for the starter, #53).
//     Removing a row means removing it from the shared ChEkmQuestionnaireImmunizationVectorBorne —
//     which changes every vector-borne form — or giving Chikungunya its own module. Also open for
//     all forms: #51 (vaccination adjustments).
//
//  5. EXPOSITION. "Wo" — DECIDED (#37): several places, the most likely one first. "Wann": the most
//     likely date only; whether a travel-related pathogen also gets the dates of the last departure
//     and of the entry into CH/LI is #39 (the older harmonised Chikungunya form asked both, and
//     whether the person was abroad during the 12 days before the onset).
//
//  6. SEROKONVERSION. Ja / nein, as on the draft. The Hepatitis C form asks the same question with
//     "unbekannt" and the date of the last negative serology; the profile takes "unknown" already,
//     the date is not modelled (ChEkmQuestionnaireHepatitisC, OPEN QUESTIONS #5).
// =================================================================================================
