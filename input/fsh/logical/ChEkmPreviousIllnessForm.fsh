// Logical model for ONE row of the form block "Vorangegangene Erkrankung(en)" (issue #53):
//   Dengue-Fieber: ☐ ja, Jahr: ____
// A form instantiates it once per illness it asks about (the vector-borne forms: six). The illness
// itself is not a question — it is the row heading, carried as the `code` of the row's items in the
// questionnaire and supplied by the extraction template — exactly like `targetDisease` of
// ChEkmImmunizationForm.
//
// Only "ja" is an answer: the form has no "nein" and no "unbekannt", so a row that is not ticked is
// not reported, and there is no resource for it.

Logical: ChEkmPreviousIllnessForm
Parent: Base
Title: "CH EKM Form: Previous Illness"
Description: "Logical model for one row of the form block 'Previous illness(es)' (German form: 'Vorangegangene Erkrankung(en)'): whether the affected person had the illness, and in which year. One element per form item."
Characteristics: #can-be-target

* illness 1..1 CodeableConcept "The previous illness this row asks about"
* illness from ChEkmPreviousIllness (extensible)
* previousIllness 0..1 CodeableConcept "Had the illness (ja): a single tick box, 'yes' only"
* previousIllness from ChEkmYes (required)
* previousIllness ^meaningWhenMissing = "Not reported: no Condition for this illness."
* year 0..1 integer "Year of the illness (Jahr)"
* year ^meaningWhenMissing = "If the illness is ticked: Condition.onsetDateTime is absent."

Mapping: PreviousIllnessFormToCondition
Source: ChEkmPreviousIllnessForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-condition-previous-illness"
Id: previous-illness-form-to-condition
Title: "Previous Illness Form to CH EKM Condition Previous Illness"
* -> "%previousIllness" "One ChEkmConditionPreviousIllness per illness ticked 'ja', in Composition.section[past-illness]" #text/fhirpath
* illness -> "%previousIllness.code" "The illness the row asks about" #text/fhirpath
* previousIllness -> "%previousIllness" "Ticked 'ja': the Condition exists" #text/fhirpath
* previousIllness -> "%previousIllness" "Not answered: no Condition" #text/fhirpath
* year -> "%previousIllness.onset.ofType(dateTime)" "The year as a dateTime of year precision (YYYY)" #text/fhirpath
