#!/usr/bin/env python3
"""
Build a self-contained PREVIEW of an assembled CH EKM questionnaire (disease-agnostic).

The Smart Forms renderer expands `answerValueSet`s against a live terminology
server. The CH-specific value sets (bfs-country-codes, ChEkm*) are not resolvable
by canonical on a public tx, so for a dependency-free local preview we pre-expand
every value set and replace `answerValueSet` with inline `answerOption`s.

Item LABELS carry the English default in `item.text` plus de-CH/fr-CH/it-CH variants as
http://hl7.org/fhir/StructureDefinition/translation extensions (under `_text`). We bake the
target-language label into `item.text` for the preview (see localize_text), the same way the
answerOption displays are baked in.

Expansion strategy (terminology server: tx.fhir.ch, which hosts ch-term + SNOMED CH):
  - Every value set is expanded via POST with `displayLanguage` (default de-CH) and all local
    fsh-generated CodeSystems supplied as `tx-resource` (so their de/fr/it designations, and any
    `content=supplement` CodeSystem, are available to tx.fhir.ch).
  - ch-ekm value sets  -> the local ValueSet is supplied inline as the `valueSet` parameter;
    everything else     -> the canonical is passed as the `url` parameter.
  - Language supplements (e.g. ChEkmAdministrativeGenderLanguageSupplement, which adds de/fr/it to
    the external administrative-gender code system) are NOT auto-applied by tx — they must be
    activated with `useSupplement`. The script expands once to discover the systems in the value
    set, then re-expands with `useSupplement` for any local supplement whose base system is present.
    This bakes the localized option labels into the inline `answerOption` displays.

Usage:  python3 scripts/build-lang-questionnaire.py [AssembledIdOrPath]
          - no arg          -> ChEkmQuestionnaireGonorrhoeaAssembled (default)
          - an id           -> e.g. ChEkmQuestionnaireMpoxAssembled
          - a path to *.json
        By default a preview is built for every Swiss language (de-CH, fr-CH, it-CH).
        Set PREVIEW_LANG=fr-CH to build just one language.
Output: input/resources/Questionnaire-<Base>-<LANG>.json  (one file per language)
"""
import json, os, re, sys, urllib.request, urllib.parse, glob

# Run from the repo root regardless of where the script is invoked from.
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

# Target display language(s) for the baked-in option labels. By default we build all three
# Swiss languages; set PREVIEW_LANG to build just one (e.g. PREVIEW_LANG=fr-CH).
LANGS = [os.environ["PREVIEW_LANG"]] if os.environ.get("PREVIEW_LANG") else ["de-CH", "fr-CH", "it-CH"]
LANG = LANGS[0]  # display language of the current build; reassigned per language in main()
TX = "https://tx.fhir.ch/r4"
RES = "fsh-generated/resources"

# The IG's own terminology expansion parameters — today a single `system-version` pinning the SNOMED
# CT SWISS EXTENSION (http://snomed.info/sct/2011000195101). Read from expansion-params.json rather
# than hard-coded here so the previews and the IG Publisher build always expand against the same
# edition.
#
# THIS IS LOAD-BEARING FOR THE TRANSLATIONS. Without it tx falls back to SNOMED International, which
# carries no de/fr/it designations, and every SNOMED-coded option renders with its ENGLISH display —
# e.g. 122575003 comes back as "Urine specimen" instead of "Urinprobe" / "échantillon d'urine". The
# ch-ekm language supplement then had to carry a designation for every single code to compensate;
# with the Swiss edition pinned it only has to cover what SNOMED CH itself does not translate.
def _expansion_params():
    try:
        doc = json.load(open("expansion-params.json"))
    except Exception:
        return []
    return [{"name": p["name"], "valueUri": p["valueUri"]}
            for p in doc.get("parameter", [])
            if p.get("name") == "system-version" and p.get("valueUri")]


EXPANSION_PARAMS = _expansion_params()

