Profile: ChEkmCondition
Parent: CHCoreCondition
Id: ch-ekm-condition
Title: "CH EKM Condition"
Description: "This CH EKM base profile constrains the Condition resource to represent the diagnosis and manifestations"
* code MS
* encounter only Reference(ChEkmEncounter)
* encounter MS
* onset[x] only dateTime
* onsetDateTime MS
* onsetDateTime ^short = "Manifestation beginning date, use data-absent-reason #unknown if the date is explicitly not known"
* onsetDateTime.extension contains $data-absent-reason named dataabsentreason 0..1 
* evidence MS 
* evidence ^short = "Manifestation"

// "Vorangegangene Erkrankung(en)" (issue #53): an illness the affected person had BEFORE the one
// reported, asked on the form as "Dengue-Fieber: ja, Jahr ____" and so on. One resource per illness
// ticked "ja"; an illness not ticked is not reported at all (the form has no "nein"), so there is no
// "no" / "unknown" shape here, unlike the Impfstatus rows.
//
// Not ChEkmCondition: that profile is the reported DIAGNOSIS (its onset is the manifestation begin,
// its evidence the manifestations). This is history, referenced from Composition.section[past-illness].
//   code          the illness, from ChEkmPreviousIllness (extensible: a later form may ask others)
//   onsetDateTime the year, when given (YYYY) - the form asks the year only, so no ch-ekm-dateTime here
// clinicalStatus / verificationStatus are left out: the form asks neither whether the illness is
// over (Hepatitis C may be chronic) nor how it was confirmed.
Profile: ChEkmConditionPreviousIllness
Parent: CHCoreCondition
Id: ch-ekm-condition-previous-illness
Title: "CH EKM Condition: Previous illness"
Description: "This CH EKM profile constrains the Condition resource for an illness the affected person had before the reported one ('Vorangegangene Erkrankung(en)' on the reporting form), with the year when it is known. Referenced from Composition.section[past-illness]."
* . ^short = "CH EKM Condition: previous illness"
* code 1..1
* code from ChEkmPreviousIllness (extensible)
* code ^short = "The previous illness"
* subject only Reference(ChEkmPatient)
* onset[x] only dateTime
* onsetDateTime MS
* onsetDateTime ^short = "Year of the illness (YYYY), if reported"
