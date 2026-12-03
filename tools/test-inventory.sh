#!/bin/bash
# Linux + root, CI only. Inert CMS metadata; never run on an AV workstation.
# Usage: bash tools/test-inventory.sh PHASE2_SCANNER
# Runtime budgets are absolute, not SPEC's 5 % (maintainer decision): the JSON-OFF
# Phase 2/3 minima on the functional tree may differ by at most 250 ms, and section
# 19 on the scale tree may take at most 1.30 s. Both ratios are printed as
# information only. No environment changes for the scanner.
# Exit 0 PASS / 1 FAIL / 2 INCONCLUSIVE. Source ASCII; embedded Python 2.7/3.
set -eu
[ "$(uname -s)" = Linux ] || { echo 'INCONCLUSIVE -- Linux required'; exit 2; }
[ "$(id -u)" = 0 ] || { echo 'INCONCLUSIVE -- isolated root environment required'; exit 2; }
[ "$#" = 1 ] && [ -f "$1" ] || { echo 'INCONCLUSIVE -- provide the Phase 2 scanner (b4ae960)'; exit 2; }
command -v timeout >/dev/null 2>&1 || { echo 'INCONCLUSIVE -- GNU timeout required'; exit 2; }
PYTHON=''
if command -v python3 >/dev/null 2>&1; then PYTHON=python3
elif command -v python >/dev/null 2>&1; then PYTHON=python; fi
[ -n "$PYTHON" ] || { echo 'INCONCLUSIVE -- python3 or python required (test only)'; exit 2; }
HERE=$(cd "$(dirname "$0")/.." && pwd)
TEST_STARTED=$(date +%s%N)
# Keep reports/source outside temporary-directory scanning, just like text parity.
LAB=$(mktemp -d /opt/ir-inventory.XXXXXX)
trap 'rm -rf "$LAB"' EXIT
trap 'exit 1' INT TERM HUP
W="$LAB/tree"
mkdir -p "$W"/wp-includes "$W"/wp-content/{plugins/{woocommerce,late,headerless,hostile,fifo,zero},mu-plugins,themes/{modern,quiet}} \
  "$W/blog/wp-includes" "$W/joomla/administrator/manifests/files" \
  "$W/joomla/administrator/components/"{com_akeeba,com_content} \
  "$W/joomla/modules/"{mod_example,mod_menu} "$W/joomla/administrator/modules/mod_admin" \
  "$W/joomla/plugins/content/example" "$W/joomla/templates/mytemplate" \
  "$W/joomla/administrator/templates/admintpl" "$W/joomla/administrator/manifests/"{packages,libraries} \
  "$W/drupal/core/lib" "$W/drupal/modules/contrib/example/sub" "$W/drupal/modules/custom/local" \
  "$W/drupal/modules/contrib/tests" "$W/drupal/modules/node_modules/fake" \
  "$W/drupal/core/modules/hidden" "$W/drupal/themes/custom/pretty" "$W/drupal/profiles/demo" \
  "$W/drupal/sites/default/modules/siteonly" "$W/drupal7/includes" \
  "$W/drupal7/sites/all/modules/legacy/sub" "$W/drupal7/sites/all/themes/oldtheme"
