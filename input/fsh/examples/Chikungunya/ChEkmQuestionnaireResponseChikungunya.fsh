// QuestionnaireResponse for the Chikungunya form (issue #53), used to test SDC template-based
// $extract:
//   QuestionnaireResponse
//     --$extract (ChEkmDocumentChikungunyaTemplate)-->
//   ChEkmDocumentChikungunya
//
// linkIds mirror the ASSEMBLED questionnaire (chikungunya-form > person / manifestation-group /
// laboratory / course / previousIllness / immunization / exposure / treatingPhysician), in its
// order. Besides the two new blocks, the answers cover branches the other round trips do not:
//   1. Entnahmedatum, the only sample question this form asks (no Material) -> the Dated Specimen
//      WITHOUT `type` (invasive pneumococcal disease answers both).
//   2. Dokumentierte Serokonversion "ja" -> a ChEkmObservationSeroconversion as the second entry of
//      section[laboratory].
//   3. Hospitalisation "ja" with the reason "Andere" -> Encounter.reasonCode sct#74964007 (Mpox
//      answers the reported pathogen, i.e. reasonReference).
//   4. Vorangegangene Erkrankung(en): Dengue "ja" with the year 2019 -> onsetDateTime "2019"; Zika
//      "ja" WITHOUT a year -> a Condition with no onset; the other four not ticked -> nothing.
//   5. Impfstatus, all four instance kinds in one report:
//        Chikungunya  ja, 1 dose, last dose dated, Vimkunya picked     -> Immunization ...Dated
//        Dengue       nein, source "Anamnese"                         -> Observation ...No (method recall)
//        FSME         ja, 3 doses, NO date, Encepur N picked           -> Immunization ...Undated with a
//                                                                       picked brand (pneumococcal types it)
//        Gelbfieber   unbekannt                                       -> Observation ...Unknown
//        Jap. Enz.    not answered                                    -> Observation ...Unknown (#36)
//   6. Exposure "Wo": TWO places (issue #37) -> two exposure addresses in the order of the form, Brazil /
//      Recife and Paraguay with an unknown precise location. "Wann": all
//      three dates (issue #39) -> effectiveDateTime without data-absent-reason, two components.
//
// Person data reproduces ChEkmPatientExample (full name), which the populate script launches with.
//
// Run: ./scripts/extract-chikungunya.sh

Instance: ChEkmQuestionnaireResponseChikungunya
InstanceOf: QuestionnaireResponse
Usage: #example
Title: "CH EKM QuestionnaireResponse: Chikungunya (test input for $extract)"
Description: "Example Chikungunya QuestionnaireResponse used as input to SDC template-based $extract (ChEkmDocumentChikungunyaTemplate)."
// Point at the ASSEMBLED questionnaire (flattened groups + real items), not the modular root.
* questionnaire = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireChikungunyaAssembled"
* status = #completed
* authored = "2026-12-14T10:15:00+01:00"
* subject = Reference(Patient/ChEkmPatientExample)
* author = Reference(PractitionerRole/ChEkmPractitionerRoleTreatingPhysicianExample)

* item[0].linkId = "chikungunya-form"

// --- Angaben zur betroffenen Person (Vollname, no gender identity) ---
* item[0].item[0].linkId = "person"
* item[0].item[0].item[0].linkId = "surname"
* item[0].item[0].item[0].answer.valueString = "Beispielin"
* item[0].item[0].item[1].linkId = "givenname"
* item[0].item[0].item[1].answer.valueString = "Muster"
* item[0].item[0].item[2].linkId = "dateOfBirth"
* item[0].item[0].item[2].answer.valueDate = "2000-01-01"
* item[0].item[0].item[3].linkId = "ahvn13OrIdn"
* item[0].item[0].item[3].answer.valueString = "7560000000000"
* item[0].item[0].item[4].linkId = "nationality"
* item[0].item[0].item[4].answer.valueCoding = $iso3166#CH "Switzerland"
* item[0].item[0].item[5].linkId = "zipCode"
* item[0].item[0].item[5].answer.valueString = "3097"
* item[0].item[0].item[6].linkId = "city"
* item[0].item[0].item[6].answer.valueString = "Liebefeld"
* item[0].item[0].item[7].linkId = "canton"
* item[0].item[0].item[7].answer.valueString = "BE"
* item[0].item[0].item[8].linkId = "administrativeGender"
* item[0].item[0].item[8].answer.valueCoding = $administrative-gender#female "female"
* item[0].item[0].item[9].linkId = "phone"
* item[0].item[0].item[9].answer.valueString = "+41 31 987 65 43"

