# Web Server Incident Response Toolkit

[![tests](https://github.com/davidthuong/webserver-ir-toolkit/actions/workflows/tests.yml/badge.svg)](https://github.com/davidthuong/webserver-ir-toolkit/actions/workflows/tests.yml)

Read-only triage tooling and field procedures for shared-hosting servers compromised by
webshells — DirectAdmin, Plesk, cPanel, or no panel at all, across Apache, nginx,
OpenLiteSpeed and LiteSpeed Enterprise.

**Nothing in this repository deletes, moves, chmods or edits a single file on the server
being examined.** The scanner reads and writes the report, and the JSON file if requested. Every destructive step is left to
a human who has read the report.

Do not take that on trust — `bash tools/verify-readonly.sh` proves it on your own host.

🇻🇳 **[Tài liệu tiếng Việt](docs/vi/README.md)**

---

## Why another one of these

Most webshell guides stop at "run a scanner and delete what it finds". That advice loses to
the two things that actually determine whether a server stays clean:

**Persistence outside the webroot.** Imunify360, maldet and ClamAV look at files in the
webroot. They do not look at user crontabs, systemd units, `authorized_keys`, `.forward`
files, or `/etc/ld.so.preload`. A cleanup that misses the cron entry is undone in ten
minutes.

**The entry point.** Deleting shells without finding the upload path is a loop, not a fix.
The toolkit correlates access logs against file mtimes to locate the vulnerability that let
the files in.

And one trap that wastes more responder time than any other: writing `.htaccess` rules on a
web server that never reads `.htaccess`. See [MITIGATION.md](docs/en/MITIGATION.md).

---

## Contents

| Document | Purpose |
|---|---|
| [webshell-triage.sh](webshell-triage.sh) | Read-only scanner, 21 sections (19 runs before the final SUMMARY, 18) |
| [tools/baseline.sh](tools/baseline.sh) | Clean-time baseline and daily drift report, for after remediation |
| [PLAYBOOK.md](docs/en/PLAYBOOK.md) | 8-phase response procedure, in order |
| [MITIGATION.md](docs/en/MITIGATION.md) | Blocking PHP execution — the correct recipe per web server |
| [HARDENING.md](docs/en/HARDENING.md) | Prevention, ranked by effect over effort |
| [IMUNIFY360.md](docs/en/IMUNIFY360.md) | Why a server with Imunify360 still got shelled |
| [INTAKE.md](docs/en/INTAKE.md) | Collecting samples for analysis without your AV eating them |
| [ROADMAP.md](ROADMAP.md) | What is verified in the field, what came from documentation, what is planned |

---

## Quick start

```bash
git clone https://github.com/davidthuong/webserver-ir-toolkit.git
sudo bash webserver-ir-toolkit/webshell-triage.sh --days 60
```

**Verify before running on production.** The first release is `v0.2.0`; these
URLs work only after the maintainer publishes it (they are not `main` snapshots).

```bash
curl -fsSLO https://github.com/davidthuong/webserver-ir-toolkit/releases/download/v0.2.0/webshell-triage.sh
curl -fsSLO https://github.com/davidthuong/webserver-ir-toolkit/releases/download/v0.2.0/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
gh attestation verify webshell-triage.sh --repo davidthuong/webserver-ir-toolkit   # optional
```

The first two lines download the release script and its checksum list. The third
checks that the file is not corrupted or swapped relative to that release's list;
it does not authenticate the list itself. The optional fourth verifies provenance
from this repository's release workflow at the tag; check the reported workflow
and source ref. Neither proves the script has no bugs or that a host is clean.

Options:

```
--days N        window for the "recently modified" checks (default 30)
--root PATH     RESTRICT the scan to this path; skips auto-detection (repeatable)
--out FILE      report destination (default /root/triage-<host>-<time>.txt)
--json FILE     also write JSON Lines to a NEW file (existing files/symlinks refused)
--checksums     verify WordPress and Joomla core against the official release (slow, best check)
--http          also fetch each site over the network (section 17, off by default)
--no-nice       do not lower CPU/IO priority
--version       print webshell-triage.sh 0.2.0 and exit without scanning
```

Read section **2B** first — it tells you which web server is actually serving requests, which
determines every mitigation available to you. Then section **5** (persistence), **16**
(anti-cleanup and client-side injection) and **14** (entry point).

---

## Running this on a production server

Safe, with one caveat that is about load rather than damage.

**Nothing in any webroot is modified.** No `rm`, `mv`, `chmod`, `chown` or in-place edit. The
output written is the report (by default under `/root`), and the JSON file if you ask for one.
JSON is reserved exclusively and written only at the end; an interrupted run may leave it empty.
Schema, coverage and limitations: [JSON.md](docs/en/JSON.md). That guarantee is the reason the script is
worth running mid-incident at all, and it is enforced deliberately — see
[CONTRIBUTING.md](CONTRIBUTING.md).

**The real cost is I/O.** The script reads every webroot on the host. On a shared server with
a hundred accounts, the page-cache pressure alone is enough to slow MySQL noticeably even
though nothing is ever written. Three things address this:

| Mitigation | Detail |
|---|---|
| Priority | Re-execs itself under `nice -n 19 ionice -c3`. Disable with `--no-nice` |
| One pass, not one per file | Candidates are found with a single `grep -r` per webroot. A per-file pipeline across ~100 accounts would mean hundreds of thousands of process spawns — that turns a read-only report into a self-inflicted outage |
| Slow checks are opt-in | `--checksums` (network, 10–30s per WordPress install) and `--http` (outbound requests) are both off by default |

**Practical advice for the first run:**

```bash
# scope it to one site first and see what the report looks like
sudo bash webshell-triage.sh --root /home/user1/domains/site.com/public_html --days 60

# then the whole host, off-peak
sudo bash webshell-triage.sh --days 60

# add the strongest check once you know the runtime is acceptable
sudo bash webshell-triage.sh --days 60 --checksums
```

Watch `uptime` in another shell during the first full run. If load climbs beyond what the host
tolerates, stop it — nothing is left in a partial state, because nothing was being changed.

**`--http` deserves a separate decision.** It makes outbound requests to each site. During an
active incident that may be blocked by your own containment rules, and it is visible to an
attacker watching the sites. It is also the only check that can see an injection stored in the
database or in web server config, which no amount of file scanning will find.

---

## What the scanner checks

**Web-layer intrusion**
19 webshell signature patterns, obfuscation, PHP embedded in image files, malicious
`.htaccess` / `.user.ini`, executables in upload directories, double extensions, recently
modified files, permission and ownership anomalies, timestomping.

**Persistence** — the surface commercial scanners skip
User crontabs (including DirectAdmin `crontab.conf` and Plesk ScheduledTasks), systemd units,
`rc.local`, shell startup files, `/etc/ld.so.preload`, `LD_PRELOAD`, unexpected SUID binaries,
SSH `authorized_keys`, sudoers, UID 0 accounts, `.forward` backdoors, mail queue abuse.

**Environment**
Web server and edition, whether `.htaccess` is honored, PHP binaries per version and whether a
hardening extension covers each one, installed scanner state.

**Anti-cleanup and client-side injection**
PHP files their own owner cannot write — a backdoor that re-applies `chmod 0444` to itself on
every request survives any scanner that neutralises malware by emptying it. Zero-byte PHP files,
which are not junk but the trace such a scanner leaves, and whose timestamps reconstruct a
reinfection timeline. WordPress `mu-plugins` and drop-ins, which load on every request and never
appear in the admin plugin list. Plugin directories with no plugin header. Injected
subdirectories inside core trees. JavaScript that decodes itself with a repeating-key XOR and
injects a script element, assembles strings from built-in `.name` properties to defeat keyword
search, or fetches its payload from a blockchain contract instead of a domain.

**Generic detection — for families no signature knows about**
Every signature section shares one weakness: it only finds what somebody already described.
These checks model what normal looks like instead. Long unbroken base64 runs and extremely
long single lines in PHP, with thresholds set from measurement rather than taste — a live
malicious payload carried a 56,030-character base64 run and a 56,101-character line, against
1,467 and 1,499 for a legitimately embedded icon. Content that contradicts its own extension.
And `wp core verify-checksums` plus `wp plugin verify-checksums`, which ask only whether a file
matches what wordpress.org shipped — reporting any modified core file and any extra file in a
plugin directory regardless of content, obfuscation or novelty. That is the one check here that
reliably finds a family nobody has seen yet.

Joomla ships no such command, so `--checksums` does the equivalent itself: it reads each site's
version from `administrator/manifests/files/joomla.xml`, fetches the official Full Package of
exactly that version from the project's GitHub releases, and compares file by file. It reports
every core file that differs from the release — PHP, and the JavaScript under `media/` where
client-side injection lives — and every PHP file that is not in the release but sits in a
directory that is, which is where backdoors dropped into core component directories land.
Extensions install into their own directories and are not reported. A site whose release cannot
be fetched is reported as not verified rather than skipped. Nothing is executed.

With `--http`, the scanner also fetches each site twice — plainly, and as a mobile visitor
arriving from Google — and diffs the script tags. That catches injection stored in the database
or in web server config, which no file scan can see, and exposes cloaking that hides the payload
from the site owner.

**CMS and extension inventory — section 19 (before SUMMARY, section 18)**
On by default: WordPress core, directory/single-file plugins, must-use plugins and
themes; Joomla 3+ core and shallow extension manifests; Drupal 8+ core, modules,
themes and profiles, plus Drupal 7 core/site-local `.info` files. It checks each
discovered root and its immediate subdirectories, deduplicates physical paths,
and reads bounded static metadata without PHP execution, extra recursive walks,
network lookups or per-extension process spawns. Symlinked candidate sites and
metadata paths are skipped. Missing versions show `?` in text and are omitted
in JSON; values are stripped of controls and capped at 100 input bytes.

Joomla's `core` flag is only an attacker-writable author claim, **not verification**;
every accepted core-claimed slug/version stays visible in compact text. Headerless
WordPress plugin directories remain section 16's job. Limits: 400 sites and 400
extension entries/report lines per site, with explicit truncation. No activation
state, Joomla <3 support or vulnerability data. See [JSON.md](docs/en/JSON.md) for
exact paths, read bounds and field order. Inventory is not an infection finding
and does not increase artifact/account counts.

**Attribution**
Access log correlation against shell mtimes, CMS component task endpoints and the status codes
they returned, panel/FTP/SSH login activity, system binary integrity via `rpm -Va`, WordPress
core checksums.

---

## Signature reliability

Measured against public corpora — 710 webshells and backdoors from four public collections, and
~33,700 PHP files of WordPress core with 12 popular plugins, Joomla and Drupal:

| | |
|---|---|
| Malware detected by the content-based sections | 483/710 (68%) |
| Of which by the 21 signatures alone | 373/710 (53%) |
| Signature false positives on clean code | 0 |
| Clean files named by heuristic sections, for review | about 0.5% |

Read the first line plainly: about a third of public webshells pass every content check. That is
why `--checksums` (does each file match what the vendor shipped?) and a clean-time baseline matter
more than any pattern. Method, per-source numbers and caveats: [ROADMAP.md](ROADMAP.md).

The clean corpus is what keeps the patterns honest. It exposed eight false positives in the
previous set — `is_email(` read as `mail(`, `$this->_exec(` as `exec(`, a `TimeZoneHelper` class
as the Zone-H defacement archive — each now fixed and pinned by a clean fixture in
`signatures/`.

Two-step shells that split the input and its use across statements
(`$f = $_POST['a']; $f($_POST['b']);`, or `$c = $_POST['c']; system($c);`) are caught by
requiring both halves in the same file rather than by a single-line pattern.

**Change signatures in `signatures/`, then build and test** — see
[SIGNATURES.md](docs/en/SIGNATURES.md) for the format:

```bash
bash tools/build-signatures.sh
bash tools/test-signatures.sh            # patterns, plus the scanner end to end
bash tools/test-signatures.sh --patterns-only   # off a Linux host
```

It reads the patterns out of `webshell-triage.sh` itself, so it cannot fall out of step with
the code, and it tests both directions plus one thing neither direction covers: that the
findings reach the **report file**. A pattern set that flags legitimate code gets ignored, and
an ignored scanner is worse than none.

To check the scanner on a real control panel rather than a synthetic tree, use
`tools/lab-check.sh` on a **lab host** — it plants inert fixtures in one site, scans the whole
host and checks the report found each one. It writes to a webroot, so never run it on a host
you are investigating. See [CONTRIBUTING.md](CONTRIBUTING.md).

---

## Limitations, stated plainly

**Signatures are not a substitute for a dedicated scanner.** This toolkit's strength is
persistence and entry-point attribution. Run it *alongside* Imunify360, maldet or ClamAV, not
instead of them.

**A clean report is not proof of a clean server.** Kernel-level rootkits, in-memory-only
implants and a competent attacker who cleaned up after themselves will not appear here.

**Root compromise makes cleanup meaningless.** If `/etc/ld.so.preload` has contents, an
unexpected UID 0 account exists, or `rpm -Va` reports modified system binaries, the correct
response is a rebuild on fresh infrastructure. See PLAYBOOK Phase 0.

**Coverage is not uniform.** CentOS 7, DirectAdmin and OpenLiteSpeed have historical
field evidence. Apache, Plesk, cPanel, CyberPanel and Virtualmin have version-specific
lab evidence, not compromised-host verification. Standalone nginx and LiteSpeed
Enterprise remain documentation-only; Debian/Ubuntu have CI and healthy-host evidence,
not compromised-host package/log-path verification. See the exact versions, checks and
limits in [ROADMAP.md](ROADMAP.md#platform-coverage). Corrections welcome via
[CONTRIBUTING.md](CONTRIBUTING.md).

---

## Do not commit incident data

`samples/` and `reports/` are gitignored for a reason. The former holds live malware —
pushing it to a public repository distributes malicious code and gets accounts suspended. The
latter holds hostnames, IP addresses and internal paths.

Check `git status` before every commit.

---

## Order of work

1. **PLAYBOOK** Phase 0–1 — isolate, preserve evidence, delete nothing yet
2. **IMUNIFY360** — if a scanner is already installed, find out why it did not stop this
3. **webshell-triage.sh** — scan, read the report
4. **MITIGATION** — contain, using the recipe for your actual web server, then verify it works
5. **PLAYBOOK** Phase 4 — find the entry point *before* cleaning
6. **PLAYBOOK** Phase 5–6 — clean, rotate every credential
7. **HARDENING** — close the surface
8. **PLAYBOOK** Phase 8 — monitor 2–4 weeks; re-scan at 48 hours and at one week

---

## Contributing

### Your first contribution in 15 minutes

Choose one small path; no incident data or malware is needed. Browse
[good first issues](https://github.com/davidthuong/webserver-ir-toolkit/issues?q=is%3Aopen+label%3A%22good+first+issue%22)
or [field corrections](https://github.com/davidthuong/webserver-ir-toolkit/issues?q=is%3Aopen+label%3Afield-correction).
Drafts awaiting maintainer publication are in [docs/seed-issues.md](docs/seed-issues.md).

**A. Verify one path on a stack you run.** Pick a `field-correction` issue and read
the scanner section it names. On a host you administer, collect only filesystem
metadata and the OS/panel/web-server versions; the issue lists the stack-specific
paths. For example:

```bash
grep '^PRETTY_NAME=' /etc/os-release
ls -ld /etc/nginx /usr/local/lsws /usr/local/hestia /var/log/nginx /var/log/apache2
# Replace these placeholders locally with your actual config, root and log paths:
stat -c '%F %a %s %n' /path/to/config /path/to/document-root /path/to/access.log
```

Missing paths and permission errors are useful evidence too. Do not install
packages, restart services, run the scanner or plant lab fixtures just to report
a path. On a suspect host, use trusted tools under your incident procedure.
Remove real hostnames, IPs, user/domain names and identifying path parts from the
output; never post config contents, site data, log records, cron commands or keys.
Use the [field-correction form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=field-correction.yml)
with the version, assumed versus observed path, redacted `ls -ld`/`stat` output and
how verified; reference the starter issue. A correction need not be a code PR.

**B. Add one clean control, without changing detection.** Read
[SIGNATURES.md](docs/en/SIGNATURES.md#a-good-clean-control), choose a legitimate near
miss for an existing `signatures/NNN-*.sig`, and copy only the `--- clean:` block
structure from `signatures/_template.sig` into that file before `--- end`. Use a
unique fixture basename, retain all existing controls, and name software, exact
version and relative source path in a comment when known. Do not copy the whole
template over a numbered signature or add PHP fixture files to the checkout.
Then, from the checkout root:

```bash
bash tools/build-signatures.sh --check
bash tools/test-signatures.sh --patterns-only -v
```

Open a PR with the near-miss rationale and **detected/total** and **clean
flagged/total** output. A clean control must match none of the shipped patterns.
These two commands do not run the scanner; CI runs the remaining full Linux tests.
Never run the full fixture tests on a workstation with endpoint antivirus.

Same-repo non-draft PRs get AI review comments automatically; fork PRs only after
a maintainer adds `ai-review`. Bots never push or approve; missing optional
`OPENAI_API_KEY` / `ANTHROPIC_API_KEY` secrets skip that model. Setup and safety:
[CONTRIBUTING.md](CONTRIBUTING.md). Reproducible offline corpus measurement:
[MEASUREMENT.md](docs/en/MEASUREMENT.md).

---

## License

MIT — see [LICENSE](LICENSE).

Contributions welcome, particularly field corrections for stacks marked untested above.
