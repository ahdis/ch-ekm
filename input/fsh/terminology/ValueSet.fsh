// The administrative sex of the affected person (`Patient.gender`): in Switzerland it is either female
// or male, so `other` and `unknown` are not offered (https://github.com/ahdis/ch-ekm/issues/32).
ValueSet: ChEkmPatientAdministrativeSex
Title: "CH EKM Patient Administrative Sex"
Description: "This CH EKM value set includes the codes for the administrative sex of the patient. In Switzerland the administrative sex is either female or male."
* ^status = #active
* ^experimental = false

* $administrative-gender#male "Male"
* $administrative-gender#female "Female"

// The gender of the infected sexual contact partner ("Wie" block). The two codes of
// ChEkmPatientAdministrativeSex, but its own value set: this is not the partner's administrative sex.
// "other" was dropped here following the patient (issue #32); "unknown" is offered, as in the NASURE
// proposal (Frau / Mann / unbekannt) - an answer, so a value (forms-summary.md §12). Whether "other"
// comes back (P&P's alternative proposal) is still open in #32.
ValueSet: ChEkmExposureSexualContactPartner
Title: "CH EKM Exposure Sexual Contact Partner"
Description: "This CH EKM value set includes the codes for the gender of the infected sexual contact partner (female, male) and 'unknown'."
* ^status = #active
* ^experimental = false

* $administrative-gender#male "Male"
* $administrative-gender#female "Female"
* $sct#261665006 "Unknown (qualifier value)"

// Single-code value set for `open-choice` form items whose only predefined answer is "unknown" -
// the user either types a free text (-> answer.valueString) or picks this code (-> answer.valueCoding),
// and the two are told apart by the answer type. Used by the Exposure "genauer Ort" item. The de/fr/it
// labels come from the SNOMED CT supplement in CodeSystemSupplements.fsh.
ValueSet: ChEkmUnknown
Title: "CH EKM Unknown"
Description: "This CH EKM value set contains only the SNOMED CT 'Unknown' concept. It is the answer value set of open-choice form items where the alternative to a free-text entry is an explicit 'unknown', and of single 'unknown' tick boxes next to a date (Manifestationsbeginn)."
* ^status = #active
* ^experimental = false

* $sct#261665006 "Unknown (qualifier value)"

ValueSet: ChEkmExposureClass
Title: "CH EKM Exposure Class"
Description: "This CH EKM value set includes the HL7 v3 ActClass codes that classify an exposure (mirrors the ActClassExposure value set used by HL7 Europe HDR and US eCR)."
* ^status = #active
* ^experimental = false
* $v3-ActClass#EXPOS "exposure"
* $v3-ActClass#AEXPOS "acquisition exposure"
* $v3-ActClass#TEXPOS "transmission exposure"

ValueSet: ChEkmExposureTransmissionRoute
Title: "CH EKM Exposure Transmission Route"
Description: "This CH EKM value set includes the codes for the likely transmission route (Übertragungsweg)."
* ^status = #active
* ^experimental = false

* $sct#417564009 "Sexual transmission (qualifier value)" // #sexual-contact "Sexual contact with infected person" "Sexualkontakt mit infizierter Person."
* $sct#74964007   "Other (qualifier value)" // #other "Other transmission route" "Anderer Übertragungsweg."
* $sct#261665006  "Unknown (qualifier value)" // #unknown "Unknown" "Unbekannt."

ValueSet: ChEkmExposureRelationshipType
Title: "CH EKM Exposure Relationship Type"
Description: "This CH EKM value set includes the codes for the type of relationship to a sexual contact partner (Art der Beziehung)."
* ^status = #active
* ^experimental = false
* include codes from system ChEkmRelationshipType

ValueSet: ChEkmExposureContactRoute
Title: "CH EKM Exposure Contact Route"
Description: "This CH EKM value set includes the codes for the other routes of transmission through contact (Andere Übertragungswege): contact as medical / nursing staff, contact in the household."
* ^status = #active
* ^experimental = false
* include codes from system ChEkmContactRoute

