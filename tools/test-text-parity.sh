#!/bin/bash
# Linux/CI only. Compare full no-JSON text streams against an explicit baseline.
# Do not run on a live host: processes, sockets, logs and /tmp are shared state.
set -eu
# --- parity inventory filter begin ---
# NEW stream only. Fail closed: never let an imprecise range eat SUMMARY.
strip_inventory() {
  awk '
    { row[NR] = $0 }
    /^## 19\./ { h19 = NR; n19++ }
    /^## 18\./ { h18 = NR; n18++ }
    /^CMS sites inventoried:/ { cms = NR; ncms++ }
    END {
      if (n19 != 1 || n18 != 1 || ncms != 1 || h19 >= h18 || cms <= h18 ||
          row[h19] != "## 19. CMS AND EXTENSION INVENTORY" ||
          row[h18] != "## 18. SUMMARY" ||
          row[h19-2] != "" || row[h18-2] != "" ||
          row[h19-1] !~ /^=+$/ || row[h18-1] !~ /^=+$/ ||
          row[h19+1] !~ /^=+$/ || row[h18+1] !~ /^=+$/ ||
          row[cms] !~ /^CMS sites inventoried:      [0-9]+ \(wordpress [0-9]+, joomla [0-9]+, drupal [0-9]+\)$/) {
        print "FAIL -- expected exactly one bounded section 19 and CMS summary line" > "/dev/stderr"
        exit 1
      }
      for (i = h19+1; i < h18; i++) if (row[i] ~ /^## /) {
        print "FAIL -- unexpected section inside inventory span" > "/dev/stderr"; exit 1
      }
      for (i = 1; i <= NR; i++)
        if (!(i >= h19-2 && i < h18-2) && i != cms) print row[i]
    }
  ' "$1"
}
# --- parity inventory filter end ---
[ "$(uname -s)" = Linux ] || { echo 'INCONCLUSIVE -- Linux required'; exit 2; }
[ "$(id -u)" = 0 ] || { echo 'INCONCLUSIVE -- isolated root container required'; exit 2; }
[ "$#" = 1 ] && [ -f "$1" ] || { echo 'Usage: bash tools/test-text-parity.sh BASELINE_SCANNER'; exit 2; }
HERE=$(cd "$(dirname "$0")/.." && pwd)
# Outside /tmp, /var/tmp, /dev/shm: otherwise one scan could detect the other's
# report or scanner source. WORK itself still uses the scanner's normal mktemp.
LAB=$(mktemp -d /opt/ir-text-parity.XXXXXX)
trap 'rm -rf "$LAB"' EXIT
trap 'exit 1' INT TERM HUP
mkdir "$LAB/root"
printf '<?php // inert clean text parity control\n' > "$LAB/root/index.php"
REPORT="$LAB/report.txt"
new=0
for scanner in "$1" "$HERE/webshell-triage.sh"; do
  : > "$REPORT"
  bash "$scanner" --root "$LAB/root" --out "$REPORT" --no-nice > "$LAB/stdout"
  # Retain all Phase 2 sections/headings. Remove only the two intentional Phase 3
  # additions from NEW output, before applying the existing volatile masks.
  for stream in report.txt stdout; do
    if [ "$new" = 1 ]; then strip_inventory "$LAB/$stream" > "$LAB/input"
    else cp "$LAB/$stream" "$LAB/input"; fi
    awk '
      /^## / { volatile = ($0 ~ /^## (3|4)\./) }
      /^## / || /^=+$/ { print; next }
      volatile { next }
      /^webshell-triage.sh  host=/ { sub(/  date=.*  window=/, "  date=<DATE>  window=") }
      /^(uptime:|load:)/ { sub(/:.*/, ": <VOLATILE>") }
      /^       tar czf \/root\/evidence-[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]\.tar\.gz -T \/tmp\/tmp\.[A-Za-z0-9]+\/cand$/ {
        sub(/evidence-[0-9-]+\.tar\.gz/, "evidence-<STAMP>.tar.gz")
      }
      { gsub(/\/tmp\/tmp\.[A-Za-z0-9]+/, "/tmp/<WORK>"); print }
    ' "$LAB/input" > "$LAB/$stream.normal"
  done
  if [ ! -f "$LAB/baseline.report" ]; then
    cp "$LAB/report.txt.normal" "$LAB/baseline.report"
    cp "$LAB/stdout.normal" "$LAB/baseline.stdout"
  else
    diff -u "$LAB/baseline.report" "$LAB/report.txt.normal"
    diff -u "$LAB/baseline.stdout" "$LAB/stdout.normal"
  fi
  new=1
done
echo 'PASS -- no-JSON report and terminal match Phase 2 except exact inventory additions and volatile masks'
