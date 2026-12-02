// Form section "Impfstatus" (https://github.com/ahdis/ch-ekm/issues/29). On the rendered form this
// is its own tab, placed after the Exposition section.
//
// ONE INSTANCE OF THIS MODEL PER VACCINATION TYPE THE FORM ASKS ABOUT. The model is disease-
// agnostic — it describes a single row ("Vaccinated against X? yes, with N doses / no / unknown;
// last dose on …, vaccine …") — and the disease decides how many rows there are and which
// target disease each carries. Mpox has two: the historical smallpox vaccination and the mpox
// vaccination. That is also why `targetDisease` is part of the model rather than of the
// questionnaire only: it is what tells the rows apart on the wire.
//
// EVERY ROW MAPS ONTO ONE RESOURCE, but not always the same one: "yes" is a ChEkmImmunization, "no"
// and "unknown" are a ChEkmObservationVaccinationStatus - and so is an unanswered row, which FOPH
// records the same way as "unknown" (issue #36). Only "yes"
// describes a vaccination; the other two are answers to a closed question, and R4
// `Immunization.status` cannot express "unknown" at all. Both are referenced from
// Composition.section[immunization], so the section carries one entry per row. See
// ChEkmImmunization and ChEkmObservationVaccinationStatus for the full reasoning.

Logical: ChEkmImmunizationForm
Parent: Base
Characteristics: #can-be-target
Title: "CH EKM Form: Immunization"
Description: "Logical model for one row of the form section 'Vaccination status' (German form: 'Impfstatus'): which vaccination, whether it was given, according to which source, with how many doses, when the last dose was given and with which product. One element per form item."

// Which vaccination the row is about. Not asked on the form — it IS the row, printed as its
// heading ("Pockenimpfung", "Affenpockenimpfung") — but it is the element that identifies the row
// once the answers have left the form, so it is modelled.
* targetDisease 1..1 CodeableConcept "The vaccination this row asks about, named by the disease it protects against"
* targetDisease from $TargetDiseasesVS (preferred)

// Yes / No / Unknown. Unlike the hospitalisation question, all three answers produce a resource -
// but the answer decides WHICH resource, see the header. Optional (issue #36): left unanswered it
// is reported as "unknown", which is also the form's initial value.
* status 0..1 CodeableConcept "Vaccinated? yes / no / unknown (Geimpft?); unanswered means unknown"
* status from ChEkmYesNoUnknown (required)
* status ^meaningWhenMissing = "Recorded as 'unknown' (issue #36): a vaccination status Observation with the value sct#261665006."

// "gemäss: Impfausweis / Anamnese" (issue #49) - where the answer of this row comes from. Asked for
// every answer, not only "yes", so it maps onto both target resources.
* source 0..1 CodeableConcept "Source of information (Informationsquelle): vaccination record or medical history"
* source from ChEkmImmunizationInformationSource (required)

// "mit total ___ Dosen" - only asked when the answer above is "yes", and then MANDATORY (issue #36).
* doses 0..1 positiveInt "Total number of doses received (mit total ___ Dosen); required when vaccinated"

// "Letzte Dosis, Datum" - only asked when the answer above is "yes".
* lastDoseDate 0..1 dateTime "Date of the last dose (Letzte Dosis, Datum)"
* lastDoseDate ^meaningWhenMissing = "If vaccinated: Immunization.occurrenceDateTime has no value and carries data-absent-reason = asked-unknown."

// "mit Impfstoff: Markenname" - only asked when the answer above is "yes". An open choice: the
// physician picks a Swiss vaccine brand or types a name that is not on the list.
* vaccine 0..1 CodeableConcept "Vaccine product / brand name (mit Impfstoff: Markenname)"
* vaccine from $SwissVaccinesVS (preferred)
* vaccine ^meaningWhenMissing = "If vaccinated: Immunization.vaccineCode is the SNOMED CT vaccine product for the row's target disease."

// %vaccination is the entry of Composition.section[immunization] for THIS row: the Immunization whose
// protocolApplied.targetDisease, or the vaccination status Observation whose component.value, is the
// row's target disease (the `code` of the row's group in the questionnaire).
Mapping: ImmunizationFormToImmunization
Source: ChEkmImmunizationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-immunization"
Id: immunization-form-to-immunization
Title: "Immunization Form to CH EKM Immunization"
* -> "%vaccination.ofType(Immunization)" "A row answered 'yes'. 'no' and 'unknown' map to ChEkmObservationVaccinationStatus instead, see the ImmunizationFormToVaccinationStatus mapping" #text/fhirpath
* targetDisease -> "%vaccination.ofType(Immunization).protocolApplied.targetDisease" "The vaccination the row asks about" #text/fhirpath
* status -> "%vaccination.ofType(Immunization).status" "Answered 'yes' (373066001): status = completed. This resource exists for no other answer" #text/fhirpath
* source -> "%vaccination.ofType(Immunization).reportOrigin" "Vaccination record (immunization-origin#record) or medical history (#recall). primarySource is left unset" #text/fhirpath
* doses -> "%vaccination.ofType(Immunization).protocolApplied.doseNumber" "Total number of doses; the resource describes the last dose of the series, so its number is the total" #text/fhirpath
* lastDoseDate -> "%vaccination.ofType(Immunization).occurrence.ofType(dateTime)" "Date of the last dose" #text/fhirpath
* lastDoseDate -> "%vaccination.ofType(Immunization).occurrence.extension(%dar).value" "Not answered: occurrenceDateTime has no value and carries data-absent-reason = asked-unknown" #text/fhirpath
* vaccine -> "%vaccination.ofType(Immunization).vaccineCode" "A picked Swiss vaccine code, or a typed brand name in vaccineCode.text" #text/fhirpath
* vaccine -> "%vaccination.ofType(Immunization).vaccineCode" "Not answered: the SNOMED CT vaccine product concept for the row's target disease" #text/fhirpath

Mapping: ImmunizationFormToVaccinationStatus
Source: ChEkmImmunizationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-observation-vaccination-status"
Id: immunization-form-to-vaccination-status
Title: "Immunization Form to CH EKM Vaccination Status Observation"
* -> "%vaccination.ofType(Observation)" "A row answered 'no' or 'unknown', or not answered. 'yes' maps to ChEkmImmunization instead" #text/fhirpath
* status -> "%vaccination.ofType(Observation).value" "Answered 'no': the value sct#373067005. 'yes' produces no Observation" #text/fhirpath
* status -> "%vaccination.ofType(Observation).value" "Unknown: the value sct#261665006" #text/fhirpath
* status -> "%vaccination.ofType(Observation).value" "Not answered: recorded as 'unknown', the value sct#261665006" #text/fhirpath
* source -> "%vaccination.ofType(Observation).method" "Vaccination record (immunization-origin#record) or medical history (#recall). Observation has no reportOrigin" #text/fhirpath
* targetDisease -> "%vaccination.ofType(Observation).component.value" "The vaccination the row asks about, named by the disease it protects against" #text/fhirpath
* vaccine -> "%vaccination.ofType(Observation).component.code" "The SNOMED CT vaccine product of the row, never the answered brand: the product question is only asked when the answer is 'yes'" #text/fhirpath
// `doses` and `lastDoseDate` have no target here: both form items are enableWhen-gated on "yes", so
// they cannot have an answer on the branch this mapping covers.
