#!/usr/bin/env bash
#
# Bring the Smart Forms test environment (../smart-forms/ARCHITECTURE.md) up to the current sources:
#   1. scripts/build.sh --upload       the whole build (assemble, extract, question table, IG Publisher),
#                                      publishing the per-language forms to the Forms Server
#                                      (https://smartforms.ahdis.ch/api/fhir, EKM_FHIR_BASE) on the way
#   2. scripts/upload-matchbox.sh      replaces the CH EKM package on the matchbox that validates the
#                                      extracted documents (https://test.ahdis.ch/matchboxv3/fhir, MATCHBOX_BASE)
#
# The Publisher's QA counts are printed but do not stop the run: the upload goes ahead as long as the
# Publisher finished and wrote a new package.tgz. Check output/qa.html for the details.
#
# Usage:
#   ./scripts/deploy.sh
#   PREVIEW_LANG=de-CH ./scripts/deploy.sh                          # publish one language only
#   MATCHBOX_BASE=http://localhost:8080/matchboxv3/fhir ./scripts/deploy.sh
#
set -euo pipefail

# Run from the repo root regardless of where the script is invoked from.
cd "$(dirname "$0")/.."

# A package.tgz older than this marker is left over from an earlier build and must not be uploaded.
MARKER=$(mktemp)
trap 'rm -f "$MARKER"' EXIT

scripts/build.sh --upload
if [ ! output/package.tgz -nt "$MARKER" ]; then
  echo "ERROR: the IG Publisher did not write a new output/package.tgz"
  exit 1
fi

echo
echo "=============================================================================="
echo "Upload the package to matchbox"
echo "=============================================================================="
scripts/upload-matchbox.sh output/package.tgz
