// Form section "Zustand" (state) - the second half of the "Verlauf" (course) tab, next to
// Hospitalisation. Three form items: did the person die, when, and was the cause the reported
// pathogen. Gonorrhoea has no Verlauf, so nothing here is assembled into the Gonorrhoea root.
//
// The three items map onto TWO places, deliberately:
//   the death itself -> Patient.deceasedDateTime, so that "did this person die" is answerable
//                       from the Patient alone, without walking the Composition
//   the cause        -> a separate ChEkmObservationCauseOfDeath in section[cause-death]
// The presence of the section is NOT what says the person died - see ChEkmComposition.

Logical: ChEkmDeathForm
Parent: Base
Characteristics: #can-be-target
Title: "CH EKM Form: Death"
Description: "Logical model for the form section 'State' (German form: 'Zustand'), part of the section 'Course of the disease' (German form: 'Verlauf'). Whether the person died, when, and of what. One element per form item."

// Whether the person died. A plain flag: the form has no "unknown" answer here, unlike the
// hospitalisation question - a reporting physician either knows of the death or does not report one.
* deceased 0..1 boolean "Whether the affected person has died"
* deceased ^meaningWhenMissing = "No death is reported: Patient.deceased[x] is absent."

// Date of death - only asked when the answer above is true. May be left blank when the death is
// known but the date is not; that becomes a data-absent-reason on Patient.deceasedDateTime rather
// than a missing death.
* deathDate 0..1 dateTime "Date of death"
* deathDate ^meaningWhenMissing = "With the death reported: Patient.deceasedDateTime has no value and carries data-absent-reason = asked-unknown."

// Was the cause of death the disease this report is about? Only asked when the person died. All
// three answers - including "unknown" - end up in Observation.valueCodeableConcept; see the
// mapping below and ChEkmObservationCauseOfDeath.
* causeOfDeath 0..1 CodeableConcept "Cause of death - the reported pathogen, another cause, or unknown"
* causeOfDeath from ChEkmCauseOfDeathChoice (required)

Mapping: DeathFormToPatient
Source: ChEkmDeathForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-patient"
Id: death-form-to-patient
Title: "Death Form to CH EKM Patient"
* -> "%patient" "Maps the death of the affected person to the ChEkmPatient profile" #text/fhirpath
* deceased -> "%patient.deceased.ofType(dateTime)" "Ticked, with a date of death" #text/fhirpath
* deceased -> "%patient.deceased.extension(%dar).value" "Ticked, without a date of death: data-absent-reason = asked-unknown" #text/fhirpath
* deathDate -> "%patient.deceased.ofType(dateTime)" "The date of death" #text/fhirpath
* deathDate -> "%patient.deceased.extension(%dar).value" "Not answered: deceasedDateTime has no value and carries data-absent-reason = asked-unknown" #text/fhirpath

Mapping: DeathFormToCauseOfDeath
Source: ChEkmDeathForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-observation-cause-of-death"
Id: death-form-to-cause-of-death
Title: "Death Form to CH EKM Observation Cause of Death"
* -> "%causeOfDeath" "Maps the cause of death to the ChEkmObservationCauseOfDeath profile (Composition.section[cause-death])" #text/fhirpath
* causeOfDeath -> "%causeOfDeath.value" "'Reported pathogen': the disease code of this report; 'other' (74964007): that qualifier" #text/fhirpath
* causeOfDeath -> "%causeOfDeath.value" "Unknown: the value sct#261665006, not a dataAbsentReason" #text/fhirpath
* causeOfDeath -> "%causeOfDeath.focus" "'Reported pathogen': a reference to the diagnosis Condition of this report" #text/fhirpath
