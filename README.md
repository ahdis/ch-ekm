# CH EKM (R4)
FHIR® Implementation Guide for the EKM (Elektronische klinische Meldung) of the Swiss Federal Office of Public Health (FOPH).

* [CI Build](https://build.fhir.org/ig/ahdis/ch-ekm/branches/master/index.html)

## Terminology handling

Terminology is handled by the FOPH directly on the ABN environment.

The current ValueSets and CodeSystems are pulled from the ABN environment API and copied into the `input/resources` folder.

## Building

The IG is built from the FSH sources in `input/fsh/`. Several files in `input/` are generated from
them and committed: the assembled and per-language questionnaires, the extracted example documents
and the question table. They have to be regenerated in this order, because each step reads what the
previous one wrote:

1. `scripts/assemble.sh`: SUSHI and `$assemble` of every modular questionnaire, and the
   per-language (de-CH / fr-CH / it-CH) forms
2. `scripts/extract-<disease>.sh`: `$extract` of the example QuestionnaireResponses into the
   example documents (`input/resources/Bundle-ChEkm*-extracted.json`)
3. `python3 scripts/generate-question-table.py`: the "Questions" page and
   `ch-ekm-questions.csv` / `.xlsx`; it checks every mapping against the documents of step 2 and
   writes a report to `temp/question-table-report.md`
4. IG Publisher: `output/`, then check the error count in `output/qa.html`

`./scripts/build.sh` runs all four (`--no-publisher` stops after step 3), and `./scripts/deploy.sh`
runs it and then updates the test environment (Forms Server and matchbox).

A smaller change needs fewer steps:

| You changed | Run |
| --- | --- |
| Profiles, extensions, terminology, examples | `sushi .`, then the IG Publisher |
| A logical model mapping | `sushi .`, `generate-question-table.py`, the IG Publisher |
| A sub-questionnaire, a questionnaire rule set or a disease root | `./scripts/build.sh` |
| An extraction template or an example QuestionnaireResponse | `sushi .`, the `extract-*.sh` scripts, `generate-question-table.py`, the IG Publisher |
| A reference, section or entry the overview figures on `profiles.md` show | edit and run `scripts/generate-overview-svgs.py`, then the IG Publisher |
| Anything, and the test environment has to follow | `./scripts/deploy.sh` |

The questionnaire scripts need Node.js: run `npm install` once in `scripts/assemble` and
`scripts/extract`. Pre-population (`scripts/populate-*.sh`) also needs a local HAPI FHIR server, see
`AGENTS.md`.
