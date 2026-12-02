# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Default section 19 CMS/extension inventory before the final SUMMARY: WordPress
  plugins, must-use plugins and themes; Joomla 3+ manifests with visible core-author
  claims; Drupal 7/8+ module, theme and profile metadata. Bounded static reads only,
  no PHP execution, extra tree walk, runtime dependency or vulnerability lookups.
- Schema-1 inventory records and site counts, bilingual coverage/limits documentation,
  workstation-safe parser/candidate performance tests, hostile-object end-to-end
  fixtures and absolute runtime budgets on all six Linux CI environments (+150 ms
  over Phase 2 on the fixture tree, section 19 at most 1.30 s on a scale tree): seven runs each (five if projected over eight minutes), with 600
  headerless PHP helpers, 40 plugin headers and 200 Joomla manifests. Optional
  section-19-only timing stays on stderr; batched WP preselection and a one-pass,
  early-stop Joomla parser avoid reading/parsing every helper or manifest file list.
- Phase 2 no-JSON text comparison with fail-closed removal of only section 19 and
  its one CMS summary line; read-only fixtures now include all three CMS families.
- Opt-in `--json FILE` JSON Lines: exclusive new-file reservation, deferred fd flush,
  run/summary and all section statuses, stable signature IDs, finding coverage for
  sections 5/6/7/8/9/12/16/17, explicit optional-check status and truncation markers.
- Pure-bash UTF-8 JSON escaping tests, strict Python 2.7/3 test-only validation,
  JSON read-only/refusal assertions, and clean-container no-JSON text-parity checks.
- Bilingual JSON schema, safety, coverage, stability and run-comparison guidance.
- Phase 0 groundwork: AGENTS.md, CHANGELOG.md, Code of Conduct, bilingual issue forms,
  PR template, labels script, CODEOWNERS, shellcheck CI job and Dependabot for GitHub Actions.
- Numbered signature data files with metadata, detect and clean controls, a contributor template,
  shared heuristic fixtures, and bilingual signature-format and safe-fixture guidance.
- Signature build/check tool, shared bash 4.2 parser, own-pattern assertions, per-signature
  verbose results, and a build-drift gate in all six CI environments.

### Changed

- Load signature-test fixtures from `signatures/` instead of inline heredocs; keep the scanner
  byte-identical and single-file, the layer 2 checks unchanged, and the 22/22 detection and
  0/24 clean-control counts. Contributors edit data, then regenerate the scanner at build time.

## [0.1.0] - 2026-12-02

### Added

- Both-directions signature self-check: extract the shipped patterns, check compilation,
  detection and clean controls, and read end-to-end findings back from the report. (#1)
- Linux CI on six environments: Ubuntu runner as root, CentOS 7, AlmaLinux 8/9,
  Debian 12 and Ubuntu 24.04; inconclusive checks fail CI. (#1)
- Lab-only panel self-check with inert fixtures, explicit `--lab` opt-in and cleanup. (#1)
- Detection for decoder calls prefixed by `eval("?>" . ...)`, backtick execution of
  superglobals, client-filename uploads and a section 7 heuristic for request input
  later passed to shell-command functions or backticks. (#1)
- Joomla core integrity under `--checksums`: compare the exact official release,
  report modified core files and added PHP in shipped directories, and explicitly
  report releases that cannot be fetched as not verified. Untouched releases
  3.10.12, 5.3.4 and 6.2.0 gave 0/0; all five planted changes were reported. (#2)
- `tools/baseline.sh take|compare`: reuse roots from scanner reports or `--root`,
  watch webroots and persistence points, report NEW / MODIFIED / REMOVED / PERMS,
  prioritise PHP and persistence, and print the baseline hash for off-host keeping. (#3)
- Baseline regression self-check in all six CI environments; a Virtualmin lab run
  compared clean and detected a dropped PHP file. (#3)

### Changed

- README and ROADMAP lead with public-corpus measurements: 710 unique PHP samples
  and ~33,700 clean PHP files; content-based detection rose from 455/710 to 483/710,
  signatures from 369/710 to 373/710, with 0 false positives after fixing 8. (#1)
- Document what synthetic-tree CI proves, what it cannot prove about panels, and
  the limits of historical field verification; include section counts in the
  read-only self-check verdict. (#1)
- Record the Plesk re-check at 10/10 and limit `--http` verification to domain mapping
  and fetching, not content comparison. (#2)
- Baseline handling tracks only PHP under cache/tmp/logs/sessions, limits writes
  to `/root/ir-baseline` (700) and a private temporary directory, and uses exit
  0/1/2 for cron. (#3)

### Fixed

- Eight signature false positives, each covered by a clean fixture, and false
  matches on backticks in clean-code docblocks in the new section 7 heuristic. (#1)
- Plesk scheduled-task queries, nginx/Apache `.htaccess` reporting, database-derived
  document roots, duplicate nested-root scans, summary zeroes and AllowOverride lookup. (#1)
- cPanel document-root discovery, compressed and rotated access logs, duplicate log
  reads, addon-root account attribution, PHP version probing, EasyApache config
  lookup and failed WHM login reporting. (#1)
- Imunify 8.x status/config inspection and ImunifyAV identification; replace the
  diagnostic upload command with local service state to avoid sending host data. (#1)
- `--http` domain discovery outside DirectAdmin, skipped or unreachable site
  reporting, child-domain coverage, HTTP fallback and duplicate report lines. (#1)
- CyberPanel and Virtualmin detection, Pure-FTPd process and syslog handling,
  PAM-style ProFTPD logins and Apache virtual-host domain mapping. (#1)
- Baseline cache/tmp exclusions that matched the whole path and lost non-PHP files
  whenever a webroot was beneath a directory named `tmp`. (#3)
- Replace a real account name in a code-comment example with a placeholder. (#4)

[Unreleased]: https://github.com/davidthuong/webserver-ir-toolkit/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/davidthuong/webserver-ir-toolkit/commits/v0.1.0
