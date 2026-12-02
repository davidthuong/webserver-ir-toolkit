# Adding and maintaining signatures

[Tiếng Việt](../vi/SIGNATURES.md) · [Contributing](../../CONTRIBUTING.md)

## Data, not scanner edits

Add a signature by adding one numbered file under `signatures/`. The build tool
regenerates the PATTERNS heredoc and the SIGIDS list in `webshell-triage.sh`, in the
same order with retired entries skipped in both. `--check` validates both blocks,
including exactly-one complete delimiter pairs. Commit both the data
and the generated scanner; do not hand-edit the heredoc. The scanner remains a
complete, single deployable bash file, with no runtime parser or new dependency.
This is a **build-time** action on the repository, not something the deployed
scanner does; its read-only guarantee is unchanged.

## Format reference

Only `signatures/[0-9][0-9][0-9]-*.sig` are signatures. `_template.sig` is a
commented example, not a loaded signature. Use UTF-8 without BOM and LF endings
(`.gitattributes` enforces LF for `.sig` and `.fixture`). The shared parser uses
bash 4.2 `while IFS= read -r`; it never sources or evaluates these files.

All header keys come before the first block marker. Keys appear once, as
`key: value`; optional `refs:` and `notes:` may have no value. Header lines that
start with `#` are comments. Blank header lines, unknown keys and duplicate keys
are errors. Header values are single lines; no YAML quoting or escaping applies.

| Key | Required | Meaning |
|---|---|---|
| `id` | yes | `WSIR-SIG-NNN`, matching the three-digit filename prefix |
| `title` | yes | Short description of the property being detected |
| `section` | yes | `6`; other sections use shared fixtures, not numbered patterns |
| `author` | yes | Attribution, for example `github:your-handle` |
| `added` | yes | Introduction date, `YYYY-MM-DD`; retain the original date on edits |
| `refs` | no | Reference links on one line; empty or omitted is fine |
| `notes` | no | Rationale, scope, limitations, or why a control is only generic |
| `status` | no | Omit for active signatures; the only explicit value is `retired` |
| `pattern` | yes | Exactly one POSIX ERE line, compiled by `grep -E` |

Everything after `pattern: ` is preserved **verbatim**, including backslashes,
quotes and spaces. Do not surround the ERE with additional shell quotes. There
is no `grep -P` and no multiline pattern syntax. The exact line `PATTERNS` is
reserved: it would terminate the generated shell heredoc, so the build rejects it.

### Blocks

Every numbered signature needs at least one `detect` and one `clean` block,
including retired records. Use the template for a complete example:

```text
--- detect: synthetic-detect.php
<?php // WSIR_SYNTHETIC_022: inert sentinel, not a payload
--- clean: synthetic-clean.php
<?php // An inert near miss belongs here, with its source named.
--- end
```

- A block begins with exactly `--- detect: filename` or `--- clean: filename`.
  The filename determines its extension; use `.php` or `.js` as appropriate.
- Filenames must be nonempty basenames using letters, digits, `.`, `_` or `-`,
  not `.` or `..`. No paths, spaces or traversal. Detect names must be unique
  across the whole lab's malicious directory; clean names across its clean directory.
- Every following line is literal fixture content until the next block marker
  or `--- end`. Blank lines, indentation and `#` comments inside blocks are data.
  Each content line is written with a trailing newline; no interpolation occurs.
- One final `--- end` terminates the file. Do not place content after it.
  Unknown `--- ` block kinds and missing terminators are errors.
- The test writes these texts **only inside its temporary lab**, then removes it.
  Never add the resulting `.php` or `.js` files to the repository.

Fixtures for checks that are not individual section 6 patterns live under
`signatures/_shared/section7/`, `_shared/section16/`, and `_shared/clean/` as
`*.fixture`. They use the same block syntax without headers, end in `--- end`,
and may contain several blocks. The first two directories allow only `detect`;
the last allows only `clean`. The shared clean control is `jquery-domeval.js`.

### Numbering and retirement

The three-digit prefix is the scanner's pattern order. Choose the next unused
number; **never renumber or reuse a number**, even after retirement. The first
migration preserves the existing 001–021 order byte for byte.