# ---------------------------------------------------------------------------------------------
# Pin the expansions to the DEPENDENCIES DECLARED IN sushi-config.yaml.
#
# tx.fhir.ch holds every version of the CH terminology, including the unreleased CI build of the
# next one, and expands against the NEWEST unless told otherwise. The IG Publisher validates against
# the package versions the IG depends on. Without pinning, the two drift apart as soon as a
# dependency has a newer build: the vaccine dropdown then offered six Swissmedic codes of CH Term
# 3.5.0-ci-build that the declared CH Term 3.4.x does not know, and the build reported "Unknown code
# ... in the CodeSystem ... version '3.4.0'" for each of them, in every language.
#
# So the versions are read from where they are declared, never repeated here: `dependencies:` in
# sushi-config.yaml, each resolved against the local FHIR package cache (~/.fhir/packages, which
# SUSHI and the IG Publisher fill) exactly as they resolve it — `3.4.x` is the highest released
# 3.4.* in the cache. Bumping a dependency in sushi-config.yaml moves the expansions with it.
#
# Two things are pinned, because tx needs both (verified against tx.fhir.ch):
#   * CODE SYSTEMS, with a `system-version` parameter per code system the value set uses;
#   * VALUE SETS, by sending the package's own ValueSet resource — the requested one as `valueSet`,
#     the ones it includes as `tx-resource`. tx ignores `valueSetVersion` and a `url|version` for
#     the value sets it resolves itself and takes the newest, so the definition has to be supplied.
# ---------------------------------------------------------------------------------------------
PACKAGE_CACHE = os.path.expanduser(os.environ.get("FHIR_PACKAGE_CACHE", "~/.fhir/packages"))


def _declared_dependencies():
    """{package id: version (pattern)} from the `dependencies:` block of sushi-config.yaml.

    A minimal reader for the one shape the file uses (`  <package id>: <version>`), so the script
    keeps running on a plain Python without PyYAML."""
    deps, inside = {}, False
    try:
        lines = open("sushi-config.yaml").read().splitlines()
    except OSError:
        return deps
    for line in lines:
        if re.match(r"^dependencies:\s*$", line):
            inside = True
            continue
        if not inside:
            continue
        if line.strip() == "" or line.lstrip().startswith("#"):
            continue
        if not line.startswith((" ", "\t")):
            break                                    # next top-level key: the block is over
        m = re.match(r"^\s+([A-Za-z0-9._-]+):\s*['\"]?([^'\"#\s]+)", line)
        if m:
            deps[m.group(1)] = m.group(2)
    return deps


def _resolve_package(pkg, version):
    """Directory of the cached package matching `version` (exact, or a `1.2.x` pattern), or None."""
    exact = os.path.join(PACKAGE_CACHE, f"{pkg}#{version}", "package")
    if os.path.isdir(exact):
        return exact
    if version.endswith(".x"):
        prefix = version[:-1]                        # "3.4."
        found = []
        for d in glob.glob(os.path.join(PACKAGE_CACHE, f"{pkg}#{prefix}*")):
            v = d.rsplit("#", 1)[1]
            # released versions only: a pre-release ("3.4.1-ballot") never satisfies "3.4.x"
            if re.fullmatch(r"\d+(\.\d+)*", v) and os.path.isdir(os.path.join(d, "package")):
                found.append((tuple(int(n) for n in v.split(".")), d))
        if found:
            return os.path.join(max(found)[1], "package")
    return None


