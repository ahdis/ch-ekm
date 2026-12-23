RuleSet: RuleSetQrHeaderSdc
* status = #active
* language = #en
* experimental = false
* meta.profile[+] = $sdc-modular
* meta.profile[+] = $sdc-pop-exp
* meta.profile[+] = $sdc-extr-template
* subjectType = #Patient

// Required by sdc-questionnaire-modular 4.0.0: the root must declare assemble-root.
* extension[+].url = $sdc-assemble-expectation
* extension[=].valueCode = #assemble-root
// Required by sdc-2 (sdc-questionnairecommon): version present implies versionAlgorithm.
* extension[+].url = $artifact-versionAlgorithm
* extension[=].valueCoding = $version-algorithm#semver

// SDC pre-population: declare the patient launch context. The %patient resource is
// resolved by the host (e.g. SMART launch) and consumed by the initialExpression
// extensions on the sub-questionnaire items. Propagated onto the assembled questionnaire.
* extension[+].url = $sdc-launchContext
* extension[=].extension[+].url = "name"
* extension[=].extension[=].valueCoding = $sdc-launchContext-cs#patient "Patient"
* extension[=].extension[+].url = "type"
* extension[=].extension[=].valueCode = #Patient
* extension[=].extension[+].url = "description"
* extension[=].extension[=].valueString = "The patient to pre-populate the form with"

// Treating physician launch context — the standard SDC `user` context, typed as
// PractitionerRole rather than Practitioner: the clinician authoring/using the form is
// represented by their role at the sending organization, so %user.practitioner.resolve()
// and %user.organization.resolve() both come from this single context (see
// ChEkmQuestionnaireTreatingPhysician). This also matches what a real SMART
// launch typically hands back as `fhirUser`/`user` for clinical users.
* extension[+].url = $sdc-launchContext
* extension[=].extension[+].url = "name"
* extension[=].extension[=].valueCoding = $sdc-launchContext-cs#user "User"
* extension[=].extension[+].url = "type"
* extension[=].extension[=].valueCode = #PractitionerRole
* extension[=].extension[+].url = "description"
* extension[=].extension[=].valueString = "The treating physician's PractitionerRole (practitioner + sending organization) to pre-populate the form with"

// Header shared by every modular SUB-questionnaire (assemble-child). `name` doubles as the
// canonical's last path segment, so the two can never drift apart.
RuleSet: RuleSetQrHeaderSubSdc(name)
* url = "http://fhir.ch/ig/ch-ekm/Questionnaire/{name}"
* version = "0.0.1"
* name = "{name}"
* status = #active
* language = #en
* experimental = false
* subjectType = #Patient
* extension[+].url = $sdc-assemble-expectation
* extension[=].valueCode = #assemble-child

// item.text + de-CH/fr-CH/it-CH translations, one rule set per nesting level. These set ONLY
// `text`, so the caller keeps full control over where `linkId`, `definition` and `type` go
// (`definition` sits between linkId and text on most items).
RuleSet: RuleSetQrLevel1Text(text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].text = {text}
* item[=].text.extension[+].url = $translation
* item[=].text.extension[=].extension[+].url = "lang"
* item[=].text.extension[=].extension[=].valueCode = #de-CH
* item[=].text.extension[=].extension[+].url = "content"
* item[=].text.extension[=].extension[=].valueString = {text-de-CH}
* item[=].text.extension[+].url = $translation
* item[=].text.extension[=].extension[+].url = "lang"
* item[=].text.extension[=].extension[=].valueCode = #fr-CH
* item[=].text.extension[=].extension[+].url = "content"
* item[=].text.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].text.extension[+].url = $translation
* item[=].text.extension[=].extension[+].url = "lang"
* item[=].text.extension[=].extension[=].valueCode = #it-CH
* item[=].text.extension[=].extension[+].url = "content"
* item[=].text.extension[=].extension[=].valueString = {text-it-CH}

RuleSet: RuleSetQrLevel2Text(text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].item[=].text = {text}
* item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].text.extension[=].extension[=].valueCode = #de-CH
* item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].text.extension[=].extension[=].valueString = {text-de-CH}
* item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].text.extension[=].extension[=].valueCode = #fr-CH
* item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].text.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].text.extension[=].extension[=].valueCode = #it-CH
* item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].text.extension[=].extension[=].valueString = {text-it-CH}

RuleSet: RuleSetQrLevel3Text(text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].item[=].item[=].text = {text}
* item[=].item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].item[=].text.extension[=].extension[=].valueCode = #de-CH
* item[=].item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].item[=].text.extension[=].extension[=].valueString = {text-de-CH}
* item[=].item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].item[=].text.extension[=].extension[=].valueCode = #fr-CH
* item[=].item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].item[=].text.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].item[=].text.extension[=].extension[=].valueCode = #it-CH
* item[=].item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].item[=].text.extension[=].extension[=].valueString = {text-it-CH}

// Short tab labels: sdc-questionnaire-shortText + de-CH/fr-CH/it-CH translations, one rule set per
// nesting level. The renderer falls back to item.text when no shortText is present, so this is
// purely about keeping the tab strip narrow — the full heading stays on item.text.
// (https://smartforms.csiro.au/storybook/?path=/story/sdc-9-1-2-rendering-control-appearance-itemcontrol-group--tab-container)
RuleSet: RuleSetQrLevel1ShortText(text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].extension[+].url = $sdc-shortText
* item[=].extension[=].valueString = {text}
* item[=].extension[=].valueString.extension[+].url = $translation
* item[=].extension[=].valueString.extension[=].extension[+].url = "lang"
* item[=].extension[=].valueString.extension[=].extension[=].valueCode = #de-CH
* item[=].extension[=].valueString.extension[=].extension[+].url = "content"
* item[=].extension[=].valueString.extension[=].extension[=].valueString = {text-de-CH}
* item[=].extension[=].valueString.extension[+].url = $translation
* item[=].extension[=].valueString.extension[=].extension[+].url = "lang"
* item[=].extension[=].valueString.extension[=].extension[=].valueCode = #fr-CH
* item[=].extension[=].valueString.extension[=].extension[+].url = "content"
* item[=].extension[=].valueString.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].extension[=].valueString.extension[+].url = $translation
* item[=].extension[=].valueString.extension[=].extension[+].url = "lang"
* item[=].extension[=].valueString.extension[=].extension[=].valueCode = #it-CH
* item[=].extension[=].valueString.extension[=].extension[+].url = "content"
* item[=].extension[=].valueString.extension[=].extension[=].valueString = {text-it-CH}

