// SDC template-based $extract template for the Chikungunya fever report (issue #53).
//
// Shaped like ChEkmDocumentChikungunya. Everything generic — Patient, treating Practitioner /
// Organization / PractitionerRole, the laboratory — is reused verbatim from the shared template
// (input/fsh/questionnnaire/extract/ChEkmDocumentTemplate.fsh), and so are the two new shared
// pieces: the seroconversion (extract/RuleSetSeroconversion.fsh) and the previous illnesses of the
// vector-borne forms (extract/RuleSetPreviousIllness.fsh). Read the header of the shared template
// first: it documents the idioms (context-gating, %factory, the "conditional entries LAST" rule) that
// this file relies on.
//
// Run:  ./scripts/extract-chikungunya.sh

// ---------------------------------------------------------------------------
// Condition (ChEkmConditionChikungunya) — fixed disease code; manifestation -> evidence.code;
// manifestation begin date -> onset (data-absent-reason when "unknown" is ticked)
// ---------------------------------------------------------------------------
Instance: ExtractedConditionChikungunya
InstanceOf: ChEkmConditionChikungunya
Usage: #inline
* code = $sct#111864006 "Chikungunya fever (disorder)"
* category = $condition-category#encounter-diagnosis
* subject.reference = "Patient/ExtractedPatient"
* recorder.reference = "PractitionerRole/ExtractedTreatingPractitionerRole"
// Hospitalisation: reference the Encounter, gated on there being one (see RuleSetEncounterReference)
* insert RuleSetEncounterReference(encounter, ExtractedEncounterChikungunya)
* insert RuleSetOnsetDateManifestationBeginUnlessNone
* insert RuleSetEvidenceManifestationList
// PLACEHOLDER DEFAULT — replaced at extraction by the answered manifestation Coding(s).
// `evidence.code` has a required binding to ChEkmChikungunyaManifestation, so the TEMPLATE needs a
// member of that value set to validate standalone.
* evidence[0].code[0].coding[0] = $sct#386661006 "Fever (finding)"

// ---------------------------------------------------------------------------
// Exposure — the BASE ChEkmExposure: the form asks "Wo" and "Wann" only, no "Wie".
// ---------------------------------------------------------------------------
Instance: ExtractedExposureChikungunya
InstanceOf: ChEkmExposure
Usage: #inline
* status = #final
* category = $v3-ActClass#AEXPOS "acquisition exposure"
* code = $v3-ParticipationType#EXPAGNT "Exposure Agent"
* subject.reference = "Patient/ExtractedPatient"
// Wann — effectiveDateTime plus the two travel dates as components (issue #39).
* insert RuleSetEffectiveExposureWhenVectorBorne
// Wo — several places, one exposure address each (issue #37). Only touches the `extension` array.
* insert RuleSetExposureWhereVectorBorne

// ---------------------------------------------------------------------------
// Encounter (ChEkmEncounter) — the hospitalisation. Emitted only when the Hospitalisation question
// was answered "yes" or "unknown"; the Bundle entry below carries that gate.
// ---------------------------------------------------------------------------
Instance: ExtractedEncounterChikungunya
InstanceOf: ChEkmEncounter
Usage: #inline
* insert RuleSetEncounterHospitalisation(ExtractedConditionChikungunya)

// ---------------------------------------------------------------------------
// Cause of death (ChEkmObservationCauseOfDeath) — emitted only when the person died AND a cause was
// answered. The "reported pathogen" answer writes the diagnosis code sct#111864006.
// ---------------------------------------------------------------------------
Instance: ExtractedCauseOfDeathChikungunya
InstanceOf: ChEkmObservationCauseOfDeath
Usage: #inline
* insert RuleSetObservationCauseOfDeath(111864006, Chikungunya fever (disorder\), ExtractedConditionChikungunya)

