// Logical model for the Mpox clinical findings report — the master for ChEkmQuestionnaireMpox.
//
// Only the sections where the Mpox form differs from the generic models get their own sub-form
// (Person, Manifestation, Exposure "Wie" + close contact, the two Impfstatus rows); Verlauf and the treating
// physician reuse the generic models unchanged, exactly as the questionnaire reuses the shared
// sub-questionnaires. So does Labor (issue #42): the analysing laboratory only, no sample.
//
// NOT MODELLED: "Spital" (see ChEkmHospitalisationForm) and the second "Wann" question, the last entry
// into Switzerland (commented out in ChEkmExposureForm, TODO.md Hepatitis C open question 9).

Logical: ChEkmMpoxForm
Parent: Base
Title: "CH EKM Form: Mpox"
Description: "Logical model for the form ChEkmMpoxForm."
Characteristics: #can-be-target

* person 1..1 ChEkmMpoxPersonForm "Affected person"
* manifestation 1..1 ChEkmMpoxManifestationForm "Diagnosis and manifestation"
* laboratory 0..1 Base "Laboratory"
  * organization 0..1 ChEkmLabForm "Analysing laboratory"
* course 0..1 Base "Course of the disease (Verlauf)"
  * hospitalisation 0..1 ChEkmHospitalisationForm "Hospitalisation"
  * death 0..1 ChEkmDeathForm "State (Zustand)"
* exposure 0..1 ChEkmMpoxExposureForm "Exposure"
// Two rows, see ChEkmImmunizationForm for why the model describes a single row.
* immunization 0..1 Base "Vaccination status (Impfstatus)"
  * smallpox 0..1 ChEkmMpoxImmunizationForm "Smallpox vaccination (Pockenimpfung), target disease sct#67924001"
  * mpox 0..1 ChEkmMpoxImmunizationForm "Mpox vaccination (Affenpockenimpfung), target disease sct#359814004"
* treatingPhysician 1..1 Base "Treating physician"
  * practitioner 1..1 ChEkmTreatingPhysicianPractitionerForm "Practitioner"
  * organization 1..1 ChEkmTreatingPhysicianOrganizationForm "Organization"

// FULL NAME, like Hepatitis C and unlike Gonorrhoea: ChEkmCompositionMpox constrains `subject` to
// ChEkmPatient. Both name items are required on the form.
Logical: ChEkmMpoxPersonForm
Parent: ChEkmPersonForm
Title: "CH EKM Form: Mpox - Affected Person"
Description: "Logical model for the form section 'Affected person' (German form: 'Angaben zur betroffenen Person') of the Mpox clinical findings report. One element per form item."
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
* genderIdentity 0..1

Logical: ChEkmMpoxManifestationForm
Parent: ChEkmManifestationForm
Title: "CH EKM Form: Mpox - Diagnosis and Manifestation"
Description: "Logical model for the form section 'Diagnosis and manifestation' (German form: 'Diagnose und Manifestation') of the Mpox clinical findings report. One element per form item."
Characteristics: #can-be-target

* manifestation ^short = "Manifestations (skin lesions by site / anogenital symptoms / lymphadenopathy / systemic symptoms / other)"
* manifestation from ChEkmMpoxManifestationFormChoice (required)
* manifestationOther ^short = "Other manifestations (free text), asked when 'other' is ticked"

Mapping: MpoxManifestationToCondition
Source: ChEkmMpoxManifestationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-condition-mpox"
Id: mpox-manifestation-to-condition
Title: "Manifestation Form to CH EKM Condition Mpox"
* -> "%condition" "Maps the form section to the ChEkmConditionMpox profile; Condition.code is fixed to sct#359814004" #text/fhirpath
* manifestation -> "%condition.evidence.code.where(coding.where(code = '373572006' or code = '261665006').empty())" "One evidence per ticked manifestation" #text/fhirpath
* manifestationOther -> "%condition.evidence.code.where(coding.code = '74964007').text" "Free text of the evidence coded sct#74964007 'Other'" #text/fhirpath

