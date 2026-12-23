
Invariant: name-initials
Description: "a name with initials"
Severity: #error
Expression: "given.exists() and given.first().exists() and (''+given.first()).length() = 1 and family.exists() and (''+family).length() = 1"

Invariant: ch-ekm-dateTime
Description: "At least the format YYYY-MM-DD is required."
Severity: #error
Expression: "$this.toString().length() >= 10"

// Taken over from CH ELM (ch-elm-patient-birthdate, ../ch-elm input/fsh/invariants.fsh), same expression.
// It sits on the DOCUMENT, not on the Patient, because it compares against Bundle.timestamp, which a
// Patient cannot see. The three branches compare at the precision the birth date was given in (year,
// year-month, full date). A valueless birthDate (data-absent-reason, or an $extract template that only
// carries the templateExtractValue directive) is skipped by `hasValue()`.
Invariant: ch-ekm-patient-birthdate
Description: "If a Patient entry has a birthDate set, it must be >= 1900-01-01 and before the Bundle's creation date (timestamp)."
Severity: #error
Expression: "entry.resource.ofType(Patient).where(birthDate.exists() and birthDate.hasValue()).all(birthDate >= @1900-01-01 and ((birthDate.toString().length()=4 and birthDate <= %resource.timestamp.toString().substring(0,4).toDateTime()) or (birthDate.toString().length()=7 and birthDate <= %resource.timestamp.toString().substring(0,7).toDateTime()) or (birthDate.toString().length()=10 and birthDate <= %resource.timestamp.toString().substring(0,10).toDateTime())))"


// Issue #39. Partial dates: `<` on dates of different precision is EMPTY when it cannot be decided (2026-11
// against 2026-11-10), and an empty criterion takes the `iif` branch "ok"; the same holds for a missing
// date and for the valueless ones of an $extract template. A warning and not an error: a typing mistake
// must not stop a report, and a person can leave again after the reported entry.
Invariant: ch-ekm-exposure-travel-dates
Description: "The date of entry into Switzerland or Liechtenstein should not be before the date of the last departure abroad."
Severity: #warning
Expression: "iif(component.where(code.coding.where(code = '161097008').exists()).value.ofType(dateTime) < component.where(code.coding.where(code = 'date-of-departure').exists()).value.ofType(dateTime), false, true)"

// Issue #36: FOPH requires the number of doses whenever a vaccination was given. R4 makes
// doseNumber[x] 1..1, but a valueless primitive carrying only a data-absent-reason would satisfy that;
// this rules it out. Sits on ChEkmImmunization.protocolApplied.doseNumberPositiveInt.
Invariant: ch-ekm-immunization-dose-count
Description: "The total number of doses must be given: a vaccination that took place always states its dose count, never a data-absent-reason."
Severity: #error
Expression: "hasValue()"