cat > "$W/wp-includes/version.php" <<'FIXTURE'
<?php
$wp_version = '6.4.3';
FIXTURE
cat > "$W/blog/wp-includes/version.php" <<'FIXTURE'
<?php
$wp_version = '6.5.1';
FIXTURE
cat > "$W/wp-content/plugins/woocommerce/main.php" <<'FIXTURE'
<?php
/*
Plugin Name: WooCommerce
Version: 8.5.2
*/
FIXTURE
cat > "$W/wp-content/plugins/hello.php" <<'FIXTURE'
<?php
/*
Plugin Name: Hello
Version: 1.7.2
*/
FIXTURE
{
  printf '<?php\n/*\nPlugin Name: Late\n'
  for ((i=0; i<120; i++)); do printf ' * bounded padding %080d\n' 0; done
  printf 'Version: must-not-read\n*/\n'
} > "$W/wp-content/plugins/late/late.php"
printf '<?php // inert file with no plugin header\n' > "$W/wp-content/plugins/headerless/plain.php"
{
  printf '<?php\n/*\nPlugin Name: Hostile "quote" \\ path\t\033[31m\377\nVersion: '
  printf '%0500d' 0
  printf '\n*/\n'
} > "$W/wp-content/plugins/hostile/hostile.php"
printf '<?php // inert must-use loader without a header\n' > "$W/wp-content/mu-plugins/loader.php"
cat > "$W/wp-content/themes/modern/style.css" <<'FIXTURE'
/*
Theme Name: Modern
Version: 1.0
*/
FIXTURE
printf '/* Theme Name: Quiet */\n' > "$W/wp-content/themes/quiet/style.css"
cat > "$W/joomla/administrator/manifests/files/joomla.xml" <<'FIXTURE'
<?xml version="1.0"?>
<extension><version>4.4.2</version></extension>
FIXTURE
# All XML is inert; both extension and legacy install roots are exercised.
cat > "$W/joomla/administrator/components/com_akeeba/akeeba.xml" <<'FIXTURE'
<extension><name>Akeeba</name><version>9.8.1</version><author>Example</author></extension>
FIXTURE
printf '<metadata><extension><version>wrong</version></extension></metadata>\n' \
  > "$W/joomla/administrator/components/com_akeeba/not-manifest.xml"
printf '<extension><name>Content</name><version>4.4.2</version><author>Joomla! Project</author></extension>\n' \
  > "$W/joomla/administrator/components/com_content/content.xml"
printf '<extension><name>Example module</name><version>2.1</version></extension>\n' \
  > "$W/joomla/modules/mod_example/mod_example.xml"
printf '<extension><name>Menu</name><version>4.4.2</version><author>Joomla! Project</author></extension>\n' \
  > "$W/joomla/modules/mod_menu/mod_menu.xml"
printf '<install><name>Admin module</name><version>2.2</version></install>\n' \
  > "$W/joomla/administrator/modules/mod_admin/mod_admin.xml"
printf '<extension><name>Example plugin</name><version>3.1</version></extension>\n' \
  > "$W/joomla/plugins/content/example/example.xml"
printf '<extension><name>Template</name><version>1.0</version></extension>\n' \
  > "$W/joomla/templates/mytemplate/templateDetails.xml"
printf '<extension><name>Admin template</name></extension>\n' \
  > "$W/joomla/administrator/templates/admintpl/templateDetails.xml"
printf '<extension><name>Package</name><version>1.2</version></extension>\n' \
  > "$W/joomla/administrator/manifests/packages/pkg_example.xml"
printf '<extension><name>Library</name><version>5.0</version></extension>\n' \
  > "$W/joomla/administrator/manifests/libraries/example.xml"
cat > "$W/drupal/core/lib/Drupal.php" <<'FIXTURE'
<?php
const VERSION = '10.2.3';
FIXTURE
printf 'name: Example\ntype: module\nversion: "8.x-1.2"\n' > "$W/drupal/modules/contrib/example/example.info.yml"
printf 'name: Submodule\ntype: module\nversion: "1.1"\n' > "$W/drupal/modules/contrib/example/sub/sub.info.yml"
printf 'name: Local\ntype: module\n' > "$W/drupal/modules/custom/local/local.info.yml"
printf 'name: Pretty\ntype: theme\nversion: "2.0"\n' > "$W/drupal/themes/custom/pretty/pretty.info.yml"
printf 'name: Demo\ntype: profile\nversion: "1.0"\n' > "$W/drupal/profiles/demo/demo.info.yml"
printf 'name: Site only\ntype: module\nversion: "3.0"\n' > "$W/drupal/sites/default/modules/siteonly/siteonly.info.yml"
for f in "$W/drupal/modules/contrib/tests/test.info.yml" \
         "$W/drupal/modules/node_modules/fake/fake.info.yml" "$W/drupal/core/modules/hidden/hidden.info.yml"; do
  printf 'name: Excluded\ntype: module\nversion: "999"\n' > "$f"