// Wo and Wann come from ChEkmExposureForm; "Wie" is the same four questions the Gonorrhoea form asks
// (the shared rule sets of ChEkmQuestionnaireExposureHow, whose item definitions point at
// ChEkmGonorrhoeaExposureForm), extracted into the sliced components of ChEkmExposureMpox, plus the
// two contact questions of issue #44 (ChEkmQuestionnaireExposureHowMpox, definitions pointing here),
// extracted into the contact component slices of the base ChEkmExposure. The close
// contact after the onset of the manifestation (issue #43) has no FHIR target and is mapped to the
// disease-specific QuestionnaireResponse instead.
Logical: ChEkmMpoxExposureForm
Parent: ChEkmExposureForm
Title: "CH EKM Form: Mpox - Exposure"
Description: "Logical model for the form section 'Exposure' (German form: 'Exposition') of the Mpox clinical findings report. One element per form item."
Characteristics: #can-be-target

// Wie (Übertragungsweg)
* transmission 0..1 Base "Transmission route"
  * sexualContactPartner 0..1 CodeableConcept "Sexual contact (female, male, unknown)"
  * sexualContactPartner from ChEkmExposureSexualContactPartner (required)
  * relationshipType 0..1 CodeableConcept "Type of relationship (anonymous partner / known partner / paid sex / unknown)"
  * relationshipType from ChEkmExposureRelationshipType (required)
  // issue #44 — asked above "Anderer Übertragungsweg"
  * contactRoute 0..1 CodeableConcept "Other routes of transmission (Andere Übertragungswege): contact as medical / nursing staff or contact in the household"
  * contactRoute from ChEkmExposureContactRoute (required)
  * confirmedCaseContact 0..1 CodeableConcept "Contact with a laboratory-confirmed mpox case (Kontakt mit laborbestätigtem Mpox-Fall): yes / no / unknown"
  * confirmedCaseContact from ChEkmYesNoUnknown (required)
  * otherTransmission 0..1 string "Other transmission route (free text)"
  * unknown 0..1 boolean "Unknown"
// Berufliche Tätigkeit (issue #48) — the last block of the section. A closed list replacing the former free text.
* occupationalActivity 0..1 CodeableConcept "Occupational activity (Berufliche Tätigkeit): healthcare and nursing / sex work / services involving close physical contact / supervision and education / occupation without close contact with other people / unknown"
* occupationalActivity from ChEkmExposureOccupationalActivity (required)
// Nach Manifestationsbeginn (issue #43) — asked last in the section. NO RESOURCE TARGET: the answers
// travel in the disease-specific QuestionnaireResponse the document carries, hence the second mapping.
* closeContactAfterOnset 0..1 Base "After the onset of the manifestation (Nach Manifestationsbeginn)"
  * closeContact 0..1 CodeableConcept "Close contact with other persons (Enger Personenkontakt): yes / no / unknown"
  * closeContact from ChEkmYesNoUnknown (required)
  * note 0..1 string "Remark (Bemerkung)"

Mapping: MpoxExposureFormToExposure
Source: ChEkmMpoxExposureForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-exposure-mpox"
Id: mpox-exposure-form-to-exposure
Title: "Exposure Form to CH EKM Exposure Mpox"
* -> "%exposure" "Maps the form section to the ChEkmExposureMpox profile" #text/fhirpath
* transmission.sexualContactPartner -> "%exposure.component.where(code.coding.code = 'sexual-contact-partner').value" #text/fhirpath
* transmission.sexualContactPartner -> "%exposure.component.where(code.coding.code = '409496000').value" "Answered: also the transmission route component (sct#409496000) with the value sct#417564009 'Sexual transmission'" #text/fhirpath
* transmission.sexualContactPartner -> "%exposure.component.where(code.coding.code = 'sexual-contact-partner').value" "Unknown: the value sct#261665006" #text/fhirpath
* transmission.relationshipType -> "%exposure.component.where(code.coding.code = '228465009').value" #text/fhirpath
* transmission.otherTransmission -> "%exposure.component.where(code.coding.code = '74964007').value" "Other transmission route (component code sct#74964007)" #text/fhirpath
* transmission.unknown -> "%exposure.component.where(code.coding.code = '409496000').value.where(coding.code = '261665006')" "Ticked: the value sct#261665006 'Unknown'; the other transmission route components are then not emitted (the contact components are, they are answers of their own)" #text/fhirpath
* transmission.relationshipType -> "%exposure.component.where(code.coding.code = '228465009').value" "Unknown: the value sct#261665006" #text/fhirpath
* transmission.contactRoute -> "%exposure.component.where(code.coding.code = 'contact-route').value" "Component code ChEkmExposureComponent#contact-route" #text/fhirpath
* transmission.confirmedCaseContact -> "%exposure.component.where(code.coding.code = 'confirmed-case-contact').value" "Component code ChEkmExposureComponent#confirmed-case-contact" #text/fhirpath
* transmission.confirmedCaseContact -> "%exposure.component.where(code.coding.code = 'confirmed-case-contact').value" "Unknown: the value sct#261665006" #text/fhirpath
* occupationalActivity -> "%exposure.component.where(code.coding.code = 'occupational-activity').value" "Component code ChEkmExposureComponent#occupational-activity" #text/fhirpath
* occupationalActivity -> "%exposure.component.where(code.coding.code = 'occupational-activity').value" "Unknown: the value sct#261665006" #text/fhirpath