RuleSet: RuleSetQrLevel2ShortText(text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].item[=].extension[+].url = $sdc-shortText
* item[=].item[=].extension[=].valueString = {text}
* item[=].item[=].extension[=].valueString.extension[+].url = $translation
* item[=].item[=].extension[=].valueString.extension[=].extension[+].url = "lang"
* item[=].item[=].extension[=].valueString.extension[=].extension[=].valueCode = #de-CH
* item[=].item[=].extension[=].valueString.extension[=].extension[+].url = "content"
* item[=].item[=].extension[=].valueString.extension[=].extension[=].valueString = {text-de-CH}
* item[=].item[=].extension[=].valueString.extension[+].url = $translation
* item[=].item[=].extension[=].valueString.extension[=].extension[+].url = "lang"
* item[=].item[=].extension[=].valueString.extension[=].extension[=].valueCode = #fr-CH
* item[=].item[=].extension[=].valueString.extension[=].extension[+].url = "content"
* item[=].item[=].extension[=].valueString.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].item[=].extension[=].valueString.extension[+].url = $translation
* item[=].item[=].extension[=].valueString.extension[=].extension[+].url = "lang"
* item[=].item[=].extension[=].valueString.extension[=].extension[=].valueCode = #it-CH
* item[=].item[=].extension[=].valueString.extension[=].extension[+].url = "content"
* item[=].item[=].extension[=].valueString.extension[=].extension[=].valueString = {text-it-CH}

// Single-option check-box items carry their visible label on answerOption[0].valueString instead of
// item.text, but need the same four languages. Currently unused: the one item that used this shape
// (the "Wo" group's "unknown" box) became an open-choice option, whose label comes from the
// terminology. Kept for the next check-box whose label is a form string rather than a coded concept.
RuleSet: RuleSetQrLevel2AnswerOptionText(text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].item[=].answerOption[0].valueString = {text}
* item[=].item[=].answerOption[0].valueString.extension[+].url = $translation
* item[=].item[=].answerOption[0].valueString.extension[=].extension[+].url = "lang"
* item[=].item[=].answerOption[0].valueString.extension[=].extension[=].valueCode = #de-CH
* item[=].item[=].answerOption[0].valueString.extension[=].extension[+].url = "content"
* item[=].item[=].answerOption[0].valueString.extension[=].extension[=].valueString = {text-de-CH}
* item[=].item[=].answerOption[0].valueString.extension[+].url = $translation
* item[=].item[=].answerOption[0].valueString.extension[=].extension[+].url = "lang"
* item[=].item[=].answerOption[0].valueString.extension[=].extension[=].valueCode = #fr-CH
* item[=].item[=].answerOption[0].valueString.extension[=].extension[+].url = "content"
* item[=].item[=].answerOption[0].valueString.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].item[=].answerOption[0].valueString.extension[+].url = $translation
* item[=].item[=].answerOption[0].valueString.extension[=].extension[+].url = "lang"
* item[=].item[=].answerOption[0].valueString.extension[=].extension[=].valueCode = #it-CH
* item[=].item[=].answerOption[0].valueString.extension[=].extension[+].url = "content"
* item[=].item[=].answerOption[0].valueString.extension[=].extension[=].valueString = {text-it-CH}

// NB: the initialExpression triples (extension url / valueExpression.language / .expression) are
// deliberately NOT wrapped in a rule set. FSH rule-set parameters require `,` and `)` to be
// backslash-escaped, which would turn every FHIRPath into `resolve\(\).where\(use='work'\)` —
// unreadable, and the point of these expressions is that they can be read and reviewed.

RuleSet: RuleSetQrHeader(linkId, text, text-de-CH, text-fr-CH, text-it-CH, extractTemplate)

* insert RuleSetQrHeaderSdc
* contained[0] = {extractTemplate}
// $extract emits a TRANSACTION: the document Bundle (contained[0]) plus a DocumentReference
// (contained[1], disease-agnostic) that links the stored document to the launch patient — see
// ChEkmDocumentReferenceTemplate. %documentBundleId is the one UUID both templates share: the
// document entry's fullUrl and Bundle.identifier, the DocumentReference's attachment.url and
// masterIdentifier.
* contained[1] = ChEkmDocumentReferenceTemplate
* extension[+].url = $sdc-extractAllocateId
* extension[=].valueString = "documentBundleId"

* item[+].linkId = {linkId}
* item[=].type = #group
* item[=].text = {text}
* item[=].text.extension[+].url = $translation
* item[=].text.extension[=].extension[+].url = "lang"
* item[=].text.extension[=].extension[=].valueCode = #de-CH
* item[=].text.extension[=].extension[+].url = "content"
* item[=].text.extension[=].extension[=].valueString = {text-de-CH}
* item[=].text.extension[+].url = $translation
* item[=].text.extension[=].extension[+].url = "lang"
* item[=].text.extension[=].extension[=].valueCode = #fr-CH
* item[=].text.extension[=].extension[+].url = "content"
* item[=].text.extension[=].extension[=].valueString = {text-fr-CH} 
* item[=].text.extension[+].url = $translation
* item[=].text.extension[=].extension[+].url = "lang"
* item[=].text.extension[=].extension[=].valueCode = #it-CH
* item[=].text.extension[=].extension[+].url = "content"
* item[=].text.extension[=].extension[=].valueString = {text-it-CH}

// Drives template-based $extract: the contained document Bundle template, entered in the output
// transaction under the allocated fullUrl the DocumentReference points at ...
* item[=].extension[+].url = $sdc-templateExtract
* item[=].extension[=].extension[+].url = "template"
* item[=].extension[=].extension[=].valueReference = Reference({extractTemplate})
* item[=].extension[=].extension[+].url = "fullUrl"
* item[=].extension[=].extension[=].valueString = "'urn:uuid:' + %documentBundleId"
// ... and the DocumentReference that indexes it (ChEkmDocumentReferenceTemplate).
* item[=].extension[+].url = $sdc-templateExtract
* item[=].extension[=].extension[+].url = "template"
* item[=].extension[=].extension[=].valueReference = Reference(ChEkmDocumentReferenceTemplate)

