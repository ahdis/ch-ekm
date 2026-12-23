// QuestionnaireResponse for the Mpox form, used to test SDC template-based $extract round-trip:
//   QuestionnaireResponse  --$extract (ChEkmDocumentMpoxTemplate)-->  ChEkmDocumentMpox
//
// linkIds mirror the ASSEMBLED Mpox questionnaire (mpox-form > person / manifestation-group /
// laboratory / course / exposure / immunization / treatingPhysician). Two things are deliberately exercised here that the Gonorrhoea
// QR does not cover:
//   1. `manifestation` is repeats=true (check-box): FOUR answers are given, so the template's
//      context on evidence[0] must produce FOUR evidence entries, one code each
//      (see ChEkmDocumentMpoxTemplate). One of them is "Andere" with the free text of
//      `manifestationOther`, which must land in code.text of that evidence only (issue #40).
//   2. a real manifestationBeginDate (so the "unknown" box is disabled), i.e. the ANSWERED onset
//      path (the Gonorrhoea QR ticks "unknown" and tests the data-absent branch instead).
//   3. Exposure "Wann" (see issue #25).
//   4. Exposure "Wo": a country abroad + a precise location -> the exposure-address extension is
//      built at extraction with country code, country Coding and city (see issue #26).
//   5. Verlauf / Hospitalisation: answered "yes" with a reason and an admission date, so the
//      context-gated Encounter entry and both references to it (Composition.encounter,
//      Condition.encounter) must appear in the extracted Bundle.
//   6. Labor (issue #42): name, department and a partial address (no street) -> ChEkmServiceRequest
//      + ChEkmOrganizationLab in section[laboratory]; see the Labor block below.
//   7. Exposition "Nach Manifestationsbeginn" (issue #43): close contact "ja" with a remark -> no
//      resource; the group is copied into the disease-specific QuestionnaireResponse
//      (section[diagnosis].entry[questionnaire-response]).
// The person group uses the full-name module (surname / givenname), not the initials module.
//
// Run: ./tests/extract-mpox.sh

Instance: ChEkmQuestionnaireResponseMpox
InstanceOf: QuestionnaireResponse
Usage: #example
Title: "CH EKM QuestionnaireResponse: Mpox (test input for $extract)"
Description: "Example Mpox QuestionnaireResponse used as input to SDC template-based $extract (ChEkmDocumentMpoxTemplate). Answers several manifestations to cover the repeating check-box item."
// Point at the ASSEMBLED questionnaire (flattened groups + real items), not the modular root —
// the root's section items are `display` subQuestionnaire placeholders (see the note on
// ChEkmQuestionnaireResponseGonorrhoea).
* questionnaire = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireMpoxAssembled"
* status = #completed
* authored = "2026-08-05T11:30:00+02:00"
// The SMART launch context, as Smart Forms records it: the patient the form was opened for (the
// same one the populate script launches with) and the user who filled it in. $extract copies both
// onto the DocumentReference (ChEkmDocumentReferenceTemplate) — subject is how the stored report is
// found from the patient record.
* subject = Reference(Patient/ChEkmPatientExample)
* author = Reference(PractitionerRole/ChEkmPractitionerRoleTreatingPhysicianExample)

* item[0].linkId = "mpox-form"