To retire a pattern, retain its file, id, metadata and controls and add
`status: retired` before the blocks. Rebuild and test. Both tools still validate
the record; the build omits its pattern and the test does not emit its fixtures
or require its pattern in the scanner. Explain the reason in `notes:` and the PR.

## Build, check and test

From the repository root, for a new signature (022 is the next number at the
initial migration; check the current files before choosing it):

```bash
cp signatures/_template.sig signatures/022-your-pattern.sig
# Edit the file: metadata, pattern, detect reproduction and clean control.
bash tools/build-signatures.sh
bash tools/build-signatures.sh --check
bash tools/test-signatures.sh -v                 # Linux host or CI only
# Off Linux/on a workstation, use this INSTEAD of the full test:
bash tools/test-signatures.sh --patterns-only -v
```

The build validates all numbered signatures and shared fixtures before replacing
the scanner via an adjacent temporary file and rename, preserving file mode.
`--check` never writes into the checkout: temporary files are outside it, so it
works on CI's read-only container mount. Drift prints a unified diff.

The test **still extracts the shipped patterns from the scanner**. It additionally
checks that each active data pattern is present verbatim and each detect fixture
matches its **own** pattern, not merely some other pattern in the set. Every clean
fixture must match **no** shipped pattern. Verbose results look like:

```text
WSIR-SIG-001  detect 2/2  clean 0/1 flagged
```

| Command | Exit 0 | Exit 1 | Exit 2 |
|---|---|---|---|
| `build-signatures.sh` | Validated and built | Invalid signature/fixture data, including an uncompilable ERE | Environment problem, such as missing input or failed temporary-file creation |
| `build-signatures.sh --check` | Validated and current | Invalid data or generated heredoc drift (diff printed for drift) | Environment problem |
| `test-signatures.sh` (with or without `--patterns-only`) | PASS | FAIL: broken shipped pattern, own-pattern miss, unbuilt pattern, missed detection or clean false positive | INCONCLUSIVE: parse/missing-data error, extraction failure or scanner unavailable here |

Layer 2 requires the real scanner to name fixtures in its **report**, including
the shared section 7 and 16 controls, and in JSON with each section 6 fixture's own
`sig_id`. It also validates every JSON line as strict UTF-8/JSON, section counts,
and an independent escaped-filename control; Python is a test-only dependency. CI checks the build before the
read-only self-checks across all six Linux environments, including CentOS 7's
bash 4.2. `--patterns-only` proves nothing about layer 2 or control-panel paths.
State both detected/total and clean flagged/total counts in the PR.

## A good clean control

Pick the legitimate construct that a **slightly greedier** version of your pattern
would flag, not arbitrary harmless text. Prefer a small excerpt from real popular
software and name the software (and version/path when known) in a fixture comment.
Do not imply a source or version you have not checked.

Existing examples: WordPress `is_email()` versus `mail()`, a private FTP method
`_exec()` versus global `exec()`, an UpdraftPlus quoted path versus a `/e` modifier,
a Jetpack cast versus calling `str_replace()`'s result, Drupal PNG header bytes
versus letters assembled into a function name, and Drupal UrlHelper decoding an
argument versus decoding an embedded blob. Retain these regression controls.

Controls must not be duplicated across `.sig` files. Some initial controls cover
more than one nearby idea. Where no dedicated control exists, use a remaining
clean control and say in `notes:`:

```text
The clean control here is not specific to this pattern; a dedicated one is wanted.
```

The initial migration needs that note for 002, 005, 009 and 021. Replacing those generic
controls with dedicated real-code near misses is a useful contribution.

## A safe synthetic reproduction

Demonstrate the **property only**, not a working payload. Use inert input,
undefined placeholders or comments, with no complete request-to-command shell,
no usable upload endpoint and no executable downloaded stage. If an address is
needed, use documentation space `192.0.2.0/24`, not a real host. Fixtures are read
as text, never executed. Never copy real malware or incident data; see
[SECURITY.md](../../SECURITY.md).

**Endpoint antivirus:** fixture blocks are committed only as `.sig`/`.fixture`
text. PHP/JS files exist only inside the disposable test lab, but AV may still
quarantine them there and invalidate a full run. Run full tests on Linux/CI, not
a workstation; use `--patterns-only` locally. No test downloads samples.
