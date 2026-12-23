// Logical model for the Chikungunya fever clinical findings report (issue #53) — the master for
// ChEkmQuestionnaireChikungunya.
//
// Source: the NASURE draft of the Chikungunya form (December 2026). Only the sections where this
// form differs from the generic models get their own sub-form (Person, Manifestation, the sample
// without the material, the Impfstatus rows); the laboratory, the seroconversion, Verlauf, the
// previous illnesses, the vector-borne Exposition and the treating physician reuse shared models unchanged,
// exactly as the questionnaire reuses the shared sub-questionnaires.

Logical: ChEkmChikungunyaForm
Parent: Base
Title: "CH EKM Form: Chikungunya"
Description: "Logical model for the form ChEkmChikungunyaForm."
Characteristics: #can-be-target

* person 1..1 ChEkmChikungunyaPersonForm "Affected person"
* manifestation 1..1 ChEkmChikungunyaManifestationForm "Diagnosis and manifestation"
* laboratory 0..1 Base "Laboratory"
  * organization 0..1 ChEkmLabForm "Analysing laboratory"
  * specimen 0..1 ChEkmChikungunyaLabSpecimenForm "Sample (collection date only)"
  * seroconversion 0..1 ChEkmLabSeroconversionForm "Documented seroconversion"
* course 0..1 Base "Course of the disease (Verlauf)"
  * hospitalisation 0..1 ChEkmHospitalisationForm "Hospitalisation"
  * death 0..1 ChEkmDeathForm "State (Zustand)"
// The six rows of the vector-borne forms, see ChEkmPreviousIllnessForm.
* previousIllness 0..1 Base "Previous illness(es) (Vorangegangene Erkrankung(en))"
  * dengue 0..1 ChEkmPreviousIllnessForm "Dengue fever (Dengue-Fieber)"
  * japaneseEncephalitis 0..1 ChEkmPreviousIllnessForm "Japanese encephalitis (Japanische Enzephalitis)"
  * tickBorneEncephalitis 0..1 ChEkmPreviousIllnessForm "Tick-borne encephalitis (FSME)"
  * westNile 0..1 ChEkmPreviousIllnessForm "West Nile fever (West-Nil-Fieber)"
  * hepatitisC 0..1 ChEkmPreviousIllnessForm "Hepatitis C"
  * zika 0..1 ChEkmPreviousIllnessForm "Zika virus infection (Zika-Virus-Infektion)"
// The five rows of the vector-borne forms, see ChEkmImmunizationForm for why the model describes a single row.
* immunization 0..1 Base "Vaccination status (Impfstatus)"
  * chikungunya 0..1 ChEkmChikungunyaImmunizationForm "Chikungunya vaccination"
  * dengue 0..1 ChEkmChikungunyaImmunizationForm "Dengue vaccination"
  * tickBorneEncephalitis 0..1 ChEkmChikungunyaImmunizationForm "Tick-borne encephalitis vaccination (FSME)"
  * yellowFever 0..1 ChEkmChikungunyaImmunizationForm "Yellow fever vaccination (Gelbfieber)"
  * japaneseEncephalitis 0..1 ChEkmChikungunyaImmunizationForm "Japanese encephalitis vaccination"
// Wo (several places, issue #37) and Wann, shared by the vector-borne forms; the form has no "Wie".
* exposure 0..1 ChEkmExposureVectorBorneForm "Exposure"
* treatingPhysician 1..1 Base "Treating physician"
  * practitioner 1..1 ChEkmTreatingPhysicianPractitionerForm "Practitioner"
  * organization 1..1 ChEkmTreatingPhysicianOrganizationForm "Organization"

// FULL NAME ("Vollname"), like Mpox and Hepatitis C: ChEkmCompositionChikungunya constrains
// `subject` to ChEkmPatient. No gender identity: the trans-person question is asked for the STI
// pathogens only.
Logical: ChEkmChikungunyaPersonForm
Parent: ChEkmPersonForm
Title: "CH EKM Form: Chikungunya - Affected Person"
Description: "Logical model for the form section 'Affected person' (German form: 'Angaben zur betroffenen Person') of the Chikungunya clinical findings report. One element per form item."
Characteristics: #can-be-target

* surnameInitial 0..0
* surname 1..1
* givennameInitial 0..0
* givenname 1..1
* dateOfBirth 1..1
* ahvn13OrIdn 0..1
* nationality 0..1
* streetLine 0..1
* zipCode 0..1
* city 0..1
* country 0..1
* canton 0..1
* phone 0..1
* email 0..1
* administrativeGender 1..1
* genderIdentity 0..0