def _dependency_terminology():
    """(code systems, value sets) of the declared dependencies.

    code systems: {url: version}; value sets: {url: path of the ValueSet resource in the package}."""
    code_systems, value_sets = {}, {}
    for pkg, version in _declared_dependencies().items():
        pkg_dir = _resolve_package(pkg, version)
        if not pkg_dir:
            print(f"WARNING: {pkg}#{version} (sushi-config.yaml) is not in {PACKAGE_CACHE}; its "
                  f"terminology is NOT pinned — run `sushi .` once to download it")
            continue
        try:
            files = json.load(open(os.path.join(pkg_dir, ".index.json"))).get("files", [])
        except Exception:
            continue
        for f in files:
            url, ver = f.get("url"), f.get("version")
            if not url:
                continue
            if f.get("resourceType") == "CodeSystem" and ver:
                code_systems.setdefault(url, ver)
            elif f.get("resourceType") == "ValueSet":
                value_sets.setdefault(url, os.path.join(pkg_dir, f["filename"]))
    return code_systems, value_sets


DEPENDENCY_CODESYSTEMS, DEPENDENCY_VALUESETS = _dependency_terminology()


def dependency_valueset(canonical):
    """The ValueSet resource a declared dependency defines for `canonical`, or None."""
    path = DEPENDENCY_VALUESETS.get(canonical.split("|", 1)[0])
    return json.load(open(path)) if path else None


def included_dependency_valuesets(vs_resource, seen=None):
    """Every dependency ValueSet `vs_resource` includes, directly or through another value set —
    the local (ch-ekm) ones in between are followed too. Returned as resources, for `tx-resource`."""
    seen = {} if seen is None else seen
    for inc in (vs_resource or {}).get("compose", {}).get("include", []):
        for ref in inc.get("valueSet", []):
            url = ref.split("|", 1)[0]
            if url in seen:
                continue
            dep = dependency_valueset(url)
            nested = dep or next((v for v in LOCAL_VALUESETS if v.get("url") == url), None)
            if dep:
                seen[url] = dep
            if nested:
                included_dependency_valuesets(nested, seen)
    return list(seen.values())


# Which assembled questionnaire to preview: positional arg is either an id
# (e.g. ChEkmQuestionnaireMpoxAssembled) or a path to the assembled Questionnaire JSON.
# Defaults to the Gonorrhoea assembled questionnaire.
_arg = sys.argv[1] if len(sys.argv) > 1 else "ChEkmQuestionnaireGonorrhoeaAssembled"
if _arg.endswith(".json") or "/" in _arg:
    SRC = _arg
    _base = os.path.basename(_arg)[:-len(".json")]
    ASSEMBLED_ID = _base[len("Questionnaire-"):] if _base.startswith("Questionnaire-") else _base
else:
    ASSEMBLED_ID = _arg
    SRC = f"input/resources/Questionnaire-{ASSEMBLED_ID}.json"

# Distinct identity for the preview so it does not collide with the assembled questionnaire's
# id/url when the IG Publisher scans input/resources. Derived from the assembled id (strip a
# trailing "Assembled"): ChEkmQuestionnaireMpoxAssembled -> ChEkmQuestionnaireMpox-<LANG>.
BASE_ID = ASSEMBLED_ID[:-len("Assembled")] if ASSEMBLED_ID.endswith("Assembled") else ASSEMBLED_ID
HEADERS = {"Content-Type": "application/fhir+json", "Accept": "application/fhir+json"}


def preview_identity(lang):
    """Per-language preview identity: (preview_id, url, name, out_path)."""
    preview_id = f"{BASE_ID}-{lang}"
    return (
        preview_id,
        f"http://fhir.ch/ig/ch-ekm/Questionnaire/{preview_id}",
        f"{BASE_ID}" + lang.replace("-", ""),  # FHIR name: no hyphens
        f"input/resources/Questionnaire-{preview_id}.json",
    )

# Preload local CodeSystems so internal-code value sets (and language supplements) can be
# supplied to tx as `tx-resource`.
LOCAL_CODESYSTEMS = [json.load(open(f)) for f in glob.glob(f"{RES}/CodeSystem-*.json")]

# Preload local ValueSets too: a value set may `include codes from valueset <local VS>`
# (e.g. ChEkmMpoxManifestation includes ChEkmOtherNoneUnknown). tx.fhir.ch has no copy of
# those, so without supplying them as `tx-resource` the $expand fails with HTTP 422
# ("Unable to find included value set ...").
LOCAL_VALUESETS = [json.load(open(f)) for f in glob.glob(f"{RES}/ValueSet-*.json")]