// "Berufliche Tätigkeit" (issue #48): the five groups of ChEkmOccupationalActivity plus "unknown",
// which is an answer here and therefore a value (forms-summary.md §12).
ValueSet: ChEkmExposureOccupationalActivity
Title: "CH EKM Exposure Occupational Activity"
Description: "This CH EKM value set includes the codes for the occupational activity of the person (Berufliche Tätigkeit): groups of occupations by how close the contact with other people is, and 'unknown'."
* ^status = #active
* ^experimental = false
* include codes from system ChEkmOccupationalActivity
* $sct#261665006 "Unknown (qualifier value)"

ValueSet: ChEkmServiceRequestReason
Title: "CH EKM ServiceRequest Reason"
Description: "This CH EKM value set includes the codes for service request reason."
* ^status = #active
* ^experimental = false

* $sct#171112000 "Screening due (finding)"
* $sct#415684004 "Suspected (qualifier value)"
* $sct#444071008 "Exposure to organism (event)"
* $sct#74964007  "Other (qualifier value)"

// NB: there is deliberately no `ChEkmSpecimenType` any more. It wrapped
// ch-elm-results-complete-spec in a local value set that added no concepts of its own, and the
// nested include made tx.fhir.ch refuse `useSupplement` on it (HTTP 422). ChEkmSpecimen and the
// "Material" form item now bind to the CH ELM canonical directly - see Specimen.fsh.

ValueSet: ChEkmOtherNoneUnknown
Title: "CH EKM OtherNoneUnknown"
Description: "This CH EKM value set includes the codes for specimen types."
* ^status = #active
* ^experimental = false

* $sct#74964007   "Other (qualifier value)"
* $sct#373572006  "Clinical finding absent (situation)"
* $sct#261665006  "Unknown (qualifier value)"

// "Manifestationen vorhanden?" (issue #38): asked before the list of manifestations, on every form
// that has such a list (RuleSetQrManifestationPresent). "Yes" opens the list and is not reported
// itself; "none" and "unknown" are written to Condition.evidence.code, so the disease's manifestation
// value set must contain them. The designations are the labels of the form ("Keine", not the Swiss
// Edition's "Ohne vorliegenden klinischen Befund"). The language supplement has the same labels, for a
// server that expands with it; scripts/build-lang-questionnaire.py takes the ones given here.
ValueSet: ChEkmManifestationPresence
Title: "CH EKM Manifestation Presence"
Description: "This CH EKM value set contains the answers to the question whether manifestations are present: yes / none / unknown. It is asked on the reporting forms that offer a list of manifestations."
* ^status = #active
* ^experimental = false

* $sct#373066001 "Yes (qualifier value)"
* $sct#373572006 "Clinical finding absent (situation)"
* $sct#373572006 ^designation[0].language = #en
* $sct#373572006 ^designation[=].value = "None"
* $sct#373572006 ^designation[+].language = #de-CH
* $sct#373572006 ^designation[=].value = "Keine"
* $sct#373572006 ^designation[+].language = #fr-CH
* $sct#373572006 ^designation[=].value = "Aucune"
* $sct#373572006 ^designation[+].language = #it-CH
* $sct#373572006 ^designation[=].value = "Nessuna"
* $sct#261665006 "Unknown (qualifier value)"

// The answers to "trans Person" (https://github.com/ahdis/ch-ekm/issues/32). International Edition
// concepts, NOT the US Edition 911621000124109 / 911581000124109 the issue first named: those are not
// in the Swiss Edition, while these two are (same definition, and also children of 1384187000
// "Identifies as transgender"). This is the binding of Patient.extension[genderIdentity], so the
// form's third answer "Nein" is deliberately NOT in it (#35): "No" is not a gender identity. The
// form item uses ChEkmTransPerson below, which adds it.
ValueSet: ChEkmGenderIdentity
Title: "CH EKM Gender Identity"
Description: "This CH EKM value set includes the codes for the gender identity of a trans person (trans man, trans woman)."
* ^status = #active
* ^experimental = false

* $sct#1332083003  "Identifies as transgender male (finding)"
* $sct#1332082008  "Identifies as transgender female (finding)"

// The three answers of the form question "trans Person" (https://github.com/ahdis/ch-ekm/issues/35):
// "Nein" first, as on the form, then the two gender identities of ChEkmGenderIdentity. Bound to the
// form item only - the answers split on extraction: trans man / trans woman go to
// Patient.extension[genderIdentity], "Nein" becomes a ChEkmObservationTransgenderStatus.
ValueSet: ChEkmTransPerson
Title: "CH EKM Trans Person"
Description: "This CH EKM value set includes the answers to the reporting form question 'trans person': no, trans man, trans woman. 'No' is reported as a ChEkmObservationTransgenderStatus, the other two as the gender identity of the patient."
* ^status = #active
* ^experimental = false

