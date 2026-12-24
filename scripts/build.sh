#!/usr/bin/env bash
#
# Build the whole IG from the FSH sources, every generated file in the order it depends on:
#
#   1. scripts/assemble.sh             sushi + $assemble of every modular root questionnaire, and the
#                                      per-language (de-CH / fr-CH / it-CH) forms
#   2. scripts/extract-<disease>.sh    $extract of each disease's example QuestionnaireResponse into
#                                      the example documents (input/resources/Bundle-ChEkm*-extracted.json)
#   3. scripts/pdf/generate_pdf.py     the fillable one-page PDF forms (input/images/ch-ekm-form-*.pdf) from the
#                                      de / fr / it forms of step 1 and the layout files in input/pdf/, and the list of
#                                      what is on each form (input/pdf/elements/)
#   4. scripts/generate-question-table.py
#                                      the "Questions" page and ch-ekm-questions.csv / .xlsx, with the lists of
#                                      step 3, checked against the documents of step 2 (report:
#                                      temp/question-table-report.md)
#   5. IG Publisher                    output/, incl. output/qa.html and output/package.tgz
#
# Each step reads what the previous one wrote, so run them in this order (README.md lists which
# steps a smaller change needs). The overview figures on profiles.md are NOT regenerated here: they
# are drawn by hand-placed coordinates, see scripts/generate-overview-svgs.py.
#
# The Publisher jar is the first of: $PUBLISHER_JAR, input-cache/publisher.jar, the one shipped with
# the VS Code FHIR Tools extension.
#
# Step 3 needs the Python packages of scripts/pdf/requirements.txt. It uses the first of: $PDF_PYTHON,
# .venv/bin/python, python3.
#
# Usage:
#   ./scripts/build.sh                 everything
#   ./scripts/build.sh --no-publisher  steps 1-4 only (all generated files, no output/)
#   ./scripts/build.sh --upload        also publish the per-language forms to the Forms Server
#                                      (passed on to assemble.sh; deploy.sh uses this)
#
set -euo pipefail

# Run from the repo root regardless of where the script is invoked from.
cd "$(dirname "$0")/.."

PUBLISH=1
ASSEMBLE_ARGS=()
for arg in "$@"; do
  case "$arg" in
    --no-publisher) PUBLISH=0 ;;
    --upload) ASSEMBLE_ARGS+=(--upload) ;;
    *) echo "unknown option: $arg"; exit 1 ;;
  esac
done

step() {
  echo
  echo "=============================================================================="
  echo "$1"
  echo "=============================================================================="
}

PDF_PYTHON="${PDF_PYTHON:-}"
if [ -z "$PDF_PYTHON" ]; then
  PDF_PYTHON=python3
  if [ -x .venv/bin/python ]; then PDF_PYTHON=.venv/bin/python; fi
fi
if ! "$PDF_PYTHON" -c "import reportlab, pypdf, pdfminer, yaml" 2>/dev/null; then
  echo "ERROR: $PDF_PYTHON lacks the packages for the PDF forms. Install them once with"
  echo "  python3 -m venv .venv && .venv/bin/pip install -r scripts/pdf/requirements.txt"
  exit 1
fi

step "1/5 Assemble the questionnaires (sushi + \$assemble)"
scripts/assemble.sh "${ASSEMBLE_ARGS[@]+"${ASSEMBLE_ARGS[@]}"}"

step "2/5 Extract the example documents"
for script in scripts/extract-*.sh; do
  echo
  echo "--- $script"
  "$script"
done

step "3/5 PDF forms"
"$PDF_PYTHON" scripts/pdf/generate_pdf.py

step "4/5 Question table"
python3 scripts/generate-question-table.py

if [ "$PUBLISH" -eq 0 ]; then
  echo
  echo "OK: generated files are up to date (IG Publisher skipped)"
  exit 0
fi

JAR="${PUBLISHER_JAR:-}"
if [ -z "$JAR" ] && [ -f input-cache/publisher.jar ]; then
  JAR=input-cache/publisher.jar
fi
if [ -z "$JAR" ]; then
  JAR=$(ls -d "$HOME"/.vscode/extensions/yannick-lagger.vscode-fhir-tools-*/publisher.jar 2>/dev/null | tail -1 || true)
fi
if [ -z "$JAR" ] || [ ! -f "$JAR" ]; then
  echo "ERROR: no IG Publisher jar found — set PUBLISHER_JAR"
  exit 1
fi

step "5/5 IG Publisher ($JAR)"
java -jar "$JAR" -ig ig.ini
jq -r '"QA: \(.errs) errors, \(.warnings) warnings, \(.hints) hints — see output/qa.html"' output/qa.json
