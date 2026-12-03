# JSON Lines output

[Tiếng Việt](../vi/JSON.md) · [README](../../README.md)

## Enable and store safely

```bash
sudo bash webshell-triage.sh --root /srv/www/site --out /root/triage.txt \
  --json /root/triage-new.jsonl
```

JSON is opt-in. The report is still produced; the only additional header line is
`json:   /absolute/path`. Without `--json`, report and terminal text are unchanged.
The scanner writes its report, the JSON file if requested, and private temporary
bookkeeping under WORK; it does not modify examined files.

- FILE must be a **new file**, with an existing writable/searchable parent.
  The physical parent is resolved to an absolute path before scanning or changing
  directories. Relative paths refer to the launch directory.
- Existing files of any type and symlinks (including dangling symlinks) are refused.
  A path equal to the report (including its fallback destination) is refused.
  Refusal of an existing JSON target happens **before touching the report**.
- The file is reserved exclusively with bash noclobber and kept open on fd 9.
  Records are buffered under WORK and flushed through that descriptor **only at
  the end**. An empty JSON file cannot match itself during signature scanning,
  even inside a scanned directory. Use a protected output directory on a suspect
  host: exclusive creation is not protection against an attacker rewriting its parent.
- Interruption or early failure can leave an empty file. A write failure at the end
  can leave incomplete output; require both `run` and final `summary` before using it.
  Buffer reads, record/counter appends and descriptor writes are checked explicitly,
  without relying on `set -e`. A WORK error flag carries append failures out of
  pipeline subshells; a failed buffer read cannot be followed by a successful summary.
  Do not pre-create FILE with `touch`, and choose another name for a rerun.
- JSON mode requires `--days` to be a nonnegative decimal integer. No additional
  runtime dependency is needed: no Python, jq or iconv in the scanner.

## Records and field order

UTF-8 JSON Lines: one object per LF-terminated line, no outer array. Unknown fields
must be ignored. Fields unavailable to a check are **omitted**, never `null`.
The following order is the producer's fixed order (consumers should use JSON keys).

### `run` — first record

Order: `type`, `schema`, `tool`, `version`, `host`, `started`, `root`, `panels`, `webserver`,
`roots`, `options`.

| Field | Meaning |
|---|---|
| `type` | `run` |
| `schema` | Integer `1` |
| `tool` | `webshell-triage.sh` |
| `version` | Tool `IR_VERSION`, currently `0.2.0`; additive in schema 1 |
| `host` | The report's hostname |
| `started` | UTC ISO-8601 timestamp ending in `Z`, captured before scanning |
| `root` | Boolean: whether the run had UID 0; false means checks may be incomplete |
| `panels` | Array of every detected panel, empty if unknown |
| `webserver` | Detected web-server description, including `unknown` when unresolved |
| `roots` | Final deduplicated scanned roots; not the unvalidated CLI inputs |
| `options` | In order: `days` (integer), `http`, `checksums`, `no_nice`, `explicit_roots` (booleans). `no_nice` describes the CLI flag, not inherited process priority |

Detection fields describe the completed run even though `run` is serialized first.
Phase 4 adds `version` immediately after `tool`, without changing `schema:1`.
The text header also appends `  version=0.2.0`; `--version` prints it without scanning.

### `finding` — report evidence, not a malware verdict

Section 6 order: `type`, `section`, `check`, optional `sig_id`, `path`, optional
`line`, `excerpt`, optional `mtime`, `owner`, `size`, `perm`.

```json
{"type":"finding","section":"6","check":"signature","sig_id":"WSIR-SIG-001","path":"/srv/www/site/suspect.php","line":12,"excerpt":"example match","mtime":"2026-11-30T10:00:00Z","owner":"siteuser","size":123,"perm":"644"}
```