// --- Diagnose und Manifestation ---
// Three manifestations, one of them "Andere" with its free text (issue #40).
* item[0].item[1].linkId = "manifestation-group"
* item[0].item[1].item[0].linkId = "manifestationPresent"
* item[0].item[1].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[1].item[1].linkId = "manifestation"
* item[0].item[1].item[1].answer[0].valueCoding = $sct#386661006 "Fever (finding)"
* item[0].item[1].item[1].answer[+].valueCoding = $sct#35678005 "Pain of multiple joints"
* item[0].item[1].item[1].answer[+].valueCoding = $sct#74964007 "Other (qualifier value)"
* item[0].item[1].item[2].linkId = "manifestationOther"
* item[0].item[1].item[2].answer.valueString = "Konjunktivitis"
* item[0].item[1].item[3].linkId = "manifestationBegin"
* item[0].item[1].item[3].item[0].linkId = "manifestationBeginDate"
* item[0].item[1].item[3].item[0].answer.valueDate = "2026-11-28"

// --- Labor ---
// Name and phone, as the draft asks ("Name/Tel."); the Entnahmedatum, directly in the tab (no
// "Probe" group); the seroconversion "ja".
* item[0].item[2].linkId = "laboratory"
* item[0].item[2].item[0].linkId = "labName"
* item[0].item[2].item[0].answer.valueString = "LabSan GmbH"
* item[0].item[2].item[1].linkId = "labPhone"
* item[0].item[2].item[1].answer.valueString = "+36 87 987 65 43"
* item[0].item[2].item[2].linkId = "specimenCollectionDate"
* item[0].item[2].item[2].answer.valueDate = "2026-12-02"
* item[0].item[2].item[3].linkId = "seroconversion"
* item[0].item[2].item[3].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"

// --- Verlauf ---
// Hospitalised for another reason than the reported disease, admitted 30 Nov; alive.
* item[0].item[3].linkId = "course"
* item[0].item[3].item[0].linkId = "hospitalisation"
* item[0].item[3].item[0].item[0].linkId = "hospitalisationStatus"
* item[0].item[3].item[0].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[3].item[0].item[1].linkId = "hospitalisationReason"
* item[0].item[3].item[0].item[1].answer.valueCoding = $sct#74964007 "Other (qualifier value)"
* item[0].item[3].item[0].item[2].linkId = "hospitalisationAdmissionDate"
* item[0].item[3].item[0].item[2].answer.valueDate = "2026-11-30"
* item[0].item[3].item[1].linkId = "death"
* item[0].item[3].item[1].item[0].linkId = "deceased"
* item[0].item[3].item[1].item[0].answer.valueBoolean = false

// --- Vorangegangene Erkrankung(en) ---
// Dengue in 2019, Zika without a year; the other four rows are not ticked and carry no answer.
* item[0].item[4].linkId = "previousIllness"
* item[0].item[4].item[0].linkId = "previousIllnessStatusDengue"
* item[0].item[4].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[4].item[1].linkId = "previousIllnessYearDengue"
* item[0].item[4].item[1].answer.valueInteger = 2019
* item[0].item[4].item[2].linkId = "previousIllnessStatusZika"
* item[0].item[4].item[2].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"

// --- Impfstatus ---
* item[0].item[5].linkId = "immunization"
// Chikungunya: ja, 1 dose, 3 Nov 2025, Vimkunya picked from the Swiss vaccine list.
* item[0].item[5].item[0].linkId = "immunizationChikungunya"
* item[0].item[5].item[0].item[0].linkId = "immunizationStatusChikungunya"
* item[0].item[5].item[0].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[5].item[0].item[1].linkId = "immunizationSourceChikungunya"
* item[0].item[5].item[0].item[1].answer.valueCoding = $immunization-origin#record "Written Record"
* item[0].item[5].item[0].item[2].linkId = "immunizationDosesChikungunya"
* item[0].item[5].item[0].item[2].answer.valueInteger = 1
* item[0].item[5].item[0].item[3].linkId = "immunizationLastDoseChikungunya"
* item[0].item[5].item[0].item[3].answer.valueDate = "2025-11-03"
* item[0].item[5].item[0].item[4].linkId = "immunizationVaccineChikungunya"
* item[0].item[5].item[0].item[4].answer.valueCoding = $ch-vacd-swissmedic-cs#70490 "Vimkunya"
// Dengue: nein, according to the medical history.
* item[0].item[5].item[1].linkId = "immunizationDengue"
* item[0].item[5].item[1].item[0].linkId = "immunizationStatusDengue"
* item[0].item[5].item[1].item[0].answer.valueCoding = $sct#373067005 "No (qualifier value)"
* item[0].item[5].item[1].item[1].linkId = "immunizationSourceDengue"
* item[0].item[5].item[1].item[1].answer.valueCoding = $immunization-origin#recall "Parent/Guardian/Patient Recall"
// FSME: ja, 3 doses, date of the last dose not known, Encepur N picked.
* item[0].item[5].item[2].linkId = "immunizationTickBorneEncephalitis"
* item[0].item[5].item[2].item[0].linkId = "immunizationStatusTickBorneEncephalitis"
* item[0].item[5].item[2].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[5].item[2].item[1].linkId = "immunizationDosesTickBorneEncephalitis"
* item[0].item[5].item[2].item[1].answer.valueInteger = 3
* item[0].item[5].item[2].item[2].linkId = "immunizationVaccineTickBorneEncephalitis"
* item[0].item[5].item[2].item[2].answer.valueCoding = $ch-vacd-swissmedic-cs#627 "Encepur N"
// Gelbfieber: unbekannt.
* item[0].item[5].item[3].linkId = "immunizationYellowFever"
* item[0].item[5].item[3].item[0].linkId = "immunizationStatusYellowFever"
* item[0].item[5].item[3].item[0].answer.valueCoding = $sct#261665006 "Unknown (qualifier value)"
// Japanische Enzephalitis: not answered (the pre-selected "unbekannt" cleared) -> reported as unknown.

