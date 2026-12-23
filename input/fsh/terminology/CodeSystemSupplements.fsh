CodeSystem: ChEkmAdministrativeGenderLanguageSupplement
Id: ch-ekm-administrative-gender-language-supplement
Title: "CH EKM Administrative Gender Language Supplement (de/fr/it)"
Description: "CodeSystem supplement adding German, French and Italian (Swiss) display designations to the HL7 administrative-gender codes, for localized Questionnaire option labels via displayLanguage expansion."
* ^status = #active
* ^experimental = false
* ^content = #supplement
* ^supplements = $administrative-gender

* #male "Male"
* #male ^designation[+].language = #de-CH
* #male ^designation[=].value = "männlich"
* #male ^designation[+].language = #fr-CH
* #male ^designation[=].value = "masculin"
* #male ^designation[+].language = #it-CH
* #male ^designation[=].value = "sesso maschile"

* #female "Female"
* #female ^designation[+].language = #de-CH
* #female ^designation[=].value = "weiblich"
* #female ^designation[+].language = #fr-CH
* #female ^designation[=].value = "féminin"
* #female ^designation[+].language = #it-CH
* #female ^designation[=].value = "sesso femminile"

* #other "Other"
* #other ^designation[+].language = #de-CH
* #other ^designation[=].value = "unbestimmt"
* #other ^designation[+].language = #fr-CH
* #other ^designation[=].value = "indéterminé"
* #other ^designation[+].language = #it-CH
* #other ^designation[=].value = "indeterminato"

// The two HL7 immunization-origin codes of ChEkmImmunizationInformationSource (issue #49), with the
// labels of the reporting form ("gemäss: Impfausweis / Anamnese") rather than translations of the
// HL7 displays, which are US-flavoured ("Parent/Guardian/Patient Recall").
CodeSystem: ChEkmImmunizationOriginLanguageSupplement
Id: ch-ekm-immunization-origin-language-supplement
Title: "CH EKM Immunization Origin Language Supplement (de/fr/it)"
Description: "CodeSystem supplement adding German, French and Italian (Swiss) display designations to the two HL7 immunization-origin codes the 'Source of information' question of the vaccination status uses, for localized Questionnaire option labels via displayLanguage expansion."
* ^status = #active
* ^experimental = false
* ^content = #supplement
* ^supplements = $immunization-origin

* #record "Written Record"
* #record ^designation[+].language = #de-CH
* #record ^designation[=].value = "Impfausweis"
* #record ^designation[+].language = #fr-CH
* #record ^designation[=].value = "Carnet de vaccination"
* #record ^designation[+].language = #it-CH
* #record ^designation[=].value = "Libretto delle vaccinazioni"

* #recall "Parent/Guardian/Patient Recall"
* #recall ^designation[+].language = #de-CH
* #recall ^designation[=].value = "Anamnese"
* #recall ^designation[+].language = #fr-CH
* #recall ^designation[=].value = "Anamnèse"
* #recall ^designation[+].language = #it-CH
* #recall ^designation[=].value = "Anamnesi"

// ============================================================================================
// SNOMED CT language supplement — de-CH / fr-CH / it-CH for the SNOMED codes enumerated in
// input/fsh/terminology/ValueSet.fsh (the explicitly listed `$sct#...` concepts; is-a filter /
// included-value-set codes are out of scope).
//
// ⚠️ DRAFT TRANSLATIONS — NOT VALIDATED. These de/fr/it values are best-effort and MUST be
// reviewed against the official SNOMED CT Swiss extension (de-CH/fr-CH/it-CH) designations before
// any production use. Mistranslated clinical terms are a patient-safety risk. Where a SNOMED CH
// designation exists, prefer it over the value below.
//
// Applied the same way as the administrative-gender supplement: expand the value set with
// displayLanguage + useSupplement = this supplement (or supply it inline as a tx-resource).
// ============================================================================================
CodeSystem: ChEkmSnomedLanguageSupplement
Id: ch-ekm-snomed-language-supplement
Title: "CH EKM SNOMED CT Language Supplement (de/fr/it)"
Description: "CodeSystem supplement adding draft German, French and Italian (Swiss) display designations to the SNOMED CT codes used by the CH EKM value sets. DRAFT — validate against the official SNOMED CT Swiss extension before production use."
* ^status = #active
* ^experimental = false
* ^content = #supplement
* ^supplements = $sct

