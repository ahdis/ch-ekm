// "Vorangegangene Erkrankung(en)" (issue #53) — the extraction side of the previous-illness rows
// (RuleSetQrPreviousIllnessRow): one ChEkmConditionPreviousIllness per illness ticked "ja", with the
// year as onsetDateTime when given, all referenced from Composition.section[past-illness].
//
// SHARED: ChEkmConditionPreviousIllness is a base profile (no disease-specific variant), so the six
// instances of the vector-borne list live here and every vector-borne template inserts
// RuleSetPreviousIllnessEntriesVectorBorne + RuleSetPreviousIllnessSectionVectorBorne.
//
// Each instance sits inside a context-gated Bundle entry, so every field is a plain value directive:
//   onsetDateTime  a VALUELESS carrier, no placeholder — the year is optional even when the illness is
//                  ticked, and an empty result drops the element. `toString()` because the answer is
//                  an integer and dateTime is a string in JSON ("2019", year precision).

RuleSet: RuleSetConditionPreviousIllness(suffix, code, display)
* code = $sct#{code} {display}
* subject.reference = "Patient/ExtractedPatient"
* onsetDateTime.extension[+].url = $sdc-templateExtractValue
* onsetDateTime.extension[=].valueString = "%resource.descendants().where(linkId='previousIllnessYear{suffix}').answer.value.first().toString()"

Instance: ExtractedPreviousIllnessDengue
InstanceOf: ChEkmConditionPreviousIllness
Usage: #inline
* insert RuleSetConditionPreviousIllness(Dengue, 38362002, "Dengue")

Instance: ExtractedPreviousIllnessJapaneseEncephalitis
InstanceOf: ChEkmConditionPreviousIllness
Usage: #inline
* insert RuleSetConditionPreviousIllness(JapaneseEncephalitis, 52947006, "Japanese encephalitis virus disease")

Instance: ExtractedPreviousIllnessTickBorneEncephalitis
InstanceOf: ChEkmConditionPreviousIllness
Usage: #inline
* insert RuleSetConditionPreviousIllness(TickBorneEncephalitis, 712986001, "Encephalitis caused by tick-borne encephalitis virus")

Instance: ExtractedPreviousIllnessWestNile
InstanceOf: ChEkmConditionPreviousIllness
Usage: #inline
* insert RuleSetConditionPreviousIllness(WestNile, 417093003, "Disease caused by West Nile virus")

Instance: ExtractedPreviousIllnessHepatitisC
InstanceOf: ChEkmConditionPreviousIllness
Usage: #inline
* insert RuleSetConditionPreviousIllness(HepatitisC, 50711007, "Viral hepatitis type C")

Instance: ExtractedPreviousIllnessZika
InstanceOf: ChEkmConditionPreviousIllness
Usage: #inline
* insert RuleSetConditionPreviousIllness(Zika, 3928002, "Zika virus disease")

// One CONDITIONAL Bundle entry per row, gated on "ja" ticked. Insert with the template's other
// conditional entries. IDENTITY VALUE on fullUrl, load-bearing as always.
RuleSet: RuleSetPreviousIllnessEntry(suffix)
* entry[+].extension[0].url = $sdc-templateExtractContext
* entry[=].extension[0].valueString = "iif(%resource.descendants().where(linkId='previousIllnessStatus{suffix}').answer.value.ofType(Coding).where(code = '373066001').exists(), true, {})"
* entry[=].fullUrl = "http://test.fhir.ch/r4/Condition/ExtractedPreviousIllness{suffix}"
* entry[=].fullUrl.extension[0].url = $sdc-templateExtractValue
* entry[=].fullUrl.extension[0].valueString = "'http://test.fhir.ch/r4/Condition/ExtractedPreviousIllness{suffix}'"
* entry[=].resource = ExtractedPreviousIllness{suffix}

RuleSet: RuleSetPreviousIllnessEntriesVectorBorne
* insert RuleSetPreviousIllnessEntry(Dengue)
* insert RuleSetPreviousIllnessEntry(JapaneseEncephalitis)
* insert RuleSetPreviousIllnessEntry(TickBorneEncephalitis)
* insert RuleSetPreviousIllnessEntry(WestNile)
* insert RuleSetPreviousIllnessEntry(HepatitisC)
* insert RuleSetPreviousIllnessEntry(Zika)

// One computed section entry per row: the Reference, or nothing — carrying the entry's gate, so a
// reference never outlives its resource.
RuleSet: RuleSetPreviousIllnessSectionEntry(suffix)
* section[=].entry[+].reference = "Condition/ExtractedPreviousIllness{suffix}"
* section[=].entry[=].extension[0].url = $sdc-templateExtractValue
* section[=].entry[=].extension[0].valueString = "%resource.descendants().where(linkId='previousIllnessStatus{suffix}').answer.value.ofType(Coding).where(code = '373066001').first().select(%factory.withProperty(%factory.create(Reference), 'reference', 'Condition/ExtractedPreviousIllness{suffix}'))"

// Composition.section[past-illness] — GATED on "at least one illness ticked" (the section needs at
// least one entry), and therefore inserted after every static section; it goes last, after the
// always-present Impfstatus section.
RuleSet: RuleSetPreviousIllnessSectionVectorBorne
* section[+].extension[0].url = $sdc-templateExtractContext
* section[=].extension[0].valueString = "%resource.where(descendants().where(linkId.startsWith('previousIllnessStatus')).answer.value.ofType(Coding).where(code = '373066001').exists())"
* section[=].title = "History of past illness section"
* section[=].code = $loinc#11348-0
* insert RuleSetPreviousIllnessSectionEntry(Dengue)
* insert RuleSetPreviousIllnessSectionEntry(JapaneseEncephalitis)
* insert RuleSetPreviousIllnessSectionEntry(TickBorneEncephalitis)
* insert RuleSetPreviousIllnessSectionEntry(WestNile)
* insert RuleSetPreviousIllnessSectionEntry(HepatitisC)
* insert RuleSetPreviousIllnessSectionEntry(Zika)