// ---------------------------------------------------------------------------
// "Impfstatus" — FIVE ROWS x FOUR MUTUALLY EXCLUSIVE INSTANCES, of which exactly one per row is
// ever emitted (RuleSetImmunization.fsh has the full reasoning; Mpox does the same for two rows).
// The row parameters are listed at the end of RuleSetImmunization.fsh. The display is passed twice,
// quoted and unquoted — only a bare-word argument can be nested inside a FHIRPath string literal.
// ---------------------------------------------------------------------------
Instance: ExtractedImmunizationChikungunyaDated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationDated(Chikungunya, 111864006, "Chikungunya fever", 1345202008, "Chikungunya virus antigen only vaccine product", Chikungunya virus antigen only vaccine product)

Instance: ExtractedImmunizationChikungunyaUndated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationUndated(Chikungunya, 111864006, "Chikungunya fever", 1345202008, "Chikungunya virus antigen only vaccine product", Chikungunya virus antigen only vaccine product)

Instance: ExtractedVaccinationStatusChikungunyaNo
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusNo(Chikungunya, 111864006, "Chikungunya fever", 1345202008, "Chikungunya virus antigen only vaccine product")

Instance: ExtractedVaccinationStatusChikungunyaUnknown
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusUnknown(Chikungunya, 111864006, "Chikungunya fever", 1345202008, "Chikungunya virus antigen only vaccine product")

Instance: ExtractedImmunizationDengueDated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationDated(Dengue, 38362002, "Dengue", 840563003, "Dengue virus antigen-containing vaccine product", Dengue virus antigen-containing vaccine product)

Instance: ExtractedImmunizationDengueUndated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationUndated(Dengue, 38362002, "Dengue", 840563003, "Dengue virus antigen-containing vaccine product", Dengue virus antigen-containing vaccine product)

Instance: ExtractedVaccinationStatusDengueNo
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusNo(Dengue, 38362002, "Dengue", 840563003, "Dengue virus antigen-containing vaccine product")

Instance: ExtractedVaccinationStatusDengueUnknown
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusUnknown(Dengue, 38362002, "Dengue", 840563003, "Dengue virus antigen-containing vaccine product")

Instance: ExtractedImmunizationTickBorneEncephalitisDated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationDated(TickBorneEncephalitis, 712986001, "Encephalitis caused by tick-borne encephalitis virus", 836403007, "Tick-borne encephalitis virus antigen-containing vaccine product", Tick-borne encephalitis virus antigen-containing vaccine product)

Instance: ExtractedImmunizationTickBorneEncephalitisUndated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationUndated(TickBorneEncephalitis, 712986001, "Encephalitis caused by tick-borne encephalitis virus", 836403007, "Tick-borne encephalitis virus antigen-containing vaccine product", Tick-borne encephalitis virus antigen-containing vaccine product)

Instance: ExtractedVaccinationStatusTickBorneEncephalitisNo
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusNo(TickBorneEncephalitis, 712986001, "Encephalitis caused by tick-borne encephalitis virus", 836403007, "Tick-borne encephalitis virus antigen-containing vaccine product")

Instance: ExtractedVaccinationStatusTickBorneEncephalitisUnknown
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusUnknown(TickBorneEncephalitis, 712986001, "Encephalitis caused by tick-borne encephalitis virus", 836403007, "Tick-borne encephalitis virus antigen-containing vaccine product")

Instance: ExtractedImmunizationYellowFeverDated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationDated(YellowFever, 16541001, "Yellow fever", 836385002, "Yellow fever virus antigen-containing vaccine product", Yellow fever virus antigen-containing vaccine product)

Instance: ExtractedImmunizationYellowFeverUndated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationUndated(YellowFever, 16541001, "Yellow fever", 836385002, "Yellow fever virus antigen-containing vaccine product", Yellow fever virus antigen-containing vaccine product)

Instance: ExtractedVaccinationStatusYellowFeverNo
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusNo(YellowFever, 16541001, "Yellow fever", 836385002, "Yellow fever virus antigen-containing vaccine product")

Instance: ExtractedVaccinationStatusYellowFeverUnknown
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusUnknown(YellowFever, 16541001, "Yellow fever", 836385002, "Yellow fever virus antigen-containing vaccine product")

Instance: ExtractedImmunizationJapaneseEncephalitisDated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationDated(JapaneseEncephalitis, 52947006, "Japanese encephalitis virus disease", 836378001, "Japanese encephalitis virus antigen-containing vaccine product", Japanese encephalitis virus antigen-containing vaccine product)

