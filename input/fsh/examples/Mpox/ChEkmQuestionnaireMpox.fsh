Instance: ChEkmQuestionnaireMpox
InstanceOf: Questionnaire
Usage: #example
Title: "EKM: Mpox (modular)"
Description: "Modular root questionnaire for the Mpox clinical findings report. Use Questionnaire/$assemble to produce the renderable form."
* url = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireMpox"
* name = "ChEkmQuestionnaireMpox"
* title = "EKM: Mpox (modular)"

* insert RuleSetQrHeader("mpox-form", "Clinical findings report: mpox", "Meldung zum klinischen Befund: Mpox", "Déclaration de résultat clinique : Mpox", "Notifica del referto clinico: Mpox", ChEkmDocumentMpoxTemplate)
// Render the sections below (person / diagnosis / laboratory / course / exposure / immunisation /
// physician) as tabs on the left
* insert RuleSetQrLevel1TabContainer

* insert RuleSetQrGroupPerson
* insert RuleSetQrPersonName
* insert RuleSetQrPersonGeneral
* insert RuleSetQrPersonContact
* insert RuleSetQrPersonGenderIdentity

* insert RuleSetQrGroupManifestation
// "Manifestationen vorhanden?" ja / keine / unbekannt (issue #38), then for "ja" the list: multiple
// choice, check boxes, ChEkmMpoxManifestationFormChoice. The Manifestationsbeginn is hidden for "keine".
* insert RuleSetQrManifestationPresent
* insert RuleSetQrLevel3Item("manifestation", "Manifestations", "Manifestationen", "Manifestations", "Manifestazioni")
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmMpoxManifestationForm#ChEkmMpoxManifestationForm.manifestation"
* item[=].item[=].item[=].type = #choice
* item[=].item[=].item[=].repeats = true
* item[=].item[=].item[=].extension[+].url = $choiceOrientation
* item[=].item[=].item[=].extension[=].valueCode = #vertical
* item[=].item[=].item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmMpoxManifestationFormChoice"
* item[=].item[=].item[=].answerValueSet.extension[+].url = $binding-parameter
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "name"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueCode = #useSupplement
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "expression"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueString = "http://fhir.ch/ig/ch-ekm/CodeSystem/ch-ekm-snomed-language-supplement"
* item[=].item[=].item[=].extension[+].url = $questionnaire-itemControl
* item[=].item[=].item[=].extension[=].valueCodeableConcept = $item-control#check-box
* insert RuleSetQrManifestationWhenPresent
// Free text for further manifestations, enabled by the "Andere" box (issue #40)
* insert RuleSetQrManifestationOther
* insert RuleSetQrManifestationBeginUnlessNone

// Labor (issue #42) — the analysing laboratory, a section (tab) of its own directly after the
// Diagnose section: the same disease-agnostic module Hepatitis C and invasive pneumococcal disease
// assemble (ChEkmQuestionnaireLaboratory, nine fields, only the name required). No Probe
// (RuleSetQrLaboratorySpecimen): the Mpox form does not ask for the sample.
* insert RuleSetQrLaboratory

// Verlauf (course of the disease) — Hospitalisation and Zustand (death). Mpox is the first organism
// with this section; Gonorrhoea has none.
* insert RuleSetQrGroupCourse
* insert RuleSetQrHospitalisation
* insert RuleSetQrDeath

* insert RuleSetQrGroupExposure

// Wo before Wann and Wie, as on the reporting form (https://github.com/ahdis/ch-ekm/issues/26)
* insert RuleSetQrExposureWhere

* insert RuleSetQrExposureWhen

// Wie — the Mpox variant of the shared module: two more questions (other routes of transmission:
// contact as medical / nursing staff or in the household; contact with a laboratory-confirmed mpox
// case; issue #44) above "Anderer Übertragungsweg", extracted into components of the Exposure.
* insert RuleSetQrExposureHowMpox

// Nach Manifestationsbeginn: Enger Personenkontakt (ja / nein / unbekannt) + Bemerkung (issue #43) —
// asked after "Wie". NOT extracted into a resource: the module is ALSO assembled
// into the disease-specific questionnaire ChEkmQuestionnaireMpoxDiseaseSpecific, and $extract copies
// its answers into the QuestionnaireResponse the document carries (as for the Hepatitis C
// Krankheitsverlauf and Blutspende).
* insert RuleSetQrCloseContactMpox

// Berufliche Tätigkeit (issue #48) — the last block of the Exposition: one closed question (five groups of occupations by how close
// the contact with other people is, or "unbekannt"), extracted into a component of the Exposure.
* insert RuleSetQrOccupationalActivityMpox

// Impfstatus (issue #29) — "ein neuer Questionnaire Abschnitt 'Impfstatus' NACH der Exposition",
// so it sits between the Exposure and the treating physician. One level-2 placeholder, because the
// section has a single sub-questionnaire whose own root group becomes the tab.
* insert RuleSetQrGroupImmunizationMpox

* insert RuleSetQrGroupTreatingPhysician

// Third launch context (patient + user come from RuleSetQrHeader): the hospitalisation Encounter
// read by the Hospitalisation sub-questionnaire's initialExpressions. Declared here, at the END of
// the root, because it is a Questionnaire-level extension and only roots with a "Verlauf" need it.
* insert RuleSetQrLaunchContextEncounter
