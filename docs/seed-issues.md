# Community starter issues

Maintainer draft, not published issues. Run `bash scripts/seed-issues.sh --dry-run`
from the checkout root to review all commands; only `--create` uses GitHub.
Labels are defined by `scripts/labels.sh` and already exist on the upstream repo.
Issue numbers below are local draft numbers, NOT GitHub issue numbers. References
such as [#7](https://github.com/davidthuong/webserver-ir-toolkit/issues/7) refer to
existing GitHub issues, not this list.

Each body stands alone when extracted. Paths and scanner line numbers refer to
this Phase 5 checkout; search the named section/function if later edits move them.
Use only hosts you administer. Never post site contents, complete configs, logs,
crontabs, hostnames, addresses, account identities, credentials or malware. Replace
identifying paths with placeholders before posting; missing paths/errors are useful
metadata too. On a suspect host, use trusted tooling under your incident procedure;
its own binaries/output cannot establish that it is clean. Do not install packages,
restart services or plant fixtures on an incident host to answer these issues.

### 1. Verify nginx configuration, webroot and rotated access-log paths
Labels: `field-correction`, `webserver:nginx`, `help wanted`
**Why:** `ROADMAP.md`, Platform coverage, still marks standalone nginx as from documentation. Panel-proxy lab evidence does not verify generic nginx layouts.

**What to do:**
1. On a host you administer, compare `webshell-triage.sh` section 2, lines 1117–1127 (generic roots including `/usr/share/nginx/html` and `/srv/www`), section 2B, lines 1174–1182 (nginx/proxy detection), and section 14, lines 1793–1819 (live and compressed logs). Section 2B lines 1244–1254 inspect Plesk's per-site nginx configs only; there is no general nginx-config document-root parser today.
2. Collect `ls -ld /etc/nginx /etc/nginx/nginx.conf /etc/nginx/conf.d /etc/nginx/sites-enabled /var/log/nginx /usr/share/nginx/html /srv/www` and `stat -c '%F %a %s %n' /etc/nginx/nginx.conf /var/log/nginx/access.log /var/log/nginx/access.log.1 /var/log/nginx/access.log.2.gz`. For custom paths, run the same `stat` on just one authorized, anonymised example. State OS release, nginx version and panel/version or no panel; manually inspect configuration locally without posting it. Do not run `nginx -T` into an issue.
3. File the metadata and corrected assumption through the [field-correction form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=field-correction.yml), referencing this issue. Any scanner fix goes in a separate PR with lab evidence per `CONTRIBUTING.md`, not an invented platform verification claim.

**Evidence to attach:** Redacted command output including absence/errors, a table of configured path versus current glob, distro/nginx/panel versions, and whether evidence is lab, healthy host or incident observation. No log records, site data or config contents.

**Done when:**
- [ ] At least one exact nginx version/layout is documented with metadata for live and rotated logs and the configured root/config locations.
- [ ] Each mismatch is tied to section 2, 2B or 14 and a proposed narrow correction; `ROADMAP.md` and `docs/vi/ROADMAP.md` retain any still-unverified claims.

**Size:** M

### 2. Verify LiteSpeed Enterprise edition detection without guessing OpenLiteSpeed
Labels: `field-correction`, `webserver:litespeed`, `help wanted`
**Why:** `ROADMAP.md`, Platform coverage, marks Enterprise as from documentation. Section 2B's edition choice controls advice about whether `.htaccess` is read.

**What to do:**
1. Review `webshell-triage.sh` section 2B, lines 1157–1173 (`lshttpd -v`, Open/Enterprise strings and the executable fallback), 1187–1199 (DirectAdmin override), and 1215–1229 (unknown is not yes). Section 14 lines 1798–1799 collects LiteSpeed/site access logs; section 2 lines 1082–1127 discovers roots by layout rather than an Enterprise config parser.
2. On an authorized Enterprise installation, collect `/usr/local/lsws/bin/lshttpd -v`, `ls -ld /usr/local/lsws /usr/local/lsws/bin/lshttpd /usr/local/lsws/bin/openlitespeed /usr/local/lsws/conf /usr/local/lsws/logs`, and `stat -c '%F %a %s %n' /usr/local/lsws/conf/httpd_config.conf`. Include absence/errors. State Enterprise build, distro and panel/version; remove licence/contact details from version output. If available, collect the same metadata on a separate OpenLiteSpeed lab installation; do not pretend one edition proves the other.
3. Submit the [field-correction form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=field-correction.yml). Describe any differing version string/config/log location in words, and propose the smallest detection correction while preserving the undetermined-edition fallback. No service changes or `.htaccess` experiments on an incident host.

**Evidence to attach:** Redacted banner and metadata only, exact edition/version and panel/distro, expected versus current branch. No keys, licence files, full configs, site contents or access-log lines.

**Done when:**
- [ ] A real Enterprise version string is matched to the exact section 2B branch with path metadata.
- [ ] Any follow-up preserves unknown when evidence is unreadable; both language ROADMAPs distinguish the new evidence from untested edition/version combinations.

**Size:** M

### 3. Verify HestiaCP detection, document roots, user crontabs and logs
Labels: `field-correction`, `panel:hestiacp`, `help wanted`
**Why:** `CONTRIBUTING.md`, Especially wanted, names HestiaCP as documentation-only; `ROADMAP.md` has no HestiaCP platform row. The scanner has no Hestia-specific detector today, so a generic root match must not be described as panel support verified.

**What to do:**
1. Compare `webshell-triage.sh` section 2 lines 1028–1055 (panel evidence: no Hestia branch) and 1082–1127 (root globs: `/home/*/web/*/public_html` is not present), section 5 lines 1351–1384 (generic spool plus DirectAdmin/Plesk tasks), and section 14 lines 1793–1819 and 1878–1908 (access/auth/FTP paths).
2. On an authorized HestiaCP installation, collect `ls -ld /usr/local/hestia /usr/local/hestia/bin /usr/local/hestia/conf /var/spool/cron /var/spool/cron/crontabs /var/log/nginx /var/log/apache2 /var/log/hestia`. For one site, set local `SITE_ROOT`, `SITE_LOG` and `CRON_FILE` variables to its actual paths and run `stat -c '%F %a %s %n' "$SITE_ROOT" "$SITE_LOG" "$CRON_FILE"`. Replace user/domain portions in output before posting. Read the Hestia version locally from the panel UI, not an unverified command suggested by a draft.
3. File the [field-correction form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=field-correction.yml) with panel/version, distro, actual root and per-user cron/access/panel-log locations. Distinguish files present from files actually used. Propose a lab follow-up in `CONTRIBUTING.md`'s panel-check workflow; do not plant anything on the observed incident host.

**Evidence to attach:** Redacted `ls -ld`/`stat` metadata, version and a four-row detector/root/cron/log mapping to current scanner sections. Never send cron commands, panel configuration, site files or log records.

**Done when:**
- [ ] A versioned Hestia layout has evidence for all four surfaces and explicitly records current gaps.
- [ ] Any proposed platform row is paired in `ROADMAP.md` and `docs/vi/ROADMAP.md` and states exactly what was observed, not broad field verification.

**Size:** M

### 4. Verify Debian and Ubuntu package and log paths during authorized incident response
Labels: `field-correction`, `help wanted`
**Why:** `ROADMAP.md`, Platform coverage, distinguishes synthetic Debian/Ubuntu CI and a healthy Ubuntu host from compromised-host path evidence. This issue is metadata collection, not a request to obtain a compromise or run untrusted binaries.

**What to do:**
1. Inspect `webshell-triage.sh` section 2 lines 1117–1127 (generic roots), section 2B lines 1260–1276 (Apache configs/PHP paths), section 5 lines 1351–1355 (Debian cron spool), section 14 lines 1793–1819, 1882 and 1906–1908 (Apache/nginx rotations, `auth.log`, `syslog`, FTP), and section 15 lines 1937–1943 (`rpm` first, `debsums -c` fallback, otherwise unavailable).
2. If you already administer an incident host, collect only metadata with trusted tools under your evidence-preservation procedure: `ls -ld /etc/apache2 /etc/nginx /var/log/apache2 /var/log/nginx /var/spool/cron/crontabs /var/lib/dpkg/info` and `stat -c '%F %a %s %n' /usr/bin/debsums /usr/bin/dpkg-query /var/log/auth.log /var/log/syslog /var/log/apache2/access.log /var/log/nginx/access.log`. Include missing-file errors; record distro/release and panel/version or none from trusted inventory. Do not install `debsums` or run package verification just to answer this issue.
3. Submit the [field-correction form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=field-correction.yml). Explain which package/log files are actually present and whether journald-only logging leaves the current checks without evidence. A healthy-host contribution is useful but must retain that label rather than closing the incident-specific evidence gap.

**Evidence to attach:** Anonymised metadata, exact distribution/release, package versions from existing trusted inventory, panel version, incident-versus-lab scope and path-to-section comparison. No journal dump, site data, login records, customer names or credentials.

**Done when:**
- [ ] At least one versioned Debian or Ubuntu incident environment has a safely redacted path mapping, or the absence of such evidence remains explicitly open.
- [ ] The proposed EN/VI documentation correction says which distro/release was observed; it does not mark both distributions or all package checks verified from CI.

**Size:** M

### 5. Write an English and Vietnamese containment versus mitigation glossary
Labels: `good first issue`, `docs:en`, `docs:vi`
**Why:** `ROADMAP.md`, Next, says containment and mitigation are translated interchangeably. A small shared vocabulary is more useful than silently changing response procedures.

**What to do:**
1. Read `ROADMAP.md` / `docs/vi/ROADMAP.md`, Next, then compare `docs/en/PLAYBOOK.md` with `docs/vi/PLAYBOOK.md` and `docs/en/MITIGATION.md` with `docs/vi/MITIGATION.md`. Locate terms with `grep -niE 'containment|mitigation|cô lập|khoanh vùng|giảm thiểu' ROADMAP.md docs/vi/ROADMAP.md docs/en/PLAYBOOK.md docs/vi/PLAYBOOK.md docs/en/MITIGATION.md docs/vi/MITIGATION.md`.
2. Propose `docs/en/GLOSSARY.md` and `docs/vi/GLOSSARY.md` with paired definitions, one non-operational usage example per term, and links from the two ROADMAPs. Explain which term means stopping spread and which reduces a specific exposure; ask for maintainer agreement before bulk replacements.
3. Run `git diff --check` and inspect `git diff -- docs/en/GLOSSARY.md docs/vi/GLOSSARY.md ROADMAP.md docs/vi/ROADMAP.md`; open a documentation-only PR.

**Evidence to attach:** A two-language term table, source sections reviewed and any disputed translations. No incident examples containing identifiers.

**Done when:**
- [ ] Both pages define containment and mitigation consistently and link to each other.
- [ ] A bilingual reviewer can map each definition/example across languages without changing operational commands.

**Size:** S

### 6. Check Vietnamese README parity against the English README
Labels: `good first issue`, `docs:vi`
**Why:** `README.md` and `docs/vi/README.md` are the first pages a contributor sees; version, safety and first-contribution steps must agree.

**What to do:**
1. Compare every heading in `README.md` with its partner in `docs/vi/README.md`, especially Quick start, production safety, section 19, measured counts and Your first contribution in 15 minutes. Check command flags, release URLs and relative links, not just prose.
2. Prepare a section-by-section parity checklist, correct only demonstrated drift in the page pair, and retain workstation/CI restrictions and lab-versus-field caveats. `CONTRIBUTING.md` has no Vietnamese twin: reference existing [#7](https://github.com/davidthuong/webserver-ir-toolkit/issues/7), not a duplicate translation issue.
3. Run `git diff --check` and `git diff -- README.md docs/vi/README.md`; open a docs-only PR with the checklist.

**Evidence to attach:** Headings checked, exact before/after mismatches and manual link/command review. No scanner run is needed.

**Done when:**
- [ ] Every section and command has an equivalent meaning; 483/710, 373/710 and approximate clean-set denominators are unchanged.
- [ ] Missing CONTRIBUTING translation is linked to #7 rather than represented as complete.

**Size:** S

### 7. Check Vietnamese ROADMAP parity without upgrading verification claims
Labels: `good first issue`, `docs:vi`
**Why:** `ROADMAP.md` and `docs/vi/ROADMAP.md` must distinguish historical corpus measurements, six-environment CI, panel labs and field evidence identically.

**What to do:**
1. Compare the page pair's inventory limits/runtime budgets, every detection/platform table row, Next, Later and Non-goals. Keep the 21-section proof separate from panel-path verification and the 255 earlier misses separate from the current 227 raw misses.
2. Record a table of matching sections and repair translation drift only. Follow [#7](https://github.com/davidthuong/webserver-ir-toolkit/issues/7) for the missing Vietnamese CONTRIBUTING page; do not create another issue for it.
3. Run `git diff --check` and `git diff -- ROADMAP.md docs/vi/ROADMAP.md`; include the section mapping in a docs-only PR.

**Evidence to attach:** Row-by-row EN/VI checklist, exact wording changed and links to already-recorded evidence, never new inferred field claims.

**Done when:**
- [ ] Results, denominators, limits and all verification qualifications agree in both languages.
- [ ] No documentation-only change turns an unverified platform into a verified one.

**Size:** S

### 8. Check Vietnamese signature-format and safe-fixture documentation parity
Labels: `good first issue`, `docs:vi`, `signature`
**Why:** A translation error in the format or synthetic-reproduction rules can make a first contribution unsafe or fail parsing.

**What to do:**
1. Compare `docs/en/SIGNATURES.md` and `docs/vi/SIGNATURES.md`: header keys, block markers, numbering/retirement, PATTERNS/SIGIDS, own-pattern assertions, dedicated controls and non-working reproduction rules.
2. Check both example workflows against `signatures/_template.sig` and `CONTRIBUTING.md`; leave the template and signatures unchanged. The missing Vietnamese CONTRIBUTING twin is tracked in [#7](https://github.com/davidthuong/webserver-ir-toolkit/issues/7).
3. Run `bash tools/build-signatures.sh --check`, `git diff --check` and `git diff -- docs/en/SIGNATURES.md docs/vi/SIGNATURES.md`; propose any wording corrections together.

**Evidence to attach:** A format/safety parity checklist and build-check output. Do not attach generated PHP fixtures or malware.

**Done when:**
- [ ] All literal syntax and exit codes agree and the same workstation-safe test is identified in both pages.
- [ ] Safety text rules out a working shell, upload endpoint or downloaded executable stage in either language.

**Size:** S

### 9. Check Vietnamese JSON schema, coverage and safety documentation parity
Labels: `good first issue`, `docs:vi`
**Why:** JSON consumers need the same field omissions, partial coverage and trust limits regardless of language.

**What to do:**
1. Compare `docs/en/JSON.md` and `docs/vi/JSON.md`: all record types/field order, the Coverage table, statuses, skipped versus zero findings, UTF-8 repairs, 200-input-byte excerpts, inventory caps and additive schema-1 promise.
2. Verify examples and paths against the English reference without changing the scanner or widening coverage. Record `CONTRIBUTING.md`'s absent VI twin as existing [#7](https://github.com/davidthuong/webserver-ir-toolkit/issues/7).
3. Run `git diff --check` and `git diff -- docs/en/JSON.md docs/vi/JSON.md`; submit a paired documentation correction, not a schema change.

**Evidence to attach:** A record/section/limit mapping and exact translation discrepancies. Use existing inert JSON examples only, no real report.

**Done when:**
- [ ] Section-only coverage for 1, 2, 2B, 3, 4, 5B, 10, 11, 13, 14, 15, 18 is not translated into finding support.
- [ ] Safety, counts-as-records and not-a-clean-verdict qualifications are equivalent.

**Size:** S

### 10. Check Vietnamese measurement recipe and historical-limit parity
Labels: `good first issue`, `docs:vi`
**Why:** `docs/en/MEASUREMENT.md` deliberately records gaps rather than pretending the historic clean set is fully reproducible; its Vietnamese twin must preserve that honesty.

**What to do:**
1. Compare `docs/en/MEASUREMENT.md` with `docs/vi/MEASUREMENT.md`: four commit pins, selected trees, seven known/five unrecorded plugin names, unrecorded historical patch versions, pinned future core recipe and all VM safety boundaries.
2. Compare the `--malware`, `--clean`, `--work`, `--keep` command, 80-file batches, section union, SHA256 dedupe, exit 2 refusal rules and exact-versus-approximate denominators. Do not download or measure malware for this documentation issue. For the absent CONTRIBUTING translation, reference [#7](https://github.com/davidthuong/webserver-ir-toolkit/issues/7).
3. Run `git diff --check` and `git diff -- docs/en/MEASUREMENT.md docs/vi/MEASUREMENT.md`; open a paired wording-only PR.

**Evidence to attach:** A pins/flags/safety checklist and specific corrections. State explicitly that no corpus rerun was performed.

**Done when:**
- [ ] Every pin, flag and limitation agrees, including that download availability was not checked during offline implementation.
- [ ] Historical 483/710 and approximately 33,700 are not replaced with invented reproducible or exact results.

**Size:** S

### 11. Add dedicated clean near misses for signatures 002, 005, 009 and 021
Labels: `good first issue`, `signature`
**Why:** These four files explicitly say “The clean control here is not specific to this pattern”; `docs/en/SIGNATURES.md`, A good clean control, names the same gap. This is a small grouped task; contributors may claim one ID first.

**What to do:**
1. Inspect `signatures/002-eval-assert-superglobal.sig` (request input near an evaluation-like call), `005-superglobal-function-call.sig` (array access versus an invocation), `009-indirect-superglobal.sig` (ordinary string/variable naming versus indirect request access), and `021-upload-client-name.sig` (ordinary filename handling versus the specific upload destination pattern). Preserve all existing detect and clean regression blocks.
2. For each, add a distinct minimal legitimate near miss as another `--- clean: unique-name.php` block before `--- end`, following `signatures/_template.sig` and `docs/en/SIGNATURES.md`. Use inert text; name the real software, exact version and relative source path in a comment when known. Never invent provenance. Explain which slightly greedier pattern the control guards; replace the generic-control note only once a dedicated control exists for that ID.
3. Run `bash tools/build-signatures.sh --check` and `bash tools/test-signatures.sh --patterns-only -v`. Do not edit pattern lines or regenerate the scanner for a controls-only PR. CI runs layer 2 on Linux.

**Evidence to attach:** Per-ID source/provenance and near-miss rationale, plus full detected/total and clean flagged/total output. No full software archive or working payload.

**Done when:**
- [ ] All four IDs have dedicated, nonduplicated clean controls (partial PRs explicitly leave the other IDs open).
- [ ] Build is current, own-pattern detections still pass, zero clean controls match any shipped pattern, and CI supplies end-to-end evidence.

**Size:** M

### 12. Add a versioned Contact Form 7 clean control with honest corpus scope
Labels: `good first issue`, `signature`
**Why:** `ROADMAP.md` names only seven of its historical 12 plugins. Contact Form 7 is not among those recorded names; `docs/en/MEASUREMENT.md` says the other five are unknown, so absence from that historic set cannot be proved. This task adds explicitly new, versioned control coverage, not an unsupported historical claim.

**What to do:**
1. Comment with a specific Contact Form 7 release, its official source/version and the relative file containing a legitimate construct close to one existing `signatures/NNN-*.sig` pattern. Confirm no current clean block already covers that excerpt with `grep -ni 'contact form 7' signatures/*.sig signatures/_shared/clean/*.fixture`. Obtain/review clean source separately; never run it or copy an entire plugin into this repo.
2. Add one minimal inert `--- clean:` block to the relevant numbered `.sig`, before `--- end`; its comment MUST name plugin, exact version and relative path. Explain the near miss per `docs/en/SIGNATURES.md`, not an arbitrary harmless string. Retain all existing controls and patterns.
3. Run `bash tools/build-signatures.sh --check` and `bash tools/test-signatures.sh --patterns-only -v`; open a PR with detected/total and clean flagged/total. Full scanner tests are Linux/CI only.

**Evidence to attach:** Versioned public source reference, short legitimate excerpt/rationale and test output. Do not claim Contact Form 7 was absent from all 12 historical plugins or that one excerpt measures the whole plugin.

**Done when:**
- [ ] One unique provenance-commented clean near miss is covered and no shipped signature flags it.
- [ ] Existing detection remains intact and the PR states the historical inventory limitation explicitly.

**Size:** S

### 13. Turn the Later remediation idea into a design-only safety note
Labels: `good first issue`, `docs:en`, `docs:vi`
**Why:** `ROADMAP.md`, Later, mentions separate remediation tooling with backup/rollback. This round excludes implementing cleanup; a bounded design note can record requirements without adding an unsafe feature.

**What to do:**
1. Read Later and Non-goals in `ROADMAP.md` / `docs/vi/ROADMAP.md`, `AGENTS.md` hard rules and `SECURITY.md`. Discuss the proposal in this issue before choosing a design.
2. Write `docs/en/REMEDIATION-DESIGN.md` and `docs/vi/REMEDIATION-DESIGN.md`, explicitly “proposal, not implemented”: separate tool/process, human-reviewed explicit input list, backup integrity, rollback limits, symlink/path races, audit trail and root-compromise rebuild boundary. No deletion commands, executable cleanup recipes, scanner hooks or implementation.
3. Run `git diff --check` and inspect `git diff -- docs/en/REMEDIATION-DESIGN.md docs/vi/REMEDIATION-DESIGN.md`; link the proposal from Later in both ROADMAPs without promising a delivery date.

**Evidence to attach:** Threat model, explicit non-goals and a bilingual mapping. No incident file list or host data.

**Done when:**
- [ ] Both pages define a reviewable safety contract and open questions, not a shipped cleanup feature.
- [ ] No code/signature/runtime change and no weakening of the scanner's read-only guarantee.

**Size:** S

### 14. Design and test opt-in integrity checking for Joomla third-party extensions
Labels: `help wanted`
**Why:** `ROADMAP.md`, Next, prioritises extension integrity. Section 17 verifies Joomla core, but section 19's manifest author/core flag is merely an attacker-writable claim.

**What to do:**
1. Inspect `webshell-triage.sh` section 17 lines 2192–2261 (official core packages), section 19 via `inventory_extensions` / `inventory_add`, and `docs/en/JSON.md`, Inventory. Propose a design in this issue first: how an operator selects an exact extension release/package, authenticates its source and supplies it without trusting installed update URLs.
2. Specify immutable offline package inputs, safe archive/path/symlink handling, PHP AND relevant JS comparison, modified/added/removed scope, exclusions and unavailable/truncated results. Never execute extension PHP, auto-fetch attacker-supplied manifest URLs, infer core integrity from author, or introduce a vulnerability database/new scanner dependency.
3. After design approval, add inert fixtures to a Linux-only test wired like `tools/test-inventory.sh`, paired EN/VI documentation, and opt-in implementation that preserves one-pass webroot discovery and no-JSON text behavior. On a disposable Linux lab run `bash tools/build-signatures.sh --check`, `bash tools/verify-readonly.sh`, `bash tools/test-signatures.sh -v` and `bash tools/test-inventory.sh /path/to/phase2-scanner.sh` using the pinned baseline preparation in `docs/en/JSON.md`; CI runs the complete matrix.

**Evidence to attach:** Exact extension/version/package source and trust design (no archive attachment), inert test cases, explicit skip/error results, detected/clean denominators and six-environment CI links.

**Done when:**
- [ ] The reviewed design never treats an unavailable package or author claim as verified.
- [ ] Implementation is opt-in/read-only, has tampered/untouched/unavailable and hostile-archive tests, and both language docs state exact coverage and remaining limits.

**Size:** L

### 15. Design off-host trust for baseline take and compare
Labels: `help wanted`
**Why:** `ROADMAP.md`, Next, notes that root can rewrite both local files and `tools/baseline.sh` state. Printing a hash helps only if the expected hash is retained outside that host.

**What to do:**
1. Read `tools/baseline.sh` lines 16–35 (interface), `snapshot`/`targets`, lines 119–143 (state creation and hash) and 147–183 (comparison); inspect `tools/test-baseline.sh`. Propose a documented workflow/design in this issue before code: trusted original snapshot versus suspect-host current measurements, who stores/authenticates the baseline and what root compromise can still falsify.
2. Preserve baseline metadata compatibility and exit 0/1/2. Keep transport operator-managed and separate: no automatic uploads, credential storage, remote execution or network dependency in either scanner or baseline tool. Define tampered/missing baseline handling and safe state paths without trusting state copied back from the suspect host.
3. After review, write paired `docs/en/BASELINE-OFFHOST.md` / `docs/vi/BASELINE-OFFHOST.md` and any narrowly agreed baseline interface/tests. Existing lab commands are `sudo bash tools/baseline.sh take --root /srv/www/site --state /root/ir-baseline` and `sudo bash tools/baseline.sh compare --state /root/ir-baseline`; explain the NEW offline workflow separately, not as flags that already exist. Run `bash tools/test-baseline.sh` only in a disposable Linux lab/CI.

**Evidence to attach:** Threat model, old-state compatibility results, inert NEW/MODIFIED/REMOVED/PERMS tests, failure exit codes and CI links. No real baseline, account paths, transport credentials or host inventory.

**Done when:**
- [ ] A trusted off-host baseline cannot be silently replaced by local state in the workflow; missing/untrusted inputs are inconclusive, not clean.
- [ ] Transport remains manual/outside the tools, existing state/exit semantics are retained and EN/VI limitations acknowledge attacker-controlled measurements on a root-compromised host.

**Size:** L

### 16. Extend JSON findings to the twelve section-only coverage areas
Labels: `help wanted`
**Why:** `docs/en/JSON.md`, Coverage and stable check slugs, lists 1, 2, 2B, 3, 4, 5B, 10, 11, 13, 14, 15, 18 as section records only. A zero there does not currently mean that every line of evidence has a JSON finding.

**What to do:**
1. Audit those exact sections in `webshell-triage.sh` against `json_finding`, `teej`, `logj` and `json_close_section` (locate helper names with `grep -nE '^json_|^teej|^logj|^sec ' webshell-triage.sh`). In this issue propose stable kebab-case check slugs and a coverage matrix; distinguish environment/inventory/status/summary information from infection findings. Section 18 must not double-count earlier evidence.
2. Implement in small PRs grouped by section, emitting from the same existing text-evidence sites without changing no-JSON output, adding a new webroot walk or new runtime dependency. Preserve skipped/unavailable/truncated meaning, omitted unknown fields and schema-1 additive compatibility. Do not serialize entire logs/configs or inflate artifact/account totals.
3. Add inert helper checks under `tools/test-json.sh` / `tools/test-json-regressions.sh`, and Linux integration cases using the existing signature/read-only test harness. Update `docs/en/JSON.md` and `docs/vi/JSON.md` with each completed group. Locally run `bash tools/build-signatures.sh --check` and `bash tools/test-signatures.sh --patterns-only -v`; full `bash tools/verify-readonly.sh` and `bash tools/test-signatures.sh -v` run on Linux/CI only.

**Evidence to attach:** Before/after section/check matrix, inert JSON examples/counts, absence/permission-error tests and no-JSON parity plus six-environment CI links. No real report data.

**Done when:**
- [ ] Each listed section is either implemented with tests and documented stable slugs, or explicitly marked informational/no-finding by the reviewed design; no silent zero-as-clean claim.
- [ ] Counts/summary agree, unavailable checks remain visible, scanner writes stay limited and bilingual coverage reflects exactly the merged work.

**Size:** L

### 17. Profile Joomla manifest parsing on bash 4.2 before optimising it
Labels: `help wanted`
**Why:** Section 19's Joomla parser cost was measured in PR #10 at about 2 ms per manifest on bash 4.2, about 0.4 s per Joomla 4 site on CentOS 7. These are historical observations, not timings measured by this issue or portable performance promises.

**What to do:**
1. Read `webshell-triage.sh` helpers `inventory_xml_clean`, `inventory_xml_field`, `inventory_xml`, `inventory_manifest` (lines 599–712) and `inventory_extensions`, plus `tools/test-inventory-helpers.sh` / `tools/test-inventory.sh`. `docs/en/JSON.md`, Tests and no-JSON text comparison, describes the 512-byte prefix, 64 KiB fallback and timing budgets.
2. On a disposable CentOS 7/bash 4.2 VM or the equivalent CI container, prepare Phase 2 as documented (`git show b4ae960:webshell-triage.sh > /path/to/phase2-scanner.sh`) and run `bash tools/test-inventory.sh /path/to/phase2-scanner.sh`. Profile the REAL Joomla manifest token path with inert manifests of varied size/comment/CDATA placement. Report all raw times, manifests/sites processed and minimums; do not use Git Bash timings as Linux evidence.
3. Propose only a measured, no-per-file-process optimisation. Retain bounded reads, comment/CDATA handling, symlink skipping, attacker-controlled metadata safety and unknown-field behavior. Extend inert helper tests and paired EN/VI JSON documentation if behavior/bounds change; rerun the Linux timing/functional checks and full CI.

**Evidence to attach:** OS/bash, scanner commit, manifest count/sizes, raw before/after samples, section 19 times and total minimums against the +250 ms functional / 1.30 s scale budgets. No real extension manifests containing host data.

**Done when:**
- [ ] A reproducible bash 4.2 profile identifies actual hot work and quantifies the change (or documents that no safe improvement was found).
- [ ] All parsing/safety tests and existing budgets pass; no weakened limits or new webroot walk/process pipeline masks a regression.

**Size:** M

### 18. Quote the literal root prefix in lab-check's access-log fixture
Labels: `good first issue`
**Why:** `tools/lab-check.sh` line 136 currently uses `${F_SIG#$ROOT}`. ShellCheck SC2295 points out that the root is interpreted as a pattern; a literal `[` or `*` in a valid lab root can yield a wrong request path.

**What to do:**
1. Inspect lines 134–136 of `tools/lab-check.sh`. Add an offline, inert bash string-expansion regression for roots containing spaces and literal glob characters, including `[site]` and `*`, proving the prefix is removed literally. Do not run the lab tool on a workstation or incident host.
2. Change only the inner parameter-expansion pattern quoting to `${F_SIG#"$ROOT"}` within its existing outer quotes. Keep the lab's fixture safety, cleanup and scanner behavior unchanged; no scanner source changes.
3. Run `bash -n tools/lab-check.sh`, pinned ShellCheck v0.10.0 `shellcheck -S warning tools/lab-check.sh`, and the new string-only test; wire that regression into an existing offline helper test if appropriate. Leave `bash tools/lab-check.sh --lab ...` to an authorized disposable panel lab, not this first edit.

**Evidence to attach:** Failing-before/passing-after inert expansion output, exact ShellCheck version/result and diff. No planted PHP, cron entry or access-log data.

**Done when:**
- [ ] A regression proves metacharacter roots remove the full literal prefix; SC2295 no longer appears at this expansion.
- [ ] The diff is limited to this quoting fix and its offline regression; bash 4.2 compatibility is checked in Linux CI.

**Size:** S

### 19. Measure candidate callback-based execution gaps before proposing a signature
Labels: `evasion`, `signature`, `help wanted`
**Why:** This class is a HYPOTHESIS until counted. The repo has no per-technique breakdown of the current 227 raw misses; do not assign any of them to this class without evidence. Existing signature 003 already covers some direct request-controlled callback forms.

**What to do:**
1. FIRST measure this candidate class on the pinned public corpus, on a disposable Linux VM you control, using [MEASUREMENT.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/MEASUREMENT.md): from the trusted checkout run `sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" --work "$LAB/work-callback" --keep`. Follow all VM/path/no-execution rules; manually classify kept miss evidence locally, report class count/eligible denominator, class misses/class total, overlaps and uncertainty. The tool measures detection, not automatic technique classification.
2. Compare `signatures/003-callback-superglobal.sig` and section 7 of `webshell-triage.sh` with the measured subset. Describe callable-accepting APIs as a technique class, not a new working chain. Use the [evasion form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=evasion.yml) for an inert reproduction; follow [safe synthetic rules](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/SIGNATURES.md#a-safe-synthetic-reproduction) (comments/undefined placeholders only, no complete request-to-execution path).
3. If measurement supports a narrow content rule, add the next unused numbered `.sig` from `signatures/_template.sig` with a non-working detect and a real-code clean near miss; retain existing controls. Run `bash tools/build-signatures.sh`, `bash tools/build-signatures.sh --check` and `bash tools/test-signatures.sh --patterns-only -v`. Re-measure both sets on the VM; Linux CI runs full regression tests. If unsupported, document the zero/inconclusive result instead of inventing a signature.

**Evidence to attach:** Corpus/scanner pins, exact counts with denominators and overlap rules, class description, inert reproduction and detect/clean results only. Never attach/hash-link live samples, payloads, archives or incident data; never execute corpus PHP.

**Done when:**
- [ ] Candidate count and actual misses are measured (including zero or inconclusive), not inferred from 227.
- [ ] Any justified `.sig` has both controls and zero clean false positives with denominators; otherwise the issue closes with evidence of no supported rule, not a fabricated detection claim.

**Size:** L

### 20. Measure candidate function names assembled across more than two steps
Labels: `evasion`, `signature`, `help wanted`
**Why:** This class is a HYPOTHESIS until counted. `webshell-triage.sh` section 7 covers some two-step input/use pairs and signature 011 covers particular character assembly; neither fact proves the class explains any of the 227 current raw misses.

**What to do:**
1. FIRST measure this class on the pinned public corpus on a disposable Linux VM per [MEASUREMENT.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/MEASUREMENT.md), using `sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" --work "$LAB/work-multistep" --keep` from the trusted checkout. Inspect/classify files only as text in the VM, report class count/eligible denominator and class misses/class total, and define how overlapping or ambiguous examples are counted. The tool does not classify multi-step behavior for you.
2. Compare measured properties with section 7 and `signatures/011-chr-function-name.sig`, `018-str-replace-call.sig`, `005-superglobal-function-call.sig`. Describe cross-statement name construction in words; submit only inert, undefined-placeholder/comment-based reproduction through the [evasion form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=evasion.yml), following [SIGNATURES.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/SIGNATURES.md). No operational reconstruction of a missed shell.
3. If a bounded POSIX ERE rule is justified, use the next unused `.sig` number with non-working detect and legitimate clean controls. Do not add a per-file interpreter/dataflow engine or a new webroot walk. Run `bash tools/build-signatures.sh`, `bash tools/build-signatures.sh --check`, `bash tools/test-signatures.sh --patterns-only -v`, and re-measure on the VM. State inability to express a safe rule rather than claiming arbitrary dataflow coverage.

**Evidence to attach:** Pins, class membership definition and counts/denominators, overlap/uncertainty notes, inert fixture rationale and detection/clean results. No real source, live-sample attachments or executable chain.

**Done when:**
- [ ] The class is quantified independently of the unclassified 227 misses.
- [ ] A measured narrow rule has both controls, no new clean false positives and Linux CI evidence, or its unsupported/out-of-scope limitation is documented honestly.

**Size:** L

### 21. Measure candidate non-base64 encoding gaps against existing decoder rules
Labels: `evasion`, `signature`, `help wanted`
**Why:** This class is a HYPOTHESIS until counted. Signatures 001 and 008 already name several non-base64 decoders, so “not base64” alone is not evidence of a gap. There is no measured per-technique split of the 227 raw misses.

**What to do:**
1. FIRST measure this candidate class on the pinned public corpus on a disposable Linux VM following [MEASUREMENT.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/MEASUREMENT.md): `sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" --work "$LAB/work-encoding" --keep`. Define encoding families from local text inspection without decoding/executing payloads; report class count/eligible denominator, class misses/class total and overlaps. Keep undecidable cases labelled unknown.
2. Compare `signatures/001-eval-of-decoder.sig`, `007-long-base64-literal.sig`, `008-layered-decoders.sig`, `011-chr-function-name.sig` and sections 7/16/17 of `webshell-triage.sh`. Propose a narrow observable property, not general encryption recognition or working encoded payloads. Use an inert placeholder/comment reproduction through the [evasion form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=evasion.yml) per [SIGNATURES.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/SIGNATURES.md).
3. Only for a supported lexical rule, add a next-unused-number `.sig` with non-working detect plus legitimate encoding/library clean near misses. Run `bash tools/build-signatures.sh`, `bash tools/build-signatures.sh --check`, `bash tools/test-signatures.sh --patterns-only -v`; re-measure malware and clean sets on the VM and require Linux CI. Do not lower heuristic thresholds without clean-set evidence.

**Evidence to attach:** Pins and denominators, family definitions and uncertainty, synthetic controls and before/after per-section counts. Never real encoded blobs, decoder chains yielding usable stages or sample attachments.

**Done when:**
- [ ] Measured counts distinguish already detected families from actual misses and unknown cases.
- [ ] Any proposed `.sig` is justified, has both controls and no clean regression; no supported rule is also a valid documented outcome, not a reason to invent one.

**Size:** L

### 22. Measure non-shell fragments separately before proposing a corpus denominator change
Labels: `evasion`, `help wanted`
**Why:** This class is a HYPOTHESIS for the current misses until counted. The ONLY recorded breakdown is that 61 of 255 EARLIER misses had neither request input nor an eval/exec-like call (includes, fragments and configs). It is not a classification of the current 227 misses, nor proof that every fragment is harmless.

**What to do:**
1. FIRST measure the pinned public corpus on a disposable Linux VM using [MEASUREMENT.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/MEASUREMENT.md) and `sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" --work "$LAB/work-fragments" --keep`. Keep the tool's full eligible denominator and 6/7/16/17 union intact; classify text locally and report candidate fragments/full denominator and detected versus missed fragments, with unknown/overlap counts. No automatic technique classifier is provided.
2. Propose a reviewable “functioning shell / fragment / unknown” rubric and separate adjusted metric in `docs/en/MEASUREMENT.md` and `docs/vi/MEASUREMENT.md`, cross-referencing `ROADMAP.md` / `docs/vi/ROADMAP.md`. No request input or familiar execution call is not a sufficient benignness test. Do not silently drop files from `tools/measure-corpus.sh` or rewrite historic 483/710.
3. Demonstrate any proposed classification logic with inert comments/placeholders only, per [SIGNATURES.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/SIGNATURES.md) and `SECURITY.md`. This is a denominator study, NOT a reason to add a `.sig` that detects innocent fragments. If a distinct malicious lexical class emerges, split a follow-up that requires its own non-working detect and legitimate clean controls plus `bash tools/build-signatures.sh --check` and `bash tools/test-signatures.sh --patterns-only -v`. For this study run `git diff --check` on the paired documentation proposal.

**Evidence to attach:** Corpus/scanner pins, full and proposed denominators, mutually explained categories and uncertainty, aggregate counts and inert rubric examples only. No raw samples, source fragments from malware or host data.

**Done when:**
- [ ] The proposed adjusted result is reported beside, never in place of, the full-set result and uncertainty is explicit.
- [ ] The historical 61/255 observation is not relabelled as today's measurement; EN/VI docs retain the original headline and limitations. No false “fragment equals clean” signature ships.

**Size:** M