- `section` is a string ID; `check` is a stable kebab-case sub-check slug.
- `sig_id` comes from the scanner's generated SIGIDS block, in PATTERNS order.
  Only the at-most-150 actually reported candidates are attributed, with one grep
  per shipped pattern over that set and at most four matching source lines per file.
  Repeated matches on one line create only one attribution lookup row per ID.
  Filename NUL delimiters keep colon paths safe. The SIGIDS file is created only
  with JSON enabled, so no-JSON newest-file listings gain no extra bookkeeping file.
  Attribution is **per source line**: a hit matching multiple pattern IDs emits one
  record per ID, in pattern order. Multiple `grep -o` hits on one line remain separate
  evidence. An unexpectedly unattributed hit omits `sig_id`.
- `line` is the positive decimal source line number when the printed hit is valid
  `N:MATCH`. `excerpt` is exactly the printed section 6 `hit: N:MATCH` text after
  the existing 200-byte whole-line cut, minus the indentation and `hit: N:` prefix;
  it may therefore be shorter than 200 bytes. For a binary-file or other nonnumeric
  diagnostic, `line` and `sig_id` are omitted, and `excerpt` retains the entire
  printed report line, including its `    hit: ` prefix. Path and available metadata
  remain present; no line `0` is invented. The text grep pipeline is unchanged.
- `mtime` is UTC ISO-8601 `Z` converted from the epoch in the same stat batch used
  for the printed metadata; `owner` is its user part, `size` the byte count (integer),
  and `perm` the octal mode string. Unreadable stat fields are omitted.

Other sections: `type`, `section`, `check`, optional `path`, `excerpt`, optional
`excerpt_truncated`. The excerpt is the report line, cut to at most 200 **input
bytes**; `excerpt_truncated:true` means this additional JSON-only cut was needed.
`path` uses the existing artifact collector's rule: the final space-delimited token
is included if it starts with `/` (including a bare absolute path). It is not a
parser for grep prefixes or every filename with spaces. Such evidence still has an
excerpt even when no path can be extracted. Section 6 supplies its path explicitly.

Listings, cron contents, permission anomalies and package-check diagnostics are
also evidence records. Counts are **emitted records**, not distinct files, sites,
confirmed infections or a severity score.

### `check` — sub-check availability

Order: `type`, `section`, `check`, `status`, `reason`. This additional record keeps
optional checks visible without mislabelling all of section 17 as skipped.
`http`, `wordpress-checksums`, `joomla-checksums` emit `not-requested` when their flag
is off. Missing wp-cli, inability to drop privileges and unknown HTTP domains emit
`skipped` diagnostics. These records are not findings and do not increment counts.
A no-webroots section 6 emits `check:temporary-directories,status:ran` if the
pre-existing temporary-directory scan still runs; this does not change the section's
`skipped` status. Other checks that actually run are not invented as root skips.

### `inventory` — installed CMS metadata, not a finding

Order: `type`, `cms`, optional `version`, `root`, `extensions`, `extensions_truncated`.
One record per detected physical site root, emitted within section 19. `cms` is
`wordpress`, `joomla` or `drupal`; Drupal 7 also uses `drupal`. `root` is the full
absolute directory resolved by `cd -P`. Text also keeps the full root, escaping
backslashes and control bytes (`\n`, `\t`, `\xNN`) instead of truncating site identity.

```json
{"type":"inventory","cms":"wordpress","version":"6.4.3","root":"/srv/www/site","extensions":[{"kind":"plugin","slug":"woocommerce","name":"WooCommerce","version":"8.5.2"},{"kind":"mu-plugin","slug":"loader"}],"extensions_truncated":false}
```

Extension order: `kind`, `slug`, optional `name`, optional `version`, then Joomla-only
`core` (boolean). Missing names/versions are omitted, never `null`; text shows `?`
for an unknown version. Kinds are WordPress `plugin`, `mu-plugin`, `theme`; Joomla
`component`, `module`, `plugin`, `template`, `package`, `library`; Drupal `module`,
`theme`, `profile`. Joomla plugin slugs are `group/name`; other slugs come from the
directory or metadata basename, never a path claimed inside a manifest.

- Candidate sites are existing ROOTS and their immediate subdirectories only, with
  physical-path deduplication. Symlinked candidate directories, metadata files and
  intermediate directories within a site are skipped. No new recursive walk.
  WordPress takes precedence over Joomla, then Drupal, if markers coexist.
