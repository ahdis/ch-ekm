Logical: ChEkmPersonForm
Parent: Base
Title: "CH EKM Form: Affected Person"
Description: "Logical model for the form section 'Affected person' (German form: 'Angaben zur betroffenen Person'). One element per form item."
Characteristics: #can-be-target

* surnameInitial 0..1 string "Surname (initial)"
* surname 0..1 string "Surname"
* givennameInitial 0..1 string "Given name (initial)"
* givenname 0..1 string "Given name"
* dateOfBirth 1..1 date "Date of birth"
* ahvn13OrIdn 0..1 string "OASI number (AHVN13 / NAVS13) or, for Liechtenstein, the IDN" "One form field for both identifiers (issue #45): 13 digits starting with 756 are the Swiss OASI number, any other 13 digits the Liechtenstein IDN (ID for natural persons, no check digit)."
* nationality 0..1 CodeableConcept "Nationality"
* nationality from ChEkmCountryCodes (required)
* streetLine 0..1 string "Street and number (full-name forms only)"
* zipCode 0..1 string "Zip code"
* city 0..1 string "City"
* country 0..1 CodeableConcept "Country"
* country from ChEkmCountryCodes (required)
* canton 0..1 string "Canton"
* phone 0..1 string "Phone number (full-name forms only)"
* email 0..1 string "E-mail address (full-name forms only)"
* administrativeGender 1..1 CodeableConcept "Administrative sex (female, male)"
* administrativeGender from http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmPatientAdministrativeSex (required)
* genderIdentity 0..1 CodeableConcept "Trans person (no, trans man, trans woman)"
* genderIdentity from ChEkmTransPerson (required)

Mapping: PersonToPatient
Source: ChEkmPersonForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-patient"
Id: person-to-patient
Title: "Person Form to CH EKM Patient"
// The map strings are FHIRPath over the document Bundle, using the shortcuts (%patient, %dar, ...)
// defined on the "Questions" page (scripts/generate-question-table.py). A comment starting with
// "Unknown:" is the target of an answered "unknown", one starting with "Not answered:" what an
// unanswered question produces.
* -> "%patient" "Maps the form section to the ChEkmPatient profile (Composition.subject)" #text/fhirpath
* surnameInitial -> "%patient.name.family" "Initial of the family name" #text/fhirpath
* surname -> "%patient.name.family" "Family name" #text/fhirpath
* givennameInitial -> "%patient.name.given" "Initial of the given name" #text/fhirpath
* givenname -> "%patient.name.given" "Given name" #text/fhirpath
* dateOfBirth -> "%patient.birthDate" #text/fhirpath
* ahvn13OrIdn -> "%patient.identifier.where(system = 'urn:oid:2.16.756.5.32').value" "OASI number Switzerland, when the 13 digits start with 756" #text/fhirpath
* ahvn13OrIdn -> "%patient.identifier.where(system = 'urn:oid:2.16.438.10.20.10.10.1.2.1').value" "IDN Liechtenstein, for any other 13 digits" #text/fhirpath
* nationality -> "%patient.extension(%citizenship).extension('code').value" "Nationality via the patient-citizenship extension" #text/fhirpath
* streetLine -> "%patient.address.where(use = 'home').line" "Street and number; ChEkmPatientInitials forbids it" #text/fhirpath
* zipCode -> "%patient.address.where(use = 'home').postalCode" #text/fhirpath
* city -> "%patient.address.where(use = 'home').city" #text/fhirpath
* country -> "%patient.address.where(use = 'home').country" #text/fhirpath
* canton -> "%patient.address.where(use = 'home').state" "Canton abbreviation" #text/fhirpath
* phone -> "%patient.telecom.where(system = 'phone').value" "ChEkmPatientInitials forbids telecom" #text/fhirpath
* email -> "%patient.telecom.where(system = 'email').value" "ChEkmPatientInitials forbids telecom" #text/fhirpath
* administrativeGender -> "%patient.gender" "Administrative gender (female / male)" #text/fhirpath
* genderIdentity -> "%patient.extension(%genderIdentity).extension('value').value" "Gender identity, for the answers trans man / trans woman" #text/fhirpath

// The "Nein" answer of genderIdentity (issue #35): not a gender identity, so not on the Patient.
Mapping: PersonToObservationTransgenderStatus
Source: ChEkmPersonForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-observation-transgender-status"
Id: person-to-observation-transgender-status
Title: "Person Form to CH EKM Observation Transgender status"
* -> "%transgenderStatus" "Only for the answer 'no' to genderIdentity" #text/fhirpath
* genderIdentity -> "%transgenderStatus.value" "The answer 'no' (sct#373067005); the answers trans man / trans woman are the Patient's gender identity" #text/fhirpath