// Renders the form group (item[0], the one RuleSetQrHeader creates) as a TAB CONTAINER: each of its
// children — after $assemble these are the section groups person / manifestation-group / laboratory /
// course / exposure / immunization / treatingPhysician, as far as a disease has them — becomes one
// tab. Insert directly after RuleSetQrHeader, while item[=] is still the form group. Tab labels come from each child's sdc-questionnaire-shortText (RuleSetQrLevel*ShortText),
// falling back to its item.text.
// Note: `tab-container` is not in the R4 questionnaire-item-control code system (frozen at 4.0.1; the
// code was added in a later version), so the coding is pinned to version 5.4.0, the FHIR Extensions
// pack the IG depends on.
RuleSet: RuleSetQrLevel1TabContainer
* item[=].extension[+].url = $questionnaire-itemControl
* item[=].extension[=].valueCodeableConcept = $item-control#tab-container
* item[=].extension[=].valueCodeableConcept.coding[0].version = "5.4.0"

RuleSet: RuleSetQrLevel2Group(linkId, text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].item[+].linkId = {linkId}
* item[=].item[=].type = #group
* item[=].item[=].text = {text}
* item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].text.extension[=].extension[=].valueCode = #de-CH
* item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].text.extension[=].extension[=].valueString = {text-de-CH}
* item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].text.extension[=].extension[=].valueCode = #fr-CH
* item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].text.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].text.extension[=].extension[=].valueCode = #it-CH
* item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].text.extension[=].extension[=].valueString = {text-it-CH}

RuleSet: RuleSetQrLevel2SubQuestionnaire(linkId, text, url)
* item[=].item[+].linkId = {linkId}
* item[=].item[=].type = #display
* item[=].item[=].text = {text}
* item[=].item[=].extension[+].url = $sdc-subQuestionnaire
* item[=].item[=].extension[=].valueCanonical = {url}

RuleSet: RuleSetQrLevel3SubQuestionnaire(linkId, text, url)
* item[=].item[=].item[+].linkId = {linkId}
* item[=].item[=].item[=].type = #display
* item[=].item[=].item[=].text = {text}
* item[=].item[=].item[=].extension[+].url = $sdc-subQuestionnaire
* item[=].item[=].item[=].extension[=].valueCanonical = {url}

RuleSet: RuleSetQrLevel3Item(linkId, text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].item[=].item[+].linkId = {linkId}
* item[=].item[=].item[=].text = {text}
* item[=].item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].item[=].text.extension[=].extension[=].valueCode = #de-CH
* item[=].item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].item[=].text.extension[=].extension[=].valueString = {text-de-CH}
* item[=].item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].item[=].text.extension[=].extension[=].valueCode = #fr-CH
* item[=].item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].item[=].text.extension[=].extension[=].valueString = {text-fr-CH}
* item[=].item[=].item[=].text.extension[+].url = $translation
* item[=].item[=].item[=].text.extension[=].extension[+].url = "lang"
* item[=].item[=].item[=].text.extension[=].extension[=].valueCode = #it-CH
* item[=].item[=].item[=].text.extension[=].extension[+].url = "content"
* item[=].item[=].item[=].text.extension[=].extension[=].valueString = {text-it-CH}


RuleSet: RuleSetQrGroupPerson
* insert RuleSetQrLevel2Group("person", "Affected person's details", "Angaben zur betroffenen Person", "Données relatives à la personne concernée", "Dati relativi alla persona interessata")
* insert RuleSetQrLevel2ShortText("Person", "Person", "Personne", "Persona")

