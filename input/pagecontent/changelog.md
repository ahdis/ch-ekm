All significant changes to this FHIR implementation guide are documented on this page.

### (2026-12-23)
* [#38](https://github.com/ahdis/ch-ekm/issues/38): The forms with a list of manifestations (Hepatitis C, invasive pneumococcal disease, Mpox, Chikungunya) first ask whether manifestations are present: yes / none / unknown. The list is shown for "yes"; "none" and "unknown" are reported as a code in `Condition.evidence.code`. For "none" the onset is neither asked nor reported.
* [#37](https://github.com/ahdis/ch-ekm/issues/37): The forms of the vector-borne diseases (Chikungunya) ask for several places of infection, the most likely one first. Each place is one `extension[exposureAddress]` of the Exposure, in this order; the extension is now `0..*` in `ChEkmExposure` and stays `0..1` for Gonorrhoea and Mpox.
* [#39](https://github.com/ahdis/ch-ekm/issues/39): The forms of the vector-borne diseases (Chikungunya) also ask for the date of the last departure abroad and the date of entry into Switzerland or Liechtenstein, both optional and independent of the most probable date of infection. The entry is `component[dateOfEntry]` of the Exposure, the departure the new `component[dateOfDeparture]`.
* [#40](https://github.com/ahdis/ch-ekm/issues/40): Mpox: "Sore throat" (`sct#162397003`) added to the manifestations.
* Draft [PDF forms](questionnaire.html#pdf-forms) (German, French and Italian, fillable, one page per disease), generated from the Questionnaires. The table on the [Questions](questions.html) page and its downloads show which questions are on them.

### (2026-01-27)
* [#2](https://github.com/ahdis/ch-ekm/issues/2): Adapted template 
