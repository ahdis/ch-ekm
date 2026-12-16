// Modular sub-questionnaire: "Entnahmedatum" ALONE — the sample's collection date without the
// Material. An OPT-IN companion of the Labor section, the alternative to
// ChEkmQuestionnaireLaboratorySpecimen (Entnahmedatum + Material) for the forms that ask the date but
// not the material (Chikungunya, issue #53), via RuleSetQrLaboratorySpecimenCollectionDate.
//
// Source of truth: logical model ChEkmLabSpecimenForm (-> ChEkmSpecimen, reached from
// ChEkmServiceRequest.specimen); the disease model sets `material 0..0`
// (ChEkmChikungunyaLabSpecimenForm).
//
// A second module rather than a branch in the first: $assemble cannot include part of a child, so a
// form that asks less says so by inserting a smaller module.
//
// ONE item, no wrapping group (like ChEkmQuestionnaireLaboratorySeroconversion): $assemble replaces
// the placeholder with it, so "Entnahmedatum" sits directly in the "Labor" tab after the laboratory
// fields — a "Probe" heading over a single date would only repeat it.
//
// SAME linkId as in ChEkmQuestionnaireLaboratorySpecimen (`specimenCollectionDate`): the extraction
// selects the item by linkId only, so the shared Specimen rules (RuleSetLaboratory.fsh) apply
// unchanged — an answered date gives the Dated Specimen, without `type`; no date, no Specimen.
//
// NO PRE-POPULATION: no launch context carries the sample (see ChEkmQuestionnaireLaboratory).

Instance: ChEkmQuestionnaireLaboratorySpecimenCollectionDate
InstanceOf: Questionnaire
Usage: #definition
Title: "EKM: Laboratory - Sample collection date"
Description: "Modular sub-questionnaire for the collection date of the sample analysed by the laboratory (Entnahmedatum), for the forms that do not ask the material. Reusable as an SDC assemble-child; extracted into ChEkmSpecimen via ChEkmServiceRequest.specimen."
* insert RuleSetQrHeaderSubSdc(ChEkmQuestionnaireLaboratorySpecimenCollectionDate)

// Entnahmedatum -> Specimen.collection.collectedDateTime. A `date`, like every other date on these
// forms: partial dates are allowed and a date is a valid dateTime lexical form.
* item[+].linkId = "specimenCollectionDate"
* item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmLabSpecimenForm#ChEkmLabSpecimenForm.collectionDate"
* insert RuleSetQrLevel1Text("Sample collection date", "Entnahmedatum", "Date du prélèvement", "Data del prelievo")
* item[=].type = #date
