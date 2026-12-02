#!/bin/bash
# Linux/CI only. Compare full no-JSON text streams against an explicit baseline.
# Do not run on a live host: processes, sockets, logs and /tmp are shared state.
set -eu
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
for scanner in "$1" "$HERE/webshell-triage.sh"; do
  : > "$REPORT"
  bash "$scanner" --root "$LAB/root" --out "$REPORT" --no-nice > "$LAB/stdout"
  # Retain ALL sections/headings. Only process/socket rows are wholly volatile;
  # uptime/load and header date change between runs; WORK names are random.
  for stream in report.txt stdout; do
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
    ' "$LAB/$stream" > "$LAB/$stream.normal"
  done
  if [ ! -f "$LAB/baseline.report" ]; then
    cp "$LAB/report.txt.normal" "$LAB/baseline.report"
    cp "$LAB/stdout.normal" "$LAB/baseline.stdout"
  else
    diff -u "$LAB/baseline.report" "$LAB/report.txt.normal"
    diff -u "$LAB/baseline.stdout" "$LAB/stdout.normal"
  fi
done
echo 'PASS -- no-JSON report and terminal bytes match baseline after documented volatile masks'
