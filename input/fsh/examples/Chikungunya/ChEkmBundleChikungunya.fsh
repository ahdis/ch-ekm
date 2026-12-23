// Example Chikungunya fever report (issue #53), written by hand — the extracted one is
// Bundle-ChEkmDocumentChikungunya-extracted.json. Same person and physician as the other examples;
// the content follows the form: three manifestations, the laboratory with a documented
// seroconversion, Dengue in 2019 as a previous illness, one row per Impfstatus line (Chikungunya
// "ja", the other four "nein" / "unbekannt"), and an exposure in Brazil.

Instance: ChEkmBundleChikungunya
InstanceOf: ChEkmDocumentChikungunya
Usage: #example
Description: "Example for a CH EKM Bundle: Chikungunya"
* identifier.system = "urn:ietf:rfc:3986"
* identifier.value = "urn:uuid:3c1e7d52-8a40-4f6b-b2d9-6e0f4a9c1d73"
* type = #document
* timestamp = "2026-12-14T10:15:00+01:00"
* entry[0].fullUrl = "http://test.fhir.ch/r4/Composition/ChEkmCompositionExample-Chikungunya"
* entry[=].resource = ChEkmCompositionExample-Chikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/Patient/ChEkmPatientExample"
* entry[=].resource = ChEkmPatientExample
* entry[+].fullUrl = "http://test.fhir.ch/r4/PractitionerRole/ChEkmPractitionerRoleTreatingPhysicianExample"
* entry[=].resource = ChEkmPractitionerRoleTreatingPhysicianExample
* entry[+].fullUrl = "http://test.fhir.ch/r4/Practitioner/ChEkmPractitionerTreatingPhysicianExample"
* entry[=].resource = ChEkmPractitionerTreatingPhysicianExample
* entry[+].fullUrl = "http://test.fhir.ch/r4/Organization/ChEkmOrganizationTreatingPhysicianExample"
* entry[=].resource = ChEkmOrganizationTreatingPhysicianExample
* entry[+].fullUrl = "http://test.fhir.ch/r4/Condition/ChEkmConditionExample-Chikungunya"
* entry[=].resource = ChEkmConditionExample-Chikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/ServiceRequest/ChEkmServiceRequestExample-Chikungunya"
* entry[=].resource = ChEkmServiceRequestExample-Chikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/Organization/ChEkmOrganizationLabExample"
* entry[=].resource = ChEkmOrganizationLabExample
* entry[+].fullUrl = "http://test.fhir.ch/r4/Observation/ChEkmObservationSeroconversionExample-Chikungunya"
* entry[=].resource = ChEkmObservationSeroconversionExample-Chikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/Condition/ChEkmConditionPreviousIllnessExample-Dengue"
* entry[=].resource = ChEkmConditionPreviousIllnessExample-Dengue
* entry[+].fullUrl = "http://test.fhir.ch/r4/Immunization/ChEkmImmunizationExample-Chikungunya"
* entry[=].resource = ChEkmImmunizationExample-Chikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/Observation/ChEkmObservationVaccinationStatusExample-Dengue"
* entry[=].resource = ChEkmObservationVaccinationStatusExample-Dengue
* entry[+].fullUrl = "http://test.fhir.ch/r4/Observation/ChEkmObservationVaccinationStatusExample-TickBorneEncephalitis"
* entry[=].resource = ChEkmObservationVaccinationStatusExample-TickBorneEncephalitis
* entry[+].fullUrl = "http://test.fhir.ch/r4/Observation/ChEkmObservationVaccinationStatusExample-YellowFever"
* entry[=].resource = ChEkmObservationVaccinationStatusExample-YellowFever
* entry[+].fullUrl = "http://test.fhir.ch/r4/Observation/ChEkmObservationVaccinationStatusExample-JapaneseEncephalitis"
* entry[=].resource = ChEkmObservationVaccinationStatusExample-JapaneseEncephalitis
* entry[+].fullUrl = "http://test.fhir.ch/r4/Observation/ChEkmExposureExample-Chikungunya"
* entry[=].resource = ChEkmExposureExample-Chikungunya