* #417564009 "Sexual transmission (qualifier value)"
* #417564009 ^designation[+].language = #de-CH
* #417564009 ^designation[=].value = "Sexuelle Übertragung"
* #417564009 ^designation[+].language = #fr-CH
* #417564009 ^designation[=].value = "Transmission sexuelle"
* #417564009 ^designation[+].language = #it-CH
* #417564009 ^designation[=].value = "Trasmissione sessuale"

* #74964007 "Other (qualifier value)"
* #74964007 ^designation[+].language = #de-CH
* #74964007 ^designation[=].value = "Andere"
* #74964007 ^designation[+].language = #fr-CH
* #74964007 ^designation[=].value = "Autre"
* #74964007 ^designation[+].language = #it-CH
* #74964007 ^designation[=].value = "Altro"

* #261665006 "Unknown (qualifier value)"
* #261665006 ^designation[+].language = #de-CH
* #261665006 ^designation[=].value = "Unbekannt"
* #261665006 ^designation[+].language = #fr-CH
* #261665006 ^designation[=].value = "Inconnu"
* #261665006 ^designation[+].language = #it-CH
* #261665006 ^designation[=].value = "sconosciuto/a"

* #171112000 "Screening due (finding)"
* #171112000 ^designation[+].language = #de-CH
* #171112000 ^designation[=].value = "Screening fällig"
* #171112000 ^designation[+].language = #fr-CH
* #171112000 ^designation[=].value = "Dépistage à effectuer"
* #171112000 ^designation[+].language = #it-CH
* #171112000 ^designation[=].value = "Screening da effettuare"

* #415684004 "Suspected (qualifier value)"
* #415684004 ^designation[+].language = #de-CH
* #415684004 ^designation[=].value = "Verdacht"
* #415684004 ^designation[+].language = #fr-CH
* #415684004 ^designation[=].value = "Suspecté"
* #415684004 ^designation[+].language = #it-CH
* #415684004 ^designation[=].value = "Sospetto"

* #444071008 "Exposure to organism (event)"
* #444071008 ^designation[+].language = #de-CH
* #444071008 ^designation[=].value = "Exposition gegenüber einem Erreger"
* #444071008 ^designation[+].language = #fr-CH
* #444071008 ^designation[=].value = "Exposition à un organisme"
* #444071008 ^designation[+].language = #it-CH
* #444071008 ^designation[=].value = "Esposizione a un organismo"

// The answer "Keine" of "Manifestationen vorhanden?" (issue #38), the only form question that offers this
// code: the label of the form, not a translation of the SNOMED CT term.
* #373572006 "Clinical finding absent (situation)"
* #373572006 ^designation[+].language = #de-CH
* #373572006 ^designation[=].value = "Keine"
* #373572006 ^designation[+].language = #fr-CH
* #373572006 ^designation[=].value = "Aucune"
* #373572006 ^designation[+].language = #it-CH
* #373572006 ^designation[=].value = "Nessuna"

// trans man / trans woman - the labels FOPH gave in https://github.com/ahdis/ch-ekm/issues/32
// (not draft translations).
* #1332083003 "Identifies as transgender male (finding)"
* #1332083003 ^designation[+].language = #de-CH
* #1332083003 ^designation[=].value = "trans Mann"
* #1332083003 ^designation[+].language = #fr-CH
* #1332083003 ^designation[=].value = "Homme trans"
* #1332083003 ^designation[+].language = #it-CH
* #1332083003 ^designation[=].value = "Uomo trans"

* #1332082008 "Identifies as transgender female (finding)"
* #1332082008 ^designation[+].language = #de-CH
* #1332082008 ^designation[=].value = "trans Frau"
* #1332082008 ^designation[+].language = #fr-CH
* #1332082008 ^designation[=].value = "Femme trans"
* #1332082008 ^designation[+].language = #it-CH
* #1332082008 ^designation[=].value = "Donna trans"

* #448421008 "Sepsis caused by Streptococcus pneumoniae"
* #448421008 ^designation[+].language = #de-CH
* #448421008 ^designation[=].value = "Sepsis durch Streptococcus pneumoniae"
* #448421008 ^designation[+].language = #fr-CH
* #448421008 ^designation[=].value = "Sepsis causé par Streptococcus pneumoniae"
* #448421008 ^designation[+].language = #it-CH
* #448421008 ^designation[=].value = "Sepsi causata da Streptococcus pneumoniae"