// --- Angaben zur betroffenen Person ---
// Item order must follow the assembled questionnaire's person group
// (surname, givenname, dateOfBirth, ahvn13OrIdn, nationality, zipCode, city, country, canton,
// administrativeGender, streetLine, phone, email, genderIdentity) or QR validation reports "items are
// out of order". country is omitted (optional). streetLine / phone / email (ChEkmQuestionnairePersonContact)
// are all answered here; the Hepatitis C round trip answers only phone.
* item[0].item[0].linkId = "person"
* item[0].item[0].item[0].linkId = "surname"
* item[0].item[0].item[0].answer.valueString = "Muster"
* item[0].item[0].item[1].linkId = "givenname"
* item[0].item[0].item[1].answer.valueString = "Beat Ruedi"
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
* item[0].item[0].item[8].answer.valueCoding = $administrative-gender#male "male"
* item[0].item[0].item[9].linkId = "streetLine"
* item[0].item[0].item[9].answer.valueString = "Musterstrasse 12"
* item[0].item[0].item[10].linkId = "phone"
* item[0].item[0].item[10].answer.valueString = "+41 31 123 45 67"
* item[0].item[0].item[11].linkId = "email"
* item[0].item[0].item[11].answer.valueString = "beat.muster@example.ch"
* item[0].item[0].item[12].linkId = "genderIdentity"
* item[0].item[0].item[12].answer.valueCoding = $sct#1332083003 "Identifies as transgender male (finding)"

// --- Diagnose und Manifestation ---
// FOUR manifestations (repeats=true) -> four Condition.evidence entries after $extract.
// The first one is a post-coordinated SNOMED expression (skin lesion + finding site), which also
// checks that such codes survive the identity pass-through unchanged.
* item[0].item[1].linkId = "manifestation-group"
// "Manifestationen vorhanden?" ja (issue #38): opens the list, not reported itself.
* item[0].item[1].item[0].linkId = "manifestationPresent"
* item[0].item[1].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[1].item[1].linkId = "manifestation"
* item[0].item[1].item[1].answer[0].valueCoding = $sct#"95324001:{363698007=73897004}" "Skin lesion of face"
* item[0].item[1].item[1].answer[1].valueCoding = $sct#386661006 "Fever (finding)"
* item[0].item[1].item[1].answer[2].valueCoding = $sct#25064002 "Headache (finding)"
* item[0].item[1].item[1].answer[3].valueCoding = $sct#74964007 "Other (qualifier value)"
// "Andere" ticked -> the free text is enabled and becomes code.text of the "Other" evidence.
* item[0].item[1].item[2].linkId = "manifestationOther"
* item[0].item[1].item[2].answer.valueString = "Proktitis"
// Manifestationsbeginn known -> onsetDateTime is asserted (no data-absent-reason).
// A date is answered, so the "Unbekannt" box is disabled and absent (issue #41).
* item[0].item[1].item[3].linkId = "manifestationBegin"
* item[0].item[1].item[3].item[0].linkId = "manifestationBeginDate"
* item[0].item[1].item[3].item[0].answer.valueDate = "2026-07-20"

// --- Labor (issue #42) ---
// The analysing laboratory — its own section (tab), between Diagnose and Verlauf, the same module
// Hepatitis C assembles (no Probe: the Mpox form does not ask for the sample). Answers the name, the
// department and a PARTIAL address (postal code + city, NO street): the address context of
// ExtractedLabOrganization opens while its `line` stays empty — the state between Hepatitis C (name +
// email only, address closed) and invasive pneumococcal disease (all nine fields).
* item[0].item[2].linkId = "laboratory"
* item[0].item[2].item[0].linkId = "labName"
* item[0].item[2].item[0].answer.valueString = "LabSan GmbH"
* item[0].item[2].item[1].linkId = "labDepartment"
* item[0].item[2].item[1].answer.valueString = "Virologie"
* item[0].item[2].item[2].linkId = "labZipCode"
* item[0].item[2].item[2].answer.valueString = "7575"
* item[0].item[2].item[3].linkId = "labCity"
* item[0].item[2].item[3].answer.valueString = "Rumplikon"