* $sct#373067005   "No (qualifier value)"
* $sct#1332083003  "Identifies as transgender male (finding)"
* $sct#1332082008  "Identifies as transgender female (finding)"

ValueSet: ChEkmPneumococcalDiseaseManifestation
Title: "CH EKM Pneumococcal Disease Manifestation"
Description: "This CH EKM value set includes the codes for the manifestation of pneumococcal disease."
* ^status = #active
* ^experimental = false

* $sct#448421008 "Sepsis caused by Streptococcus pneumoniae"
* $sct#51169003   "Pneumococcal meningitis"
* $sct#36309003   "Pneumococcal arthritis"
* $sct#233607000  "Pneumococcal pneumonia"

ValueSet: ChEkmHepatitisCManifestation
Title: "CH EKM Hepatitis C Manifestation"
Description: "This CH EKM value set includes the codes for the manifestation of Hepatitis C."
* ^status = #active
* ^experimental = false

// The binding of Condition.evidence.code. The form list is ChEkmHepatitisCManifestationFormChoice;
// "none" and "unknown" come from the question in front of the list (ChEkmManifestationPresence,
// issue #38). Listed one by one, not through ChEkmOtherNoneUnknown: matchbox's internal terminology
// server rejects codes from a nested include (https://github.com/ahdis/matchbox/issues/649). No
// "Andere": the form does not offer it.
* $sct#18165001   "Jaundice"
* $sct#707724006  "Liver enzymes level above reference range"
* $sct#409673008  "Alanine aminotransferase above reference range"
* $sct#166669000  "Aspartate aminotransferase serum level above reference range"
* $sct#373572006  "Clinical finding absent (situation)"                        // "Manifestationen vorhanden?": keine
* $sct#261665006  "Unknown (qualifier value)"                                  // "Manifestationen vorhanden?": unbekannt

ValueSet: ChEkmHepatitisCManifestationFormChoice
Title: "CH EKM Hepatitis C Manifestation (Form)"
Description: "The list of manifestations offered on the Hepatitis C reporting form, asked when manifestations are present. A subset of ChEkmHepatitisCManifestation, without 'none' and 'unknown', which are answers of the preceding question (ChEkmManifestationPresence)."
* ^status = #active
* ^experimental = false

* $sct#18165001   "Jaundice"
* $sct#707724006  "Liver enzymes level above reference range"
* $sct#409673008  "Alanine aminotransferase above reference range"
* $sct#166669000  "Aspartate aminotransferase serum level above reference range"

ValueSet: ChEkmHepatitisCCourseOfDisease
Title: "CH EKM HepatitisC CourseOfDisease"
Description: "This CH EKM value set includes the codes for the course of the disease of HepatitisC."
* ^status = #active
* ^experimental = false

* $sct#235866006 "Acute hepatitis C (disorder)" 
* $sct#76783007 "Chronic hepatitis (disorder)"
* $sct#831000119103 "Cirrhosis of liver due to chronic hepatitis C (disorder)"
* $sct#109841003 "Liver cell carcinoma (disorder)"
* $sct#363800008 "General wellbeing"

ValueSet: ChEkmInvasivePneumococcalDiseaseManifestation
Title: "CH EKM InvasivePneumococcalDisease Manifestation"
Description: "This CH EKM value set includes the codes for the manifestation of InvasivePneumococcalDisease."
* ^status = #active
* ^experimental = false

* include codes from valueset ChEkmOtherNoneUnknown
* $sct#233604007 "Pneumonia (disorder)"
* $sct#91302008 "Sepsis (disorder)"
* $sct#7180009 "Meningitis (disorder)"

// The form list: "Andere" stays, "none" and "unknown" are answers of the question in front of it (#38).
ValueSet: ChEkmInvasivePneumococcalDiseaseManifestationFormChoice
Title: "CH EKM InvasivePneumococcalDisease Manifestation (Form)"
Description: "The list of manifestations offered on the invasive pneumococcal disease reporting form, asked when manifestations are present. A subset of ChEkmInvasivePneumococcalDiseaseManifestation, without 'none' and 'unknown', which are answers of the preceding question (ChEkmManifestationPresence)."
* ^status = #active
* ^experimental = false