// --- Exposition (Wo / Wann) ---
// Wo: TWO places (issue #37), the most likely one first; the precise location of the second is unknown.
* item[0].item[6].linkId = "exposure"
* item[0].item[6].item[0].linkId = "exposureWhere"
* item[0].item[6].item[0].item[0].linkId = "exposureWhereCountry"
* item[0].item[6].item[0].item[0].answer.valueCoding = $iso3166#BR "Brazil"
* item[0].item[6].item[0].item[1].linkId = "exposureWherePreciseLocation"
* item[0].item[6].item[0].item[1].answer.valueString = "Recife"
* item[0].item[6].item[1].linkId = "exposureWhere"
* item[0].item[6].item[1].item[0].linkId = "exposureWhereCountry"
* item[0].item[6].item[1].item[0].answer.valueCoding = $iso3166#PY "Paraguay"
* item[0].item[6].item[1].item[1].linkId = "exposureWherePreciseLocation"
* item[0].item[6].item[1].item[1].answer.valueCoding = $sct#261665006 "Unknown (qualifier value)"
* item[0].item[6].item[2].linkId = "exposureWhen"
* item[0].item[6].item[2].item[0].linkId = "exposureWhenDate"
* item[0].item[6].item[2].item[0].answer.valueDate = "2026-11-20"
// The two travel dates (issue #39), next to an answered infection date
* item[0].item[6].item[2].item[1].linkId = "exposureWhenDepartureDate"
* item[0].item[6].item[2].item[1].answer.valueDate = "2026-11-08"
* item[0].item[6].item[2].item[2].linkId = "exposureWhenEntryDate"
* item[0].item[6].item[2].item[2].answer.valueDate = "2026-11-24"

// --- Behandelnde Ärztin / behandelnder Arzt (Practitioner + Organization) ---
* item[0].item[7].linkId = "treatingPhysician"
* item[0].item[7].item[0].linkId = "treatingPhysicianPractitioner"
* item[0].item[7].item[0].item[0].linkId = "physicianGivenname"
* item[0].item[7].item[0].item[0].answer.valueString = "Potagon"
* item[0].item[7].item[0].item[1].linkId = "physicianSurname"
* item[0].item[7].item[0].item[1].answer.valueString = "Brachialis"
* item[0].item[7].item[0].item[2].linkId = "physicianStreetLine"
* item[0].item[7].item[0].item[2].answer.valueString = "Sodaweg 55"
* item[0].item[7].item[0].item[3].linkId = "physicianZipCode"
* item[0].item[7].item[0].item[3].answer.valueString = "3921"
* item[0].item[7].item[0].item[4].linkId = "physicianCity"
* item[0].item[7].item[0].item[4].answer.valueString = "Flammingen"
* item[0].item[7].item[0].item[5].linkId = "physicianPhone"
* item[0].item[7].item[0].item[5].answer.valueString = "+24 74 200 88 77"
* item[0].item[7].item[0].item[6].linkId = "physicianEmail"
* item[0].item[7].item[0].item[6].answer.valueString = "p.brach@sampledoc.com"
* item[0].item[7].item[0].item[7].linkId = "physicianGln"
* item[0].item[7].item[0].item[7].answer.valueString = "7601000435666"
// hidden: the Practitioner on the launching server, filled at $populate from %user.practitioner
* item[0].item[7].item[0].item[8].linkId = "physicianReference"
* item[0].item[7].item[0].item[8].answer.valueString = "Practitioner/ChEkmPractitionerTreatingPhysicianExample"
* item[0].item[7].item[1].linkId = "treatingPhysicianOrganization"
* item[0].item[7].item[1].item[0].linkId = "orgName"
* item[0].item[7].item[1].item[0].answer.valueString = "Regionalspital Genesis"
* item[0].item[7].item[1].item[1].linkId = "orgZipCode"
* item[0].item[7].item[1].item[1].answer.valueString = "4088"
* item[0].item[7].item[1].item[2].linkId = "orgCity"
* item[0].item[7].item[1].item[2].answer.valueString = "Pankreas"
* item[0].item[7].item[1].item[3].linkId = "orgPhone"
* item[0].item[7].item[1].item[3].answer.valueString = "+26 34 876 54 33"