// --- Verlauf: Hospitalisation ---
// Hospitalised ("yes"), because of the reported pathogen, admitted on 2026-01-27 
// after $extract an Encounter with class IMP, period.start and a reasonReference to the
// diagnosis Condition, referenced from Composition.encounter and Condition.encounter. The two other
// branches are covered by the round-trip notes in RuleSetEncounterHospitalisation: "no" drops the
// whole Bundle entry, "unknown" leaves an Encounter carrying only the data-absent-reason.
* item[0].item[3].linkId = "course"
* item[0].item[3].item[0].linkId = "hospitalisation"
* item[0].item[3].item[0].item[0].linkId = "hospitalisationStatus"
* item[0].item[3].item[0].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[3].item[0].item[1].linkId = "hospitalisationReason"
* item[0].item[3].item[0].item[1].answer.valueCoding = ChEkmReportedPathogen#reported-pathogen "Reported pathogen"
* item[0].item[3].item[0].item[2].linkId = "hospitalisationAdmissionDate"
* item[0].item[3].item[0].item[2].answer.valueDate = "2026-01-27"

// Zustand: the person died of the reported pathogen on 2026-02-03 -> after $extract
// Patient.deceasedDateTime, plus a cause-of-death Observation (value = the Mpox code, focus -> the
// diagnosis Condition) in a section[cause-death] that only exists because the person died.
// The other branches are covered by the notes in RuleSetObservationCauseOfDeath: "anderer" and
// "unknown" both write the answered SNOMED qualifier verbatim into valueCodeableConcept (no
// dataAbsentReason, see issue #28), and an unticked `deceased` drops the Observation, the section
// and deceasedDateTime together.
* item[0].item[3].item[1].linkId = "death"
* item[0].item[3].item[1].item[0].linkId = "deceased"
* item[0].item[3].item[1].item[0].answer.valueBoolean = true
* item[0].item[3].item[1].item[1].linkId = "deathDate"
* item[0].item[3].item[1].item[1].answer.valueDate = "2026-02-03"
* item[0].item[3].item[1].item[2].linkId = "deathCause"
* item[0].item[3].item[1].item[2].answer.valueCoding = ChEkmReportedPathogen#reported-pathogen "Reported pathogen"

// --- Exposure (Wo / Wann / Wie) ---
// exposure = outer wrapper group; exposureWhere, exposureWhen, exposureHow and
// close-contact-after-onset are its four sub-questionnaires, in the order they are assembled into the root.
* item[0].item[4].linkId = "exposure"

// Wo: a country with a precise location -> after $extract
// extension[exposureAddress].valueAddress = {country "CD" + iso21090-codedString Coding, city}.
// Both items are dropdowns with their own "unknown" option. The country is a plain `choice`
// (CH/LI are just its first two entries); the precise location is an `open-choice`, so a TYPED
// answer comes back as valueString - as here - and picking "unknown" would come back as
// valueCoding sct#261665006 and put a data-absent-reason on `_city` instead of a `city` string.
* item[0].item[4].item[0].linkId = "exposureWhere"
* item[0].item[4].item[0].item[0].linkId = "exposureWhereCountry"
* item[0].item[4].item[0].item[0].answer.valueCoding = $iso3166#CD "Congo (Kinshasa)"
* item[0].item[4].item[0].item[1].linkId = "exposureWherePreciseLocation"
* item[0].item[4].item[0].item[1].answer.valueString = "Kinshasa"

// Wann: the most probable point in time of infection is known -> effectiveDateTime after $extract.
* item[0].item[4].item[1].linkId = "exposureWhen"
* item[0].item[4].item[1].item[0].linkId = "exposureWhenDate"
* item[0].item[4].item[1].item[0].answer.valueDate = "2026-07-01"

