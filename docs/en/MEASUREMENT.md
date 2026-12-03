# Reproducing corpus measurements

[Tiếng Việt](../vi/MEASUREMENT.md) · [ROADMAP](../../ROADMAP.md) · [Security policy](../../SECURITY.md)

## What the two rows mean

The ROADMAP's historical malware result is **483/710 (68%)** distinct PHP files
named by content sections 6, 7, 16 or 17; **373/710 (53%)** by section 6 alone. It
is not a detection rate for every webshell family, a clean-host verdict, or a claim
that the remaining files are harmless. Fragments/configs in a collection can be
eligible without being functioning shells. Signatures are not sufficient.

The clean row is **0 signature false positives in approximately 33,700 PHP files**;
heuristic sections 7/16/17 named 90/47/39 files for review. A heuristic hit is not a
confirmed infection. The historic clean run preserved application layout; versions
and exact plugin inventory were not completely recorded. Do not silently turn its
approximate denominator into an exact count or claim bit-for-bit reproducibility.

The new offline tool reports exact denominators for its own run and scanner
`IR_VERSION`. Published ROADMAP numbers remain unchanged. Current signatures,
lexical PHP selection, flat batches, and a newly pinned clean set may give different
results; layout-dependent heuristics and the JSON path limitations below matter.

## Safety boundary

**Only on a disposable Linux VM you control, as root. Never on a workstation with
endpoint AV, a production host, inside this repository, or beneath any webroot.**
Real malware must never enter git, issues, PRs or CI; follow [SECURITY.md](../../SECURITY.md).
The commands below are a manual lab recipe, not commands run by CI or the tool.
Do not execute PHP, install dependencies, serve the corpus or start a web server.
Keep the VM off production networks and destroy it after the experiment.

`measure-corpus.sh` never downloads anything. It resolves input directories and
work parents physically (`cd -P`) and refuses webroot conventions from scanner
section 2: `/home/*/domains/*/{public_html,private_html}`, `/home/*/public_html`,
Plesk `/var/www/vhosts/...`, `/var/www`, `/usr/share/nginx/html`, `/srv/www`,
`/opt/lampp/htdocs`, plus conservative `/home/*/www`. Physical aliases and cPanel
userdata/Plesk database roots are included; failed panel queries are inconclusive.
Work also cannot be `/`, beneath `/tmp`, `/var/tmp`, `/dev/shm`, `/var/spool/cron`
or `/home/*/tmp`, because section 6 scans those places. This is path-convention
protection, not discovery of every arbitrary nginx/Apache configuration.

## Pinned malware collections

These are the upstream commits supplied for this round, also the last commits
before the lab corpus was built on **2026-11-15**. No branch HEAD is used at scan time.

| Collection | Commit | Selected tree |
|---|---|---|
| JohnTroony/php-webshells | `226a15d0684e2f893caed0b94fbbf0037b89adea` | Whole repository |
| bartblaze/PHP-backdoors | `8ca75ed86a5594fb2efb4629cc417f220cda9c82` | Whole repository |
| nikicat/web-malware-collection | `0ae7c5bff1aad36ea12e19579997c902580879a5` | Whole repository |
| tennc/webshell | `6b17eae4a0bc792f996a38ce32772e4db9c7c799` | `php/` only |

From the trusted toolkit checkout on the disposable VM, choose a **new** directory
outside that checkout and all webroots. Do not run interpreters/build tools from
inside downloaded trees. Each clone/extraction gets its own new, empty directory.

```bash
LAB="$HOME/ir-corpus-lab"
(umask 077; mkdir -m 700 "$LAB")   # refuses an existing lab; choose another name
mkdir "$LAB/sources" "$LAB/malware" "$LAB/clean" "$LAB/archives"

git clone https://github.com/JohnTroony/php-webshells.git "$LAB/sources/johntroony"
git -C "$LAB/sources/johntroony" checkout --detach 226a15d0684e2f893caed0b94fbbf0037b89adea
git clone https://github.com/bartblaze/PHP-backdoors.git "$LAB/sources/bartblaze"
git -C "$LAB/sources/bartblaze" checkout --detach 8ca75ed86a5594fb2efb4629cc417f220cda9c82
git clone https://github.com/nikicat/web-malware-collection.git "$LAB/sources/nikicat"
git -C "$LAB/sources/nikicat" checkout --detach 0ae7c5bff1aad36ea12e19579997c902580879a5
git clone https://github.com/tennc/webshell.git "$LAB/sources/tennc"
git -C "$LAB/sources/tennc" checkout --detach 6b17eae4a0bc792f996a38ce32772e4db9c7c799

cp -a "$LAB/sources/johntroony" "$LAB/malware/johntroony"
cp -a "$LAB/sources/bartblaze" "$LAB/malware/bartblaze"
cp -a "$LAB/sources/nikicat" "$LAB/malware/nikicat"
cp -a "$LAB/sources/tennc/php" "$LAB/malware/tennc-php"
```

Use a shell with `set -e` for this recipe: stop on failed download/checkout/copy,
never substitute `main` or a floating latest release to make it continue. The
script selects regular files, not symlinks, and prunes `.git/` metadata (not
repository source). The copied Git databases are never treated as PHP inputs.

## Clean set: recorded limits and pinned recipe going forward

**The exact patch versions used for the published ROADMAP figures were not
recorded.** The record says WordPress core plus 12 plugins, Joomla 6.2 and Drupal
11.4. Only seven plugin names survive in ROADMAP: WooCommerce, Elementor, Jetpack,
Wordfence, Yoast, UpdraftPlus and WP File Manager. The other five names and all 12
plugin versions are **unrecorded**. Do not invent them.