done
cat > "$W/drupal7/includes/bootstrap.inc" <<'FIXTURE'
<?php
define('VERSION', '7.98');
FIXTURE
printf 'name = "Legacy"\nversion = "7.x-1.2"\n' > "$W/drupal7/sites/all/modules/legacy/legacy.info"
printf 'name = "Legacy submodule"\nversion = "7.x-1.1"\n' > "$W/drupal7/sites/all/modules/legacy/sub/legacysub.info"
printf 'name = "Old theme"\n' > "$W/drupal7/sites/all/themes/oldtheme/oldtheme.info"
# Objects must be rejected before explicit-operand readers can open them.
mkfifo "$W/wp-content/plugins/fifo/fifo.php"
ln -s /dev/zero "$W/wp-content/plugins/zero/zero.php"
ln -s / "$W/evil"
mkdir -p "$W/fifo-site/wp-includes" "$W/wp-content/themes/zero-theme" \
  "$W/joomla/plugins/content/zero" "$W/drupal/modules/custom/zero"
mkfifo "$W/fifo-site/wp-includes/version.php"
ln -s /dev/zero "$W/wp-content/themes/zero-theme/style.css"
ln -s /dev/zero "$W/joomla/plugins/content/zero/zero.xml"
ln -s /dev/zero "$W/drupal/modules/custom/zero/zero.info.yml"
REPORT="$LAB/r.txt"; JSON_REPORT="$LAB/o.jsonl"
SCAN_TIMEOUT=${IR_TEST_TIMEOUT:-900}
if timeout "$SCAN_TIMEOUT" bash "$HERE/webshell-triage.sh" --root "$W" --root "$W/blog" \
  --days 400 --out "$REPORT" --json "$JSON_REPORT" --no-nice > "$LAB/scan.out" 2>&1; then
  echo 'PASS -- scanner completed with hostile FIFO/device links and a symlinked site'
else
  rc=$?; printf 'FAIL -- inventory scanner exit %s (timeout %ss)\n' "$rc" "$SCAN_TIMEOUT"
  tail -n 10 "$LAB/scan.out"; exit 1
fi
"$PYTHON" "$HERE/tools/validate-json.py" "$JSON_REPORT"
"$PYTHON" - "$JSON_REPORT" "$REPORT" "$W" <<'PY'
from __future__ import print_function
import json
import re
import sys
with open(sys.argv[1], 'rb') as f:
    rows = [json.loads(line.decode('utf-8', 'strict')) for line in f]
with open(sys.argv[2], 'rb') as f:
    report = f.read().decode('utf-8', 'replace')
root = sys.argv[3]
# Expected (cms, version, relative root) and (kind, slug, version) sets live ONCE here.
expected = {
    ('wordpress', '6.4.3', ''): [
        ('plugin', 'woocommerce', '8.5.2'), ('plugin', 'hello', '1.7.2'),
        ('plugin', 'late', None), ('plugin', 'hostile', '0' * 100),
        ('mu-plugin', 'loader', None), ('theme', 'modern', '1.0'), ('theme', 'quiet', None)],
    ('wordpress', '6.5.1', '/blog'): [],
    ('joomla', '4.4.2', '/joomla'): [
        ('component', 'com_akeeba', '9.8.1'), ('component', 'com_content', '4.4.2'),
        ('module', 'mod_example', '2.1'), ('module', 'mod_menu', '4.4.2'),
        ('module', 'mod_admin', '2.2'), ('plugin', 'content/example', '3.1'),
        ('template', 'mytemplate', '1.0'), ('template', 'admintpl', None),
        ('package', 'pkg_example', '1.2'), ('library', 'example', '5.0')],
    ('drupal', '10.2.3', '/drupal'): [
        ('module', 'example', '8.x-1.2'), ('module', 'sub', '1.1'), ('module', 'local', None),
        ('module', 'siteonly', '3.0'), ('theme', 'pretty', '2.0'), ('profile', 'demo', '1.0')],
    ('drupal', '7.98', '/drupal7'): [
        ('module', 'legacy', '7.x-1.2'), ('module', 'legacysub', '7.x-1.1'),
        ('theme', 'oldtheme', None)]}