// The Entnahmedatum only: the Chikungunya form does not ask the Material.
Logical: ChEkmChikungunyaLabSpecimenForm
Parent: ChEkmLabSpecimenForm
Title: "CH EKM Form: Chikungunya - Laboratory - Sample"
Description: "Logical model for the sample question of the form section 'Laboratory' (German form: 'Labor') of the Chikungunya clinical findings report: the collection date only, no material. One element per form item."
Characteristics: #can-be-target

* collectionDate 0..1
* material 0..0

Logical: ChEkmChikungunyaManifestationForm
Parent: ChEkmManifestationForm
Title: "CH EKM Form: Chikungunya - Diagnosis and Manifestation"
Description: "Logical model for the form section 'Diagnosis and manifestation' (German form: 'Diagnose und Manifestation') of the Chikungunya clinical findings report. One element per form item."
Characteristics: #can-be-target

* manifestation ^short = "Manifestations (fever / joint pain / muscle pain / rash / haemorrhagic signs / headache / other)"
* manifestation from ChEkmChikungunyaManifestationFormChoice (required)
* manifestationOther ^short = "Other manifestations (free text), asked when 'other' is ticked"

Mapping: ChikungunyaManifestationToCondition
Source: ChEkmChikungunyaManifestationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-condition-chikungunya"
Id: chikungunya-manifestation-to-condition
Title: "Manifestation Form to CH EKM Condition Chikungunya"
* -> "%condition" "Maps the form section to the ChEkmConditionChikungunya profile; Condition.code is fixed to sct#111864006" #text/fhirpath
* manifestation -> "%condition.evidence.code.where(coding.where(code = '373572006' or code = '261665006').empty())" "One evidence per ticked manifestation" #text/fhirpath
* manifestationOther -> "%condition.evidence.code.where(coding.code = '74964007').text" "Free text of the evidence coded sct#74964007 'Other'" #text/fhirpath

// One row of the Impfstatus section; the form has five (Chikungunya, Dengue, FSME, Gelbfieber,
// Japanische Enzephalitis), the list all vector-borne forms carry.
Logical: ChEkmChikungunyaImmunizationForm
Parent: ChEkmImmunizationForm
Title: "CH EKM Form: Chikungunya - Immunization"
Description: "Logical model for one row of the form section 'Vaccination status' (German form: 'Impfstatus') of the Chikungunya clinical findings report (Chikungunya, dengue, tick-borne encephalitis, yellow fever or Japanese encephalitis vaccination). One element per form item."
Characteristics: #can-be-target

* targetDisease ^short = "Chikungunya fever / dengue / tick-borne encephalitis / yellow fever / Japanese encephalitis"
* targetDisease from ChEkmVectorBorneImmunizationTargetDisease (required)

Mapping: ChikungunyaImmunizationFormToImmunization
Source: ChEkmChikungunyaImmunizationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-immunization-chikungunya"
Id: chikungunya-immunization-form-to-immunization
Title: "Immunization Form to CH EKM Immunization Chikungunya"
* -> "%vaccination.ofType(Immunization)" "Maps a row answered 'yes' to the ChEkmImmunizationChikungunya profile" #text/fhirpath
* targetDisease -> "%vaccination.ofType(Immunization).protocolApplied.targetDisease" "The vaccination the row asks about, named by the disease it protects against" #text/fhirpath
* vaccine -> "%vaccination.ofType(Immunization).vaccineCode" "A picked Swiss vaccine code, or a typed brand name in vaccineCode.text" #text/fhirpath
* vaccine -> "%vaccination.ofType(Immunization).vaccineCode" "Not answered: the SNOMED CT vaccine product of the row (ChEkmVectorBorneVaccineProduct)" #text/fhirpath

Mapping: ChikungunyaImmunizationFormToVaccinationStatus
Source: ChEkmChikungunyaImmunizationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-observation-vaccination-status-chikungunya"
Id: chikungunya-immunization-form-to-vaccination-status
Title: "Immunization Form to CH EKM Vaccination Status Chikungunya"
* -> "%vaccination.ofType(Observation)" "Maps a row answered 'no' or 'unknown', or not answered, to the ChEkmObservationVaccinationStatusChikungunya profile" #text/fhirpath
* targetDisease -> "%vaccination.ofType(Observation).component.value" "The vaccination the row asks about, named by the disease it protects against" #text/fhirpath
* vaccine -> "%vaccination.ofType(Observation).component.code" "Always the SNOMED CT vaccine product of the row (ChEkmVectorBorneVaccineProduct)" #text/fhirpath