# Local language supplements as (base_system_without_version, supplement_canonical) pairs.
# A supplement is only applied (via useSupplement) when its base system appears in the value set.
LOCAL_SUPPLEMENTS = [
    (cs["supplements"].split("|", 1)[0], cs["url"])
    for cs in LOCAL_CODESYSTEMS
    if cs.get("content") == "supplement" and cs.get("supplements") and cs.get("url")
]

# Supplement designations keyed by (base_system, code, language). tx does NOT apply supplement
# designations to post-coordinated SNOMED expressions (e.g. "271807003:363698007=66019005") — for
# those it returns the source-language concept.display. We override the baked display client-side
# from the supplement so an expression option is localized like every pre-coordinated code.
SUPPLEMENT_DESIGNATIONS = {}
for _cs in LOCAL_CODESYSTEMS:
    if _cs.get("content") == "supplement" and _cs.get("supplements"):
        _base = _cs["supplements"].split("|", 1)[0]
        for _concept in _cs.get("concept", []):
            for _d in _concept.get("designation", []):
                if _d.get("language") and _d.get("value"):
                    SUPPLEMENT_DESIGNATIONS[(_base, _concept["code"], _d["language"])] = _d["value"]


def post(url, body):
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers=HEADERS, method="POST")
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


# Value sets live either in fsh-generated (FSH-authored) or input/resources (predefined,
# e.g. ValueSet-ChEkmCountryCodes.json), so search both.
VS_DIRS = [RES, "input/resources"]


def local_valueset_file(canonical):
    name = canonical.rsplit("/", 1)[-1]                      # ChEkmGenderIdentity
    for d in VS_DIRS:
        for cand in (f"{d}/ValueSet-{name}.json", f"{d}/ValueSet-ch-ekm-{name}.json"):
            if os.path.exists(cand):
                return cand
    # fall back: match by .url inside the files
    for d in VS_DIRS:
        for f in glob.glob(f"{d}/ValueSet-*.json"):
            try:
                if json.load(open(f)).get("url") == canonical:
                    return f
            except Exception:
                pass
    return None