// Wie (Übertragungsweg)
* item[0].item[4].item[2].linkId = "exposureHow"
* item[0].item[4].item[2].item[0].linkId = "exposureHowSexualContactPartner"
* item[0].item[4].item[2].item[0].answer.valueCoding = $administrative-gender#male "male"
* item[0].item[4].item[2].item[1].linkId = "exposureHowRelationshipType"
* item[0].item[4].item[2].item[1].answer.valueCoding = ChEkmRelationshipType#offered-paid-sex "Offered paid sex"
// The contact questions (issue #44): "Andere Übertragungswege" = Kontakt im Haushalt (the close
// contacts below live in the same household), and the contact with a laboratory-confirmed case
// answered "unbekannt", so the extracted Exposure shows that "unbekannt" is reported as a value.
* item[0].item[4].item[2].item[2].linkId = "exposureHowContactRoute"
* item[0].item[4].item[2].item[2].answer.valueCoding = ChEkmContactRoute#household-contact "Contact in the household"
* item[0].item[4].item[2].item[3].linkId = "exposureHowConfirmedCaseContact"
* item[0].item[4].item[2].item[3].answer.valueCoding = $sct#261665006 "Unknown (qualifier value)"
* item[0].item[4].item[2].item[4].linkId = "exposureHowUnknown"
* item[0].item[4].item[2].item[4].answer.valueBoolean = false

// Nach Manifestationsbeginn: Enger Personenkontakt "ja" + Bemerkung (issue #43). NOT extracted into a
// resource: $extract copies this group into the disease-specific QuestionnaireResponse of the document
// (ChEkmQuestionnaireResponseDiseaseSpecificMpox); scripts/extract-mpox.sh also extracts a copy of this
// response without it and checks that the document then carries no response.
* item[0].item[4].item[3].linkId = "close-contact-after-onset"
* item[0].item[4].item[3].item[0].linkId = "close-contact"
* item[0].item[4].item[3].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[4].item[3].item[1].linkId = "close-contact-note"
* item[0].item[4].item[3].item[1].answer.valueString = "Partner und zwei Mitbewohner im selben Haushalt"

// Berufliche Tätigkeit (issue #48), the last block of the Exposition: one of the five local groups
// -> component[occupationalActivity] of the extracted Exposure.
* item[0].item[4].item[4].linkId = "occupation"
* item[0].item[4].item[4].item[0].linkId = "occupationalActivity"
* item[0].item[4].item[4].item[0].answer.valueCoding = ChEkmOccupationalActivity#close-contact-services "Services involving close physical contact"

// --- Impfstatus / vaccination status (issues #29, #36) ---
// Two rows, deliberately answered differently so one round trip covers two of the three branches -
// and both resource types, because the answer decides which one is emitted (see ChEkmImmunization
// and ChEkmObservationVaccinationStatus):
//   Pockenimpfung      "Geimpft?" LEFT UNANSWERED, as it is when the physician clears the
//                      pre-selected "unknown", but the source of information answered "Anamnese"
//                      (issue #49) -> a ChEkmObservationVaccinationStatus with value =
//                      sct#261665006 "Unknown" (issue #36: FOPH records an unanswered row as
//                      "unknown"), method = immunization-origin#recall, the vaccination named by its
//                      single component (vaccine product as the code, smallpox as the value). An
//                      explicit "unknown" passes the very same gate ("neither yes nor no").
//   Affenpockenimpfung "yes", 2 doses, last dose 2026-06-15, Jynneos picked from the Swiss vaccine
//                      list, NO source of information -> a fully populated Immunization whose
//                      vaccineCode is the picked brand code, replacing the template's SNOMED CT
//                      fallback concept, and without reportOrigin (the template's placeholder is
//                      dropped). The invasive pneumococcal disease round trip covers an answered
//                      reportOrigin.
// The third branch, "no", produces the same Observation with value = sct#373067005; it is covered by
// the notes in RuleSetImmunization.fsh.
* item[0].item[5].linkId = "immunization"
* item[0].item[5].item[0].linkId = "immunizationSmallpox"
* item[0].item[5].item[0].item[0].linkId = "immunizationSourceSmallpox"
* item[0].item[5].item[0].item[0].answer.valueCoding = $immunization-origin#recall "Parent/Guardian/Patient Recall"
* item[0].item[5].item[1].linkId = "immunizationMpox"
* item[0].item[5].item[1].item[0].linkId = "immunizationStatusMpox"
* item[0].item[5].item[1].item[0].answer.valueCoding = $sct#373066001 "Yes (qualifier value)"
* item[0].item[5].item[1].item[1].linkId = "immunizationDosesMpox"
* item[0].item[5].item[1].item[1].answer.valueInteger = 2
* item[0].item[5].item[1].item[2].linkId = "immunizationLastDoseMpox"
* item[0].item[5].item[1].item[2].answer.valueDate = "2026-06-15"
* item[0].item[5].item[1].item[3].linkId = "immunizationVaccineMpox"
* item[0].item[5].item[1].item[3].answer.valueCoding = $ch-vacd-swissmedic-cs#69173 "Jynneos"

