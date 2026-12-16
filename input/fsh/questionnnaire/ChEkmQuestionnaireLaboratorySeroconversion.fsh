// Modular sub-questionnaire: "Dokumentierte Serokonversion" (issue #53) — an OPT-IN companion of the
// Labor section, like the sample (ChEkmQuestionnaireLaboratorySpecimen, or ...SpecimenCollectionDate
// for the date alone): inserted after it by the roots whose form asks it (Chikungunya today), via
// RuleSetQrLaboratorySeroconversion.
//
// Source of truth: logical model ChEkmLabSeroconversionForm (-> ChEkmObservationSeroconversion).
//
// ONE item, no wrapping group: $assemble replaces the placeholder with it, so the question sits
// directly in the "Labor" tab after the sample questions — a group would add a heading repeating
// the question.
//
// Ja / nein (radio buttons), as on the Chikungunya form. Optional; unanswered produces no Observation.
// The Hepatitis C form asks the same question with "unbekannt" and the date of the last negative
// serology — when that is modelled, it is a second module (or an extension of this one); the target
// profile already takes "unknown" (ChEkmYesNoUnknown).

Instance: ChEkmQuestionnaireLaboratorySeroconversion
InstanceOf: Questionnaire
Usage: #definition
Title: "EKM: Laboratory - Seroconversion"
Description: "Modular sub-questionnaire for the question whether a seroconversion is documented (Labor section). Reusable as an SDC assemble-child; extracted into a ChEkmObservationSeroconversion."
* insert RuleSetQrHeaderSubSdc(ChEkmQuestionnaireLaboratorySeroconversion)

* item[+].linkId = "seroconversion"
* item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmLabSeroconversionForm#ChEkmLabSeroconversionForm.seroconversion"
* insert RuleSetQrLevel1Text("Documented seroconversion", "Dokumentierte Serokonversion", "Séroconversion documentée", "Sieroconversione documentata")
* item[=].type = #choice
* item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmYesNo"
* item[=].answerValueSet.extension[+].url = $binding-parameter
* item[=].answerValueSet.extension[=].extension[+].url = "name"
* item[=].answerValueSet.extension[=].extension[=].valueCode = #useSupplement
* item[=].answerValueSet.extension[=].extension[+].url = "expression"
* item[=].answerValueSet.extension[=].extension[=].valueString = "http://fhir.ch/ig/ch-ekm/CodeSystem/ch-ekm-snomed-language-supplement"
* item[=].extension[+].url = $questionnaire-itemControl
* item[=].extension[=].valueCodeableConcept = $item-control#radio-button
* item[=].extension[+].url = $choiceOrientation
* item[=].extension[=].valueCode = #horizontal
