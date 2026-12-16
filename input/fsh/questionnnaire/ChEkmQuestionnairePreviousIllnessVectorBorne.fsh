// Modular sub-questionnaire: "Vorangegangene Erkrankung(en)" for the VECTOR-BORNE forms (issue #53).
//
// Source of truth: logical model ChEkmPreviousIllnessForm (-> ChEkmConditionPreviousIllness), one
// instance of that model per row.
//
// Shared, not disease-specific: every vector-borne page (Chikungunya, Dengue, FSME, Gelbfieber,
// Malaria, West-Nil, Zika, ...) asks the same six previous illnesses, so the module lives here and
// each of those roots assembles it with RuleSetQrGroupPreviousIllnessVectorBorne. A form with
// another list writes its own module with RuleSetQrPreviousIllnessRow, the per-row rule set — the
// Impfstatus pattern (RuleSetQrImmunizationRow).
//
// SIX FIXED ROWS, as on the form, each "☐ ja, Jahr: ____", listed flat in the tab: the illness as
// the label, one tick box "Ja" (no "nein" / "unbekannt"), the illness as `code`; "Jahr" follows once
// the box is ticked.
// The extraction template supplies the illness as Condition.code.

Instance: ChEkmQuestionnairePreviousIllnessVectorBorne
InstanceOf: Questionnaire
Usage: #definition
Title: "EKM: Previous illnesses - vector-borne diseases"
Description: "Modular sub-questionnaire for the 'Previous illness(es)' section of the vector-borne disease reports: per illness asked about (dengue fever, Japanese encephalitis, tick-borne encephalitis, West Nile fever, hepatitis C, Zika virus infection) whether the affected person had it, and in which year. Reusable as an SDC assemble-child."
* insert RuleSetQrHeaderSubSdc(ChEkmQuestionnairePreviousIllnessVectorBorne)

// The child's root group becomes the tab itself after $assemble replaces the level-2 placeholder in
// the root with it, so the tab label lives here (see RuleSetQrGroupPreviousIllnessVectorBorne).
* item[+].linkId = "previousIllness"
* insert RuleSetQrLevel1Text("Previous illnesses", "Vorangegangene Erkrankungen", "Maladies antérieures", "Malattie precedenti")
* insert RuleSetQrLevel1ShortText("Previous illnesses", "Vorerkrankungen", "Maladies antérieures", "Malattie precedenti")
* item[=].type = #group

* insert RuleSetQrPreviousIllnessRow(Dengue, 38362002, "Dengue fever", "Dengue-Fieber", "Dengue", "Dengue")
* insert RuleSetQrPreviousIllnessRow(JapaneseEncephalitis, 52947006, "Japanese encephalitis", "Japanische Enzephalitis", "Encéphalite japonaise", "Encefalite giapponese")
* insert RuleSetQrPreviousIllnessRow(TickBorneEncephalitis, 712986001, "Tick-borne encephalitis", "FSME", "Encéphalite à tiques", "Encefalite da zecche")
* insert RuleSetQrPreviousIllnessRow(WestNile, 417093003, "West Nile fever", "West-Nil-Fieber", "Fièvre du Nil occidental", "Febbre del Nilo occidentale")
* insert RuleSetQrPreviousIllnessRow(HepatitisC, 50711007, "Hepatitis C", "Hepatitis C", "Hépatite C", "Epatite C")
* insert RuleSetQrPreviousIllnessRow(Zika, 3928002, "Zika virus infection", "Zika-Virus-Infektion", "Infection à virus Zika", "Infezione da virus Zika")