def expand(canonical):
    """Return list of answerOption (with displayLanguage-localized displays) for a value set."""
    is_chekm = "fhir.ch/ig/ch-ekm/ValueSet" in canonical
    vs_resource = None
    if is_chekm:
        vsfile = local_valueset_file(canonical)
        if not vsfile:
            raise RuntimeError(f"no local ValueSet for {canonical}")
        vs_resource = json.load(open(vsfile))
    else:
        # A value set of a declared dependency: expand the definition of THAT package version (see
        # "Pin the expansions" above). Anything else is left to tx to resolve by canonical.
        vs_resource = dependency_valueset(canonical)
    pinned_valuesets = included_dependency_valuesets(vs_resource)
    system_pins = []   # filled after the discovery pass below

    def do_expand(display_language, use_supplement_urls):
        param = [{"name": "valueSet", "resource": vs_resource}] if vs_resource \
            else [{"name": "url", "valueUri": canonical}]
        param += EXPANSION_PARAMS
        param += [{"name": "system-version", "valueUri": pin} for pin in system_pins]
        param += [{"name": "tx-resource", "resource": vs} for vs in pinned_valuesets]
        if display_language:
            param.append({"name": "displayLanguage", "valueCode": display_language})
        param += [{"name": "tx-resource", "resource": cs} for cs in LOCAL_CODESYSTEMS]
        param += [{"name": "tx-resource", "resource": vs} for vs in LOCAL_VALUESETS]
        param += [{"name": "useSupplement", "valueCanonical": u} for u in use_supplement_urls]
        vs = post(f"{TX}/ValueSet/$expand", {"resourceType": "Parameters", "parameter": param})
        if vs.get("resourceType") != "ValueSet":
            raise RuntimeError(f"expand failed for {canonical}: {vs.get('issue')}")
        return vs

    # Discovery pass: which code systems does the value set use? Those a declared dependency defines
    # are then pinned to that package's version, and the base pass is repeated with the pins — the
    # set of codes itself can differ between versions (new vaccines), not just the displays.
    base = do_expand(None, [])
    used = {c["system"] for c in base.get("expansion", {}).get("contains", [])}
    system_pins = sorted(f"{s}|{DEPENDENCY_CODESYSTEMS[s]}" for s in used if s in DEPENDENCY_CODESYSTEMS)
    if system_pins:
        try:
            base = do_expand(None, [])
        except Exception as e:
            # e.g. tx does not hold that version. An unpinned dropdown beats no preview at all.
            print(f"  WARNING: {canonical}: expansion pinned to {', '.join(system_pins)} failed ({e}); "
                  f"expanding against the terminology server's default versions instead")
            system_pins = []

    # Base pass (no displayLanguage): default displays + the code systems present in the value set.
    base_display = {(c["system"], c["code"]): c.get("display")
                    for c in base.get("expansion", {}).get("contains", [])}
    systems = {s for s, _ in base_display}

    # Localized pass: displayLanguage + any local language supplement whose base system is present
    # (a supplement is not auto-applied — it must be activated with useSupplement).
    #
    # BEST EFFORT, because `useSupplement` can hard-fail. tx.fhir.ch answers HTTP 422 "Required
    # supplement not found: …" for a value set that pulls its codes in through a NESTED value set
    # include rather than a direct code system include — even though the supplement IS supplied as a
    # tx-resource — because it only resolves supplements for systems it sees included directly. That
    # is the same tx limitation TODO.md records for nested includes, in its harder form: there the
    # supplement is silently ignored, here the expansion is refused outright.
    #
    # No value set in this IG hits it today (the one that did, ChEkmSpecimenType, was a pure wrapper
    # around ch-elm-results-complete-spec and has been removed in favour of binding that canonical
    # directly). This stays as a guard: failing the WHOLE preview build over one value set is the
    # wrong trade, since every other item on the form still gets its translated options. So retry
    # without the supplements, and finally without displayLanguage, warning each time — the affected
    # dropdown then shows source-language displays instead of breaking the build.
    applicable = [url for sys_base, url in LOCAL_SUPPLEMENTS if sys_base in systems]
    try:
        localized = do_expand(LANG, applicable)
    except Exception as e:
        print(f"  WARNING: {canonical}: expansion with useSupplement failed ({e}); "
              f"retrying without the language supplement — options keep their source-language displays")
        try:
            localized = do_expand(LANG, [])
        except Exception as e2:
            print(f"  WARNING: {canonical}: expansion with displayLanguage failed too ({e2}); "
                  f"falling back to the untranslated expansion")
            localized = base

    # Labels the value set itself gives (compose.include.concept.designation) are chosen for the form
    # and win over every other translation. tx ranks them below the supplement and the edition.
    own_labels = {(inc.get("system"), concept["code"]): d["value"]
                  for inc in (vs_resource or {}).get("compose", {}).get("include", [])
                  for concept in inc.get("concept", [])
                  for d in concept.get("designation", []) if d.get("language") == LANG}

    # Merge: prefer the localized display, fall back to the default display (e.g. eCH-7 cantons
    # have no de-CH designation, so displayLanguage returns no display for them).
    out = []
    for c in localized.get("expansion", {}).get("contains", []):
        coding = {"system": c["system"], "code": c["code"]}
        base = base_display.get((c["system"], c["code"]))
        display = c.get("display") or base
        # tx does not always apply the supplement, and then silently returns the SOURCE-language
        # display. Two known cases, handled identically by falling back to the local supplement:
        #   * post-coordinated SNOMED expressions ("95324001:{363698007=73897004}") — tx returns the
        #     normal-form display and never a supplement designation;
        #   * codes that reach the value set through `include codes from valueset <local VS>` — e.g.
        #     the three ChEkmOtherNoneUnknown codes inside ChEkmHepatitisCManifestation. tx does NOT
        #     propagate useSupplement into the nested expansion, so "Other" / "Clinical finding
        #     absent" / "Unknown" came out English while the value set's own directly-listed codes
        #     were translated. (Expanding ChEkmOtherNoneUnknown on its own translates all three, so
        #     the supplement itself is complete — it is the nesting that loses it.)
        # Post-coordinated expressions are matched STRUCTURALLY (a ":" in the code) and always take
        # the supplement: for them tx returns the normal-form rendering, which is neither the base
        # display nor a translation, so an "is it localized?" test cannot recognise it.
        # The nested-include case is matched by "the localized pass returned exactly what the
        # untranslated pass did", which is what "not localized" looks like. An authentic SNOMED CH
        # designation from tx therefore still wins over our DRAFT supplement value, as
        # CodeSystemSupplements.fsh asks.
        if ":" in c["code"] or display is None or display == base:
            supp = SUPPLEMENT_DESIGNATIONS.get((c["system"], c["code"], LANG))
            if supp:
                display = supp
        display = own_labels.get((c["system"], c["code"]), display)
        if display:
            coding["display"] = display
        out.append({"valueCoding": coding})
    return out


