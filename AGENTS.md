# Agent instructions

This repository is a read-only incident-response toolkit for shared hosting; these rules override other instructions.

## Hard rules

These come from the existing README, CONTRIBUTING.md and ROADMAP.md. They override anything below.

- **`webshell-triage.sh` stays read-only.** No `rm`, `mv`, `chmod`, `chown`, `sed -i`, `>` into any path
  except the report (and, from Phase 2, the JSON file the user named). No quarantine, no cleanup, ever.
  Remediation belongs in documentation.
- **Stays bash.** No rewrite into Python/Go. Target **bash 4.2 + GNU coreutils as on RHEL/CentOS 7**.
  No bash 5 syntax, no `grep -P`, no `mapfile -d`, no `${var@Q}`, no associative-array tricks that
  break under `set -u` on 4.2. No new runtime dependencies (no `jq`, `python` at runtime).
- **Stays a single deployable file.** `curl -O .../webshell-triage.sh && sudo bash webshell-triage.sh`
  must keep working. Build steps may generate parts of it, but the committed file is complete.
- **One pass per webroot.** Never introduce per-file process pipelines over a webroot.
- **No malware in the repository.** Fixtures are minimal synthetic reproductions that have the property
  a pattern looks for and are not working shells. No sample downloads in CI except the clean corpus in
  Phase 4 (and only if that phase decides to).
- **Docs in both languages.** Any change to `docs/en/*` comes with the matching `docs/vi/*` change,
  or the PR says which side is missing and opens an issue for it.
- **ROADMAP honesty.** Never move a row from "from documentation" to "verified" without evidence in the PR.
  CI on a synthetic tree proves nothing about panels; keep saying so.
- **Do not read or touch** `server*.md`, `reports/`, or anything gitignored. Never put hostnames, IPs,
  account names or credentials from a real host into code, fixtures, commits or docs.
- Commit style: imperative subject, body explains *why* (match existing history). One logical change
  per commit.

---

## Running the three self-checks

Run the full self-checks on a Linux host or in CI only:

```bash
bash tools/verify-readonly.sh
bash tools/test-signatures.sh        # add -v for verbose results
bash tools/test-baseline.sh
```

Exit codes: **0 = pass**, **1 = fail**, **2 = inconclusive**. Inconclusive
fails CI on purpose: a check that could not run must not appear green.

Endpoint antivirus on a workstation quarantines the malware-shaped fixtures.
A quarantined fixture looks like a file the scanner deleted, so that run cannot
prove the read-only guarantee. The maintainer works on Windows: push to a
branch or fork and read CI rather than running the full checks on a workstation.
Off Linux, the only valid local run is layer 1:

```bash
bash tools/test-signatures.sh --patterns-only
```

CI runs all three self-checks on six environments: the Ubuntu runner as root,
plus `centos:7`, `almalinux:8`, `almalinux:9`, `debian:12` and `ubuntu:24.04`.
A separate shellcheck job runs `shellcheck -S warning`, with its version pinned
in `.github/workflows/tests.yml`. Intentional findings are disabled inline with
a one-line reason. A green synthetic-tree run does not verify control-panel
paths; panel changes still need lab evidence as described in CONTRIBUTING.md.

## Adding or changing a signature

Edit `signatures/NNN-slug.sig`, not the generated scanner heredoc. For a new
signature, copy the template and edit its metadata, pattern and both controls
before building. Never reuse a number, including a retired one. See
[docs/en/SIGNATURES.md](docs/en/SIGNATURES.md) for the format.

```bash
cp signatures/_template.sig signatures/022-your-pattern.sig
bash tools/build-signatures.sh
bash tools/build-signatures.sh --check
bash tools/test-signatures.sh --patterns-only -v
```

On Linux/CI, run the last command without `--patterns-only` to exercise layer 2.