* #51169003 "Pneumococcal meningitis"
* #51169003 ^designation[+].language = #de-CH
* #51169003 ^designation[=].value = "Pneumokokken-Meningitis"
* #51169003 ^designation[+].language = #fr-CH
* #51169003 ^designation[=].value = "Méningite à pneumocoques"
* #51169003 ^designation[+].language = #it-CH
* #51169003 ^designation[=].value = "Meningite pneumococcica"

* #36309003 "Pneumococcal arthritis"
* #36309003 ^designation[+].language = #de-CH
* #36309003 ^designation[=].value = "Pneumokokken-Arthritis"
* #36309003 ^designation[+].language = #fr-CH
* #36309003 ^designation[=].value = "Arthrite à pneumocoques"
* #36309003 ^designation[+].language = #it-CH
* #36309003 ^designation[=].value = "Artrite pneumococcica"

* #233607000 "Pneumococcal pneumonia"
* #233607000 ^designation[+].language = #de-CH
* #233607000 ^designation[=].value = "Pneumokokken-Pneumonie"
* #233607000 ^designation[+].language = #fr-CH
* #233607000 ^designation[=].value = "Pneumonie à pneumocoques"
* #233607000 ^designation[+].language = #it-CH
* #233607000 ^designation[=].value = "Polmonite pneumococcica"

* #18165001 "Jaundice"
* #18165001 ^designation[+].language = #de-CH
* #18165001 ^designation[=].value = "Ikterus"
* #18165001 ^designation[+].language = #fr-CH
* #18165001 ^designation[=].value = "Ictère"
* #18165001 ^designation[+].language = #it-CH
* #18165001 ^designation[=].value = "Ittero"

* #707724006 "Liver enzymes level above reference range"
* #707724006 ^designation[+].language = #de-CH
* #707724006 ^designation[=].value = "Leberenzyme über dem Referenzbereich"
* #707724006 ^designation[+].language = #fr-CH
* #707724006 ^designation[=].value = "Taux d'enzymes hépatiques supérieur à la valeur de référence"
* #707724006 ^designation[+].language = #it-CH
* #707724006 ^designation[=].value = "Livello degli enzimi epatici superiore all'intervallo di riferimento"

* #409673008 "Alanine aminotransferase above reference range"
* #409673008 ^designation[+].language = #de-CH
* #409673008 ^designation[=].value = "Alanin-Aminotransferase über dem Referenzbereich"
* #409673008 ^designation[+].language = #fr-CH
* #409673008 ^designation[=].value = "Alanine aminotransférase supérieure à la valeur de référence"
* #409673008 ^designation[+].language = #it-CH
* #409673008 ^designation[=].value = "Alanina aminotransferasi superiore all'intervallo di riferimento"

* #166669000 "Aspartate aminotransferase serum level above reference range"
* #166669000 ^designation[+].language = #de-CH
* #166669000 ^designation[=].value = "Aspartat-Aminotransferase im Serum über dem Referenzbereich"
* #166669000 ^designation[+].language = #fr-CH
* #166669000 ^designation[=].value = "Taux sérique d'aspartate aminotransférase supérieur à la valeur de référence"
* #166669000 ^designation[+].language = #it-CH
* #166669000 ^designation[=].value = "Livello sierico di aspartato aminotransferasi superiore all'intervallo di riferimento"

* #235866006 "Acute hepatitis C (disorder)"
* #235866006 ^designation[+].language = #de-CH
* #235866006 ^designation[=].value = "Akute Hepatitis C"
* #235866006 ^designation[+].language = #fr-CH
* #235866006 ^designation[=].value = "Hépatite C aiguë"
* #235866006 ^designation[+].language = #it-CH
* #235866006 ^designation[=].value = "Epatite C acuta"

* #76783007 "Chronic hepatitis (disorder)"
* #76783007 ^designation[+].language = #de-CH
* #76783007 ^designation[=].value = "Chronische Hepatitis"
* #76783007 ^designation[+].language = #fr-CH
* #76783007 ^designation[=].value = "Hépatite chronique"
* #76783007 ^designation[+].language = #it-CH
* #76783007 ^designation[=].value = "Epatite cronica"

* #831000119103 "Cirrhosis of liver due to chronic hepatitis C (disorder)"
* #831000119103 ^designation[+].language = #de-CH
* #831000119103 ^designation[=].value = "Leberzirrhose infolge chronischer Hepatitis C"
* #831000119103 ^designation[+].language = #fr-CH
* #831000119103 ^designation[=].value = "Cirrhose du foie due à une hépatite C chronique"
* #831000119103 ^designation[+].language = #it-CH
* #831000119103 ^designation[=].value = "Cirrosi epatica dovuta a epatite C cronica"