For a new measurement, the pinned core recipe is **WordPress 6.9.12, Joomla 6.2.2,
Drupal 11.4.14**, using official release archives. Download only on the VM. These
versioned URLs are not a claim that the old clean set used these patches; offline
implementation did not check archive availability. A failed URL must fail the recipe.

```bash
curl -fSL https://wordpress.org/wordpress-6.9.12.tar.gz -o "$LAB/archives/wordpress-6.9.12.tar.gz"
curl -fSL https://github.com/joomla/joomla-cms/releases/download/6.2.2/Joomla_6.2.2-Stable-Full_Package.tar.gz -o "$LAB/archives/joomla-6.2.2.tar.gz"
curl -fSL https://ftp.drupal.org/files/projects/drupal-11.4.14.tar.gz -o "$LAB/archives/drupal-11.4.14.tar.gz"
mkdir "$LAB/clean/wordpress" "$LAB/clean/joomla" "$LAB/clean/drupal"
tar --no-same-owner --no-same-permissions -xzf "$LAB/archives/wordpress-6.9.12.tar.gz" -C "$LAB/clean/wordpress"
tar --no-same-owner --no-same-permissions -xzf "$LAB/archives/joomla-6.2.2.tar.gz" -C "$LAB/clean/joomla"
tar --no-same-owner --no-same-permissions -xzf "$LAB/archives/drupal-11.4.14.tar.gz" -C "$LAB/clean/drupal"
(cd "$LAB/archives" && sha256sum *.tar.gz) > "$LAB/clean-archive-SHA256SUMS"
```

This produces a **core-only** pinned comparison, not the historic 12-plugin set.
To include plugins, choose exact release versions explicitly, obtain those
versioned archives from their official publisher, extract each into a separate
empty directory, and record name/version/source URL/SHA256 alongside the results.
The seven known WordPress.org slugs are `woocommerce`, `elementor`, `jetpack`,
`wordfence`, `wordpress-seo`, `updraftplus`, `wp-file-manager`. Never use an
unversioned plugin URL. A complete pinned 12-plugin reconstruction is impossible
from the surviving record; report your chosen scope and expect reruns to differ.
Archive hashes recorded after download identify your inputs; by themselves they
do not authenticate the publisher.

## Run and interpret

```bash
# From the trusted toolkit checkout, not a downloaded collection:
sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" \
  --work "$LAB/work-v0.2.0" --keep
# Optional alternate scanner (must carry a plain IR_VERSION assignment):
# sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" --scanner /root/other/webshell-triage.sh
```

- `--work NEW_DIR` requires an existing parent and a **nonexistent** destination;
  it never reuses/deletes your existing directory. Without it, work is a private
  `mktemp -d "$HOME/measure-corpus.XXXXXX"`. Default cleanup removes only the newly
  created work directory; `--keep` retains diagnostics and potentially live copies.
  Work paths with whitespace/backslashes and overlapping work/input trees are
  refused rather than silently miscounted by the scanner's path extraction.
- Files containing `<?` are selected (`grep -aE '<\?'`): `<?php`, `<?=`, and short
  open tags, including binary-text files. This is a lexical filter, not PHP parsing;
  fragments without tags are excluded, XML-style openers can be included.
- Each set is deduplicated separately by SHA256, in byte-sorted source-path order,
  then copied as `<sha256>.php` into batches of **80**. Copies are mode 600; source
  files are untouched and never executed. Hashes are checked again after copy.
  Filename, permissions and layout heuristics are not preserved by this method.
- One scanner run per batch: `--root BATCH --days 36500 --out REPORT --json JSON
  --no-nice`. No locale or other scanner environment override. JSON, not report
  grepping, supplies counts. Malware detection is the union of file `path` findings
  in 6/7/16/17; signatures alone use 6. Clean results show distinct files per
  section, with a denominator beside every count (overlap is not summed).
- Per-collection rows use the first directory below DIR; top-level files have a
  separate group. A file duplicated across collections belongs only to its first
  sorted occurrence; those counts are not independently deduplicated collections.
- Every batch requires exit 0, first `run`, last `summary`, schema 1/version/root/
  batch-root agreement and exactly one untruncated `ran` section 6/7/16/17.
  Relevant section counts must agree with findings and summary. Malformed JSON,
  unavailable/truncated sections, empty sets or I/O errors give **exit 2**, never
  a not-detected/clean verdict. The awk reader accepts the scanner's literal UTF-8
  and ASCII escapes; unsupported escaped codepoints fail closed.
- **Exit 0** means measured, not clean. `ran` does not prove every suppressed grep
  succeeded. Findings without a JSON `path` cannot be attributed and do not count;
  some pre-existing heuristic diagnostics use excerpts only. Review kept JSON and
  scanner limitations before comparing coverage across versions. A rerun may
  differ from the historical figures even on the same malware commits.

## Tests and evidence

Workstation-safe `tools/test-measure-json.sh` (also called by `tools/test-json.sh`)
uses only inert JSON: zero-finding and one-finding batches, malformed/incomplete/
truncated/skipped records and duplicate keys. It never runs the scanner or creates
signature fixtures; it is distinct from the integration test below.

CI runs `tools/test-measure-corpus.sh` on the Ubuntu root runner and all five Linux
containers, **using only synthetic `.sig` fixtures**. It asserts 22/22 eligible
malware controls detected, signatures 22/22, clean signatures/heuristics 0/23,
dedupe, splitting, path refusals and incomplete/truncated-JSON refusal. It downloads
no malware. `IR_MEASURE_BATCH=5` is a **test-only** knob (accepted range 1..80), not
a scanner option or a way to widen production scan caps. Do not run this test on a
workstation with endpoint AV. CI proves the method's mechanics, not the published
real-corpus figures or control-panel path coverage.