sites = [r for r in rows if r['type'] == 'inventory']
actual = {(s['cms'], s.get('version'), s['root'][len(root):]): s for s in sites}
assert len(actual) == len(sites) == len(expected), 'duplicate/missing sites'
assert set(actual) == set(expected), repr(set(actual))
section = report.split('## 19. CMS AND EXTENSION INVENTORY\n', 1)[1].split('## 18. SUMMARY\n', 1)[0]
for key, wanted in expected.items():
    site = actual[key]
    assert site['root'] == root + key[2] and site['root'] != '/'
    extensions = site['extensions']
    found = [(e['kind'], e['slug'], e.get('version')) for e in extensions]
    assert set(found) == set(wanted) and len(found) == len(wanted), (key, found)
    assert not site['extensions_truncated']
    # Text spot checks use the same expected values, within their own site's block.
    heading = '>>> ' + root + key[2] + '   ' + key[0] + ' ' + key[1]
    block = section.split(heading, 1)[1].split('>>> ', 1)[0]
    for kind, slug, version in wanted:
        assert re.search(re.escape(slug) + r'\s+' + re.escape(version or '?'), block), (key, slug)
    if key[0] == 'joomla':
        core = {e['slug'] for e in extensions if e['core']}
        assert core == {'com_content', 'mod_menu'}, core
        assert '8 third-party, 2 core-claimed' in block
        core_lines = [l for l in block.splitlines() if 'core-claimed (author' in l]
        assert core_lines and all(len(l.encode('utf-8')) <= 200 for l in core_lines)
        assert all(slug in ''.join(core_lines) for slug in core)
    for e in extensions:
        if e.get('version') is None:
            assert 'version' not in e
hostile = next(e for s in sites if s['root'] == root for e in s['extensions'] if e['slug'] == 'hostile')
replacement = bytearray([0xef, 0xbf, 0xbd]).decode('utf-8')
expected_name = u'Hostile "quote" \\ path[31m' + replacement
assert hostile['name'] == expected_name, repr(hostile['name'])
assert expected_name in section
assert '\x1b' not in section and '\t' not in section and '\x7f' not in section
assert 'headerless' not in section and 'zero.php' not in section and 'fifo.php' not in section
assert all(e['slug'] not in ('fifo', 'zero', 'zero-theme', 'test', 'fake', 'hidden')
           for s in sites for e in s['extensions'])