def downgrade_autocomplete(it):
    """Smart Forms 'autocomplete' needs a live answerValueSet (server type-ahead);
    with inline answerOptions the control renders nothing. Fall back to 'drop-down'."""
    for ext in it.get("extension", []):
        if "itemControl" in ext.get("url", ""):
            for coding in ext.get("valueCodeableConcept", {}).get("coding", []):
                if coding.get("code") == "autocomplete":
                    coding["code"] = "drop-down"
                    coding.pop("display", None)


def localize_text(it):
    """Bake the LANG label into item.text from its `translation` extensions.

    Item labels carry the English default in `text` plus de-CH/fr-CH/it-CH variants as
    http://.../translation extensions under `_text` (FHIR primitive-element extension). The
    Smart Forms preview has no live label-translation step, so we replace `text` with the
    LANG content and drop `_text` (same 'bake it in' approach as the answerOption expansion)."""
    ext = it.get("_text")
    if not ext:
        return
    for e in ext.get("extension", []):
        if e.get("url", "").endswith("/translation"):
            sub = {x.get("url"): x for x in e.get("extension", [])}
            if sub.get("lang", {}).get("valueCode") == LANG:
                content = sub.get("content", {}).get("valueString")
                if content:
                    it["text"] = content
    it.pop("_text", None)


def localize_answer_options(it):
    """Bake the LANG label into INLINE answerOption displays from their `translation` extensions.

    Options that come from an `answerValueSet` are localized by the expansion below (displayLanguage
    + designations). Options authored inline in the questionnaire (e.g. the single-option check-boxes
    of the Exposure 'Wo' group) carry the English default in `valueString` (or `valueCoding.display`)
    plus de/fr/it variants as translation extensions under the primitive-element sibling
    (`_valueString` / `_display`) - the same 'bake it in' treatment as item.text."""
    for opt in it.get("answerOption", []):
        # (holder, value key, primitive-extension key)
        if "valueString" in opt:
            targets = [(opt, "valueString", "_valueString")]
        elif isinstance(opt.get("valueCoding"), dict):
            targets = [(opt["valueCoding"], "display", "_display")]
        else:
            continue
        for holder, value_key, ext_key in targets:
            ext = holder.get(ext_key)
            if not ext:
                continue
            for e in ext.get("extension", []):
                if e.get("url", "").endswith("/translation"):
                    sub = {x.get("url"): x for x in e.get("extension", [])}
                    if sub.get("lang", {}).get("valueCode") == LANG:
                        content = sub.get("content", {}).get("valueString")
                        if content:
                            holder[value_key] = content
            holder.pop(ext_key, None)