* $sct#74964007 "Other (qualifier value)"
* $sct#233604007 "Pneumonia (disorder)"
* $sct#91302008 "Sepsis (disorder)"
* $sct#7180009 "Meningitis (disorder)"

ValueSet: ChEkmHIVManifestation
Title: "CH EKM HIV Manifestation"
Description: "This CH EKM value set includes the codes for the manifestation of HIV."
* ^status = #active
* ^experimental = false

* $sct#111880001  "Acute human immunodeficiency virus infection"
* $sct#1003683009 "Human immunodeficiency virus Centers for Disease Control and Prevention stage 2"
* $sct#1003684003 "Human immunodeficiency virus Centers for Disease Control and Prevention stage 3"

ValueSet: ChEkmGonorrhoeaManifestation
Title: "CH EKM Gonorrhoea Manifestation"
Description: "This CH EKM value set includes the codes for the manifestation of gonorrhoea."
* ^status = #active
* ^experimental = false

* include codes from system $sct where concept is-a #15628003
* $sct#264931009 "Symptomatic (qualifier value)" // TODO To be discussed see below
* $sct#84387000 "Asymptomatic (finding)"

ValueSet: ChEkmGonorrhoeaManifestationFormChoice
Title: "CH EKM Gonorrhoea Manifestation (Form)"
Description: "Simplified two-option manifestation value set for the Gonorrhoea reporting form: symptomatic / asymptomatic. These codes are a subset of ChEkmGonorrhoeaManifestation, so a form answer is written directly to Condition.evidence.code (no ConceptMap required)."
* ^status = #active
* ^experimental = false
* $sct#264931009 "Symptomatic (qualifier value)"
* $sct#84387000  "Asymptomatic (finding)"

// --- broad clinical manifestation value set (continued) ---
// * $sct#74372003   "Gonorrhea of pharynx"
// * include codes from system $sct where concept is-a #236772009
// * include codes from system $sct where concept is-a #17305005
// * include codes from system $sct where concept is-a #186931002
// * $sct#42746002   "Infection of rectum caused by Neisseria gonorrhoeae"
// * $sct#762257007  "Disseminated infection caused by Neisseria gonorrhoeae"

// Form-facing country value set (Gonorrhoea/CH EKM reporting questionnaires).
// Restricts ch-term bfs-country-codes to the ISO 3166 three-letter (alpha-3) codes via a
// server-side regex filter, removing the alpha-2/alpha-3 duplicate display entries (e.g. CH + CHE
// both render as "Schweiz"). Used only for the nationality/country FORM items; the data profiles
// (e.g. ChEkmPatientInitials address.country countrycode) keep bfs-country-codes unchanged.
// This approach does not work, because the terminology server cannot then filter on the valuesets by text, which is required by the form viewer:
// https://thct8dxx-3000.euw.devtunnels.ms/r4/ValueSet/$expand?url=http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmCountryCodes&filter=Schwei&count=10
// 
// {
//     "resourceType": "OperationOutcome",
//     "issue": [
//         {
//             "severity": "error",
//             "code": "exception",
//             "details": {
//                 "text": "Text Search is not supported"
//             },
//             "diagnostics": "Text Search is not supported"
//         }
//     ]
// }
// ValueSet: ChEkmCountryCodes
// Title: "CH EKM Country Codes (form)"
// Description: "Country value set for CH EKM reporting form items. The ch-term bfs-country-codes value set, restricted to the ISO 3166 alpha-3 (three-letter) codes so each country appears once in the form dropdown."
// * ^status = #active
// * ^experimental = false
// * include codes from system $iso3166 and valueset $bfs-country-codes where code regex "^[A-Za-z]{3}$"

// Yes / No / Unknown, the answer set of the Hospitalisation form item. Only "yes" reaches the wire as data:
// it is what makes an Encounter be created at all (see RuleSetEncounterHospitalisation). "No"
// produces no Encounter, "unknown" an Encounter whose `hospitalization` element carries nothing
// but a data-absent-reason.
ValueSet: ChEkmYesNoUnknown
Title: "CH EKM Yes No Unknown"
Description: "This CH EKM value set contains the SNOMED CT qualifiers Yes / No / Unknown. It is the answer value set of the yes/no/unknown form items."
* ^status = #active
* ^experimental = false