Instance: ExtractedImmunizationJapaneseEncephalitisUndated
InstanceOf: ChEkmImmunizationChikungunya
Usage: #inline
* insert RuleSetImmunizationUndated(JapaneseEncephalitis, 52947006, "Japanese encephalitis virus disease", 836378001, "Japanese encephalitis virus antigen-containing vaccine product", Japanese encephalitis virus antigen-containing vaccine product)

Instance: ExtractedVaccinationStatusJapaneseEncephalitisNo
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusNo(JapaneseEncephalitis, 52947006, "Japanese encephalitis virus disease", 836378001, "Japanese encephalitis virus antigen-containing vaccine product")

Instance: ExtractedVaccinationStatusJapaneseEncephalitisUnknown
InstanceOf: ChEkmObservationVaccinationStatusChikungunya
Usage: #inline
* insert RuleSetVaccinationStatusUnknown(JapaneseEncephalitis, 52947006, "Japanese encephalitis virus disease", 836378001, "Japanese encephalitis virus antigen-containing vaccine product")

// ---------------------------------------------------------------------------
// Composition (ChEkmCompositionChikungunya) — static structure, references the entries above,
// author = the treating physician's PractitionerRole, date taken from QR.authored.
// ---------------------------------------------------------------------------
Instance: ExtractedCompositionChikungunya
InstanceOf: ChEkmCompositionChikungunya
Usage: #inline
* status = #final
* type = $sct#722143004 "Infectious disease diagnostic study note"
* category = $sct#423876004 "Clinical report"
* subject.reference = "Patient/ExtractedPatient"
* insert RuleSetEncounterReference(encounter, ExtractedEncounterChikungunya)
* insert RuleSetExtractAuthored(date)
* author.reference = "PractitionerRole/ExtractedTreatingPractitionerRole"
* title = "Meldung zum klinischen Befund Chikungunya"
* section[0].title = "Diagnosis section"
* section[0].code = $loinc#29308-4
* section[0].entry.reference = "Condition/ExtractedConditionChikungunya"
* section[1].title = "Social history section"
* section[1].code = $loinc#29762-2
* section[1].entry.reference = "Observation/ExtractedExposureChikungunya"
// Labor — UNGATED (labName is a required form item), so it is declared before the gated sections.
// The seroconversion is a computed, LAST entry of that section.
* insert RuleSetLaboratorySection
* insert RuleSetLaboratorySectionSeroconversionEntry
// The gated sections, in this order and last: cause of death, Impfstatus (always fires), previous
// illnesses (only when at least one is ticked).
* insert RuleSetCauseOfDeathSection(ExtractedCauseOfDeathChikungunya)
* insert RuleSetImmunizationSectionVectorBorne
* insert RuleSetPreviousIllnessSectionVectorBorne

