// Logical model for the "Labor" block of the reporting form — the laboratory that analysed the
// sample. DISEASE-AGNOSTIC: the Hepatitis C and the invasive pneumococcal disease CSVs ask for the
// identical nine fields, and every other organism's form has the same block, so this is the master
// for the shared sub-questionnaire ChEkmQuestionnaireLaboratory.
//
// The sibling of ChEkmTreatingPhysicianOrganizationForm, and deliberately shaped like it — same
// nine items, same order — because both describe an Organization on the same reporting form. The two
// differ only in what is mandatory: for the treating physician the postal code, city and phone are
// required (1..1 in the CSV), for the laboratory only the NAME is (everything else is 0..1 there).
//
// ONLY THE ORGANIZATION. The rest of the "Labor" block on the reporting form — Anlass
// (ServiceRequest.reasonCode), Material (Specimen.type) and Entnahmedatum
// (Specimen.collection.collectedDateTime) — is NOT modelled here: the answer lists are still open
// (see TODO.md). The wire representation reaches those through the ChEkmServiceRequest this form
// extracts to, so they can be added later without disturbing the nine items below.
Logical: ChEkmLabForm
Parent: Base
Title: "CH EKM Form: Laboratory"
Description: "Logical model for the form section 'Laboratory' (German form: 'Labor'), the analysing laboratory, in the clinical findings report. One element per form item."
Characteristics: #can-be-target

* name 1..1 string "Name"
* department 0..1 string "Department"
* streetLine 0..1 string "Street name, house number"
* zipCode 0..1 string "Zip code"
* city 0..1 string "City"
* phone 0..1 string "Phone"
* email 0..1 string "Email"
* ber 0..1 string "BER/BUR"
* gln 0..1 string "GLN"

Mapping: LabFormToOrganization
Source: ChEkmLabForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-organization-lab"
Title: "Lab Form to CH EKM Organization Lab"
* -> "%lab" "Maps the form section to the ChEkmOrganizationLab profile, referenced from ChEkmServiceRequest.performer" #text/fhirpath
* name -> "%lab.name" #text/fhirpath
* department -> "%lab.extension(%department).value" "ch-elm-ext-department" #text/fhirpath
* streetLine -> "%lab.address.line" #text/fhirpath
* zipCode -> "%lab.address.postalCode" #text/fhirpath
* city -> "%lab.address.city" #text/fhirpath
* phone -> "%lab.telecom.where(system = 'phone').value" #text/fhirpath
* email -> "%lab.telecom.where(system = 'email').value" #text/fhirpath
* ber -> "%lab.identifier.where(system = 'urn:oid:2.16.756.5.45').value" "BER/BUR" #text/fhirpath
* gln -> "%lab.identifier.where(system = 'urn:oid:2.51.1.3').value" "GLN" #text/fhirpath


// The SAMPLE the laboratory analysed — the other half of the reporting form's "Labor" block, and a
// different resource: ChEkmSpecimen, reached from ChEkmServiceRequest.specimen (the laboratory
// itself is ChEkmOrganizationLab, reached from .performer). Kept as its own model because only some
// organisms' forms ask these two questions; see ChEkmQuestionnaireLaboratorySpecimen.
Logical: ChEkmLabSpecimenForm
Parent: Base
Title: "CH EKM Form: Laboratory - Sample"
Description: "Logical model for the sample questions of the form section 'Laboratory' (German form: 'Labor'): collection date and material. One element per form item."
Characteristics: #can-be-target

* collectionDate 0..1 dateTime "Sample collection date (Entnahmedatum)"
* material 0..1 CodeableConcept "Material of the sample (Blut, Liquor, ...)"

Mapping: LabSpecimenFormToSpecimen
Source: ChEkmLabSpecimenForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-specimen"
Title: "Lab Sample Form to CH EKM Specimen"
* -> "%specimen" "Maps the sample questions to the ChEkmSpecimen profile, referenced from ChEkmServiceRequest.specimen" #text/fhirpath
* collectionDate -> "%specimen.collection.collected.ofType(dateTime)" #text/fhirpath
* material -> "%specimen.type" "Bound to the CH ELM specimen value set ch-elm-results-complete-spec" #text/fhirpath

// "Dokumentierte Serokonversion" (issue #53) — asked in the Labor section, extracted into a
// ChEkmObservationSeroconversion in Composition.section[laboratory]. Its own model, like the sample,
// because only some organisms' forms ask it (Chikungunya ja / nein; Hepatitis C adds "unbekannt" and
// a date, not modelled yet).
Logical: ChEkmLabSeroconversionForm
Parent: Base
Title: "CH EKM Form: Laboratory - Seroconversion"
Description: "Logical model for the seroconversion question of the form section 'Laboratory' (German form: 'Labor'): whether a seroconversion is documented. One element per form item."
Characteristics: #can-be-target

* seroconversion 0..1 CodeableConcept "Documented seroconversion (Dokumentierte Serokonversion): yes / no"
* seroconversion from ChEkmYesNo (required)
* seroconversion ^meaningWhenMissing = "Not reported: no seroconversion Observation."

Mapping: LabSeroconversionFormToObservation
Source: ChEkmLabSeroconversionForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-observation-seroconversion"
Title: "Lab Seroconversion Form to CH EKM Observation Seroconversion"
* -> "%seroconversion" "Maps the question to the ChEkmObservationSeroconversion profile in Composition.section[laboratory]" #text/fhirpath
* seroconversion -> "%seroconversion.value" "The answer, sct#373066001 Yes or sct#373067005 No" #text/fhirpath
* seroconversion -> "%seroconversion" "Not answered: no Observation" #text/fhirpath
