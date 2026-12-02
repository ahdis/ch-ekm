#!/usr/bin/env node
// Evaluates FHIRPath expressions against ONE document Bundle, for scripts/generate-question-table.py.
//
// stdin:  {"bundle": "<path>", "shortcuts": {"patient": "%composition.subject.resolve()", ...},
//          "constants": {"dar": "http://hl7.org/...", ...},
//          "jobs": [{"id": "...", "expr": "%patient.birthDate", "vars": {"targetDisease": "67924001"}}]}
// stdout: {"<id>": [<result values>] | {"error": "<message>"}}
//
// Shortcuts are expanded INLINE (recursively, "%patient" -> "(%composition.subject.resolve())" -> ...),
// so every job is one expression evaluated from the Bundle root: fhirpath.js loses the type of a
// resource handed in as a variable. resolve() is replaced by a Bundle-internal version, because
// fhirpath.js resolves references over HTTP only; a reference resolves to the entry whose fullUrl is
// the reference or ends with "/<reference>", or whose resource is "<type>/<id>".
//
// fhirpath.js comes with @aehrc/sdc-template-extract (package.json of this folder): run `npm install`
// here once, as for the $extract scripts.
'use strict';
const fs = require('fs');
const fhirpath = require('fhirpath');
const model = require('fhirpath/fhir-context/r4');
const { ResourceNode } = require('fhirpath/src/types');

const job = JSON.parse(fs.readFileSync(0, 'utf8'));
const bundle = JSON.parse(fs.readFileSync(job.bundle, 'utf8'));

function expand(expr) {
  let previous;
  do {
    previous = expr;
    expr = expr.replace(/%([A-Za-z][A-Za-z0-9]*)/g, (m, name) =>
      Object.prototype.hasOwnProperty.call(job.shortcuts, name) ? `(${job.shortcuts[name]})` : m);
  } while (expr !== previous);
  return expr;
}

function resolveReference(reference) {
  if (!reference) return null;
  for (const entry of bundle.entry || []) {
    const r = entry.resource || {};
    if (entry.fullUrl === reference || (entry.fullUrl || '').endsWith('/' + reference) ||
        `${r.resourceType}/${r.id}` === reference) {
      return r;
    }
  }
  return null;
}

const userInvocationTable = {
  resolve: {
    fn: function (inputs) {
      const ctx = this;
      return inputs.map(input => {
        const value = input && input.data !== undefined ? input.data : input;
        const resource = resolveReference(value && value.reference);
        return resource ? ResourceNode.makeResNode(ctx, resource, null, null, null, null) : null;
      }).filter(Boolean);
    },
    arity: { 0: [] },
  },
};

const out = {};
for (const j of job.jobs) {
  try {
    out[j.id] = fhirpath.evaluate(bundle, expand(j.expr), { ...job.constants, ...(j.vars || {}) }, model,
      { userInvocationTable });
  } catch (e) {
    out[j.id] = { error: e.message };
  }
}
process.stdout.write(JSON.stringify(out));
