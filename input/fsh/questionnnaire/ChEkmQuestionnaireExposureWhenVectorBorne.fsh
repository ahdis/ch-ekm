// Modular sub-questionnaire: "Wann" for the VECTOR-BORNE forms (issue #39) — the most probable point in
// time of infection plus two travel dates.
//
// Source of truth: logical model ChEkmExposureVectorBorneForm.when (-> ChEkmExposure)
//   1. Wann war der meistwahrscheinliche Zeitpunkt der Ansteckung?        -> effectiveDateTime
//   2. Datum der letzten Ausreise ins Ausland                             -> component[dateOfDeparture]
//   3. Datum der Einreise in die Schweiz bzw. nach Liechtenstein          -> component[dateOfEntry]
//
// All three are optional and INDEPENDENT of each other: no enableWhen, the travel dates bound the time
// abroad whether or not an infection date is given. The entry date is therefore not the
// "if unknown: date of the last entry" of ChEkmQuestionnaireExposureWhen (issue #25), and it has a
// linkId of its own: RuleSetEffectiveExposureWhen reads an answered `exposureWhenLastEntryDate` as
// "infection date unknown". Extraction: RuleSetEffectiveExposureWhenVectorBorne.
// All three take partial dates (JJJJ / JJJJ-MM). That the entry is not before the departure is checked
// by the invariant ch-ekm-exposure-travel-dates of the profile, not in the form.

Instance: ChEkmQuestionnaireExposureWhenVectorBorne
InstanceOf: Questionnaire
Usage: #definition
Title: "EKM: Exposure - When (vector-borne diseases)"
Description: "Modular sub-questionnaire for the 'Wann' (when) group of the Exposure section of the vector-borne disease reports: the most probable point in time of infection, the date of the last departure abroad and the date of entry into Switzerland or Liechtenstein. Reusable as an SDC assemble-child."
* insert RuleSetQrHeaderSubSdc(ChEkmQuestionnaireExposureWhenVectorBorne)

* item[+].linkId = "exposureWhen"
* insert RuleSetQrLevel1Text("When (point in time of infection\)", "Wann (Zeitpunkt der Ansteckung\)", "Quand (moment de l'infection\)", "Quando (momento del contagio\)")
* item[=].type = #group

// 1. Meistwahrscheinlicher Zeitpunkt der Ansteckung
* item[=].item[+].linkId = "exposureWhenDate"
* item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmExposureVectorBorneForm#ChEkmExposureVectorBorneForm.when.exposureDate"
* insert RuleSetQrLevel2Text("When was the most probable point in time of infection?", "Wann war der meistwahrscheinliche Zeitpunkt der Ansteckung?", "Quand a eu lieu le moment le plus probable de l'infection ?", "Quando è avvenuto il momento più probabile del contagio?")
* item[=].item[=].type = #date

// 2. Letzte Ausreise ins Ausland
* item[=].item[+].linkId = "exposureWhenDepartureDate"
* item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmExposureVectorBorneForm#ChEkmExposureVectorBorneForm.when.departureDate"
* insert RuleSetQrLevel2Text("Date of the last departure abroad", "Datum der letzten Ausreise ins Ausland", "Date du dernier départ à l'étranger", "Data dell'ultima partenza per l'estero")
* item[=].item[=].type = #date

// 3. Einreise in die Schweiz bzw. nach Liechtenstein
* item[=].item[+].linkId = "exposureWhenEntryDate"
* item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmExposureVectorBorneForm#ChEkmExposureVectorBorneForm.when.entryDate"
* insert RuleSetQrLevel2Text("Date of entry into Switzerland or Liechtenstein", "Datum der Einreise in die Schweiz bzw. nach Liechtenstein", "Date d'entrée en Suisse ou au Liechtenstein", "Data di entrata in Svizzera o nel Liechtenstein")
* item[=].item[=].type = #date