* $sct#373066001 "Yes (qualifier value)"
* $sct#373067005 "No (qualifier value)"
* $sct#261665006 "Unknown (qualifier value)"

// Hospitalisation reasons  the reported pathogen / another reason / unknown.
// `reported-pathogen` is the local discriminator code (see the ChEkmReportedPathogen code
// system for why it cannot be a clinical concept); the other two are the SNOMED CT qualifiers that
// end up verbatim in Encounter.reasonCode.
ValueSet: ChEkmHospitalisationReasonChoice
Title: "CH EKM Hospitalisation Reason (form choice)"
Description: "This CH EKM value set contains the answers of the 'Hospitalisation reasons' form item: the reported pathogen (a local code, extracted as Encounter.reasonReference to the diagnosis Condition), another reason, or unknown (both extracted as Encounter.reasonCode)."
* ^status = #active
* ^experimental = false

* ChEkmReportedPathogen#reported-pathogen "Reported pathogen"
* $sct#74964007  "Other (qualifier value)"
* $sct#261665006 "Unknown (qualifier value)"

// Cause of death  the reported pathogen / another cause / unknown. The same three answers as the
// hospitalisation reason above, but a DIFFERENT question, and extracted into a different resource:
// the reported pathogen becomes the disease code in Observation.valueCodeableConcept (plus
// Observation.focus -> the diagnosis Condition), while BOTH SNOMED CT qualifiers - "other" and
// "unknown" - become that qualifier verbatim in Observation.valueCodeableConcept. "Unknown" is an
// answer, not a missing one: it is NOT mapped to Observation.dataAbsentReason (issue #28), exactly
// as sct#261665006 reaches Encounter.reasonCode verbatim for an unknown hospitalisation reason.
// Kept as its own value set so the two questions can diverge (e.g. sct#87309006 "Death of unknown
// cause") without disturbing the other.
ValueSet: ChEkmCauseOfDeathChoice
Title: "CH EKM Cause of Death (form choice)"
Description: "This CH EKM value set contains the answers of the cause of death form item: the reported pathogen (a local code, extracted as the disease code in Observation.value plus a focus reference to the diagnosis Condition), another cause, or unknown. All three are extracted into Observation.valueCodeableConcept; 'unknown' is the SNOMED CT qualifier sct#261665006, not a data absent reason."
* ^status = #active
* ^experimental = false

* ChEkmReportedPathogen#reported-pathogen "Reported pathogen"
* $sct#74964007  "Other (qualifier value)"
* $sct#261665006 "Unknown (qualifier value)"

// The vaccination types the Mpox form asks about, expressed as the diseases they protect against
// (Immunization.protocolApplied.targetDisease). Two rows on the form:
//   Pockenimpfung       - the historical smallpox vaccination programmes (first/second generation
//                         vaccinia), discontinued in Switzerland in the 1970s
//   Affenpockenimpfung  - the modern MVA-BN vaccine (Jynneos / Imvanex)
// Both concepts are in the CH VACD target disease value set, so a consumer that already handles
// vaccination records needs no CH EKM specific terminology to read them.
ValueSet: ChEkmMpoxImmunizationTargetDisease
Title: "CH EKM Mpox Immunization Target Disease"
Description: "This CH EKM value set contains the vaccination types asked about on the Mpox reporting form, identified by the disease they target: smallpox (the earlier smallpox vaccination programmes) and mpox."
* ^status = #active
* ^experimental = false

* $sct#67924001 "Smallpox (disorder)"
* $sct#359814004 "Mpox"

// The two answers that do NOT produce an Immunization (issue #29). "Yes" is a vaccination and is
// recorded as one; "no" and "unknown" are answers to a question and are recorded as
// ChEkmObservationVaccinationStatus.value[x]. Deliberately NOT ChEkmYesNoUnknown: "yes" must never
// appear as an Observation value, or the same fact would have two homes.
ValueSet: ChEkmVaccinationStatusNoUnknown
Title: "CH EKM Vaccination Status No Unknown"
Description: "This CH EKM value set contains the two answers to the 'Geimpft?' (vaccinated?) question that do not describe a vaccination: no and unknown. It is the value set of ChEkmObservationVaccinationStatus.value[x]; the third answer, yes, produces a ChEkmImmunization instead."
* ^status = #active
* ^experimental = false

