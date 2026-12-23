Logical: ChEkmExposureForm
Parent: Base
Title: "CH EKM Form: Exposure"
Description: "Logical model for the form section 'Exposure' (German form: 'Exposition'). One element per form item."

// Wo on the structured level we will not have inland/ausland as separate checkbox items (discussed June 1st)
// The RENDERED form follows suit (https://github.com/ahdis/ch-ekm/issues/26): a single mandatory
// country dropdown with Switzerland and Liechtenstein at the top - no "CH/LI" check-box next to an
// "Ausland" dropdown, and never a combination of two countries. The place is always a country CODE.
* where 0..1 Base "Wo"
  * country 0..1 CodeableConcept "Land"
  // The value set carries sct#261665006 "Unknown" alongside the ISO 3166 countries because the form
  // field is mandatory. That answer is not a country: on extraction it leaves Address.country empty
  // and puts a data-absent-reason on the `_country` element (see RuleSetExposureWhere).
  * country from ChEkmCountryCodesInclUnknown (required)
  // Rendered as ONE `open-choice` widget: a free text entry whose only predefined option is
  // sct#261665006 "Unknown". There is deliberately NO separate `unknown` element next to it - each
  // of the two "Wo" questions carries its own unknown answer, and both are expressed as a
  // data-absent-reason on the element they belong to (here `_city`, see RuleSetExposureWhere).
  * preciseLocation 0..1 string "Precise location (in Switzerland/Liechtenstein or abroad), or explicitly reported as unknown; optional"

// Wann - two form items (see https://github.com/ahdis/ch-ekm/issues/25). The second one is only
// asked when the first is unanswered: the last entry into Switzerland is a proxy for the exposure
// window (the person was abroad up to that date), not the point of infection itself, hence a
// separate element rather than a second way to fill `exposureDate`.
* when 0..1 Base "Wann"
  * exposureDate 0..1 dateTime "Most probable point in time of infection. May be a partial date (year / year-month)."
//  * lastEntryDate 0..1 dateTime "Date of the last entry into Switzerland - only asked when the most probable point in time of infection is unknown"

Mapping: ExposureFormToExposure
Source: ChEkmExposureForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-exposure"
Id: exposure-form-to-exposure
Title: "Exposure Form to CH EKM Exposure"
* -> "%exposure" "Maps the form section to the ChEkmExposure profile (Composition.section[social-history])" #text/fhirpath
* where.country -> "%exposure.extension(%exposureAddress).value.country" "The answered country as an ISO 3166 code" #text/fhirpath
* where.country -> "%exposure.extension(%exposureAddress).value.country.extension(%codedString).value" "The same country as a Coding (iso21090-codedString), Address.country itself being a plain string" #text/fhirpath
* where.country -> "%exposure.extension(%exposureAddress).value.country.extension(%dar).value" "Unknown: no country string is written, the country element carries data-absent-reason = asked-unknown" #text/fhirpath
* where.preciseLocation -> "%exposure.extension(%exposureAddress).value.city" "The entered free text" #text/fhirpath
* where.preciseLocation -> "%exposure.extension(%exposureAddress).value.city.extension(%dar).value" "Unknown: no city string is written, the city element carries data-absent-reason = asked-unknown; the answered country is kept alongside it" #text/fhirpath
* when.exposureDate -> "%exposure.effective.ofType(dateTime)" "Most probable point in time of infection" #text/fhirpath
// * when.lastEntryDate -> "%exposure.component.where(code.coding.code = '161097008').value" "When the point in time of infection is unknown - date of the last entry into Switzerland" #text/fhirpath

// ---------------------------------------------------------------------------------------------------
// The "Wo" / "Wann" of the VECTOR-BORNE forms (Chikungunya today). A model of its own and not a child of
// ChEkmExposureForm, because it asks for SEVERAL places (issue #37) and a child cannot widen `where 0..1`.
// ---------------------------------------------------------------------------------------------------
Logical: ChEkmExposureVectorBorneForm
Parent: Base
Title: "CH EKM Form: Exposure (vector-borne diseases)"
Description: "Logical model for the form section 'Exposure' (German form: 'Exposition') of the vector-borne diseases. Unlike the other forms it asks for several places of infection, the most likely one first. One element per form item."
Characteristics: #can-be-target

* where 0..* Base "Wo: the places of infection, the most likely one first"
  * country 0..1 CodeableConcept "Land"
  * country from ChEkmCountryCodesInclUnknown (required)
  * preciseLocation 0..1 string "Precise location (in Switzerland/Liechtenstein or abroad), or explicitly reported as unknown; optional"
* when 0..1 Base "Wann"
  * exposureDate 0..1 dateTime "Most probable point in time of infection. May be a partial date (year / year-month)."
  * departureDate 0..1 dateTime "Date of the last departure abroad. May be a partial date; independent of the other dates."
  * entryDate 0..1 dateTime "Date of entry into Switzerland or Liechtenstein. May be a partial date; independent of the other dates."

Mapping: ExposureVectorBorneFormToExposure
Source: ChEkmExposureVectorBorneForm
Target: "http://fhir.ch/ig/ch-ekm/StructureDefinition/ch-ekm-exposure"
Id: exposure-vectorborne-form-to-exposure
Title: "Exposure Form (vector-borne diseases) to CH EKM Exposure"
* -> "%exposure" "Maps the form section to the ChEkmExposure profile (Composition.section[social-history])" #text/fhirpath
* where -> "%exposure.extension(%exposureAddress)" "One exposure address per place, in the order of the form: the first is the most likely one" #text/fhirpath
* where.country -> "%exposure.extension(%exposureAddress).value.country" "The answered country of each place as an ISO 3166 code" #text/fhirpath
* where.country -> "%exposure.extension(%exposureAddress).value.country.extension(%codedString).value" "The same country as a Coding (iso21090-codedString), Address.country itself being a plain string" #text/fhirpath
* where.country -> "%exposure.extension(%exposureAddress).value.country.extension(%dar).value" "Unknown: no country string is written, the country element of this place carries data-absent-reason = asked-unknown" #text/fhirpath
* where.preciseLocation -> "%exposure.extension(%exposureAddress).value.city" "The entered free text, in the address of the same place as the country" #text/fhirpath
* where.preciseLocation -> "%exposure.extension(%exposureAddress).value.city.extension(%dar).value" "Unknown: no city string is written, the city element of this place carries data-absent-reason = asked-unknown" #text/fhirpath
* when.exposureDate -> "%exposure.effective.ofType(dateTime)" "Most probable point in time of infection" #text/fhirpath
* when.departureDate -> "%exposure.component.where(code.coding.code = 'date-of-departure').value" "Date of the last departure abroad" #text/fhirpath
* when.entryDate -> "%exposure.component.where(code.coding.code = '161097008').value" "Date of entry into Switzerland or Liechtenstein; says nothing about the point in time of infection" #text/fhirpath