// --- Behandelnde Ärztin / behandelnder Arzt (Practitioner + Organization) ---
* item[0].item[6].linkId = "treatingPhysician"
// Practitioner
* item[0].item[6].item[0].linkId = "treatingPhysicianPractitioner"
* item[0].item[6].item[0].item[0].linkId = "physicianGivenname"
* item[0].item[6].item[0].item[0].answer.valueString = "Potagon"
* item[0].item[6].item[0].item[1].linkId = "physicianSurname"
* item[0].item[6].item[0].item[1].answer.valueString = "Brachialis"
* item[0].item[6].item[0].item[2].linkId = "physicianStreetLine"
* item[0].item[6].item[0].item[2].answer.valueString = "Sodaweg 55"
* item[0].item[6].item[0].item[3].linkId = "physicianZipCode"
* item[0].item[6].item[0].item[3].answer.valueString = "3921"
* item[0].item[6].item[0].item[4].linkId = "physicianCity"
* item[0].item[6].item[0].item[4].answer.valueString = "Flammingen"
* item[0].item[6].item[0].item[5].linkId = "physicianPhone"
* item[0].item[6].item[0].item[5].answer.valueString = "+24 74 200 88 77"
* item[0].item[6].item[0].item[6].linkId = "physicianEmail"
* item[0].item[6].item[0].item[6].answer.valueString = "p.brach@sampledoc.com"
* item[0].item[6].item[0].item[7].linkId = "physicianGln"
* item[0].item[6].item[0].item[7].answer.valueString = "7601000435666"
// hidden: the Practitioner on the launching server, filled at $populate from %user.practitioner
* item[0].item[6].item[0].item[8].linkId = "physicianReference"
* item[0].item[6].item[0].item[8].answer.valueString = "Practitioner/ChEkmPractitionerTreatingPhysicianExample"
// Organization
* item[0].item[6].item[1].linkId = "treatingPhysicianOrganization"
* item[0].item[6].item[1].item[0].linkId = "orgName"
* item[0].item[6].item[1].item[0].answer.valueString = "Regionalspital Genesis"
* item[0].item[6].item[1].item[1].linkId = "orgDepartment"
* item[0].item[6].item[1].item[1].answer.valueString = "Immunologie"
* item[0].item[6].item[1].item[2].linkId = "orgStreetLine"
* item[0].item[6].item[1].item[2].answer.valueString = "Radixstrasse 88"
* item[0].item[6].item[1].item[3].linkId = "orgZipCode"
* item[0].item[6].item[1].item[3].answer.valueString = "4088"
* item[0].item[6].item[1].item[4].linkId = "orgCity"
* item[0].item[6].item[1].item[4].answer.valueString = "Pankreas"
* item[0].item[6].item[1].item[5].linkId = "orgPhone"
* item[0].item[6].item[1].item[5].answer.valueString = "+26 34 876 54 33"
* item[0].item[6].item[1].item[6].linkId = "orgEmail"
* item[0].item[6].item[1].item[6].answer.valueString = "immuno@hospidoc.com"
* item[0].item[6].item[1].item[7].linkId = "orgBer"
* item[0].item[6].item[1].item[7].answer.valueString = "A99086600"
* item[0].item[6].item[1].item[8].linkId = "orgGln"
* item[0].item[6].item[1].item[8].answer.valueString = "7601000435777"
