// Modular sub-questionnaire: "Impfstatus" for the VECTOR-BORNE forms (issue #53).
//
// Source of truth: logical model ChEkmImmunizationForm, one instance per row (for Chikungunya
// ChEkmChikungunyaImmunizationForm).
//
// Shared, unlike ChEkmQuestionnaireImmunizationMpox / ...InvasivePneumococcalDisease, which live
// next to their disease: every vector-borne page carries the SAME five rows (Chikungunya, Dengue,
// FSME, Gelbfieber, Japanische Enzephalitis), so the module is written once and each of those roots
// assembles it with RuleSetQrGroupImmunizationVectorBorne. Everything per row comes from
// RuleSetQrImmunizationRow; the extraction side is RuleSetImmunizationEntriesVectorBorne /
// RuleSetImmunizationSectionVectorBorne.
//
// The row codes are the target diseases of ChEkmVectorBorneImmunizationTargetDisease.

Instance: ChEkmQuestionnaireImmunizationVectorBorne
InstanceOf: Questionnaire
Usage: #definition
Title: "EKM: Immunization - vector-borne diseases"
Description: "Modular sub-questionnaire for the 'Impfstatus' section of the vector-borne disease reports: per vaccination type asked about (Chikungunya, dengue, tick-borne encephalitis, yellow fever, Japanese encephalitis) whether the affected person was vaccinated, according to which source, with how many doses in total, when the last dose was given and with which product. Reusable as an SDC assemble-child."
* insert RuleSetQrHeaderSubSdc(ChEkmQuestionnaireImmunizationVectorBorne)

* item[+].linkId = "immunization"
* insert RuleSetQrLevel1Text("Immunisation status", "Impfstatus", "Statut vaccinal", "Stato vaccinale")
* insert RuleSetQrLevel1ShortText("Immunisation", "Impfstatus", "Vaccination", "Vaccinazione")
* item[=].type = #group

* insert RuleSetQrImmunizationRow(Chikungunya, 111864006, "Chikungunya vaccination", "Chikungunya-Impfung", "Vaccination contre le chikungunya", "Vaccinazione contro la chikungunya")
* insert RuleSetQrImmunizationRow(Dengue, 38362002, "Dengue vaccination", "Dengue-Impfung", "Vaccination contre la dengue", "Vaccinazione contro la dengue")
* insert RuleSetQrImmunizationRow(TickBorneEncephalitis, 712986001, "Tick-borne encephalitis vaccination", "FSME-Impfung", "Vaccination contre l'encéphalite à tiques", "Vaccinazione contro l'encefalite da zecche")
* insert RuleSetQrImmunizationRow(YellowFever, 16541001, "Yellow fever vaccination", "Gelbfieber-Impfung", "Vaccination contre la fièvre jaune", "Vaccinazione contro la febbre gialla")
* insert RuleSetQrImmunizationRow(JapaneseEncephalitis, 52947006, "Japanese encephalitis vaccination", "Impfung gegen Japanische Enzephalitis", "Vaccination contre l'encéphalite japonaise", "Vaccinazione contro l'encefalite giapponese")
