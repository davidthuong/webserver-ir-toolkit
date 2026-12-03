# Roadmap

Where this project is, what is verified, and what is planned.

🇻🇳 **[Bản tiếng Việt](docs/vi/ROADMAP.md)**

Everything here was built during real incident response on shared hosting, and the
distinction that matters most in this document is between **what has been exercised on a
compromised production host** and **what was implemented from vendor documentation**. Both
ship; only one has been proven.

---

## Where it stands

The scanner now has 21 sections (section 19 precedes the final SUMMARY, section 18)
and is read-only by construction. [tools/verify-readonly.sh](tools/verify-readonly.sh)
tests that property; its Phase 3 fixture now exercises all three CMS families.
[tools/test-signatures.sh](tools/test-signatures.sh) tests the pattern set.
Documentation is maintained in English and Vietnamese with parity. Historical
measurements below remain historical; the merged Phase 3 and Phase 4 CI runs passed
the 21-section read-only proof, with and without `--json`, on all six Linux environments.

### Implemented: CMS and extension inventory

Section 19 is on by default: WordPress core/plugins (including single-file and
must-use)/themes; Joomla 3+ core and shallow component/module/plugin/template/
package/library manifests; Drupal 8+ core/module/theme/profile metadata (including
submodules), plus Drupal 7 core and site-local `.info` metadata. Discovery uses
existing roots and one-level child globs, not another tree walk. Reads and values
are bounded; symlinked candidate sites/metadata paths are skipped. Up to 400 sites
and 400 extension entries/report lines per site, with explicit truncation.

Joomla core-author claims are not verification and stay visible in text/JSON.
Joomla <3 is not covered; headerless WordPress plugin directories remain section
16's job. No activation/database queries or vulnerability data, by design. See
[JSON.md](docs/en/JSON.md) for exact coverage and limits. `tools/test-inventory.sh`
checks inert fixtures, hostile filesystem objects, exact text/JSON inventories and
two absolute runtime budgets: at most +250 ms minimum wall time over Phase 2 on the
functional fixture tree, and at most 1.30 s for section 19 on a scale tree (600
headerless PHP helpers plus 40 plugin headers and 200 Joomla manifests). SPEC asked
for <5%; on a tree that scans in under a second that is a few process spawns, so the
maintainer chose absolute budgets. Both ratios are still printed. Seven alternating runs
each, reduced to five when the first pair projects the test over eight minutes;
section 19 times are printed separately. The inventory and runtime-budget checks
passed in all six Linux CI environments in the merged Phase 3 and Phase 4 runs
linked below. This is synthetic-fixture acceptance, not control-panel verification.

### Detection, and how it was measured