s6 = next(r for r in rows if r['type'] == 'section' and r['id'] == '6')
assert s6['findings'] == 0, 'inert fixture tree caused signature findings'
s19 = next(r for r in rows if r['type'] == 'section' and r['id'] == '19')
assert s19['findings'] == 0 and s19['inventory'] == len(expected) and not s19['truncated']
assert rows[-1]['inventory_sites'] == len(expected)
assert 'CMS sites inventoried:      5 (wordpress 2, joomla 1, drupal 2)' in report
print('PASS -- exact 5/5 CMS sites, 26/26 extensions, text/JSON, core claims, sanitization and hostile objects')
PY
# Same tree, arguments/environment and JSON OFF for BOTH versions in each pair.
# IR_TIME_SECTION19 is the only instrumentation switch; the old scanner ignores
# it, the new scanner emits two-date wall timing to stderr, NOT report bytes.
# Its small timestamp overhead stays INSIDE the Phase 3 total (conservative).
# Alternate orders; minima are the acceptance estimator, with no absolute floor.
BENCH_RUNS=7
BENCH_STATUS=0
measure() {
  local start end rc line count=0
  section_time=''
  start=$(date +%s%N)
  if IR_TIME_SECTION19=1 timeout "$SCAN_TIMEOUT" bash "$1" --root "$3" --days 400 --out "$LAB/bench.txt" \
    --no-nice > "$LAB/bench.out" 2>&1; then :
  else rc=$?; printf 'FAIL -- %s benchmark scanner exit %s\n' "$4" "$rc"; tail -n 10 "$LAB/bench.out"; exit 1; fi
  end=$(date +%s%N)
  elapsed=$((end-start))
  if [ "$2" = new ]; then
    while IFS= read -r line; do
      case "$line" in 'section19 wall ns: '*) section_time=${line#'section19 wall ns: '}; count=$((count+1)) ;; esac
    done < "$LAB/bench.out"
    case "$section_time" in ''|*[!0-9]*) echo 'FAIL -- missing/invalid section 19 wall timing'; exit 1 ;; esac
    [ "$count" = 1 ] || { echo 'FAIL -- duplicate section 19 wall timing'; exit 1; }
    if [ "$4" = scale-tree ]; then
      # The scale fixture must actually be inventoried, not silently skipped.
      grep -qF ">>> $SCALE_WP   wordpress 6.4.3   (40 plugins, 0 mu-plugins, 0 themes)" "$LAB/bench.txt"
      grep -qF ">>> $SCALE_JOOMLA   joomla 4.4.2   (0 third-party, 200 core-claimed)" "$LAB/bench.txt"
    fi
    if grep -qF 'section19 wall ns:' "$LAB/bench.txt"; then echo 'FAIL -- timing leaked into report'; exit 1; fi
    printf '%s Phase 3 section 19 wall ns (run %s): %s\n' "$4" "$5" "$section_time"
  fi
}
benchmark() {
  local mode=$1 tree=$2 phase2=$3 remaining=$4
  local i which now projected bench_started runs=$BENCH_RUNS
  local old_min=0 new_min=0 section_min=0
  local old_times=() new_times=() section_times=() order=()
  bench_started=$(date +%s%N)
  for ((i=1; i<=runs; i++)); do
    if [ "$((i%2))" = 1 ]; then order=(old new); else order=(new old); fi
    for which in "${order[@]}"; do
      if [ "$which" = old ]; then
        measure "$phase2" old "$tree" "$mode" "$i"; old_times+=("$elapsed")
        if [ "$i" = 1 ] || [ "$elapsed" -lt "$old_min" ]; then old_min=$elapsed; fi
      else
        measure "$HERE/webshell-triage.sh" new "$tree" "$mode" "$i"
        new_times+=("$elapsed"); section_times+=("$section_time")
        if [ "$i" = 1 ] || [ "$elapsed" -lt "$new_min" ]; then new_min=$elapsed; fi
        if [ "$i" = 1 ] || [ "$section_time" -lt "$section_min" ]; then section_min=$section_time; fi
      fi
    done
    if [ "$i" = 1 ] && [ "$runs" = 7 ]; then
      now=$(date +%s%N)
      # At the first fixture pair, estimate BOTH benchmarks; the scale pair later
      # revises the projection using its own cost plus all time already spent.
      projected=$(( bench_started - TEST_STARTED + (now-bench_started)*runs*remaining ))
      if [ "$projected" -gt 480000000000 ]; then
        runs=5; BENCH_RUNS=5
        printf '%s benchmark reduced to 5 alternating runs each: first pair projects this test over 8 minutes (%s ns)\n' "$mode" "$projected"
      fi
    fi
  done
  printf '%s Phase 2 raw wall ns (%s runs): %s\n' "$mode" "$runs" "${old_times[*]}"
  printf '%s Phase 3 raw wall ns (%s runs): %s\n' "$mode" "$runs" "${new_times[*]}"
  printf '%s section 19 raw wall ns (%s runs): %s\n' "$mode" "$runs" "${section_times[*]}"
  if "$PYTHON" - "$mode" "$old_min" "$new_min" "$section_min" "$runs" <<'PY'
from __future__ import print_function
import sys
mode = sys.argv[1]
old, new, section, runs = map(int, sys.argv[2:])
assert mode in ('fixture-tree', 'scale-tree')
assert old > 0 and new > 0 and section >= 0 and runs in (5, 7)
ratio = float(new) / old
label = mode + ' minima'
if mode == 'scale-tree':
    label += ' (information only, not gated)'
print('%s: Phase 2 %.9fs; Phase 3 %.9fs; ratio %.6f (%+.3f%%)' %
      (label, old / 1e9, new / 1e9, ratio, (ratio - 1) * 100))
if mode == 'fixture-tree':
    # Absolute budget, chosen by the maintainer over SPEC's 5 %: this tree scans
    # in 0.35-0.9 s, where 5 % is 17-45 ms, less than a handful of process
    # spawns in a container. Measured +62..+143 ms across the six environments
    # (run 46933154877); 250 ms absorbs runner noise and still fails a 2x regression.
    delta = new - old
    print('fixture-tree increase: %+.3f ms (budget 250 ms; ratio shown for information)' % (delta / 1e6))
    if delta > 250000000:
        print('FAIL -- fixture-tree runtime increase exceeds 250 ms')
        sys.exit(1)
    print('PASS -- fixture-tree runtime increase <= 250 ms (%d alternating runs each, minimum wall time)' % runs)
else:
    print('scale-tree section 19 minimum: %.9fs (budget 1.30s)' % (section / 1e9))
    if section > 1300000000:
        print('FAIL -- scale-tree section 19 budget exceeds 1.30s')
        sys.exit(1)
    print('PASS -- scale-tree section 19 budget <= 1.30s (%d runs, minimum wall time)' % runs)
PY
  then :
  else BENCH_STATUS=1; fi
}
# Benchmark the original five-site/26-extension tree before adding scale data.
# Hostile filesystem objects remain identical to the functional assertions above.
benchmark fixture-tree "$W" "$1" 2
# Add scale ONLY after the original functional fixture benchmark.
# 40 real plugin headers plus 15 headerless ~20 KB helpers each reproduce the
# shared-host workload. Short comment lines avoid all signature/long-line hits.
SCALE_WP="$W/scale-wp"; SCALE_JOOMLA="$W/scale-joomla"
mkdir -p "$SCALE_WP/wp-includes" "$SCALE_JOOMLA/administrator/manifests/files"
printf '<?php\n$wp_version = "6.4.3";\n' > "$SCALE_WP/wp-includes/version.php"
printf -v row '// inert metadata-free helper documentation %040d\n' 0
payload=''
for ((i=0; i<250; i++)); do payload+=$row; done
for ((p=1; p<=40; p++)); do
  plugin="$SCALE_WP/wp-content/plugins/example$p"
  mkdir -p "$plugin"
  printf '<?php\n/*\nPlugin Name: Example %s\nVersion: 1.0\n*/\n' "$p" > "$plugin/main.php"
  for ((i=1; i<=15; i++)); do printf '%s' "$payload" > "$plugin/helper$i.php"; done
done
printf '<extension><version>4.4.2</version></extension>\n' \
  > "$SCALE_JOOMLA/administrator/manifests/files/joomla.xml"
manifest=$'<?xml version="1.0" encoding="utf-8"?>\n<extension type="component" version="4.0" method="upgrade">\n<name>com_example</name>\n<author>Joomla! Project</author>\n<version>4.4.2</version>\n<description>Inert component manifest</description>\n<files>\n'
for ((i=0; i<90; i++)); do manifest+=$'  <filename>inert-example-file.php</filename>\n'; done
manifest+=$'</files>\n</extension>\n'
for ((i=1; i<=200; i++)); do
  component="$SCALE_JOOMLA/administrator/components/com_example$i"
  mkdir -p "$component"
  printf '%s' "$manifest" > "$component/example.xml"
done
printf 'Benchmark scale: 40 plugins x 15 headerless PHP files (%d bytes each) + 40 main headers; 200 Joomla manifests (%d bytes each)\n' \
  "${#payload}" "${#manifest}"
benchmark scale-tree "$W" "$1" 1
exit "$BENCH_STATUS"
