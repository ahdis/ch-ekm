ValueSet: ChEkmMpoxManifestation
Title: "CH EKM Mpox Manifestation"
Description: "This CH EKM value set includes the codes for the manifestation of Mpox: skin lesions grouped by body site, anogenital symptoms, systemic symptoms, 'asymptomatic', 'other' (the manifestation is then described as free text in Condition.evidence.code.text), and 'none' and 'unknown', the answers when no list of manifestations is given. Skin-lesion sites use post-coordinated SNOMED CT expressions (Skin lesion : Finding site = skin structure), aligned with the German DEMIS Mpox notification codes; lesions at other locations use the generic Skin lesion base concept."
* ^status = #active
* ^experimental = false

// Issue #40: "Rückenschmerzen" (161891005 Backache) removed; "Anogenitale Blutungen", "Anogenitale
// Schmerzen", "Asymptomatisch" and "Andere" (with the free text) added. The anogenital codes are the
// ones FOPH chose; their SNOMED CT terms are narrower (rectum and anus / rectum) than the form labels.
// OPEN (#40): "Hautläsion im Mund / Rachen" is not in the list yet. The proposed sct#1089981000119106 is
// "Lesion of oral mucosa": it covers the mouth, not the throat.
// The binding of Condition.evidence.code. The form offers ChEkmMpoxManifestationFormChoice below;
// "none" and "unknown" come from the question in front of the list (ChEkmManifestationPresence,
// issue #38). "Asymptomatisch" stays valid here, but the form no longer offers it: "keine" says it.
* $sct#"95324001:{363698007=280158000}" "Skin lesion of anogenital region"     // Hautläsion genital/anal (Skin lesion : Finding site = Skin of anogenital region)
* $sct#"95324001:{363698007=73897004}"  "Skin lesion of face"                  // Hautläsion Gesicht (Skin lesion : Finding site = Skin of face)
* $sct#"95324001:{363698007=116370005}" "Skin lesion of extremity"             // Hautläsion Extremitäten (Skin lesion : Finding site = Skin of extremity)
* $sct#95324001   "Skin lesion (disorder)"                                     // Hautläsion andere Lokalisationen (generic base)
* $sct#266464001  "Hemorrhage of rectum and anus (disorder)"                   // Anogenitale Blutungen
* $sct#77880009   "Rectal pain (finding)"                                      // Anogenitale Schmerzen
* $sct#30746006   "Lymphadenopathy (disorder)"                                 // Lymphadenopathie
* $sct#68962001   "Myalgia (finding)"                                          // Myalgie
* $sct#25064002   "Headache (finding)"                                         // Kopfschmerzen
* $sct#162397003  "Pain in throat (finding)"                                   // Halsschmerzen (issue #40)
* $sct#13791008   "Asthenia (finding)"                                         // Asthenie
* $sct#386661006  "Fever (finding)"                                            // Fieber
* $sct#84387000   "Asymptomatic (finding)"                                     // Asymptomatisch
* $sct#74964007   "Other (qualifier value)"                                    // Andere -> free text "Andere Manifestationen" (evidence.code.text)
* $sct#373572006   "Clinical finding absent (situation)"                        // "Manifestationen vorhanden?": keine
* $sct#261665006  "Unknown (qualifier value)"                                  // "Manifestationen vorhanden?": unbekannt

ValueSet: ChEkmMpoxManifestationFormChoice
Title: "CH EKM Mpox Manifestation (Form)"
Description: "The list of manifestations offered on the Mpox reporting form, asked when manifestations are present. A subset of ChEkmMpoxManifestation, without 'none' and 'unknown', which are answers of the preceding question (ChEkmManifestationPresence), and without 'asymptomatic', which 'none' covers."
* ^status = #active
* ^experimental = false

* $sct#"95324001:{363698007=280158000}" "Skin lesion of anogenital region"
* $sct#"95324001:{363698007=73897004}"  "Skin lesion of face"
* $sct#"95324001:{363698007=116370005}" "Skin lesion of extremity"
* $sct#95324001   "Skin lesion (disorder)"
* $sct#266464001  "Hemorrhage of rectum and anus (disorder)"
* $sct#77880009   "Rectal pain (finding)"
* $sct#30746006   "Lymphadenopathy (disorder)"
* $sct#68962001   "Myalgia (finding)"
* $sct#25064002   "Headache (finding)"
* $sct#162397003  "Pain in throat (finding)"
* $sct#13791008   "Asthenia (finding)"
* $sct#386661006  "Fever (finding)"
* $sct#74964007   "Other (qualifier value)"
