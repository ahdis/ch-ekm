// Chikungunya fever (issue #53) — the first disease of the vector-borne group. The disease-specific
// part is small: the diagnosis code, the manifestation list, and the five Impfstatus rows. The
// previous illnesses and the seroconversion use the shared ChEkmConditionPreviousIllness and
// ChEkmObservationSeroconversion unchanged (base ChEkmComposition), and the Exposure is the base
// ChEkmExposure (the form has no "Wie").
Profile: ChEkmDocumentChikungunya
Parent: ChEkmDocument
Id: ch-ekm-document-chikungunya
Title: "CH EKM-Document: Clinical findings Chikungunya"
Description: "This profile constrains the Bundle resource for the purpose of clinical findings for Chikungunya fever."
* entry[Composition].resource only ChEkmCompositionChikungunya

Profile: ChEkmCompositionChikungunya
Parent: ChEkmComposition
Id: ch-ekm-composition-chikungunya
Title: "CH EKM Composition: Clinical Findings Chikungunya"
Description: "This CH EKM base profile constrains the Composition resource for the purpose of clinical findings for Chikungunya fever."
// Full name: the form reports the person with "Vollname".
* subject only Reference(ChEkmPatient)
* section[diagnosis].entry[condition] only Reference(ChEkmConditionChikungunya)
* section[immunization].entry[immunization] only Reference(ChEkmImmunizationChikungunya)
* section[immunization].entry[vaccination-status] only Reference(ChEkmObservationVaccinationStatusChikungunya)

Profile: ChEkmConditionChikungunya
Parent: ChEkmCondition
Id: ch-ekm-condition-chikungunya
Title: "CH EKM Condition: Chikungunya"
Description: "This CH EKM base profile constrains the Condition resource for the purpose of clinical findings for Chikungunya fever."
* code = $sct#111864006 "Chikungunya fever (disorder)"
* evidence.code from ChEkmChikungunyaManifestation (required)

// Impfstatus — FIVE rows, the list every vector-borne form carries (ChEkmVectorBorneImmunizationTargetDisease):
//   Chikungunya-Impfung          targetDisease sct#111864006 Chikungunya fever
//                                fallback      sct#1345202008 Chikungunya virus antigen only vaccine product
//   Dengue-Impfung               sct#38362002  Dengue                / sct#840563003 Dengue virus antigen-containing vaccine product
//   FSME-Impfung                 sct#712986001 TBE                   / sct#836403007 Tick-borne encephalitis virus antigen-containing vaccine product
//   Gelbfieber-Impfung           sct#16541001  Yellow fever          / sct#836385002 Yellow fever virus antigen-containing vaccine product
//   Japanische Enzephalitis      sct#52947006  Japanese encephalitis / sct#836378001 Japanese encephalitis virus antigen-containing vaccine product
// One row, one resource, with the TOTAL dose count — see ChEkmImmunizationInvasivePneumococcalDisease.
Profile: ChEkmImmunizationChikungunya
Parent: ChEkmImmunization
Id: ch-ekm-immunization-chikungunya
Title: "CH EKM Immunization: Chikungunya"
Description: "This CH EKM profile constrains the Immunization resource for the 'Impfstatus' section of the Chikungunya report: one resource per vaccination type asked about (Chikungunya, dengue, tick-borne encephalitis, yellow fever, Japanese encephalitis) answered 'yes', carrying the TOTAL number of doses and the date of the last dose."
* protocolApplied.targetDisease from ChEkmVectorBorneImmunizationTargetDisease (required)

// The "no" / "unknown" counterpart: same five rows, the row's vaccine product in component.code and
// its target disease in component.value, exactly the pair the "yes" row uses.
Profile: ChEkmObservationVaccinationStatusChikungunya
Parent: ChEkmObservationVaccinationStatus
Id: ch-ekm-observation-vaccination-status-chikungunya
Title: "CH EKM Observation: Vaccination status Chikungunya"
Description: "This CH EKM profile constrains the Observation resource for the 'no' and 'unknown' answers of the 'Impfstatus' (vaccination status) section of the Chikungunya report: one resource per vaccination type asked about (Chikungunya, dengue, tick-borne encephalitis, yellow fever, Japanese encephalitis) that the person did not receive or where it is not known."
* component.code from ChEkmVectorBorneVaccineProduct (required)
* component.valueCodeableConcept from ChEkmVectorBorneImmunizationTargetDisease (required)