| Layer | Result | Method |
|---|---|---|
| Public malware corpus | **483/710 (68%)** detected by the content-based sections; signatures alone 373/710 (53%) | 710 unique PHP samples from four public collections — JohnTroony/php-webshells 52/65, bartblaze/PHP-backdoors (collected from compromised sites) 110/177, nikicat/web-malware-collection 120/161, tennc/webshell `php/` 201/307. Files containing PHP code, deduplicated by sha256, scanned with `--root` in batches of 80 so no section cap hid a result. Only sections 6, 7, 16 and 17 count; sections that list files for other reasons do not. Before this round: 455/710. [Pinned sources, offline rerun and limits](docs/en/MEASUREMENT.md) |
| Public clean corpus | **0 signature false positives** in ~33,700 PHP files; 90, 47 and 39 files named by heuristic sections 7, 16 and 17 for review (about 0.5%) | WordPress core with 12 popular plugins (WooCommerce, Elementor, Jetpack, Wordfence, Yoast, UpdraftPlus, WP File Manager and others), Joomla 6.2, Drupal 11.4, scanned in their real layout. Before this round the signatures flagged 8 of these files. [Recorded-version gaps and pinned rerun recipe](docs/en/MEASUREMENT.md#clean-set-recorded-limits-and-pinned-recipe-going-forward) |
| Webshell signatures, field | 16/16 detected, 0/12 false positives | 16 real shell forms against 12 clean-code controls chosen to be the constructs naive patterns trip on. A one-off measurement against live samples, not reproducible from this repository |
| Signature regression corpus | 22/22 detected, 0/24 false positives, 21/21 patterns exercised, 2/2 section 7 fixtures reported | `tools/test-signatures.sh`, checked in and repeatable: one synthetic fixture per pattern, plus clean controls — including one for each false positive the clean corpus exposed. Verified to fail on a broken pattern, a deleted pattern, a greedy pattern and an empty report |
| Anti-cleanup + client-side injection | 5/5 detected, 0/7 false positives | Samples recovered from a live compromise, including a repeating-key XOR loader |
| Generic detection thresholds | separates cleanly | Measured: a malicious payload carried a 56,030-char base64 run against 1,467 for a legitimately embedded icon |
| Joomla core integrity (`--checksums`) | 5/5 tampered files reported, 0 false reports on three untouched releases | Lab: untouched Joomla 3.10.12, 5.3.4 and 6.2.0 releases gave 0 modified / 0 added; a 6.2.0 site with a modified core PHP file, modified core JS, and PHP dropped into a core component directory, the site root and `libraries/vendor` had all five reported, while `configuration.php`, the runtime `autoload_psr4.php`, a third-party component and plugin, and page cache were not. A non-existent version was reported as not verified |
| Baseline drift (`tools/baseline.sh`) | every change kind reported; churn and unchanged files not | `tools/test-baseline.sh`, in CI on six Linux environments: modified, new, removed and re-permissioned PHP, PHP two levels into a cache directory, `.htaccess`, a crontab, a unit enabled by a new symlink and a retargeted symlink are all reported in the priority group; a new image in the secondary group; non-PHP cache churn and unchanged files are not reported. On a real Virtualmin host an immediate compare was clean and a dropped PHP file was reported. The test caught a defect before release: exclusions matched the whole path, so a webroot under any directory called `tmp` lost every non-PHP file |
| Read-only guarantee | **PASS — 21 sections, with and without `--json`, on all six Linux CI environments** | `tools/verify-readonly.sh` runs the full scanner over a fixture tree including all three CMS families; sha256, permissions and directory listing are identical before and after. Merged Phase 3/4 CI runs linked below passed this proof; only the named report/JSON outputs are allowed. Synthetic trees do not verify panel paths |

These rows are not the same claim. The two corpus rows are the only measurement against a large
body of real malware and real clean code, and they are the honest headline: roughly a third of
public webshells pass every content check. Of the 255 the earlier set missed, 61 contained no
request input and no eval- or exec-like call at all — includes, fragments and configs from the
collections rather than shells — so the miss rate on actual shells is lower than the raw figure,
but not by enough to call the signatures sufficient. That is the reason the toolkit also leans on
package verification (`--checksums`) and on a clean-time baseline, neither of which needs to
recognise the malware. The field row is what one real incident's malware did once; the regression
row is what anyone can re-run after changing a pattern. The corpora are not in this repository,
which does not carry malware; the sources and method above are enough to rebuild them.

The self-checks run in [CI](.github/workflows/tests.yml) on every push and pull request: on
an Ubuntu runner as root, and inside CentOS 7, AlmaLinux 8 and 9, Debian 12 and Ubuntu 24.04
containers. That is where the end-to-end layer of the signature test — the one that runs the
scanner and reads the report back — first met `webshell-triage.sh` itself rather than a stub
that fabricates a report. Through Phase 2, all six completed the then-20 sections
and named every fixture. Phase 3 added section 19. The merged
[Phase 3 CI run 47019744704](https://github.com/davidthuong/webserver-ir-toolkit/actions/runs/47019744704)
and [Phase 4 CI run 47027015901](https://github.com/davidthuong/webserver-ir-toolkit/actions/runs/47027015901)
passed all six environments, including `tools/verify-readonly.sh`'s 21-section proof
with and without `--json` and the inventory/runtime acceptance checks. Those are
recorded CI results, not a new corpus measurement or compromised-host panel evidence.

What a green run does not cover, stated in the spirit of the rest of this document: anything
shaped like a control panel. No runner has DirectAdmin, Plesk or cPanel installed, so CI
exercises the scanner on that OS, bash and grep against a synthetic webroot, and says nothing
about panel detection, per-user crontabs or panel log paths. The table below is unchanged by
it. The field verification behind that table came from one production host the maintainers no
longer have access to, so those rows are a record of what was observed, not something that is
re-checked on each change.

### Platform coverage

| Stack | Status |
|---|---|
| CentOS 7 / RHEL family | **Verified in the field** on CentOS 7; AlmaLinux 9.7 lab host (Virtualmin); AlmaLinux 8 in CI only |
| DirectAdmin | **Verified in the field** |
| OpenLiteSpeed | **Verified in the field** — including that `.htaccess` is silently ignored |
| ProFTPD | **Verified in the field** |
| Imunify360 | **Verified in the field** on the licensed product. Agent 8.11 as bundled by cPanel (the free ImunifyAV tier) lab-checked: its CLI and config output differ, and the scanner now says which product it found |
| Apache | Lab-checked as Apache 2.4 on AlmaLinux 9 under Virtualmin, and as cPanel's EasyApache: web server detection, `AllowOverride`, per-site logs, and `--http` domains read from `<VirtualHost>` blocks. Not run on a compromised Apache host |
| Plesk | Lab-checked on Plesk Obsidian 18.0.82 (vendor container image, services started by hand, no systemd): panel detection, document roots read from the panel database, scheduled tasks, the nginx-in-front-of-Apache stack and per-site logs. That run found four defects, all of the "empty section reads as clean" kind. Re-checked after the shared log, FTP and `--http` changes with `tools/lab-check.sh`: 10/10. `--http` was verified as far as reading domains from the panel database and fetching the right server; the container cannot run Plesk's Apache behind nginx without systemd, so the content comparison itself was exercised on cPanel and CyberPanel instead. Not run on a compromised Plesk host |
| cPanel | Lab-checked on cPanel & WHM 138 (Ubuntu 24.04, real install, trial licence, one account with a subdomain and addon domains): panel detection, document roots read from `/var/cpanel/userdata` including an addon domain outside `public_html`, user crontabs, EasyApache paths and `AllowOverride`, PHP binaries, login logs, and the monthly `.gz` archives cPanel moves access logs into. Fixtures were synthetic; not run on a compromised cPanel host |
| nginx | From documentation |
| LiteSpeed Enterprise | From documentation — the edition split matters and the script refuses to guess it |
| CyberPanel | Lab-checked on CyberPanel 3.0 with OpenLiteSpeed 2.5.7 (Ubuntu 24.04, real install, one site with a child domain): panel detection, document roots, user crontabs, per-site access logs, Pure-FTPd logins read from `/var/log/syslog`, and `--http` domains read from the OpenLiteSpeed vhost configs. That run found three defects: no panel label, an FTP daemon reported as absent while running, and `--http` fetching nothing. Fixtures were synthetic; not run on a compromised CyberPanel host |
| Virtualmin | Lab-checked on Virtualmin 8.3 GPL (AlmaLinux 9.7, LAMP, ProFTPD, one virtual server with a sub-server) with `tools/lab-check.sh`: 10/10. That run found three defects: no panel label, `--http` unable to name the main site, and ProFTPD logins through PAM matched by neither FTP check. Fixtures were synthetic; not run on a compromised Virtualmin host |
| Debian / Ubuntu | Scanner and both self-checks run in CI and on one real Ubuntu 24.04 host with no panel; package and log paths from documentation, not run on a compromised host |

Two features have never been exercised against a real compromise: `--http` (black-box fetch
and cloaking diff) and `--checksums` (WordPress package verification). The second is,
structurally, the strongest check in the toolkit, because it asks whether files match what
upstream shipped rather than whether they resemble something previously described.

Both have now been run in a lab, on a WordPress 7.1 site under cPanel with deliberate, harmless
changes. `--checksums` reported a modified core file, a file added to core, a modified plugin
file and a file added to a plugin. `--http` reported a script tag served only to a mobile agent
arriving from a search engine — after a fix, because until then it derived the domain from a
DirectAdmin-style path and silently fetched nothing on any other panel. Neither result says
how they fare against an attacker who is trying to defeat them.

---

## Next

Ordered by how much each reduces the chance of a report being quietly wrong.

**Joomla extension integrity.** `--checksums` now verifies Joomla core against the official
release. Third-party extensions are not covered: there is no central source of their releases,
and they were where most of the incident's backdoors and entry points were. Verifying an
installed extension against its own published package, where one can be found, is the next step.

**Machine-readable output — implemented, partial finding coverage.** `--json FILE`
produces JSON Lines with run/summary, all 21 section statuses, section 19 inventory,
and findings for sections
5, 6, 7, 8, 9, 12, 16 and 17. Section 6 includes shipped signature IDs; optional checks
have explicit availability records. See [JSON.md](docs/en/JSON.md). Finding coverage for
1, 2, 2B, 3, 4, 5B, 10, 11, 13, 14, 15 and 18 remains follow-up work. Phase 2 CI
adds UTF-8/JSON, write-safety and no-JSON text-parity checks; this does not widen panel
verification claims or replace the historical measurement evidence above.

**Off-host baselines.** `tools/baseline.sh` keeps its baseline on the host it watches, so an
attacker with root can rewrite both. It prints the baseline's hash for the operator to keep
elsewhere; shipping the baseline itself off-host, and comparing from there, would close that gap.

**Bilingual glossary.** `containment` and `mitigation` are currently translated
interchangeably in places. A term list would keep the two language trees from drifting as
contributors arrive.

---

## Later

**Remediation tooling with backup and rollback**, kept strictly separate from the scanner and
never invoked by it. The scanner's read-only guarantee is why responders are willing to run it
mid-incident, and that guarantee is not negotiable. Any cleanup tool would take an explicit,
human-reviewed file list as input.

**Field corrections for the stacks listed as unverified.** This is not something the
maintainers can manufacture; it needs people who run those stacks. A one-line correction to a
log path is worth more than a feature.

---

## Non-goals

**No exploitation, scanning of hosts you do not administer, or "check if others are
vulnerable" functionality.** This is defensive tooling for examining your own servers.

**No automated deletion or quarantine in the scanner.** See above; the read-only property is
load-bearing.

**No vulnerability database.** Advisories are cited as worked examples of tracing an entry
point, with a pointer to the vendor for the current affected range. Maintaining version data
here would produce a stale database that people trust.

**Not a replacement for a commercial scanner.** The strength of this toolkit is the
persistence surface and entry-point attribution that Imunify360, maldet and ClamAV do not
cover. Run it alongside one, not instead of one.

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The most useful contributions, in order: corrections
for stacks marked unverified above, clean code that the scanner falsely flags, and evasion
techniques the patterns miss — described as a minimal synthetic reproduction, never as an
attached sample.
