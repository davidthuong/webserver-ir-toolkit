#!/bin/bash
# Pure inert JSON parser regressions, workstation-safe: NO scanner/corpus execution
# and NO signature fixtures. The separate test-measure-corpus.sh is Linux/CI only.
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
LAB=$(mktemp -d)
trap 'rm -rf "$LAB"' EXIT
trap 'exit 1' INT TERM HUP
sha=$(printf '%064d' 0 | tr 0 a)
printf '%s\n' "$sha" > "$LAB/manifest"
make_json() {
  local mode=$1 section count=0 truncated=false status=ran
  printf '{"type":"run","schema":1,"tool":"webshell-triage.sh","version":"0.2.0","root":true,"roots":["/opt/unit-batch"]}\n'
  if [ "$mode" = hit ]; then
    printf '{"type":"finding","section":"6","path":"/opt/unit-batch/%s.php"}\n' "$sha"
  fi
  for section in 6 7 16 17; do
    count=0; truncated=false; status=ran
    [ "$mode:$section" != hit:6 ] || count=1
    [ "$mode:$section" != truncated:6 ] || truncated=true
    [ "$mode:$section" != skipped:6 ] || status=skipped
    printf '{"type":"section","id":"%s","status":"%s","findings":%s,"truncated":%s}\n' "$section" "$status" "$count" "$truncated"
  done
  [ "$mode" != missing-summary ] || return 0
  count=0; [ "$mode" != hit ] || count=1
  printf '{"type":"summary","sections":{"6":{"status":"ran","findings":%s},"7":{"status":"ran","findings":0},"16":{"status":"ran","findings":0},"17":{"status":"ran","findings":0}},"findings_total":%s}\n' "$count" "$count"
  [ "$mode" != trailing ] || printf '{}\n'
}
parse() {
  IR_MEASURE_BATCH_DIR=/opt/unit-batch IR_MEASURE_EXPECTED_VERSION=0.2.0 \
    awk -f "$HERE/tools/measure-json.awk" "$LAB/manifest" "$LAB/input"
}
make_json zero > "$LAB/input"
parse > "$LAB/actual"
printf '%s\t0\t0\t0\t0\t0\n' "$sha" > "$LAB/expected"
cmp "$LAB/expected" "$LAB/actual"
echo 'PASS -- valid zero-findings batch produces 0/1 counts, not an inconclusive verdict'
make_json hit > "$LAB/input"
parse > "$LAB/actual"
printf '%s\t1\t1\t0\t0\t0\n' "$sha" > "$LAB/expected"
cmp "$LAB/expected" "$LAB/actual"
echo 'PASS -- one signature finding gives detected 1/1 and signatures 1/1'
for mode in truncated skipped missing-summary trailing empty duplicate-key; do
  make_json "$mode" > "$LAB/input"
  case "$mode" in
    empty) : > "$LAB/input" ;;
    duplicate-key) sed '1s/"schema":1/"schema":1,"schema":1/' "$LAB/input" > "$LAB/dup"; cp "$LAB/dup" "$LAB/input" ;;
  esac
  rc=0; parse > "$LAB/actual" 2> "$LAB/error" || rc=$?
  [ "$rc" -eq 2 ] && [ ! -s "$LAB/actual" ] || { printf 'FAIL -- %s accepted or emitted counts\n' "$mode"; exit 1; }
done
echo 'PASS -- incomplete, truncated, skipped, trailing, empty and duplicate-key JSON refuses without counts'
