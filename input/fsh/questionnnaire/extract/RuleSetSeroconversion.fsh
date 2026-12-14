// "Dokumentierte Serokonversion" (issue #53) — the extraction side of
// ChEkmQuestionnaireLaboratorySeroconversion: one ChEkmObservationSeroconversion, emitted only when
// the question was answered, referenced from Composition.section[laboratory].
//
// SHARED, like the lab Organization and ServiceRequest: nothing in it is disease-specific, so the
// instance lives here and every template whose form asks the question inserts the two rule sets.
// A template whose form does not ask it inserts neither (the gates would be empty anyway).

// The Observation. Inside a context-gated Bundle entry, so every field is a plain value directive.
// PLACEHOLDER DEFAULT on the value — the RuleSetImmunizationSourceAnswered idiom: the template needs a
// member of the required binding to validate standalone, and the directive on the CodeableConcept
// itself REPLACES it with the answered Coding. The entry's gate requires an answer, so the placeholder
// never survives a real extraction.
Instance: ExtractedSeroconversion
InstanceOf: ChEkmObservationSeroconversion
Usage: #inline
* status = #final
* code = $sct#1290194006 "Seroconversion (finding)"
* subject.reference = "Patient/ExtractedPatient"
* valueCodeableConcept = $sct#373066001 "Yes (qualifier value)"
* valueCodeableConcept.extension[+].url = $sdc-templateExtractValue
* valueCodeableConcept.extension[=].valueString = "%resource.descendants().where(linkId='seroconversion').answer.value.ofType(Coding).first().select(%factory.CodeableConcept($this))"

// The CONDITIONAL Bundle entry — insert it with the template's other conditional entries, after
// every static one. IDENTITY VALUE on fullUrl, load-bearing as for every gated entry (see
// ChEkmDocumentMpoxTemplate).
RuleSet: RuleSetSeroconversionEntry
* entry[+].extension[0].url = $sdc-templateExtractContext
* entry[=].extension[0].valueString = "iif(%resource.descendants().where(linkId='seroconversion').answer.value.exists(), true, {})"
* entry[=].fullUrl = "http://test.fhir.ch/r4/Observation/ExtractedSeroconversion"
* entry[=].fullUrl.extension[0].url = $sdc-templateExtractValue
* entry[=].fullUrl.extension[0].valueString = "'http://test.fhir.ch/r4/Observation/ExtractedSeroconversion'"
* entry[=].resource = ExtractedSeroconversion

// section[laboratory].entry[seroconversion] — appended to the CURRENT section, so insert it directly
// after RuleSetLaboratorySection. The entry is computed (a Reference or nothing) and is the LAST
// element of that section's entry array, so it may be gated although the section itself is static.
RuleSet: RuleSetLaboratorySectionSeroconversionEntry
* section[=].entry[+].reference = "Observation/ExtractedSeroconversion"
* section[=].entry[=].extension[0].url = $sdc-templateExtractValue
* section[=].entry[=].extension[0].valueString = "%resource.descendants().where(linkId='seroconversion').answer.value.ofType(Coding).first().select(%factory.withProperty(%factory.create(Reference), 'reference', 'Observation/ExtractedSeroconversion'))"