* $sct#373067005 "No (qualifier value)"
* $sct#261665006 "Unknown (qualifier value)"

// The vaccine products of the two Mpox form rows, used as ChEkmObservationVaccinationStatusMpox
// .component.code to say WHICH vaccination the answer is about. Same two concepts
// ChEkmImmunizationMpox fixes as the `vaccineCode` fallback, so the "yes" row and the
// "no"/"unknown" row of one form line name the same product.
ValueSet: ChEkmMpoxVaccineProduct
Title: "CH EKM Mpox Vaccine Product"
Description: "This CH EKM value set contains the SNOMED CT vaccine products of the two vaccination rows on the Mpox reporting form: the Variola virus antigen vaccines of the historical smallpox programmes, and modified Vaccinia virus Ankara (MVA-BN, i.e. Jynneos / Imvanex)."
* ^status = #active
* ^experimental = false

* $sct#1290624003 "Variola virus antigen-containing vaccine product"
* $sct#1293025000 "Modified Vaccinia virus Ankara antigen only vaccine product"

// The vaccination type the invasive pneumococcal disease form asks about
// (Immunization.protocolApplied.targetDisease). ONE row on the form - "Pneumokokkenimpfung" - so
// one concept, the disease the vaccine protects against. This is the broader
// sct#16814004 "Pneumococcal infectious disease" and NOT the reported diagnosis code
// sct#406617004 "Invasive Streptococcus pneumoniae disease": a pneumococcal vaccine protects
// against pneumococcal disease as such, not only against its invasive forms, and it is the CSV's
// own proposal for the pathogen.
ValueSet: ChEkmInvasivePneumococcalDiseaseImmunizationTargetDisease
Title: "CH EKM Invasive Pneumococcal Disease Immunization Target Disease"
Description: "This CH EKM value set contains the vaccination type asked about on the invasive pneumococcal disease reporting form, identified by the disease it targets: pneumococcal infectious disease."
* ^status = #active
* ^experimental = false

* $sct#16814004 "Pneumococcal infectious disease"

// The vaccine product of the single pneumococcal form row, used as
// ChEkmObservationVaccinationStatusInvasivePneumococcalDisease.component.code to say WHICH
// vaccination the answer is about, and as the ChEkmImmunizationInvasivePneumococcalDisease
// `vaccineCode` fallback when the physician did not name a brand. The ANTIGEN-CONTAINING concept
// (the same shape Mpox uses for the smallpox row) rather than one of the serotype-specific
// products, because ONE form row covers both families of pneumococcal vaccine in use in
// Switzerland - the conjugate vaccines (Prevenar 13/20) and the polysaccharide one (Pneumovax 23) -
// and the question does not ask which of them was given. The brand, when picked or typed, lands in
// Immunization.vaccineCode anyway.
ValueSet: ChEkmInvasivePneumococcalDiseaseVaccineProduct
Title: "CH EKM Invasive Pneumococcal Disease Vaccine Product"
Description: "This CH EKM value set contains the SNOMED CT vaccine product of the single vaccination row on the invasive pneumococcal disease reporting form: a vaccine product containing Streptococcus pneumoniae antigen (both the conjugate and the polysaccharide vaccines)."
* ^status = #active
* ^experimental = false

* $sct#836398006 "Streptococcus pneumoniae antigen-containing vaccine product"

// "Informationsquelle" / "gemäss: Impfausweis / Anamnese" (issue #49) - where the answer to one row
// of the "Impfstatus" section comes from. The HL7 immunization-origin codes, the code system R4
// binds `Immunization.reportOrigin` to (as an example), so a consumer that already reads
// vaccination records needs no CH EKM specific terminology:
//   Impfausweis / vaccination record -> #record "Written Record"
//   Anamnese / medical history       -> #recall "Parent/Guardian/Patient Recall"
// Bound to Immunization.reportOrigin ("yes") AND to Observation.method ("no" / "unknown"), so all
// three answers carry their source with the same two codes. German, French and Italian displays come
// from ChEkmImmunizationOriginLanguageSupplement.
ValueSet: ChEkmImmunizationInformationSource
Title: "CH EKM Immunization Information Source"
Description: "This CH EKM value set contains the answers to the 'Source of information' question of a row of the 'Impfstatus' (vaccination status) form section: the vaccination record or the medical history. It is the value set of ChEkmImmunization.reportOrigin and ChEkmObservationVaccinationStatus.method."
* ^status = #active
* ^experimental = false