Mapping: MpoxExposureFormToQuestionnaireResponse
Source: ChEkmMpoxExposureForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-questionnaireresponse-mpox-diseasespecific"
Id: mpox-exposure-form-to-questionnaireresponse
Title: "Exposure Form to CH EKM Questionnaire Response Disease-specific Mpox"
* -> "%diseaseSpecificResponse" "The disease-specific response (to ChEkmQuestionnaireMpoxDiseaseSpecificAssembled), carried in Composition.section[diagnosis]" #text/fhirpath
* closeContactAfterOnset -> "%diseaseSpecificResponse.repeat(item).where(linkId = 'close-contact-after-onset')" "The group with linkId 'close-contact-after-onset'" #text/fhirpath
* closeContactAfterOnset.closeContact -> "%diseaseSpecificResponse.repeat(item).where(linkId = 'close-contact').answer.value" "The answer of the item with linkId 'close-contact'" #text/fhirpath
* closeContactAfterOnset.closeContact -> "%diseaseSpecificResponse.repeat(item).where(linkId = 'close-contact').answer.value" "Unknown: the answer sct#261665006" #text/fhirpath
* closeContactAfterOnset.note -> "%diseaseSpecificResponse.repeat(item).where(linkId = 'close-contact-note').answer.value" "The answer of the item with linkId 'close-contact-note'" #text/fhirpath

// One instance per row; the row's target disease is fixed by the extraction template, and this binding
// keeps it to the two the Mpox form asks about.
Logical: ChEkmMpoxImmunizationForm
Parent: ChEkmImmunizationForm
Title: "CH EKM Form: Mpox - Immunization"
Description: "Logical model for one row of the form section 'Vaccination status' (German form: 'Impfstatus') of the Mpox clinical findings report (smallpox vaccination or mpox vaccination). One element per form item."
Characteristics: #can-be-target

* targetDisease ^short = "Smallpox (sct#67924001) or Mpox (sct#359814004)"
* targetDisease from ChEkmMpoxImmunizationTargetDisease (required)

Mapping: MpoxImmunizationFormToImmunization
Source: ChEkmMpoxImmunizationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-immunization-mpox"
Id: mpox-immunization-form-to-immunization
Title: "Immunization Form to CH EKM Immunization Mpox"
* -> "%vaccination.ofType(Immunization)" "Maps a row answered 'yes' to the ChEkmImmunizationMpox profile" #text/fhirpath
* targetDisease -> "%vaccination.ofType(Immunization).protocolApplied.targetDisease" "sct#67924001 Smallpox or sct#359814004 Mpox" #text/fhirpath
* vaccine -> "%vaccination.ofType(Immunization).vaccineCode" "A picked Swiss vaccine code, or a typed brand name in vaccineCode.text" #text/fhirpath
* vaccine -> "%vaccination.ofType(Immunization).vaccineCode" "Not answered: the row's product from ChEkmMpoxVaccineProduct: sct#1290624003 (smallpox) or sct#1293025000 (mpox, MVA-BN)" #text/fhirpath

Mapping: MpoxImmunizationFormToVaccinationStatus
Source: ChEkmMpoxImmunizationForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-observation-vaccination-status-mpox"
Id: mpox-immunization-form-to-vaccination-status
Title: "Immunization Form to CH EKM Vaccination Status Mpox"
* -> "%vaccination.ofType(Observation)" "Maps a row answered 'no' or 'unknown', or not answered, to the ChEkmObservationVaccinationStatusMpox profile" #text/fhirpath
* targetDisease -> "%vaccination.ofType(Observation).component.value" "sct#67924001 Smallpox or sct#359814004 Mpox" #text/fhirpath
* vaccine -> "%vaccination.ofType(Observation).component.code" "Always the row's product from ChEkmMpoxVaccineProduct: sct#1290624003 (smallpox) or sct#1293025000 (mpox, MVA-BN)" #text/fhirpath