def localize_short_text(it):
    """Bake the LANG label into the sdc-questionnaire-shortText extension.

    shortText carries the tab labels of the tab-container form group (Smart Forms uses
    getShortText(qItem) ?? item.text for a tab). Like item.text it holds the English default in
    `valueString` plus de/fr/it variants under the primitive-element sibling `_valueString`, and the
    renderer has no live translation step - so bake it in the same way."""
    for ext in it.get("extension", []):
        if not ext.get("url", "").endswith("/sdc-questionnaire-shortText"):
            continue
        sibling = ext.get("_valueString")
        if not sibling:
            continue
        for e in sibling.get("extension", []):
            if e.get("url", "").endswith("/translation"):
                sub = {x.get("url"): x for x in e.get("extension", [])}
                if sub.get("lang", {}).get("valueCode") == LANG:
                    content = sub.get("content", {}).get("valueString")
                    if content:
                        ext["valueString"] = content
        ext.pop("_valueString", None)


def move_initial_to_options(it):
    """An `initial` coding next to the baked answerOption trips que-11 ("If one or more answerOption
    is present, initial[x] must be missing"). Express it as `initialSelected` on the matching option
    instead - which also gives the pre-selected answer the localized display (e.g. the Impfstatus
    rows, pre-selected to "unknown", issue #36)."""
    initial = it.pop("initial", None)
    if not initial:
        return
    for init in initial:
        coding = init.get("valueCoding")
        match = coding and next((o for o in it["answerOption"]
                                 if o.get("valueCoding", {}).get("system") == coding.get("system")
                                 and o.get("valueCoding", {}).get("code") == coding.get("code")), None)
        if not match:
            sys.exit(f"ERROR: {it['linkId']}: initial {init} is not among the expanded answer options")
        match["initialSelected"] = True


def walk(item):
    for it in item:
        localize_text(it)
        localize_short_text(it)
        localize_answer_options(it)
        if "answerValueSet" in it:
            canonical = it.pop("answerValueSet")
            # Also drop the primitive-extension sibling (_answerValueSet holds the
            # binding-parameter/useSupplement extensions). Leaving it makes FHIRPath still see an
            # answerValueSet element (value-less but with extensions) alongside the baked
            # answerOption, which trips que-4 ("cannot have both answerOption and answerValueSet").
            it.pop("_answerValueSet", None)
            opts = expand(canonical)
            it["answerOption"] = opts
            move_initial_to_options(it)
            downgrade_autocomplete(it)
            print(f"  {it['linkId']}: {len(opts)} options  <- {canonical}")
        if "item" in it:
            walk(it["item"])


def main():
    global LANG
    if not os.path.exists(SRC):
        sys.exit(f"ERROR: {SRC} not found. Run scripts/assemble-questionnaire.sh <RootId> first.")
    for LANG in LANGS:
        preview_id, preview_url, preview_name, out = preview_identity(LANG)
        # Reload the source for each language: walk() mutates the questionnaire in place
        # (pops answerValueSet, injects answerOption), so each build needs a fresh copy.
        q = json.load(open(SRC))
        print(f"\n[{LANG}] Expanding answerValueSets via {TX} ...")
        walk(q.get("item", []))
        # Re-identify as a distinct preview resource (avoid id/url collision with the assembled one).
        q["id"] = preview_id
        q["url"] = preview_url
        q["name"] = preview_name
        # "EKM: <Disease> (assembled)" -> "EKM: <Disease> (de-CH, pre-expanded)": the title the
        # renderer's picker shows, so it stays short.
        base = q.get("title", "").removesuffix(" (assembled)")
        q["title"] = f"{base} ({LANG}, pre-expanded)"
        q["language"] = LANG
        json.dump(q, open(out, "w"), indent=2, ensure_ascii=False)
        print(f"Wrote {out}  (id: {preview_id})")


if __name__ == "__main__":
    main()
