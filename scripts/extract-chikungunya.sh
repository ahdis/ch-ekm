#!/usr/bin/env bash
#
# SDC template-based $extract for the Chikungunya testcase (issue #53).
#
# Pipeline:  sushi .  ->  ./scripts/assemble-chikungunya.sh  ->  this script
#
# Runs the CSIRO/aehrc reference $extract (@aehrc/sdc-template-extract) on the Chikungunya
# QuestionnaireResponse using the FSH-authored Bundle template (ChEkmDocumentChikungunyaTemplate),
# producing a document Bundle conforming to Profile: ChEkmDocumentChikungunya.
#
# Chikungunya-specific coverage (see ChEkmQuestionnaireResponseChikungunya for the full list):
#   * Vorangegangene Erkrankung(en): Dengue with a year, Zika without -> two
#     ChEkmConditionPreviousIllness in section[past-illness], the other four rows nothing.
#   * Dokumentierte Serokonversion "ja" -> ChEkmObservationSeroconversion in section[laboratory].
#   * Impfstatus, five rows: Dated (Chikungunya), No (Dengue), Undated with a picked brand (FSME),
#     Unknown answered (Gelbfieber) and Unknown unanswered (Japanische Enzephalitis).
#   * Probe with the date only (Specimen without type); hospitalisation "ja" for another reason.
#
# Usage:
#   ./scripts/extract-chikungunya.sh [QUESTIONNAIRE_JSON] [QR_JSON] [OUT_JSON] [TX_OUT_JSON]
set -euo pipefail
cd "$(dirname "$0")/.."

ASSEMBLED="input/resources/Questionnaire-ChEkmQuestionnaireChikungunyaAssembled.json"
ROOT="fsh-generated/resources/Questionnaire-ChEkmQuestionnaireChikungunya.json"
DEFAULT_Q="$ROOT"
[ -f "$ASSEMBLED" ] && DEFAULT_Q="$ASSEMBLED"

Q="${1:-$DEFAULT_Q}"
QR="${2:-fsh-generated/resources/QuestionnaireResponse-ChEkmQuestionnaireResponseChikungunya.json}"
OUT="${3:-input/resources/Bundle-ChEkmDocumentChikungunya-extracted.json}"
TX_OUT="${4:-input/resources/Bundle-ChEkmTransactionChikungunya-extracted.json}"

for f in "$Q" "$QR"; do
  [ -f "$f" ] || { echo "ERROR: $f not found. Run 'sushi .' first."; exit 1; }
done

if [ ! -d scripts/extract/node_modules ]; then
  echo "Installing @aehrc/sdc-template-extract ..."
  (cd scripts/extract && npm install --silent)
fi

echo "Questionnaire:         $Q"
echo "QuestionnaireResponse: $QR"
echo

node scripts/extract/extract.cjs "$Q" "$QR" "$OUT" "$TX_OUT"

if command -v jq >/dev/null 2>&1; then
  BUNDLE_ID="$(basename "$OUT" .json)"; BUNDLE_ID="${BUNDLE_ID#Bundle-}"
  tmp="$(mktemp)"
  jq --arg id "$BUNDLE_ID" '{resourceType, id: $id} + del(.id)' "$OUT" > "$tmp" && mv "$tmp" "$OUT"
fi

echo
echo "Extracted document Bundle: $OUT"
command -v jq >/dev/null 2>&1 && jq -r '
  "  type: \(.type)",
  "  entries:",
  (.entry[] | "    - \(.resource.resourceType) \(.fullUrl)")
' "$OUT" || true

