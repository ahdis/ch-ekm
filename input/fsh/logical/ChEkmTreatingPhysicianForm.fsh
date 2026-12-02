Logical: ChEkmTreatingPhysicianPractitionerForm
Parent: Base
Title: "CH EKM Form: Treating Physician - Practitioner"
Description: "Logical model for the form section 'Treating physician: practitioner' in the clinical findings report. One element per form item."
Characteristics: #can-be-target

* givenname 1..1 string "Given name"
* surname 1..1 string "Surname"
* streetLine 0..1 string "Street name, house number"
* zipCode 1..1 string "Zip code"
* city 1..1 string "City"
* phone 1..1 string "Phone"
* email 1..1 string "Email" "Mandatory: the cantonal offices rely on it to ask the reporting physician questions."
* gln 0..1 string "GLN"

Mapping: TreatingPhysicianPractitionerToPractitioner
Source: ChEkmTreatingPhysicianPractitionerForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-practitioner-treating-physician"
Title: "Treating Physician Practitioner Form to CH EKM Practitioner"
* -> "%practitioner" "Maps the form section to the ChEkmPractitionerTreatingPhysician profile (Condition.recorder.practitioner)" #text/fhirpath
* givenname -> "%practitioner.name.given" #text/fhirpath
* surname -> "%practitioner.name.family" #text/fhirpath
* streetLine -> "%practitioner.address.where(use = 'work').line" "Work address line" #text/fhirpath
* zipCode -> "%practitioner.address.where(use = 'work').postalCode" #text/fhirpath
* city -> "%practitioner.address.where(use = 'work').city" #text/fhirpath
* phone -> "%practitioner.telecom.where(system = 'phone').value" #text/fhirpath
* email -> "%practitioner.telecom.where(system = 'email').value" #text/fhirpath
* gln -> "%practitioner.identifier.where(system = 'urn:oid:2.51.1.3').value" "GLN" #text/fhirpath

Logical: ChEkmTreatingPhysicianOrganizationForm
Parent: Base
Title: "CH EKM Form: Treating Physician - Organization"
Description: "Logical model for the form section 'Treating physician: organization' in the clinical findings report. One element per form item."
Characteristics: #can-be-target

* name 1..1 string "Name"
* department 0..1 string "Department"
* streetLine 0..1 string "Street name, house number"
* zipCode 1..1 string "Zip code"
* city 1..1 string "City"
* phone 1..1 string "Phone"
* email 0..1 string "Email"
* ber 0..1 string "BER"
* gln 0..1 string "GLN"

Mapping: TreatingPhysicianOrganizationToOrganization
Source: ChEkmTreatingPhysicianOrganizationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-organization-treating-physician"
Title: "Treating Physician Organization Form to CH EKM Organization"
* -> "%organization" "Maps the form section to the ChEkmOrganizationTreatingPhysician profile (Condition.recorder.organization)" #text/fhirpath
* name -> "%organization.name" #text/fhirpath
* department -> "%organization.extension(%department).value" "ch-elm-ext-department" #text/fhirpath
* streetLine -> "%organization.address.line" #text/fhirpath
* zipCode -> "%organization.address.postalCode" #text/fhirpath
* city -> "%organization.address.city" #text/fhirpath
* phone -> "%organization.telecom.where(system = 'phone').value" #text/fhirpath
* email -> "%organization.telecom.where(system = 'email').value" #text/fhirpath
* ber -> "%organization.identifier.where(system = 'urn:oid:2.16.756.5.45').value" "BER/BUR" #text/fhirpath
* gln -> "%organization.identifier.where(system = 'urn:oid:2.51.1.3').value" "GLN" #text/fhirpath