- Core versions come from fixed version files. WordPress reads plugin and theme
  **comments in the first 8 KiB**, including single-file plugins; headerless plugin
  directories are section 16's job, not inventory entries. Must-use PHP files are
  included even without a header. Regular, non-symlink plugin/theme files are
  preselected in one NUL-delimited xargs/grep batch per kind, not read/parsed one
  by one. This coarse grep can scan beyond 8 KiB; only the bounded comment parser
  selects entries. No match is normal; a grep error discards that batch's partial
  candidates without aborting the scan. A private matching control operand under
  WORK distinguishes grep's no-match from error across xargs argument-size batches;
  its path is always discarded before any metadata load. Joomla <3 is not inventoried. Modern Joomla
  extension/install-root manifests are read only at the documented shallow paths.
- Drupal 8+ reads fixed-depth `.info.yml` globs in modules/themes/profiles and
  site-local modules/themes (including submodules); Drupal 7 reads site-local
  `.info` globs. Never `core/`, `tests/` or `node_modules/`. These are simple scalar
  parsers, **not full XML/YAML/PHP interpreters**: no entity expansion, DTD fetch,
  includes, expressions, multiline YAML values or activation/database queries.
- Metadata reads/parsing are bounded to 8,192 bytes for headers/Drupal extension
  metadata, and 65,536 bytes for core versions/Joomla manifests. Joomla tries a
  512-byte prefix first and stops only after all three metadata fields have closed
  outside comments/CDATA; otherwise it reads the remainder of the same 64 KiB
  bound. One token pass extracts the first name/version/author. Fields beyond the
  bounds are unknown. Names/slugs/versions use their first line, strip surrounding quotes and
  whitespace, drop C0 controls/DEL, and truncate to **100 input bytes**. `json_str`
  then repairs invalid UTF-8. Text uses sanitized scalar values as-is (non-core
  extension rows also show names); roots are never subject to the 100-byte cap.
- Joomla `core:true` means only **the manifest claims author `Joomla! Project`**,
  never verified integrity. The text always includes every accepted slug/version:
  third-party rows individually, core-claimed rows compactly wrapped to 200 bytes.
  A backdoor can make the same author claim; do not filter these out of review.
- At most MAXHITS (400) sites and 400 extensions/report lines per site. A limit is
  noted in text and section 19 `truncated:true`; an extension limit also sets that
  site's `extensions_truncated:true`. Counts describe accepted entries, not a
  complete installation when truncated. Long core-claimed rows may reach the line
  cap before 400 entries. Extensions are read with no per-file process spawns.

This is unverified installed-file metadata, not enabled-state or vulnerability
data. No comparisons, outdated flags, network calls, PHP, wp-cli or drush are used
by inventory. File replacement during a live scan remains a race: regular-file
and symlink checks are not an atomic filesystem snapshot or an `O_NOFOLLOW` open.

### `section` — every section, including 2B, 5B, 19 and 18

Order: `type`, `id`, `title`, `status`, optional `reason`, `findings`, `truncated`,
then section-19-only `inventory` (number of emitted site records). Section 19 has
`findings:0`: inventory never goes into ARTIFACTS or infection/account totals.
One record is emitted when the next section opens; section 18 closes before summary.
Section order is `1,2,2B,3,4,5,5B,6,7,8,9,10,11,12,13,14,15,16,17,19,18`:
**key by ID, never by position**. Section 19 runs before 18 so SUMMARY stays last.

- `status`: `ran`, `skipped`, or `not-requested`; `reason` explains unavailability.
  `ran` means execution was attempted, **not** that every command succeeded or all
  files were readable. A non-root run is not silently described as fully verified.
- No roots: sections 6–12, 16, 17, 19 are `skipped` with the exact reason `no webroots`.
  Section 19 prints `no webroots -- nothing to inventory`. With roots but no CMS,
  section 19 is `ran`, `inventory:0`, with an explicit no-installation text message.
  Section 6 retains its pre-existing temporary-directory scan, whose availability
  is reported separately as described above; findings from that scope can still
  appear. The section status describes webroot availability, not whether ancillary
  checks ran, just as section 14 can retain its login-activity listing.