Instance: ChEkmCompositionExample-Chikungunya
InstanceOf: ChEkmCompositionChikungunya
Usage: #example
Description: "Example for a CH EKM Composition: Chikungunya"
* identifier.system = "urn:ietf:rfc:3986"
* identifier.value = "urn:uuid:8f2a6c14-5d3b-4e70-a1c8-2b9d7e6f0a45"
* status = #final
* category = $sct#423876004 "Clinical report"
* type = $sct#722143004 "Infectious disease diagnostic study note"
* subject = Reference(ChEkmPatientExample)
* date = "2026-12-14"
* author = Reference(ChEkmPractitionerRoleTreatingPhysicianExample)
* title = "Meldung zum klinischen Befund Chikungunya"
* section[diagnosis].title = "Diagnosis section"
* section[diagnosis].code = $loinc#29308-4
* section[diagnosis].entry[condition] = Reference(ChEkmConditionExample-Chikungunya)
* section[laboratory].title = "Laboratory section"
* section[laboratory].code = $loinc#30954-2
* section[laboratory].entry[lab-order] = Reference(ChEkmServiceRequestExample-Chikungunya)
* section[laboratory].entry[seroconversion] = Reference(ChEkmObservationSeroconversionExample-Chikungunya)
* section[past-illness].title = "History of past illness section"
* section[past-illness].code = $loinc#11348-0
* section[past-illness].entry[0] = Reference(ChEkmConditionPreviousIllnessExample-Dengue)
* section[immunization].title = "Immunization section"
* section[immunization].code = $loinc#11369-6
* section[immunization].entry[immunization][0] = Reference(ChEkmImmunizationExample-Chikungunya)
* section[immunization].entry[vaccination-status][0] = Reference(ChEkmObservationVaccinationStatusExample-Dengue)
* section[immunization].entry[vaccination-status][+] = Reference(ChEkmObservationVaccinationStatusExample-TickBorneEncephalitis)
* section[immunization].entry[vaccination-status][+] = Reference(ChEkmObservationVaccinationStatusExample-YellowFever)
* section[immunization].entry[vaccination-status][+] = Reference(ChEkmObservationVaccinationStatusExample-JapaneseEncephalitis)
* section[social-history].title = "Social history section"
* section[social-history].code = $loinc#29762-2
* section[social-history].entry[exposure-to-infectious-disease] = Reference(ChEkmExposureExample-Chikungunya)

Instance: ChEkmConditionExample-Chikungunya
InstanceOf: ChEkmConditionChikungunya
Usage: #example
Description: "Example for a CH EKM Condition: Chikungunya fever with fever, joint pain and conjunctivitis (other)"
* category = $condition-category#encounter-diagnosis
* code = $sct#111864006 "Chikungunya fever (disorder)"
* subject = Reference(ChEkmPatientExample)
* onsetDateTime = "2026-11-28"
* evidence[0].code = $sct#386661006 "Fever (finding)"
* evidence[+].code = $sct#35678005 "Pain of multiple joints"
* evidence[+].code = $sct#74964007 "Other (qualifier value)"
* evidence[=].code.text = "Konjunktivitis"
* recorder = Reference(ChEkmPractitionerRoleTreatingPhysicianExample)

Instance: ChEkmServiceRequestExample-Chikungunya
InstanceOf: ChEkmServiceRequest
Usage: #example
Description: "Example for a CH EKM ServiceRequest: the laboratory analysing the Chikungunya sample"
* intent = #order
* status = #completed
* subject = Reference(ChEkmPatientExample)
* performer = Reference(ChEkmOrganizationLabExample)

Instance: ChEkmObservationSeroconversionExample-Chikungunya
InstanceOf: ChEkmObservationSeroconversion
Usage: #example
Description: "Example for a CH EKM Observation: documented seroconversion 'yes'"
* status = #final
* code = $sct#1290194006 "Seroconversion (finding)"
* subject = Reference(ChEkmPatientExample)
* valueCodeableConcept = $sct#373066001 "Yes (qualifier value)"

Instance: ChEkmConditionPreviousIllnessExample-Dengue
InstanceOf: ChEkmConditionPreviousIllness
Usage: #example
Description: "Example for a CH EKM Condition: previous illness dengue in 2019"
* code = $sct#38362002 "Dengue"
* subject = Reference(ChEkmPatientExample)
* onsetDateTime = "2019"

