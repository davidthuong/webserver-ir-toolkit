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

Order: `type`, `schema`, `tool`, `host`, `started`, `root`, `panels`, `webserver`,
`roots`, `options`.

| Field | Meaning |
|---|---|
| `type` | `run` |
| `schema` | Integer `1` |
| `tool` | `webshell-triage.sh` |
| `host` | The report's hostname |
| `started` | UTC ISO-8601 timestamp ending in `Z`, captured before scanning |
| `root` | Boolean: whether the run had UID 0; false means checks may be incomplete |
| `panels` | Array of every detected panel, empty if unknown |
| `webserver` | Detected web-server description, including `unknown` when unresolved |
| `roots` | Final deduplicated scanned roots; not the unvalidated CLI inputs |
| `options` | In order: `days` (integer), `http`, `checksums`, `no_nice`, `explicit_roots` (booleans). `no_nice` describes the CLI flag, not inherited process priority |

Detection fields describe the completed run even though `run` is serialized first.
`version` is intentionally absent until Phase 4 introduces `IR_VERSION`.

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

### `section` — every section, including 2B, 5B and 18

Order: `type`, `id`, `title`, `status`, optional `reason`, `findings`, `truncated`.
One record is emitted when the next section opens; section 18 closes before summary.

- `status`: `ran`, `skipped`, or `not-requested`; `reason` explains unavailability.
  `ran` means execution was attempted, **not** that every command succeeded or all
  files were readable. A non-root run is not silently described as fully verified.
- No roots: sections 6–12, 16, 17 are `skipped` with the exact reason `no webroots`.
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
`findings_total`. `ended` is UTC `Z`. `sections` maps every ID to `{status,findings}`.
`verdict_sections` lists IDs with `ran`, not independently validated clean sections;
`skipped_sections` lists the other IDs. `findings_total` is the sum of emitted
finding records, not the number of unique infected files.

## Coverage and stable check slugs

All 20 sections emit section records. Findings currently cover:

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
bash tools/test-json.sh                       # extracted helpers only; workstation-safe
bash tools/build-signatures.sh --check
# Linux/CI only, never on a workstation with endpoint AV:
bash tools/test-signatures.sh -v
bash tools/verify-readonly.sh
```

CI compares Phase 1 commit `8bc6dbc` with this scanner without JSON in each clean
distro container, before fixture tests. It retains all sections and masks only
process/socket rows in sections 3/4, header date, uptime/load, random WORK names,
and the timestamp in the exact printed `tar czf /root/evidence-YYYY-MM-DD-HHMM.tar.gz
-T /tmp/tmp.<WORK>/cand` archive command under NEXT STEPS. That timestamp mask does
not alter excerpt evidence containing similar text.
Exact rerun commands from a checkout with that commit available (no extra network):

```bash
git show 8bc6dbc:webshell-triage.sh | docker exec -i lab bash -c 'cat > /opt/phase1-scanner.sh'
docker exec lab bash /src/tools/test-text-parity.sh /opt/phase1-scanner.sh
```

Here `lab` must be a fresh supported Linux container with the checkout mounted
read-only at `/src`, GNU tools installed as in CI, and no competing scans. The
script compares both report and terminal output. A live root host remains
race-prone even with these masks: logins, logs, system units or temporary files can
change between runs. Diagnose differences; do not widen masks just to turn CI green.