// ---------------------------------------------------------------------------
// The Bundle template itself (ChEkmDocumentChikungunya shape)
// ---------------------------------------------------------------------------
Instance: ChEkmDocumentChikungunyaTemplate
InstanceOf: ChEkmDocumentChikungunya
Usage: #example
Title: "CH EKM $extract template: Chikungunya document Bundle"
Description: "SDC template-based extraction template. Shaped like ChEkmDocumentChikungunya; the per-report fields carry sdc-questionnaire-templateExtractValue/-Context FHIRPath expressions that read a Chikungunya QuestionnaireResponse. Used by scripts/extract-chikungunya.sh; not a normal example."
// meta.profile names the disease profile, explicit because sushi-config sets `setMetaProfile: never`.
* meta.profile = Canonical(ChEkmDocumentChikungunya)
* type = #document
* identifier.system = "urn:ietf:rfc:3986"
// PLACEHOLDER DEFAULT — replaced at extraction by the allocated %documentBundleId.
* identifier.value = "urn:uuid:5b0f6a7e-2c1d-4e8a-9f3b-7d6c5e4a3b21"
* identifier.value.extension[+].url = $sdc-templateExtractValue
* identifier.value.extension[=].valueString = "'urn:uuid:' + %documentBundleId"
// PLACEHOLDER DEFAULT — replaced at extraction (bdl-10 needs a timestamp on the template).
* timestamp = "1900-01-01T00:00:00Z"
* insert RuleSetExtractAuthored(timestamp)
* entry[+].fullUrl = "http://test.fhir.ch/r4/Composition/ExtractedCompositionChikungunya"
* entry[=].resource = ExtractedCompositionChikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/Patient/ExtractedPatient"
* entry[=].resource = ExtractedPatient
// Full-name form: street, phone and e-mail of the person (see RuleSetPatientContact.fsh)
* insert RuleSetExtractedPatientContact
* entry[+].fullUrl = "http://test.fhir.ch/r4/Condition/ExtractedConditionChikungunya"
* entry[=].resource = ExtractedConditionChikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/Observation/ExtractedExposureChikungunya"
* entry[=].resource = ExtractedExposureChikungunya
* entry[+].fullUrl = "http://test.fhir.ch/r4/PractitionerRole/ExtractedTreatingPractitionerRole"
* entry[=].resource = ExtractedTreatingPractitionerRole
* entry[+].fullUrl = "http://test.fhir.ch/r4/Practitioner/ExtractedTreatingPractitioner"
* entry[=].resource = ExtractedTreatingPractitioner
* entry[+].fullUrl = "http://test.fhir.ch/r4/Organization/ExtractedTreatingOrganization"
* entry[=].resource = ExtractedTreatingOrganization

// Labor — the ServiceRequest carrying the analysing laboratory. Ungated, hence before the
// conditional entries below.
* insert RuleSetLaboratoryEntries

// --- CONDITIONAL ENTRIES, LAST ON PURPOSE -------------------------------------------------------
// A STATIC entry placed after a gated one is corrupted as soon as the gate does not fire, so all
// conditional entries sit at the end. See ChEkmDocumentMpoxTemplate.fsh for the full explanation.

// The sample (Entnahmedatum / Material) — emitted when either question was answered.
* insert RuleSetLaboratorySpecimenEntry

// Hospitalisation Encounter — "no" (or unanswered) -> no Encounter, and the two references to it
// carry the same test.
* entry[+].extension[0].url = $sdc-templateExtractContext
* entry[=].extension[0].valueString = "iif(%resource.descendants().where(linkId='hospitalisationStatus').answer.value.ofType(Coding).where(system='http://snomed.info/sct' and (code='373066001' or code='261665006')).exists(), true, {})"
* entry[=].fullUrl = "http://test.fhir.ch/r4/Encounter/ExtractedEncounterChikungunya"
* entry[=].fullUrl.extension[0].url = $sdc-templateExtractValue
* entry[=].fullUrl.extension[0].valueString = "'http://test.fhir.ch/r4/Encounter/ExtractedEncounterChikungunya'"
* entry[=].resource = ExtractedEncounterChikungunya

// Cause of death Observation — gated on "the person died AND a cause was answered".
* entry[+].extension[0].url = $sdc-templateExtractContext
* entry[=].extension[0].valueString = "iif(%resource.descendants().where(linkId='deceased').answer.value.first() = true and %resource.descendants().where(linkId='deathCause').answer.value.exists(), true, {})"
* entry[=].fullUrl = "http://test.fhir.ch/r4/Observation/ExtractedCauseOfDeathChikungunya"
* entry[=].fullUrl.extension[0].url = $sdc-templateExtractValue
* entry[=].fullUrl.extension[0].valueString = "'http://test.fhir.ch/r4/Observation/ExtractedCauseOfDeathChikungunya'"
* entry[=].resource = ExtractedCauseOfDeathChikungunya

// Impfstatus — exactly one of the four instances per row fires; an unanswered row emits "unknown".
* insert RuleSetImmunizationEntriesVectorBorne

// Dokumentierte Serokonversion — only when answered.
* insert RuleSetSeroconversionEntry

// Vorangegangene Erkrankung(en) — one Condition per illness ticked "ja".
* insert RuleSetPreviousIllnessEntriesVectorBorne