* #109841003 "Liver cell carcinoma (disorder)"
* #109841003 ^designation[+].language = #de-CH
* #109841003 ^designation[=].value = "Leberzellkarzinom"
* #109841003 ^designation[+].language = #fr-CH
* #109841003 ^designation[=].value = "Carcinome hépatocellulaire"
* #109841003 ^designation[+].language = #it-CH
* #109841003 ^designation[=].value = "Carcinoma epatocellulare"

* #363800008 "General wellbeing"
* #363800008 ^designation[+].language = #de-CH
* #363800008 ^designation[=].value = "Allgemeines Wohlbefinden"
* #363800008 ^designation[+].language = #fr-CH
* #363800008 ^designation[=].value = "Bien-être général"
* #363800008 ^designation[+].language = #it-CH
* #363800008 ^designation[=].value = "Benessere generale"

* #233604007 "Pneumonia (disorder)"
* #233604007 ^designation[+].language = #de-CH
* #233604007 ^designation[=].value = "Pneumonie"
* #233604007 ^designation[+].language = #fr-CH
* #233604007 ^designation[=].value = "Pneumonie"
* #233604007 ^designation[+].language = #it-CH
* #233604007 ^designation[=].value = "Polmonite"

* #91302008 "Sepsis (disorder)"
* #91302008 ^designation[+].language = #de-CH
* #91302008 ^designation[=].value = "Sepsis"
* #91302008 ^designation[+].language = #fr-CH
* #91302008 ^designation[=].value = "Sepsis"
* #91302008 ^designation[+].language = #it-CH
* #91302008 ^designation[=].value = "Sepsi"

* #7180009 "Meningitis (disorder)"
* #7180009 ^designation[+].language = #de-CH
* #7180009 ^designation[=].value = "Meningitis"
* #7180009 ^designation[+].language = #fr-CH
* #7180009 ^designation[=].value = "Méningite"
* #7180009 ^designation[+].language = #it-CH
* #7180009 ^designation[=].value = "Meningite"

* #111880001 "Acute human immunodeficiency virus infection"
* #111880001 ^designation[+].language = #de-CH
* #111880001 ^designation[=].value = "Akute HIV-Infektion"
* #111880001 ^designation[+].language = #fr-CH
* #111880001 ^designation[=].value = "Infection aiguë par le VIH"
* #111880001 ^designation[+].language = #it-CH
* #111880001 ^designation[=].value = "Infezione acuta da HIV"

* #1003683009 "Human immunodeficiency virus Centers for Disease Control and Prevention stage 2"
* #1003683009 ^designation[+].language = #de-CH
* #1003683009 ^designation[=].value = "HIV CDC-Stadium 2"
* #1003683009 ^designation[+].language = #fr-CH
* #1003683009 ^designation[=].value = "VIH stade 2 selon les CDC"
* #1003683009 ^designation[+].language = #it-CH
* #1003683009 ^designation[=].value = "HIV stadio 2 secondo i CDC"

* #1003684003 "Human immunodeficiency virus Centers for Disease Control and Prevention stage 3"
* #1003684003 ^designation[+].language = #de-CH
* #1003684003 ^designation[=].value = "HIV CDC-Stadium 3"
* #1003684003 ^designation[+].language = #fr-CH
* #1003684003 ^designation[=].value = "VIH stade 3 selon les CDC"
* #1003684003 ^designation[+].language = #it-CH
* #1003684003 ^designation[=].value = "HIV stadio 3 secondo i CDC"

* #264931009 "Symptomatic (qualifier value)"
* #264931009 ^designation[+].language = #de-CH
* #264931009 ^designation[=].value = "Symptomatisch"
* #264931009 ^designation[+].language = #fr-CH
* #264931009 ^designation[=].value = "Symptomatique"
* #264931009 ^designation[+].language = #it-CH
* #264931009 ^designation[=].value = "Sintomatico"

* #84387000 "Asymptomatic (finding)"
* #84387000 ^designation[+].language = #de-CH
* #84387000 ^designation[=].value = "Asymptomatisch"
* #84387000 ^designation[+].language = #fr-CH
* #84387000 ^designation[=].value = "Asymptomatique"
* #84387000 ^designation[+].language = #it-CH
* #84387000 ^designation[=].value = "Asintomatico"