* $immunization-origin#record "Written Record"
* $immunization-origin#recall "Parent/Guardian/Patient Recall"

// Chikungunya manifestations (issue #53), in the order of the reporting form. "Andere" comes with
// the free text "Andere Manifestationen" (RuleSetQrManifestationOther, issue #40). "Keine" and
// "Unbekannt" are in this set, the binding of Condition.evidence.code, but not in the form's list
// (ChEkmChikungunyaManifestationFormChoice): they are answers of the question in front of it (#38).
// Two codes to confirm (#53): 35678005 is the polyarthralgia "Pain of multiple joints" while the
// form label says "Polyarthritis", and 131148009 "Bleeding" is broad for "hämorrhagische Zeichen".
ValueSet: ChEkmChikungunyaManifestation
Title: "CH EKM Chikungunya Manifestation"
Description: "This CH EKM value set includes the codes for the manifestation of Chikungunya fever: fever, joint pain, muscle pain, rash, haemorrhagic signs, headache, 'other' (the manifestation is then described as free text in Condition.evidence.code.text), and 'none' and 'unknown', the answers when no list of manifestations is given."
* ^status = #active
* ^experimental = false

* $sct#386661006 "Fever (finding)"                                            // Fieber
* $sct#35678005  "Pain of multiple joints"                                    // Gelenkschmerzen (Polyarthritis)
* $sct#68962001  "Myalgia (finding)"                                          // Muskelschmerzen
* $sct#271807003 "Eruption"                                                   // Hautausschlag
* $sct#131148009 "Bleeding"                                                   // hämorrhagische Zeichen
* $sct#25064002  "Headache (finding)"                                         // Kopfschmerzen
* $sct#74964007  "Other (qualifier value)"                                    // Andere -> free text "Andere Manifestationen"
* $sct#373572006  "Clinical finding absent (situation)"                        // "Manifestationen vorhanden?": keine
* $sct#261665006  "Unknown (qualifier value)"                                  // "Manifestationen vorhanden?": unbekannt

ValueSet: ChEkmChikungunyaManifestationFormChoice
Title: "CH EKM Chikungunya Manifestation (Form)"
Description: "The list of manifestations offered on the Chikungunya reporting form, asked when manifestations are present. A subset of ChEkmChikungunyaManifestation, without 'none' and 'unknown', which are answers of the preceding question (ChEkmManifestationPresence)."
* ^status = #active
* ^experimental = false

* $sct#386661006 "Fever (finding)"
* $sct#35678005  "Pain of multiple joints"
* $sct#68962001  "Myalgia (finding)"
* $sct#271807003 "Eruption"
* $sct#131148009 "Bleeding"
* $sct#25064002  "Headache (finding)"
* $sct#74964007  "Other (qualifier value)"

// Yes / No — the answers of a closed question that has no "unknown" on the form, such as
// "Dokumentierte Serokonversion" (issue #53). The answer value set of the FORM item only: the
// target element (ChEkmObservationSeroconversion.value) takes ChEkmYesNoUnknown, so a form that
// does offer "unknown" (Hepatitis C) fits the same profile.
ValueSet: ChEkmYesNo
Title: "CH EKM Yes No"
Description: "This CH EKM value set contains the SNOMED CT qualifiers Yes / No. It is the answer value set of the yes/no form items that do not offer 'unknown'."
* ^status = #active
* ^experimental = false

* $sct#373066001 "Yes (qualifier value)"
* $sct#373067005 "No (qualifier value)"