// The response the Hepatitis C document carries answers the DISEASE-SPECIFIC questionnaire, not the
// reporting form: it holds only the form questions without a FHIR target, so validated against the
// form every required question it does not hold would be reported missing. Either the assembled
// questionnaire or the language variant of the form that was filled in (-de-CH / -fr-CH / -it-CH):
// the copied items keep that form's `text`, which must match the named questionnaire's. A versioned
// canonical (`…|0.0.1`) passes too. Character classes instead of `\.` / `\|`, which would need a
// second level of escaping in the FHIRPath string.
//
// GUARDED ON `questionnaire.hasValue()`, and that guard is not cosmetic: the SDC $extract template
// (ExtractedQuestionnaireResponseHepatitisC) is itself a QuestionnaireResponse that has to conform
// to this profile, and it can name no questionnaire — a template that named one would have its
// placeholder linkIds validated against that questionnaire's items, and any placeholder it could use
// is either absent from the form (12 errors) or a que-2 duplicate of it (5 errors). Every REAL
// response names the questionnaire it answers, so the guard is open for all of them.
//
// `hasValue()`, NOT `exists()`. The template's `questionnaire` is a value-less carrier — the JSON
// has `_questionnaire` with the extraction extension and no `questionnaire` — and that element node
// DOES exist as far as FHIRPath is concerned, so `exists()` opens the guard and the template fails
// its own invariant. It fails silently, too: the profile is reached through the `$this.resolve()`
// slice discriminator on Composition.section[diagnosis].entry, so the only symptom is the diagnosis
// entry no longer matching its slice, which takes the Composition out of conformance and shows up
// as "Slice 'Bundle.entry:Composition': a matching slice is required, but not found" on the
// template Bundle. `hasValue()` asks the question actually meant: is there a canonical here.
//
// There is deliberately NO invariant requiring an answer: both disease-specific questions
// (Krankheitsverlauf, Blutspende) are optional on the form (ChEkmHepatitisCManifestationForm,
// `0..*` / `0..1`), and the $extract template leaves a response with no answer out of the document.
Invariant: ch-ekm-qr-hepatitisc-questionnaire
Description: "A response that names the questionnaire it answers must name the disease-specific Hepatitis C questionnaire (ChEkmQuestionnaireHepatitisCDiseaseSpecificAssembled or its language variant ChEkmQuestionnaireHepatitisCDiseaseSpecific-de-CH / -fr-CH / -it-CH), not the reporting form."
Severity: #error
Expression: "questionnaire.hasValue() implies questionnaire.matches('^http://fhir[.]ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireHepatitisCDiseaseSpecific(Assembled|-(de|fr|it)-CH)([|].*)?$')"

// The same for the Mpox disease-specific response (issue #43); no answer is required either — the
// close-contact question is optional on the form.
Invariant: ch-ekm-qr-mpox-questionnaire
Description: "A response that names the questionnaire it answers must name the disease-specific Mpox questionnaire (ChEkmQuestionnaireMpoxDiseaseSpecificAssembled or its language variant ChEkmQuestionnaireMpoxDiseaseSpecific-de-CH / -fr-CH / -it-CH), not the reporting form."
Severity: #error
Expression: "questionnaire.hasValue() implies questionnaire.matches('^http://fhir[.]ch/ig/ch-ekm/Questionnaire/ChEkmQuestionnaireMpoxDiseaseSpecific(Assembled|-(de|fr|it)-CH)([|].*)?$')"

// ChEkmExtractTransaction: the DocumentReference must point at the document stored in the SAME
// transaction — by location (attachment.url = the document entry's fullUrl, which the server rewrites
// to the document's new id) and by identity (masterIdentifier = Bundle.identifier, which survives).
Invariant: ch-ekm-docref-document
Description: "The DocumentReference's content.attachment.url is the document entry's fullUrl and its masterIdentifier is the document Bundle's identifier."
Severity: #error
Expression: "entry.where(resource is DocumentReference).resource.content.attachment.url = entry.where(resource is Bundle).fullUrl and entry.where(resource is DocumentReference).resource.masterIdentifier.value = entry.where(resource is Bundle).resource.identifier.value"

// ChEkmDocumentReference: subject and author point at resources on the server the report is stored on,
// which a validator cannot resolve — so `only Reference(...)` alone is never checked (verified: a
// PractitionerRole/... author passes it). These check the literal reference instead.
Invariant: ch-ekm-docref-subject-patient
Description: "The subject is a literal reference to a Patient."
Severity: #error
Expression: "reference.matches('(^|/)Patient/[^/]+(/_history/[^/]+)?$')"

Invariant: ch-ekm-docref-author-practitioner
Description: "The author is a literal reference to a Practitioner (not the PractitionerRole of the SMART user)."
Severity: #error
Expression: "reference.matches('(^|/)Practitioner/[^/]+(/_history/[^/]+)?$')"

// Taken over from CH ELM (ch-elm-resolveableurl, PublishDocumentReference), same expression: the
// attachment of ChEkmPublishDocumentReference points to the contained document Bundle.
Invariant: ch-ekm-resolveableurl
Description: "Must resolve to the contained bundle."
Severity: #error
Expression: "url.exists() and url.resolve()"