- Section 5B is skipped if both Imunify and maldet are absent. Section 14 is skipped
  with `no access logs found` when none were found (the separate login-activity
  listing in that section can still run). No existing whole-section root bail exists.
- `findings` counts this section's emitted finding records, including duplicate
  signature IDs for one hit; zero in a section-only coverage area does not mean clean.
- `truncated` is true on a 151st section 6 candidate, or when a section's cap sees
  MAXHITS+1 lines (default MAXHITS 400). The first MAXHITS report lines are unchanged.
  Smaller existing `head` limits such as four signature hits and top-ten listings
  are not comprehensively tracked by this flag.

### `summary` — final record

Order: `type`, `ended`, `sections`, `verdict_sections`, `skipped_sections`,
`findings_total`, `inventory_sites`. `ended` is UTC `Z`. `sections` maps every ID
to `{status,findings}`. `verdict_sections` lists IDs with `ran`, not independently
validated clean sections; `skipped_sections` lists the other IDs. `findings_total`
is the sum of emitted finding records, not unique infected files. `inventory_sites`
equals section 19's `inventory` and the number of emitted inventory records; it is
separate from findings. These additions keep `schema:1`.

## Coverage and stable check slugs

All 21 sections emit section records. Section 19 emits inventory records only.
Findings currently cover:

| Section | `check` slugs |
|---|---|
| 5 | `ld-so-preload`, `ld-preload-env`, `user-crontab`, `system-cron`, `directadmin-crontab`, `plesk-scheduled-task`, `systemd-recent`, `systemd-command`, `shell-startup`, `ssh-authorized-key`, `ssh-config-sudoers`, `account`, `suid` |
| 6 | `signature` |
| 7 | `long-line`, `two-step-variable-function`, `two-step-command`, `low-whitespace` |
| 8 | `php-in-non-php` |
| 9 | `htaccess`, `htaccess-cloaking`, `php-ini` |
| 12 | `upload-dir-executable`, `double-extension` |
| 16 | `owner-readonly`, `world-writable`, `zero-byte-php`, `random-text`, `wordpress-autoloader`, `plugin-no-header`, `unexpected-core-directory`, `xor-decoder`, `document-element-script`, `builtin-name`, `blockchain`, `cloaking` |
| 17 | `long-base64`, `long-line`, `wordpress-checksums`, `joomla-checksums`, `php-in-non-php`, `http` |
| 1, 2, 2B, 3, 4, 5B, 10, 11, 13, 14, 15, 18 | Section records only; finding coverage is follow-up work |

## Escaping, limitations and stability

`json_str` uses a pure-bash byte loop with **local** `LC_ALL=C`, validates UTF-8
(including overlong sequences, surrogates and the U+10FFFF boundary), preserves
valid multibyte text, and replaces each invalid byte with U+FFFD (`�`). No
iconv is used. Printable ASCII takes a no-process fast path, escaping only quote
and backslash. Controls use short JSON escapes where available, otherwise
`\u00XX` (including DEL). Bash strings cannot contain NUL.

GNU `cut -c1-200` is byte-based here: a report excerpt may end inside a UTF-8
character; JSON repairs that broken sequence with U+FFFD. The 200-byte bound is on
input evidence before escaping/replacement, not JSON wire length. Newlines in
filenames cannot be represented faithfully by the existing line-oriented
pipelines, a pre-existing text-report limitation too. File changes during a live
scan can also make metadata/hit attribution race; this is not an atomic snapshot.

Within 0.x minor versions, schema changes are additive only: consumers must ignore
unknown keys and record types. New fields (including Phase 4 `version`) and newly
covered checks can appear; do not treat record counts as comparable without
checking the tool's coverage and section statuses. A schema-breaking change needs
a new `schema` value. Synthetic-tree CI does not verify control-panel paths.

## Compare two runs

jq is an optional analyst tool, **not a scanner dependency**:

```bash
jq -c 'select(.type=="finding") | {section,check,sig_id,path}' a.jsonl | sort > a.txt
jq -c 'select(.type=="finding") | {section,check,sig_id,path}' b.jsonl | sort > b.txt
comm -13 a.txt b.txt    # newly observed records
comm -23 a.txt b.txt    # records no longer observed
```

Check final summaries and skipped/truncated sections first. This comparison does
not include excerpts or timestamps and does not prove that a missing finding was
remediated.

## Tests and no-JSON text comparison

```bash
bash tools/test-json.sh                       # JSON + inventory/filter helpers; workstation-safe
bash tools/build-signatures.sh --check
# Linux/CI only, never on a workstation with endpoint AV:
bash tools/test-signatures.sh -v
bash tools/verify-readonly.sh
```

CI compares Phase 3 commit `a9620cc` with this scanner without JSON in each clean
distro container, before fixture tests. From the **NEW header only**, it removes
exactly the appended `  version=X.Y.Z` token. Both streams must contain exactly
one correctly shaped header; missing, duplicate or malformed headers **fail**.
Section 19 and its CMS summary line are now compared in full, with no exclusion.
Workstation-safe helper tests cover malformed headers and inventory preservation.

The existing masks remain: process/socket rows in sections 3/4, header date,
uptime/load, random WORK names, and the timestamp in the exact printed
`tar czf /root/evidence-YYYY-MM-DD-HHMM.tar.gz -T /tmp/tmp.<WORK>/cand` archive
command under NEXT STEPS. The timestamp mask does not alter excerpt evidence.
Exact rerun commands from a checkout with that commit available (no extra network):

```bash
git show a9620cc:webshell-triage.sh | docker exec -i lab bash -c 'cat > /opt/phase3-scanner.sh'
docker exec lab bash /src/tools/test-text-parity.sh /opt/phase3-scanner.sh
# Inventory timings deliberately keep their older Phase 2 comparison:
git show b4ae960:webshell-triage.sh | docker exec -i lab bash -c 'cat > /opt/phase2-scanner.sh'
docker exec lab bash /src/tools/test-inventory.sh /opt/phase2-scanner.sh
```

The inventory test validates exact inert CMS/extension sets, strict JSON and text,
then adds scale to the benchmark tree: another WordPress site with 40 plugins,
40 main headers and **600 headerless ~20 KiB PHP files**, and another Joomla site
with **200 ~4 KiB core-style manifests**. It checks that both scale sites actually
appear in the new report. No-JSON wall time uses `date +%s%N`: seven alternating
runs per scanner, all raw times, both minima and their ratio. If the first pair
projects the whole test above eight minutes, it prints the reason and uses five
runs each instead. Two absolute budgets gate it: on the functional fixture tree the
minimum may grow by at most **250 ms** over Phase 2, and on the scale tree section 19
may take at most **1.30 s**. Both ratios are printed for information.

Each benchmark run sets `IR_TIME_SECTION19=1` for both scanner versions. Only the
new version uses it: two timestamps around `inventory_run` print
`section19 wall ns: N` to **stderr only**, never report/JSON. Every section time
is printed separately and as a raw-time list. Timestamp overhead remains inside
the Phase 3 total; the flag is off by default. No locale or other scanner
environment is changed. Workstation-safe `tools/test-inventory-helpers.sh` also
requires 300 headerless ~20 KiB files to finish candidate selection within ten
seconds and a PATH-local counting wrapper verifies one grep invocation (two with
themes). It tests NUL-delimited paths, late headers, mixed match/no-match batches,
error-output discard and manifest early-stop/fallback parity. These tests never
start the scanner.

Timeout or missing Linux/root/Python/timeout prerequisites cannot be reported as
a successful test. Python is a test dependency only.

Here `lab` must be a fresh supported Linux container with the checkout mounted
read-only at `/src`, GNU tools installed as in CI, and no competing scans. The
script compares both report and terminal output. A live root host remains
race-prone even with these masks: logins, logs, system units or temporary files can
change between runs. Diagnose differences; do not widen masks just to turn CI green.