Instance: ChEkmImmunizationExample-Chikungunya
InstanceOf: ChEkmImmunizationChikungunya
Usage: #example
Description: "Example for a CH EKM Immunization: Chikungunya vaccination, one dose, Vimkunya"
* status = #completed
* vaccineCode = $ch-vacd-swissmedic-cs#70490 "Vimkunya"
* patient = Reference(ChEkmPatientExample)
* occurrenceDateTime = "2025-11-03"
* reportOrigin = $immunization-origin#record "Written Record"
* protocolApplied.targetDisease[+] = $sct#111864006 "Chikungunya fever (disorder)"
* protocolApplied.doseNumberPositiveInt = 1

Instance: ChEkmObservationVaccinationStatusExample-Dengue
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #example
Description: "Example for a CH EKM Observation: not vaccinated against dengue (medical history)"
* status = #final
* code = $sct#408864009 "Vaccination status (observable entity)"
* subject = Reference(ChEkmPatientExample)
* method = $immunization-origin#recall "Parent/Guardian/Patient Recall"
* valueCodeableConcept = $sct#373067005 "No (qualifier value)"
* component.code = $sct#840563003 "Dengue virus antigen-containing vaccine product"
* component.valueCodeableConcept = $sct#38362002 "Dengue"

Instance: ChEkmObservationVaccinationStatusExample-TickBorneEncephalitis
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #example
Description: "Example for a CH EKM Observation: tick-borne encephalitis vaccination status unknown"
* status = #final
* code = $sct#408864009 "Vaccination status (observable entity)"
* subject = Reference(ChEkmPatientExample)
* valueCodeableConcept = $sct#261665006 "Unknown (qualifier value)"
* component.code = $sct#836403007 "Tick-borne encephalitis virus antigen-containing vaccine product"
* component.valueCodeableConcept = $sct#712986001 "Encephalitis caused by tick-borne encephalitis virus"

Instance: ChEkmObservationVaccinationStatusExample-YellowFever
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #example
Description: "Example for a CH EKM Observation: yellow fever vaccination status unknown"
* status = #final
* code = $sct#408864009 "Vaccination status (observable entity)"
* subject = Reference(ChEkmPatientExample)
* valueCodeableConcept = $sct#261665006 "Unknown (qualifier value)"
* component.code = $sct#836385002 "Yellow fever virus antigen-containing vaccine product"
* component.valueCodeableConcept = $sct#16541001 "Yellow fever"

Instance: ChEkmObservationVaccinationStatusExample-JapaneseEncephalitis
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #example
Description: "Example for a CH EKM Observation: Japanese encephalitis vaccination status unknown"
* status = #final
* code = $sct#408864009 "Vaccination status (observable entity)"
* subject = Reference(ChEkmPatientExample)
* valueCodeableConcept = $sct#261665006 "Unknown (qualifier value)"
* component.code = $sct#836378001 "Japanese encephalitis virus antigen-containing vaccine product"
* component.valueCodeableConcept = $sct#52947006 "Japanese encephalitis virus disease"

Instance: ChEkmExposureExample-Chikungunya
InstanceOf: ChEkmExposure
Usage: #example
Description: "Example for a CH EKM Exposure: Chikungunya, most probably infected in Recife, Brazil, on 20 November 2026"
// Two places, the most likely one first (issue #37); the precise location of the second is unknown.
* extension[exposureAddress][0].valueAddress.city = "Recife"
* extension[exposureAddress][0].valueAddress.country = "BR"
* extension[exposureAddress][0].valueAddress.country.extension[countryCoding].valueCoding = $iso3166#BR "Brazil"
* extension[exposureAddress][1].valueAddress.city.extension[+].url = "http://hl7.org/fhir/StructureDefinition/data-absent-reason"
* extension[exposureAddress][1].valueAddress.city.extension[=].valueCode = #asked-unknown
* extension[exposureAddress][1].valueAddress.country = "PY"
* extension[exposureAddress][1].valueAddress.country.extension[countryCoding].valueCoding = $iso3166#PY "Paraguay"
* status = #final
* category = $v3-ActClass#AEXPOS "acquisition exposure"
* code = $v3-ParticipationType#EXPAGNT "Exposure Agent"
* subject = Reference(ChEkmPatientExample)
* effectiveDateTime = "2026-11-20"
// Travel dates (issue #39)
* component[dateOfEntry].valueDateTime = "2026-11-24"
* component[dateOfDeparture].valueDateTime = "2026-11-08"