// "Ja" ALONE — the answer of single tick boxes labelled "ja", where the form offers no "nein"
// (the previous illnesses, issue #53). A `choice` item with ONE option and the check-box control
// shows its label next to the box (Smart Forms hides a boolean check-box's own label), the same idiom
// as ChEkmUnknown for the "Unbekannt" box under Manifestationsbeginn. de/fr/it from the SNOMED CT
// supplement.
ValueSet: ChEkmYes
Title: "CH EKM Yes"
Description: "This CH EKM value set contains only the SNOMED CT 'Yes' concept. It is the answer value set of single 'yes' tick boxes on the reporting forms, where 'no' is not offered (previous illnesses)."
* ^status = #active
* ^experimental = false

* $sct#373066001 "Yes (qualifier value)"

// The vaccination types the VECTOR-BORNE reporting forms ask about (Immunization.protocolApplied
// .targetDisease), issue #53. The pages of the vector-borne group (Chikungunya, Dengue, FSME,
// Gelbfieber, Malaria, West-Nil, Zika, ...) all carry the same five Impfstatus rows, so the list is
// shared by the group rather than owned by one disease; Chikungunya is the first to use it. All five
// concepts are in the CH VACD target disease value set.
ValueSet: ChEkmVectorBorneImmunizationTargetDisease
Title: "CH EKM Vector-borne Immunization Target Disease"
Description: "This CH EKM value set contains the vaccination types asked about on the reporting forms of the vector-borne diseases, identified by the disease they target: Chikungunya fever, dengue, tick-borne encephalitis, yellow fever and Japanese encephalitis."
* ^status = #active
* ^experimental = false

* $sct#111864006 "Chikungunya fever (disorder)"
* $sct#38362002  "Dengue (disorder)"
* $sct#712986001 "Encephalitis caused by tick-borne encephalitis virus (disorder)"
* $sct#16541001  "Yellow fever (disorder)"
* $sct#52947006  "Japanese encephalitis virus disease (disorder)"

// The SNOMED CT vaccine products of the five vector-borne rows, in the same order as the target
// diseases above: ChEkmObservationVaccinationStatus.component.code of a "no" / "unknown" row, and
// the ChEkmImmunization `vaccineCode` fallback of a "yes" row without a brand. The ANTIGEN-CONTAINING
// concepts (the Mpox / pneumococcal shape), not the single-antigen or paediatric products: the
// question does not ask which product was given, the brand does.
ValueSet: ChEkmVectorBorneVaccineProduct
Title: "CH EKM Vector-borne Vaccine Product"
Description: "This CH EKM value set contains the SNOMED CT vaccine products of the five vaccination rows on the reporting forms of the vector-borne diseases: Chikungunya, dengue, tick-borne encephalitis, yellow fever and Japanese encephalitis vaccine."
* ^status = #active
* ^experimental = false

* $sct#1345202008 "Chikungunya virus antigen only vaccine product"
* $sct#840563003  "Dengue virus antigen-containing vaccine product"
* $sct#836403007  "Tick-borne encephalitis virus antigen-containing vaccine product"
* $sct#836385002  "Yellow fever virus antigen-containing vaccine product"
* $sct#836378001  "Japanese encephalitis virus antigen-containing vaccine product"

// "Vorangegangene Erkrankung(en)" (issue #53) — the previous illnesses a reporting form asks about,
// each as "ja, Jahr". Today the six of the vector-borne forms; they are there because of serological
// cross-reactivity (flaviviruses, and Hepatitis C as a known source of false positives). The
// binding of ChEkmConditionPreviousIllness.code is EXTENSIBLE, so a later form with another list
// adds its codes here. Dengue, Japanese encephalitis and tick-borne encephalitis are in the CH VACD
// "illnesses undergone" value set as well; West Nile, Hepatitis C and Zika are not.
ValueSet: ChEkmPreviousIllness
Title: "CH EKM Previous Illness"
Description: "This CH EKM value set contains the previous illnesses asked about on the reporting forms ('Vorangegangene Erkrankung(en)'): dengue, Japanese encephalitis, tick-borne encephalitis, West Nile virus disease, hepatitis C and Zika virus disease."
* ^status = #active
* ^experimental = false

* $sct#38362002  "Dengue (disorder)"
* $sct#52947006  "Japanese encephalitis virus disease (disorder)"
* $sct#712986001 "Encephalitis caused by tick-borne encephalitis virus (disorder)"
* $sct#417093003 "Disease caused by West Nile virus (disorder)"
* $sct#50711007  "Viral hepatitis type C (disorder)"
* $sct#3928002   "Zika virus disease (disorder)"
