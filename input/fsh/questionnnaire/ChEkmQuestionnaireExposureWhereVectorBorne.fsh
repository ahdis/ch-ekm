// Modular sub-questionnaire: "Wo" for the VECTOR-BORNE forms (issue #37) — ONE place of infection.
//
// Source of truth: logical model ChEkmExposureVectorBorneForm.where
//                  (-> ChEkmExposure.extension[exposureAddress], one per place)
//
// These forms ask for SEVERAL places, the most likely one first. The repeating group `exposureWhere`
// and its text stand in the disease root (RuleSetQrExposureWhereVectorBorne: the text names the
// incubation period of the disease); this module holds the two questions of one place and has no
// wrapping group, so they land directly in that group. Everything else is as in
// ChEkmQuestionnaireExposureWhere, the single place of the other forms: same linkIds, same value sets,
// the country mandatory, "unknown" offered for the country and for the precise location separately.
//
// There is no option "abroad, but country unknown": decided against, "unknown" covers it.

Instance: ChEkmQuestionnaireExposureWhereVectorBorne
InstanceOf: Questionnaire
Usage: #definition
Title: "EKM: Exposure - Where (one place, vector-borne diseases)"
Description: "Modular sub-questionnaire for the 'Wo' (where) group of the Exposure section of the vector-borne disease reports, which ask for several places of infection: the country and the precise location of ONE place. The disease root holds the repeating group and its text. Reusable as an SDC assemble-child."
* insert RuleSetQrHeaderSubSdc(ChEkmQuestionnaireExposureWhereVectorBorne)

// 1. Land
* item[+].linkId = "exposureWhereCountry"
* item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmExposureVectorBorneForm#ChEkmExposureVectorBorneForm.where.country"
* insert RuleSetQrLevel1Text("Country", "Land", "Pays", "Paese")
* item[=].type = #choice
* item[=].required = true
* item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmCountryCodesInclUnknown"
* item[=].extension[+].url = $questionnaire-itemControl
* item[=].extension[=].valueCodeableConcept = $item-control#autocomplete

// 2. Genauer Ort
* item[+].linkId = "exposureWherePreciseLocation"
* item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmExposureVectorBorneForm#ChEkmExposureVectorBorneForm.where.preciseLocation"
* insert RuleSetQrLevel1Text("Precise location", "Genauer Ort", "Lieu précis", "Luogo preciso")
* item[=].type = #open-choice
* item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmUnknown"
