Logical: ChEkmGonorrhoeaForm
Parent: Base
Title: "CH EKM Form: Gonorrhoea"
Description: "Logical model for the form ChEkmGonorrhoeaForm."
Characteristics: #can-be-target

* person 1..1 ChEkmGonorrhoeaPersonForm "Affected person"
* exposure 1..1 ChEkmGonorrhoeaExposureForm "Exposure"
* manifestation 1..1 ChEkmGonorrhoeaManifestationForm "Diagnosis and manifestation"
* treatingPhysician 1..1 Base "Treating physician"
  * practitioner 1..1 ChEkmTreatingPhysicianPractitionerForm "Practitioner"
  * organization 1..1 ChEkmTreatingPhysicianOrganizationForm "Organization"

Logical: ChEkmGonorrhoeaPersonForm
Parent: ChEkmPersonForm
Title: "CH EKM Form: Gonorrhoea - Affected Person"
Description: "Logical model for the form section 'Affected person' (German form: 'Angaben zur betroffenen Person') of the Gonorrhoea clinical findings report. One element per form item."
Characteristics: #can-be-target

* surnameInitial 1..1
* surname 0..0
* givennameInitial 1..1
* givenname 0..0
* dateOfBirth 1..1
* ahvn13OrIdn 0..1
* nationality 0..1
* streetLine 0..0
* zipCode 0..1
* city 0..1
* country 0..1
* canton 0..1
* phone 0..0
* email 0..0
* administrativeGender 1..1
* genderIdentity 0..1

Logical: ChEkmGonorrhoeaExposureForm
Parent: ChEkmExposureForm
Title: "CH EKM Form: Gonorrhoea - Exposure"
Description: "Logical model for the form section 'Exposure' (German form: 'Exposition') of the Gonorrhoea clinical findings report. One element per form item."
Characteristics: #can-be-target

// Wo on the structured level we will not have inland/ausland as separate items (discussed June 1st)
// No `unknown` element: both "Wo" questions carry their own unknown answer (see ChEkmExposureForm).
* where 0..1
  * country 0..1
  * preciseLocation 0..1

// Wie (Übertragungsweg)
* transmission 0..1 Base "Transmission route"
  * sexualContactPartner 0..1 CodeableConcept "Sexual contact (female, male, unknown)" // "anderes" still open in the NASURE form harmonisation (#32, TODO.md)
  * relationshipType 0..1 CodeableConcept "Type of relationship (steady partner / non-steady partner / offered paid sex / used paid sex)"
  * otherTransmission 0..1 string "Other transmission route (free text)"
  * unknown 0..1 boolean "Unknown"

Mapping: GonorrhoeaExposureFormToExposure
Source: ChEkmGonorrhoeaExposureForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-exposure-gonorrhoea"
Id: gonorrhoea-exposure-form-to-exposure
Title: "Exposure Form to CH EKM Exposure"
* -> "%exposure" "Maps the form section to the ChEkmExposureGonorrhoea profile" #text/fhirpath
* transmission.sexualContactPartner -> "%exposure.component.where(code.coding.code = 'sexual-contact-partner').value" #text/fhirpath
* transmission.sexualContactPartner -> "%exposure.component.where(code.coding.code = '409496000').value" "Answered: also the transmission route component (sct#409496000) with the value sct#417564009 'Sexual transmission'" #text/fhirpath
* transmission.sexualContactPartner -> "%exposure.component.where(code.coding.code = 'sexual-contact-partner').value" "Unknown: the value sct#261665006" #text/fhirpath
* transmission.relationshipType -> "%exposure.component.where(code.coding.code = '228465009').value" #text/fhirpath
* transmission.otherTransmission -> "%exposure.component.where(code.coding.code = '74964007').value" "Other transmission route (component code sct#74964007)" #text/fhirpath
* transmission.unknown -> "%exposure.component.where(code.coding.code = '409496000').value.where(coding.code = '261665006')" "Ticked: the value sct#261665006 'Unknown'; the other transmission components are then not emitted" #text/fhirpath

Logical: ChEkmGonorrhoeaManifestationForm
Parent: ChEkmManifestationForm
Title: "CH EKM Form: Gonorrhoea - Diagnosis and Manifestation"
Description: "Logical model for the form section 'Diagnosis and manifestation' (German form: 'Diagnose und Manifestation') of the Gonorrhoea clinical findings report. One element per form item."

// No list of manifestations, hence no "Manifestationen vorhanden?" in front of it (issue #38).
* manifestationPresent 0..0
* manifestation ^short = "Manifestations (symptomatic / oral / genital / anal / systemic / none / unknown)"