if command -v jq >/dev/null 2>&1; then
  echo
  echo "Condition.evidence (expect THREE: Fever, Pain of multiple joints, Other with text 'Konjunktivitis'):"
  jq -r '([.entry[].resource | select(.resourceType == "Condition" and .code.coding[0].code == "111864006")][0].evidence // [])[]
         | "    \(.code[0].coding[0].code) (\(.code[0].coding[0].display // "-"))  text = \(.code[0].text // "(none)")"' "$OUT" || true
  echo
  echo "Probe (expect ONE Specimen with collectedDateTime 2026-12-02 and NO type):"
  jq -r '[.entry[].resource | select(.resourceType == "Specimen")][]
         | "    collectedDateTime = \(.collection.collectedDateTime // "(absent)")  type = \(.type // "(absent)" | tostring)"' "$OUT" || true
  echo
  echo "section[laboratory] (expect the ServiceRequest AND the seroconversion Observation):"
  jq -r '([.entry[].resource | select(.resourceType == "Composition")][0].section[]
         | select(.code.coding[0].code == "30954-2")
         | "    entries: \(.entry | map(.reference) | join(", "))") // "    (no laboratory section)"' "$OUT" || true
  jq -r '[.entry[].resource | select(.resourceType == "Observation" and .code.coding[0].code == "1290194006")][]
         | "    seroconversion value = \(.valueCodeableConcept.coding[0].code) (\(.valueCodeableConcept.coding[0].display // "-"))"' "$OUT" || true
  echo
  echo "Hospitalisation ja, reason Andere (expect an Encounter with reasonCode 74964007, no reasonReference):"
  jq -r '[.entry[].resource | select(.resourceType == "Encounter")][]
         | "    period.start = \(.period.start // "(absent)")  reasonCode = \(.reasonCode[0].coding[0].code // "(none)")  reasonReference = \(.reasonReference // "(none)" | tostring)"' "$OUT" || true
  echo
  echo "Previous illnesses (expect Dengue onset 2019 and Zika without onset, section[past-illness] with both):"
  jq -r '[.entry[].resource | select(.resourceType == "Condition" and .code.coding[0].code != "111864006")][]
         | "    \(.code.coding[0].code) (\(.code.coding[0].display))  onsetDateTime = \(.onsetDateTime // "(absent)")"' "$OUT" || true
  jq -r '([.entry[].resource | select(.resourceType == "Composition")][0].section[]
         | select(.code.coding[0].code == "11348-0")
         | "    section entries: \(.entry | map(.reference) | join(", "))") // "    (no past-illness section)"' "$OUT" || true
  echo
  echo "Impfstatus (expect 2 Immunizations: Chikungunya dated + Vimkunya, FSME undated + Encepur N; 3 Observations: Dengue no, Yellow fever unknown, JE unknown):"
  jq -r '[.entry[].resource | select(.resourceType == "Immunization")][]
         | "    Immunization  target \(.protocolApplied[0].targetDisease[0].coding[0].code)  doses \(.protocolApplied[0].doseNumberPositiveInt)  occurrence \(.occurrenceDateTime // ("DAR " + (._occurrenceDateTime.extension[0].valueCode // "?")))  vaccine \(.vaccineCode.coding[0].code) (\(.vaccineCode.coding[0].display // "-"))  reportOrigin \(.reportOrigin.coding[0].code // "(none)")"' "$OUT" || true
  jq -r '[.entry[].resource | select(.resourceType == "Observation" and .code.coding[0].code == "408864009")][]
         | "    Observation   target \(.component[0].valueCodeableConcept.coding[0].code)  value \(.valueCodeableConcept.coding[0].code)  method \(.method.coding[0].code // "(none)")"' "$OUT" || true
  jq -r '([.entry[].resource | select(.resourceType == "Composition")][0].section[]
         | select(.code.coding[0].code == "11369-6")
         | "    section[immunization]: \(.entry | length) entries") // "    (no immunization section)"' "$OUT" || true
  echo
  echo "Exposure Wo / Wann (expect TWO places in this order: BR / Recife, PY / unknown; effectiveDateTime 2026-11-20 without data-absent-reason; entry 2026-11-24, departure 2026-11-08):"
  jq -r '[.entry[].resource | select(.resourceType == "Observation" and .code.coding[0].code == "EXPAGNT")][]
         | (.extension // [] | to_entries[] | "    place[\(.key)]: country = \(.value.valueAddress.country // .value.valueAddress._country.extension[0].valueCode // "(absent)")  city = \(.value.valueAddress.city // .value.valueAddress._city.extension[0].valueCode // "(absent)")"),
           "    effective = \(.effectiveDateTime // "(absent)")  _effective = \(._effectiveDateTime // "(none)")", (.component // [] | .[] | "    component \(.code.coding[0].code) = \(.valueDateTime)")' "$OUT" || true
fi

# CLOSED STATE of the two new conditional blocks: a second run on a copy of the response with no
# previous illness ticked and the seroconversion unanswered must emit neither the Conditions nor
# the seroconversion Observation, no section[past-illness], and no dangling reference.
if command -v jq >/dev/null 2>&1; then
  echo
  echo "Closed state (no previous illness, no seroconversion) — expect no 11348-0 section, laboratory = ServiceRequest only:"
  TMPD="$(mktemp -d)"
  jq 'del(.item[0].item[] | select(.linkId == "previousIllness")) | (.item[0].item[] | select(.linkId == "laboratory") | .item) |= map(select(.linkId != "seroconversion"))' "$QR" > "$TMPD/qr.json"
  node scripts/extract/extract.cjs "$Q" "$TMPD/qr.json" "$TMPD/doc.json" "$TMPD/tx.json" >/dev/null
  jq -r '.entry[0].resource.section[] | "    \(.code.coding[0].code): \(.entry | map(.reference) | join(", "))"' "$TMPD/doc.json"
  jq -r '"    previous-illness Conditions: \([.entry[].resource | select(.resourceType == "Condition" and .code.coding[0].code != "111864006")] | length)  seroconversion Observations: \([.entry[].resource | select(.resourceType == "Observation" and .code.coding[0].code == "1290194006")] | length)"' "$TMPD/doc.json"
  rm -rf "$TMPD"
fi
