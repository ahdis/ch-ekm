Logical: ChEkmManifestationForm
Parent: Base
Title: "CH EKM Form: Diagnosis and Manifestation"
Description: "Logical model for the form section 'Diagnosis and manifestation' (German form: 'Diagnose und Manifestation') in the clinical findings report. One element per form item."
Characteristics: #can-be-target

* manifestation 0..* CodeableConcept "Manifestations"
* manifestationOther 0..1 string "Other (free text)"
* manifestationBeginDate 0..1 dateTime "Onset of manifestation - date"
* manifestationBeginUnknown 0..1 Coding "Onset of manifestation - unknown" "The 'unknown' tick box under the date (issue #41): ticked = SNOMED CT 261665006 'Unknown', otherwise not answered. Offered only while no date is entered."
* manifestationBeginUnknown from ChEkmUnknown (required)


Mapping: ManifestationToCondition
Source: ChEkmManifestationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-condition"
Id: manifestation-to-condition
Title: "Manifestation Form to CH EKM Condition"
* -> "%condition" "Maps the form section to the ChEkmCondition profile (Composition.section[diagnosis])" #text/fhirpath
* manifestation -> "%condition.evidence.code" "One evidence per ticked manifestation" #text/fhirpath
* manifestation -> "%condition.evidence.code" "Unknown: the evidence coded sct#261665006, like any other answer" #text/fhirpath
* manifestationOther -> "%condition.evidence.code.where(coding.code = '74964007').text" "Free text of the evidence coded sct#74964007 'Other'" #text/fhirpath
* manifestationBeginDate -> "%condition.onset.ofType(dateTime)" #text/fhirpath
* manifestationBeginUnknown -> "%condition.onset.extension(%dar).value" "Unknown: ticked (and no date given), onsetDateTime has no value and carries data-absent-reason = asked-unknown" #text/fhirpath