// --- Mpox manifestation (ValueSet ChEkmMpoxManifestation, issue #24) — DEMIS-aligned ----------
// Skin-lesion sites are post-coordinated expressions (Skin lesion : Finding site = skin structure).
// NOTE: tx does NOT apply supplement designations to post-coordinated expressions on $expand — it
// returns the normal-form display instead. These de/fr/it values are applied client-side by
// tests/build-preview-questionnaire.py; a live renderer using server $expand shows the
// untranslated expression. See issue #24.

* #"95324001:{363698007=280158000}" "Skin lesion of anogenital region"
* #"95324001:{363698007=280158000}" ^designation[+].language = #de-CH
* #"95324001:{363698007=280158000}" ^designation[=].value = "Hautläsion im Anogenitalbereich"
* #"95324001:{363698007=280158000}" ^designation[+].language = #fr-CH
* #"95324001:{363698007=280158000}" ^designation[=].value = "Lésion cutanée de la région anogénitale"
* #"95324001:{363698007=280158000}" ^designation[+].language = #it-CH
* #"95324001:{363698007=280158000}" ^designation[=].value = "Lesione cutanea della regione anogenitale"

* #"95324001:{363698007=73897004}" "Skin lesion of face"
* #"95324001:{363698007=73897004}" ^designation[+].language = #de-CH
* #"95324001:{363698007=73897004}" ^designation[=].value = "Hautläsion im Gesicht"
* #"95324001:{363698007=73897004}" ^designation[+].language = #fr-CH
* #"95324001:{363698007=73897004}" ^designation[=].value = "Lésion cutanée du visage"
* #"95324001:{363698007=73897004}" ^designation[+].language = #it-CH
* #"95324001:{363698007=73897004}" ^designation[=].value = "Lesione cutanea del viso"

* #"95324001:{363698007=116370005}" "Skin lesion of extremity"
* #"95324001:{363698007=116370005}" ^designation[+].language = #de-CH
* #"95324001:{363698007=116370005}" ^designation[=].value = "Hautläsion an den Extremitäten"
* #"95324001:{363698007=116370005}" ^designation[+].language = #fr-CH
* #"95324001:{363698007=116370005}" ^designation[=].value = "Lésion cutanée des extrémités"
* #"95324001:{363698007=116370005}" ^designation[+].language = #it-CH
* #"95324001:{363698007=116370005}" ^designation[=].value = "Lesione cutanea degli arti"

* #95324001 "Skin lesion (disorder)"
* #95324001 ^designation[+].language = #de-CH
* #95324001 ^designation[=].value = "Hautläsion"
* #95324001 ^designation[+].language = #fr-CH
* #95324001 ^designation[=].value = "Lésion cutanée"
* #95324001 ^designation[+].language = #it-CH
* #95324001 ^designation[=].value = "Lesione cutanea"

* #30746006 "Enlargement of lymph nodes (disorder)"
* #30746006 ^designation[+].language = #de-CH
* #30746006 ^designation[=].value = "Lymphadenopathie"
* #30746006 ^designation[+].language = #fr-CH
* #30746006 ^designation[=].value = "Lymphadénopathie"
* #30746006 ^designation[+].language = #it-CH
* #30746006 ^designation[=].value = "Linfoadenopatia"

* #68962001 "Myalgia (finding)"
* #68962001 ^designation[+].language = #de-CH
* #68962001 ^designation[=].value = "Myalgie"
* #68962001 ^designation[+].language = #fr-CH
* #68962001 ^designation[=].value = "Myalgie"
* #68962001 ^designation[+].language = #it-CH
* #68962001 ^designation[=].value = "Mialgia"

* #25064002 "Headache (finding)"
* #25064002 ^designation[+].language = #de-CH
* #25064002 ^designation[=].value = "Kopfschmerzen"
* #25064002 ^designation[+].language = #fr-CH
* #25064002 ^designation[=].value = "Céphalée"
* #25064002 ^designation[+].language = #it-CH
* #25064002 ^designation[=].value = "Cefalea"

* #162397003 "Pain in throat (finding)"
* #162397003 ^designation[+].language = #de-CH
* #162397003 ^designation[=].value = "Halsschmerzen"
* #162397003 ^designation[+].language = #fr-CH
* #162397003 ^designation[=].value = "Mal de gorge"
* #162397003 ^designation[+].language = #it-CH
* #162397003 ^designation[=].value = "Mal di gola"