RuleSet: RuleSetQrPersonName
* insert RuleSetQrLevel3SubQuestionnaire("personName", "Name", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePersonName")

RuleSet: RuleSetQrPersonInitials
* insert RuleSetQrLevel3SubQuestionnaire("personInitials", "Name initials", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePersonInitials")

RuleSet: RuleSetQrPersonGeneral
* insert RuleSetQrLevel3SubQuestionnaire("personGeneral", "General information", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePersonGeneral")

// OPT-IN companion of RuleSetQrPersonGeneral: street, phone, e-mail. Only for the forms that report
// the full name (Mpox, Hepatitis C) — ChEkmPatientInitials forbids address.line and telecom.
RuleSet: RuleSetQrPersonContact
* insert RuleSetQrLevel3SubQuestionnaire("personContact", "Address and contact", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePersonContact")

RuleSet: RuleSetQrPersonGenderIdentity
* insert RuleSetQrLevel3SubQuestionnaire("personGenderIdentity", "Gender identity", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePersonGenderIdentity")

RuleSet: RuleSetQrGroupManifestation
* insert RuleSetQrLevel2Group("manifestation-group", "Diagnosis and manifestation", "Diagnose und Manifestation", "Diagnostic et manifestation", "Diagnosi e manifestazione")
* insert RuleSetQrLevel2ShortText("Diagnosis", "Diagnose", "Diagnostic", "Diagnosi")

// "Manifestationen vorhanden?" — ja / keine / unbekannt, asked BEFORE the list of manifestations
// (issue #38). RULE FOR EVERY DISEASE: a form gets this question only when it offers a LIST of
// manifestations (Hepatitis C, invasive pneumococcal disease, Mpox, Chikungunya). Gonorrhoea has no
// list: its symptomatic / asymptomatic item already says it, so it does not ask this.
//
// The list is a check-box item, so "Keine" or "Unbekannt" as further boxes could be ticked together
// with a finding ("Fieber + keine"). As a single-choice question in front of the list they cannot.
// A form with a list inserts, in this order:
//   RuleSetQrManifestationPresent          this question
//   its own `manifestation` item, followed by RuleSetQrManifestationWhenPresent
//   RuleSetQrManifestationOther            only when the list offers "Andere"
//   RuleSetQrManifestationBeginUnlessNone  the onset, hidden for "keine"
// and its document template uses RuleSetEvidenceManifestationList and
// RuleSetOnsetDateManifestationBeginUnlessNone. The list binds a value set of its own
// (ChEkm<Disease>ManifestationFormChoice) without the "none" / "unknown" codes, which the binding of
// Condition.evidence.code (ChEkm<Disease>Manifestation) does contain.
//
// NOT required, like the list it precedes: unanswered produces no evidence.
RuleSet: RuleSetQrManifestationPresent
* insert RuleSetQrLevel3Item("manifestationPresent", "Manifestations present?", "Manifestationen vorhanden?", "Manifestations présentes ?", "Manifestazioni presenti?")
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmManifestationForm#ChEkmManifestationForm.manifestationPresent"
* item[=].item[=].item[=].type = #choice
* item[=].item[=].item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmManifestationPresence"
* item[=].item[=].item[=].answerValueSet.extension[+].url = $binding-parameter
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "name"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueCode = #useSupplement
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "expression"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueString = "http://fhir.ch/ig/ch-ekm/CodeSystem/ch-ekm-snomed-language-supplement"
* item[=].item[=].item[=].extension[+].url = $questionnaire-itemControl
* item[=].item[=].item[=].extension[=].valueCodeableConcept = $item-control#radio-button
* item[=].item[=].item[=].extension[+].url = $choiceOrientation
* item[=].item[=].item[=].extension[=].valueCode = #horizontal

// The list is shown only for "ja", and then at least one manifestation is required (`required` only
// applies while the item is enabled). Insert directly after the `manifestation` item's own rules.
// No display on the answerCoding, for the reason given in RuleSetQrManifestationOther.
RuleSet: RuleSetQrManifestationWhenPresent
* item[=].item[=].item[=].required = true
* item[=].item[=].item[=].enableWhen[+].question = "manifestationPresent"
* item[=].item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#373066001

// "Andere Manifestationen" — free text, enabled once "Andere" (sct#74964007) is ticked in the
// `manifestation` check boxes (issue #40). RULE FOR EVERY DISEASE: a form whose manifestation list
// offers "Andere" inserts this directly after its `manifestation` item (today Mpox, invasive
// pneumococcal disease and Chikungunya; Hepatitis C offers no "Andere"), and a form without "Andere"
// does not. Extracted by the shared RuleSetEvidenceManifestation into code.text of the evidence coded
// "Other". The second condition repeats the one of the list: whether the kept answer of a disabled
// item still satisfies an enableWhen is up to the renderer.
RuleSet: RuleSetQrManifestationOther
* insert RuleSetQrLevel3Item("manifestationOther", "Other manifestations", "Andere Manifestationen", "Autres manifestations", "Altre manifestazioni")
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmManifestationForm#ChEkmManifestationForm.manifestationOther"
* item[=].item[=].item[=].type = #string
* item[=].item[=].item[=].enableWhen[+].question = "manifestation"
* item[=].item[=].item[=].enableWhen[=].operator = #=
// No display: enableWhen matches on system + code, and a display would be checked against the
// language of each pre-expanded questionnaire (de-CH "Andere", ...), which the builder does not translate.
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#74964007
* item[=].item[=].item[=].enableWhen[+].question = "manifestationPresent"
* item[=].item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#373066001
* item[=].item[=].item[=].enableBehavior = #all

RuleSet: RuleSetQrManifestationBeginUnknown
* insert RuleSetQrLevel3SubQuestionnaire("manifestationBeginUnknown", "Onset of manifestation", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireManifestationBeginUnknown")

// The same onset module for the forms that ask "Manifestationen vorhanden?" (issue #38): hidden for
// "keine", shown for "ja", "unbekannt" and while the question is unanswered. The module itself is
// shared with Gonorrhoea, which does not ask the question, so the condition sits on an unlabelled
// GROUP around it, not on its items. (It could not sit on the "Unbekannt" box anyway: that has an
// enableWhen of its own, and one item cannot combine "all" and "any".)
// "not none" is spelled out as three alternatives, because `!=` is not satisfied by an unanswered
// question.
RuleSet: RuleSetQrManifestationBeginUnlessNone
* item[=].item[=].item[+].linkId = "manifestationBegin"
* item[=].item[=].item[=].type = #group
* item[=].item[=].item[=].enableWhen[+].question = "manifestationPresent"
* item[=].item[=].item[=].enableWhen[=].operator = #exists
* item[=].item[=].item[=].enableWhen[=].answerBoolean = false
* item[=].item[=].item[=].enableWhen[+].question = "manifestationPresent"
* item[=].item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#373066001
* item[=].item[=].item[=].enableWhen[+].question = "manifestationPresent"
* item[=].item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#261665006
* item[=].item[=].item[=].enableBehavior = #any
* item[=].item[=].item[=].item[+].linkId = "manifestationBeginUnknown"
* item[=].item[=].item[=].item[=].type = #display
* item[=].item[=].item[=].item[=].text = "Onset of manifestation"
* item[=].item[=].item[=].item[=].extension[+].url = $sdc-subQuestionnaire
* item[=].item[=].item[=].item[=].extension[=].valueCanonical = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireManifestationBeginUnknown"

// "Labor" — the analysing laboratory, a SECTION (tab) of its own, inserted directly after the
// "Diagnose und Manifestation" section. Disease-agnostic: Hepatitis C, Mpox and invasive pneumococcal
// disease assemble the identical nine questions.
//
// The level-2 group is created HERE, in the root, and the module (ChEkmQuestionnaireLaboratory) has
// no wrapping group of its own: $assemble replaces the level-3 placeholder with the module's nine
// items, so they land directly in this group — the shape of the Person section. A group in the
// module as well would render a second "Labor" heading inside the "Labor" tab. The group's linkId
// `laboratory` is load-bearing: ExtractedLabOrganization's address context selects it by that
// linkId and reads the lab* items as its direct children.
RuleSet: RuleSetQrLaboratory
* insert RuleSetQrLevel2Group("laboratory", "Laboratory", "Labor", "Laboratoire", "Laboratorio")
* insert RuleSetQrLevel2ShortText("Laboratory", "Labor", "Laboratoire", "Laboratorio")
* insert RuleSetQrLevel3SubQuestionnaire("laboratoryorganization", "Laboratory", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireLaboratory")

// The SAMPLE questions (Entnahmedatum + Material) — an OPT-IN companion to RuleSetQrLaboratory,
// inserted directly after it by the roots whose form asks them, so the "Probe" group becomes a
// sub-heading of the "Labor" tab, after the nine laboratory fields. Today that is invasive
// pneumococcal disease only; the Hepatitis C and Mpox forms have neither row. Targets ChEkmSpecimen,
// not the lab Organization.
RuleSet: RuleSetQrLaboratorySpecimen
* insert RuleSetQrLevel3SubQuestionnaire("laboratoryspecimengroup", "Laboratory: sample", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireLaboratorySpecimen")

// The Entnahmedatum WITHOUT the Material — the alternative to RuleSetQrLaboratorySpecimen, for the
// forms that ask the date only (Chikungunya). Insert one or the other, never both: they share the
// linkId `specimenCollectionDate`. The module is ONE item, so the date lands directly in the "Labor"
// tab, with no "Probe" sub-heading.
RuleSet: RuleSetQrLaboratorySpecimenCollectionDate
* insert RuleSetQrLevel3SubQuestionnaire("laboratoryspecimencollectiondate", "Laboratory: sample collection date", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireLaboratorySpecimenCollectionDate")

// "Dokumentierte Serokonversion" (issue #53) — another OPT-IN companion of RuleSetQrLaboratory,
// inserted after the sample questions by the roots whose form asks it (Chikungunya today).
// The module is ONE item, so the question lands directly in the "Labor" tab, after the sample.
// Targets ChEkmObservationSeroconversion in Composition.section[laboratory].
RuleSet: RuleSetQrLaboratorySeroconversion
* insert RuleSetQrLevel3SubQuestionnaire("laboratoryseroconversion", "Laboratory: seroconversion", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireLaboratorySeroconversion")

RuleSet: RuleSetQrGroupExposure
* insert RuleSetQrLevel2Group("exposure", "Exposure details", "Angaben zur Exposition", "Données relatives à l'exposition", "Dati relativi all'esposizione")
* insert RuleSetQrLevel2ShortText("Exposure", "Exposition", "Exposition", "Esposizione")

RuleSet: RuleSetQrExposureWhere
* insert RuleSetQrLevel3SubQuestionnaire("exposurewhere", "Exposure: where", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireExposureWhere")

// "Wo" for the VECTOR-BORNE forms (issue #37): SEVERAL places, the most likely one first. Inserted
// INSTEAD of RuleSetQrExposureWhere. The repeating group stands HERE, in the root, because its text
// names the incubation period of the disease (12 days before the onset for Chikungunya) and $assemble
// cannot parameterise a module; the two questions of one place come from the shared module. Same
// linkIds as the single place, one `exposureWhere` group per place in the response.
// Extraction: RuleSetExposureWhereVectorBorne.
RuleSet: RuleSetQrExposureWhereVectorBorne(text, text-de-CH, text-fr-CH, text-it-CH)
* insert RuleSetQrLevel3Item("exposureWhere", {text}, {text-de-CH}, {text-fr-CH}, {text-it-CH})
* item[=].item[=].item[=].type = #group
* item[=].item[=].item[=].repeats = true
* item[=].item[=].item[=].item[+].linkId = "exposurewherevectorborne"
* item[=].item[=].item[=].item[=].type = #display
* item[=].item[=].item[=].item[=].text = "Exposure: one place"
* item[=].item[=].item[=].item[=].extension[+].url = $sdc-subQuestionnaire
* item[=].item[=].item[=].item[=].extension[=].valueCanonical = "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireExposureWhereVectorBorne"

RuleSet: RuleSetQrExposureWhen
* insert RuleSetQrLevel3SubQuestionnaire("exposurewhen", "Exposure: when", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireExposureWhen")

// "Wann" for the VECTOR-BORNE forms (issue #39): plus the two travel dates. Inserted INSTEAD of
// RuleSetQrExposureWhen. Extraction: RuleSetEffectiveExposureWhenVectorBorne.
RuleSet: RuleSetQrExposureWhenVectorBorne
* insert RuleSetQrLevel3SubQuestionnaire("exposurewhen", "Exposure: when", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireExposureWhenVectorBorne")

RuleSet: RuleSetQrExposureHow
* insert RuleSetQrLevel3SubQuestionnaire("exposurehow", "Exposure: how", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireExposureHow")

// The Mpox "Wie": the shared one plus the two contact questions of issue #44
// (examples/Mpox/ChEkmQuestionnaireExposureHowMpox.fsh). Inserted INSTEAD of RuleSetQrExposureHow.
RuleSet: RuleSetQrExposureHowMpox
* insert RuleSetQrLevel3SubQuestionnaire("exposurehow", "Exposure: how", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireExposureHowMpox")

// "Verlauf" — the course of the disease. Container for the Hospitalisation group and for "Zustand"
// (Tot / Todesdatum / Todesursache). Only diseases whose form has this section insert it:
// Gonorrhoea has no Verlauf.
RuleSet: RuleSetQrGroupCourse
* insert RuleSetQrLevel2Group("course", "Course of the disease", "Verlauf", "Évolution", "Decorso")
* insert RuleSetQrLevel2ShortText("Course", "Verlauf", "Évolution", "Decorso")

RuleSet: RuleSetQrHospitalisation
* insert RuleSetQrLevel3SubQuestionnaire("hospitalisationgroup", "Hospitalisation", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireHospitalisation")

RuleSet: RuleSetQrDeath
* insert RuleSetQrLevel3SubQuestionnaire("deathgroup", "Death", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireDeath")

// Third launch context, on top of the patient + user contexts every root gets from
// RuleSetQrHeaderSdc: the hospitalisation Encounter, consumed by the initialExpressions in
// ChEkmQuestionnaireHospitalisation. Inserted only by roots that assemble a "Verlauf" section —
// %encounter is not merely unused elsewhere, an expression referencing an unbound environment
// variable is an evaluation error. Insert at the END of the root instance: it appends to the
// Questionnaire's own `extension` array, not to any item.
RuleSet: RuleSetQrLaunchContextEncounter
* extension[+].url = $sdc-launchContext
* extension[=].extension[+].url = "name"
* extension[=].extension[=].valueCoding = $sdc-launchContext-cs#encounter "Encounter"
* extension[=].extension[+].url = "type"
* extension[=].extension[=].valueCode = #Encounter
* extension[=].extension[+].url = "description"
* extension[=].extension[=].valueString = "The hospitalisation Encounter to pre-populate the form with"

// The treating-physician section is a sub-questionnaire placeholder, and $assemble REPLACES the
// placeholder item with the child's items — so its tab label (shortText) cannot live here, it sits on
// the child's own root group in ChEkmQuestionnaireTreatingPhysician.
RuleSet: RuleSetQrGroupTreatingPhysician
* insert RuleSetQrLevel2SubQuestionnaire("treatingPhysician", "Treating physician", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireTreatingPhysician")

// =================================================================================================
// "Impfstatus" (issue #29) — ONE ROW OF THE VACCINATION TABLE, parameterised by vaccination type.
//
// This is the piece that makes the section modular across diseases. SDC's $assemble cannot
// parameterise a sub-questionnaire, so the reuse happens one level down, in FSH: every disease that
// asks about vaccinations builds its own small sub-questionnaire (ChEkmQuestionnaireImmunization<X>)
// by inserting this rule set once per vaccination type. Mpox inserts it twice; a future organism
// inserts it as often as its form has rows, and gets the identical five questions, item controls,
// enableWhen wiring and translations for free.
//
// FIXED ROWS, NOT A REPEATING GROUP. A `repeats = true` group would be disease-agnostic without any
// FSH machinery, but it produces a variable number of Immunization resources, and forms-summary.md
// §8 is explicit that the single-Bundle-template extraction breaks down exactly there: the
// per-instance loop applies to the whole template, not to one `entry`. Fixed rows keep every
// Immunization a plain context-gated Bundle entry, the shape that is already proven by the
// hospitalisation Encounter and the cause-of-death Observation. The reporting form has a fixed list too.
//
// {suffix} is appended to all six linkIds so several rows can live in one questionnaire; it must be
// a bare word (no spaces), e.g. `Smallpox`. NOTE the FSH escaping rule for rule set arguments: `,`
// `(` and `)` must be backslash-escaped inside a parameter value, so the label parameters below use
// an en dash instead of a parenthetical.
//
// The five questions map one-to-one onto ChEkmImmunizationForm; `targetDisease` is NOT a question
// (the row heading is the vaccination type), it is supplied by the extraction template. The row's
// group carries it as its `code` ({targetDisease}, a SNOMED CT code), so the row can be told apart
// outside the extraction template too: the question table (scripts/generate-question-table.py) binds
// %vaccination with it.
RuleSet: RuleSetQrImmunizationRow(suffix, targetDisease, text, text-de-CH, text-fr-CH, text-it-CH)
* item[=].item[+].linkId = "immunization{suffix}"
* insert RuleSetQrLevel2Text({text}, {text-de-CH}, {text-fr-CH}, {text-it-CH})
* item[=].item[=].type = #group
* item[=].item[=].code = $sct#{targetDisease}

// 1. "Geimpft?" (vaccinated?) - yes / no / unknown. "Yes" produces a ChEkmImmunization, "no" and
//    "unknown" a ChEkmObservationVaccinationStatus. Items 2-4 are details OF the
//    vaccination and are enableWhen-gated on "yes", so an answered dose count / date / product implies
//    "yes"; the extraction template relies on that, exactly as the hospitalisation group does.
//    NOT REQUIRED, but PRE-SELECTED to "unknown" (issue #36): FOPH records an unanswered row the same
//    way as "unknown", so the initial value shows the physician what will be reported, and clearing
//    it changes nothing on the wire - the extraction maps a missing answer to "unknown" as well.
* item[=].item[=].item[+].linkId = "immunizationStatus{suffix}"
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmImmunizationForm#ChEkmImmunizationForm.status"
* insert RuleSetQrLevel3Text("Vaccinated?", "Geimpft?", "Vacciné ?", "Vaccinato?")
* item[=].item[=].item[=].type = #choice
* item[=].item[=].item[=].initial.valueCoding = $sct#261665006 "Unknown (qualifier value)"
* item[=].item[=].item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmYesNoUnknown"
* item[=].item[=].item[=].answerValueSet.extension[+].url = $binding-parameter
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "name"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueCode = #useSupplement
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "expression"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueString = "http://fhir.ch/ig/ch-ekm/CodeSystem/ch-ekm-snomed-language-supplement"
* item[=].item[=].item[=].extension[+].url = $questionnaire-itemControl
* item[=].item[=].item[=].extension[=].valueCodeableConcept = $item-control#radio-button
* item[=].item[=].item[=].extension[+].url = $choiceOrientation
* item[=].item[=].item[=].extension[=].valueCode = #horizontal

// 1a. "gemäss: Impfausweis / Anamnese" - the source of information of THIS row (issue #49). Per
//    row, because the Mpox form asks it on each line; the invasive pneumococcal disease form asks it
//    once for the section, but that section has a single row. NOT gated on "yes": the form shows it
//    next to all three answers, and "according to the vaccination record: no" is an answer too. So it
//    reaches the wire on both resource types - Immunization.reportOrigin for "yes",
//    Observation.method for "no" / "unknown" (see RuleSetImmunization.fsh). Optional; unanswered
//    emits nothing. Single choice (radio buttons), although the issue drew check boxes: the target
//    elements hold one concept.
* item[=].item[=].item[+].linkId = "immunizationSource{suffix}"
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmImmunizationForm#ChEkmImmunizationForm.source"
* insert RuleSetQrLevel3Text("Source of information", "Informationsquelle", "Source d'information", "Fonte delle informazioni")
* item[=].item[=].item[=].type = #choice
* item[=].item[=].item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmImmunizationInformationSource"
* item[=].item[=].item[=].answerValueSet.extension[+].url = $binding-parameter
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "name"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueCode = #useSupplement
* item[=].item[=].item[=].answerValueSet.extension[=].extension[+].url = "expression"
* item[=].item[=].item[=].answerValueSet.extension[=].extension[=].valueString = "http://fhir.ch/ig/ch-ekm/CodeSystem/ch-ekm-immunization-origin-language-supplement"
* item[=].item[=].item[=].extension[+].url = $questionnaire-itemControl
* item[=].item[=].item[=].extension[=].valueCodeableConcept = $item-control#radio-button
* item[=].item[=].item[=].extension[+].url = $choiceOrientation
* item[=].item[=].item[=].extension[=].valueCode = #horizontal

// 2. "mit total ___ Dosen". A positive integer: doseNumberPositiveInt cannot be 0, and "0 Dosen"
//    is not an answer this question has — that is what "no" above is for. REQUIRED (issue #36): once
//    "yes" is answered the count must be given; `required` only applies while the item is enabled,
//    so the question itself stays optional.
* item[=].item[=].item[+].linkId = "immunizationDoses{suffix}"
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmImmunizationForm#ChEkmImmunizationForm.doses"
* insert RuleSetQrLevel3Text("Total number of doses", "Total Anzahl Dosen", "Nombre total de doses", "Numero totale di dosi")
* item[=].item[=].item[=].type = #integer
* item[=].item[=].item[=].required = true
* item[=].item[=].item[=].extension[+].url = $minValue
* item[=].item[=].item[=].extension[=].valueInteger = 1
* item[=].item[=].item[=].enableWhen[+].question = "immunizationStatus{suffix}"
* item[=].item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#373066001 "Yes (qualifier value)"

// 3. "Letzte Dosis, Datum" — the date of the LAST dose, not of a single administration.
* item[=].item[=].item[+].linkId = "immunizationLastDose{suffix}"
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmImmunizationForm#ChEkmImmunizationForm.lastDoseDate"
// The comma in the German label must be backslash-escaped: this insert sits INSIDE a rule set
//    body, where `,` still separates the nested rule set's arguments.
* insert RuleSetQrLevel3Text("Date of the last dose", "Letzte Dosis\, Datum", "Date de la dernière dose", "Data dell'ultima dose")
* item[=].item[=].item[=].type = #date
* item[=].item[=].item[=].enableWhen[+].question = "immunizationStatus{suffix}"
* item[=].item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#373066001 "Yes (qualifier value)"

// 4. "mit Impfstoff: Markenname". OPEN choice against the Swiss vaccine (brand) list — the same
//    value set CHCoreImmunization already binds `vaccineCode` to — so a brand that is on the list
//    comes back coded, and anything else comes back as the typed string. Rendered as an
//    autocomplete rather than a drop-down: the value set holds ~215 brands, which is far too many
//    to scroll. Extraction handles both answer shapes plus "unanswered"; see RuleSetImmunizationRow.
//    (No `useSupplement` here, unlike every other coded item: these are brand names, not clinical
//    concepts, and they are not translated.)
* item[=].item[=].item[+].linkId = "immunizationVaccine{suffix}"
* item[=].item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmImmunizationForm#ChEkmImmunizationForm.vaccine"
* insert RuleSetQrLevel3Text("Vaccine — brand name", "Impfstoff — Markenname", "Vaccin — nom de marque", "Vaccino — nome commerciale")
* item[=].item[=].item[=].type = #open-choice
* item[=].item[=].item[=].answerValueSet = "http://fhir.ch/ig/ch-vacd/ValueSet/ch-vacd-vaccines-vs"
* item[=].item[=].item[=].extension[+].url = $questionnaire-itemControl
* item[=].item[=].item[=].extension[=].valueCodeableConcept = $item-control#autocomplete
* item[=].item[=].item[=].enableWhen[+].question = "immunizationStatus{suffix}"
* item[=].item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].item[=].enableWhen[=].answerCoding = $sct#373066001 "Yes (qualifier value)"

// The Impfstatus tab. A LEVEL-2 placeholder (like the treating physician, unlike the two-child
// "Verlauf"): the section has exactly one sub-questionnaire, so the child's own root group can BE
// the tab once $assemble replaces the placeholder with it — which is why the tab label (shortText)
// sits on the child's root group, not here. Assembled shape:
//   mpox-form > immunization > immunizationSmallpox > immunizationStatusSmallpox …
RuleSet: RuleSetQrGroupImmunizationMpox
* insert RuleSetQrLevel2SubQuestionnaire("immunization", "Immunisation status", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireImmunizationMpox")

// The same placeholder for the invasive pneumococcal disease form, whose Impfstatus section has a
// single row (Pneumokokkenimpfung). Assembled shape:
//   invasivepneumococcaldisease-form > immunization > immunizationPneumococcal > immunizationStatusPneumococcal …
RuleSet: RuleSetQrGroupImmunizationInvasivePneumococcalDisease
* insert RuleSetQrLevel2SubQuestionnaire("immunization", "Immunisation status", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireImmunizationInvasivePneumococcalDisease")

// The same placeholder for the VECTOR-BORNE forms (issue #53), whose Impfstatus section has the same
// five rows on every page — hence one shared child (questionnnaire/ChEkmQuestionnaireImmunizationVectorBorne.fsh)
// rather than one per disease. Assembled shape:
//   chikungunya-form > immunization > immunizationChikungunya > immunizationStatusChikungunya …
RuleSet: RuleSetQrGroupImmunizationVectorBorne
* insert RuleSetQrLevel2SubQuestionnaire("immunization", "Immunisation status", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireImmunizationVectorBorne")

// "Krankheitsverlauf" for Hepatitis C — a LEVEL-3 child of the "Diagnose und Manifestation"
// section, inserted after RuleSetQrManifestationBeginUnknown, as the last item of that section. Disease-
// SPECIFIC (the answer list is ChEkmHepatitisCCourseOfDisease), hence the name and the child living
// next to the Hepatitis C examples rather than in input/fsh/questionnnaire/. The answer is NOT
// extracted into a resource; it travels in the disease-specific QuestionnaireResponse the document
// carries — see ChEkmQuestionnaireHepatitisCCourseOfDisease.fsh.
RuleSet: RuleSetQrCourseOfDiseaseHepatitisC
* insert RuleSetQrLevel3SubQuestionnaire("courseofdisease", "Course of the disease", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireHepatitisCCourseOfDisease")

// "Diagnose im Rahmen einer Blutspende" for Hepatitis C — a LEVEL-3 child of the "Diagnose und
// Manifestation" section, inserted FIRST, before the manifestations. The second disease-specific
// module of the form; NOT extracted into a resource either — see
// ChEkmQuestionnaireHepatitisCBloodDonation.fsh.
RuleSet: RuleSetQrBloodDonationHepatitisC
* insert RuleSetQrLevel3SubQuestionnaire("blooddonation", "Diagnosis from blood donation", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireHepatitisCBloodDonation")

// "Berufliche Tätigkeit" for Mpox (issue #48) — a LEVEL-3 child of the "Exposition" section, inserted
// LAST, after "Nach Manifestationsbeginn". Extracted into a component of the Exposure — see
// ChEkmQuestionnaireMpoxOccupationalActivity.fsh.
RuleSet: RuleSetQrOccupationalActivityMpox
* insert RuleSetQrLevel3SubQuestionnaire("occupationalactivity", "Occupational activity", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireMpoxOccupationalActivity")

// "Nach Manifestationsbeginn: Enger Personenkontakt" for Mpox (issue #43) — a LEVEL-3 child of the
// "Exposition" section, inserted after "Wie". Disease-specific and NOT extracted into a
// resource — see ChEkmQuestionnaireMpoxCloseContact.fsh.
RuleSet: RuleSetQrCloseContactMpox
* insert RuleSetQrLevel3SubQuestionnaire("closecontact", "Close contact after the onset of the manifestation", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireMpoxCloseContact")

// =================================================================================================
// "Vorangegangene Erkrankung(en)" (issue #53) — ONE ROW of the previous-illness block, parameterised
// by illness, the Impfstatus row pattern again (RuleSetQrImmunizationRow): a module inserts it once
// per illness its form asks about (ChEkmQuestionnairePreviousIllnessVectorBorne: six).
//
// The form row is "Dengue-Fieber: ☐ ja, Jahr: ____":
//   previousIllnessStatus{suffix}  check box "Ja"          -> a ChEkmConditionPreviousIllness exists
//   previousIllnessYear{suffix}    integer, the year        -> Condition.onsetDateTime (YYYY)
// No "nein" / "unbekannt": a row that is not ticked is not reported. The year is enabled only while
// "ja" is ticked, so an answered year implies the illness; the extraction relies on that.
//
// {code} is the illness (SNOMED CT), carried as the `code` of both items — it identifies the row, the
// way the target disease identifies a vaccination row, and the question table
// (scripts/generate-question-table.py) binds %targetDisease with it for %previousIllness.
// {suffix} is appended to the linkIds so the rows can share one questionnaire; a bare word.
RuleSet: RuleSetQrPreviousIllnessRow(suffix, code, text, text-de-CH, text-fr-CH, text-it-CH)
// ONE row, FLAT in the tab (no group card per illness): the illness in the label column and ONE tick
// box labelled "Ja" ("Dengue-Fieber  [ ] Ja"), like the "Ja" of the Impfstatus rows; "Jahr" follows
// directly, shown once the box is ticked. Both items carry the illness as `code`, which the question
// table reads as %targetDisease; the extraction template supplies it as Condition.code.
// A `choice` with ONE option (ChEkmYes, sct#373066001) and the `check-box` control, not a boolean:
// Smart Forms draws a boolean either as "( ) Ja ( ) Nein" radio buttons (a "nein" the extraction
// would drop) or, with check-box, as a bare box whose label is screen-reader only. The one-option
// choice shows "Ja" / "Oui" / "Sì" next to the box (the ChEkmQuestionnaireManifestationBeginUnknown
// idiom). Unticking removes the answer; only the ticked "Ja" produces a Condition.
* item[=].item[+].linkId = "previousIllnessStatus{suffix}"
* item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmPreviousIllnessForm#ChEkmPreviousIllnessForm.previousIllness"
* insert RuleSetQrLevel2Text({text}, {text-de-CH}, {text-fr-CH}, {text-it-CH})
* item[=].item[=].type = #choice
* item[=].item[=].answerValueSet = "http://fhir.ch/ig/ch-ekm/ValueSet/ChEkmYes"
* item[=].item[=].answerValueSet.extension[+].url = $binding-parameter
* item[=].item[=].answerValueSet.extension[=].extension[+].url = "name"
* item[=].item[=].answerValueSet.extension[=].extension[=].valueCode = #useSupplement
* item[=].item[=].answerValueSet.extension[=].extension[+].url = "expression"
* item[=].item[=].answerValueSet.extension[=].extension[=].valueString = "http://fhir.ch/ig/ch-ekm/CodeSystem/ch-ekm-snomed-language-supplement"
* item[=].item[=].extension[+].url = $questionnaire-itemControl
* item[=].item[=].extension[=].valueCodeableConcept = $item-control#check-box
* item[=].item[=].code = $sct#{code}
* item[=].item[+].linkId = "previousIllnessYear{suffix}"
* item[=].item[=].definition = "http://fhir.ch/ig/ch-ekm/StructureDefinition/ChEkmPreviousIllnessForm#ChEkmPreviousIllnessForm.year"
* insert RuleSetQrLevel2Text("Year", "Jahr", "Année", "Anno")
* item[=].item[=].type = #integer
* item[=].item[=].code = $sct#{code}
* item[=].item[=].extension[+].url = $minValue
* item[=].item[=].extension[=].valueInteger = 1900
* item[=].item[=].enableWhen[+].question = "previousIllnessStatus{suffix}"
* item[=].item[=].enableWhen[=].operator = #=
* item[=].item[=].enableWhen[=].answerCoding = $sct#373066001

// The previous-illness tab of the vector-borne forms: a LEVEL-2 placeholder, like the Impfstatus
// one — the child's own root group becomes the tab, which is why its tab label (shortText) sits on
// the child. Assembled shape:
//   chikungunya-form > previousIllness > previousIllnessStatusDengue, previousIllnessYearDengue, …
RuleSet: RuleSetQrGroupPreviousIllnessVectorBorne
* insert RuleSetQrLevel2SubQuestionnaire("previousIllness", "Previous illnesses", "http://fhir.ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnairePreviousIllnessVectorBorne")
