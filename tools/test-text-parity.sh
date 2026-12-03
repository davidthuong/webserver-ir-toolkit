#!/bin/bash
# Linux/CI only. Compare full no-JSON text streams against Phase 3 (a9620cc).
# Do not run on a live host: processes, sockets, logs and /tmp are shared state.
set -eu
# --- parity version filter begin ---
# NEW stream loses exactly its appended version token. All inventory bytes stay.
mask_version() {
  awk -v versioned="$2" '
    /^webshell-triage.sh/ {
      headers++
      if (versioned) {
        if ($0 !~ /^webshell-triage.sh  host=[^[:space:]]+  date=.+  window=[0-9]+d  version=[0-9]+\.[0-9]+\.[0-9]+$/) bad=1
        sub(/  version=[0-9]+\.[0-9]+\.[0-9]+$/, "")
      } else if ($0 !~ /^webshell-triage.sh  host=[^[:space:]]+  date=.+  window=[0-9]+d$/) bad=1
    }
    { print }
    END {
      if (headers != 1 || bad) {
        print "FAIL -- expected exactly one correctly shaped scanner header" > "/dev/stderr"
        exit 1
      }
    }
  ' "$1"
}
# --- parity version filter end ---
[ "$(uname -s)" = Linux ] || { echo 'INCONCLUSIVE -- Linux required'; exit 2; }
[ "$(id -u)" = 0 ] || { echo 'INCONCLUSIVE -- isolated root container required'; exit 2; }
[ "$#" = 1 ] && [ -f "$1" ] || { echo 'Usage: bash tools/test-text-parity.sh BASELINE_SCANNER'; exit 2; }
HERE=$(cd "$(dirname "$0")/.." && pwd)
# Outside /tmp, /var/tmp, /dev/shm: otherwise one scan could detect the other source.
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
  for stream in report.txt stdout; do
    mask_version "$LAB/$stream" "$new" > "$LAB/input"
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
echo 'PASS -- no-JSON report and terminal match Phase 3 except the exact version token and volatile masks'