// Issue #40: the two anogenital symptoms carry the FOPH form labels, which are broader than the
// SNOMED CT terms (rectum and anus / rectum). "Asymptomatisch" (84387000) and "Andere" (74964007)
// are designated further up. "Rückenschmerzen" (161891005) was removed from the value set.
* #266464001 "Hemorrhage of rectum and anus (disorder)"
* #266464001 ^designation[+].language = #de-CH
* #266464001 ^designation[=].value = "Anogenitale Blutungen"
* #266464001 ^designation[+].language = #fr-CH
* #266464001 ^designation[=].value = "Saignements anogénitaux"
* #266464001 ^designation[+].language = #it-CH
* #266464001 ^designation[=].value = "Sanguinamenti anogenitali"

* #77880009 "Rectal pain (finding)"
* #77880009 ^designation[+].language = #de-CH
* #77880009 ^designation[=].value = "Anogenitale Schmerzen"
* #77880009 ^designation[+].language = #fr-CH
* #77880009 ^designation[=].value = "Douleurs anogénitales"
* #77880009 ^designation[+].language = #it-CH
* #77880009 ^designation[=].value = "Dolori anogenitali"

* #13791008 "Asthenia (finding)"
* #13791008 ^designation[+].language = #de-CH
* #13791008 ^designation[=].value = "Asthenie"
* #13791008 ^designation[+].language = #fr-CH
* #13791008 ^designation[=].value = "Asthénie"
* #13791008 ^designation[+].language = #it-CH
* #13791008 ^designation[=].value = "Astenia"

* #386661006 "Fever (finding)"
* #386661006 ^designation[+].language = #de-CH
* #386661006 ^designation[=].value = "Fieber"
* #386661006 ^designation[+].language = #fr-CH
* #386661006 ^designation[=].value = "Fièvre"
* #386661006 ^designation[+].language = #it-CH
* #386661006 ^designation[=].value = "Febbre"

// Ja / Nein — the two Hospitalisation answers not yet covered above ("Unbekannt" / 261665006 and
// "Andere" / 74964007 are already designated further up).
* #373066001 "Yes (qualifier value)"
* #373066001 ^designation[+].language = #de-CH
* #373066001 ^designation[=].value = "Ja"
* #373066001 ^designation[+].language = #fr-CH
* #373066001 ^designation[=].value = "Oui"
* #373066001 ^designation[+].language = #it-CH
* #373066001 ^designation[=].value = "Sì"

* #373067005 "No (qualifier value)"
* #373067005 ^designation[+].language = #de-CH
* #373067005 ^designation[=].value = "Nein"
* #373067005 ^designation[+].language = #fr-CH
* #373067005 ^designation[=].value = "Non"
* #373067005 ^designation[+].language = #it-CH
* #373067005 ^designation[=].value = "No"

// Chikungunya manifestations (issue #53) — the three codes of ChEkmChikungunyaManifestation not yet
// designated above (Fieber, Muskelschmerzen = Myalgie, Kopfschmerzen and Andere already are).
// The labels are the reporting form's, so 35678005 keeps "(Polyarthritis)" although its SNOMED CT
// term is the polyarthralgia "Pain of multiple joints" (to confirm, see #53).
* #35678005 "Pain of multiple joints"
* #35678005 ^designation[+].language = #de-CH
* #35678005 ^designation[=].value = "Gelenkschmerzen (Polyarthritis)"
* #35678005 ^designation[+].language = #fr-CH
* #35678005 ^designation[=].value = "Douleurs articulaires (polyarthrite)"
* #35678005 ^designation[+].language = #it-CH
* #35678005 ^designation[=].value = "Dolori articolari (poliartrite)"

* #271807003 "Eruption"
* #271807003 ^designation[+].language = #de-CH
* #271807003 ^designation[=].value = "Hautausschlag"
* #271807003 ^designation[+].language = #fr-CH
* #271807003 ^designation[=].value = "Éruption cutanée"
* #271807003 ^designation[+].language = #it-CH
* #271807003 ^designation[=].value = "Eruzione cutanea"

* #131148009 "Bleeding"
* #131148009 ^designation[+].language = #de-CH
* #131148009 ^designation[=].value = "Hämorrhagische Zeichen"
* #131148009 ^designation[+].language = #fr-CH
* #131148009 ^designation[=].value = "Signes hémorragiques"
* #131148009 ^designation[+].language = #it-CH
* #131148009 ^designation[=].value = "Segni emorragici"
