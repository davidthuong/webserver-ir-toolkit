#!/bin/bash
# Pure helper tests only: never execute the scanner or materialise signature fixtures.
# Extracted helper functions consume the scanner globals assigned in this test.
# shellcheck disable=SC2034
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
LAB=$(mktemp -d)
trap 'rm -rf "$LAB"' EXIT
trap 'exit 1' INT TERM HUP
sed -n '/^# --- json helpers begin ---$/,/^# --- json helpers end ---$/p' \
  "$HERE/webshell-triage.sh" > "$LAB/helpers"
[ -s "$LAB/helpers" ] || { echo 'FAIL -- JSON helper markers missing'; exit 1; }
# Only the explicitly delimited function definitions, never scanner startup.
# shellcheck disable=SC1091
. "$LAB/helpers"
N=0
check() {
  local actual
  actual=$(json_str "$1")
  [ "$actual" = "$2" ] || { printf 'FAIL -- %s: got %s expected %s\n' "$3" "$actual" "$2"; exit 1; }
  N=$((N+1))
}
check '' '""' empty
check 'hello "world"\' '"hello \"world\"\\"' ascii
check $'\n\r\t\b\f' '"\n\r\t\b\f"' short-controls
check $'\001\037\177' '"\u0001\u001f\u007f"' controls
check 'Tiếng Việt 😀' '"Tiếng Việt 😀"' utf8
check $'\302\200\337\277\340\240\200\355\237\277\356\200\200\357\277\277\360\220\200\200\364\217\277\277' \
  $'"\302\200\337\277\340\240\200\355\237\277\356\200\200\357\277\277\360\220\200\200\364\217\277\277"' utf8-boundaries
for bad in $'\200' $'\277' $'\300' $'\301' $'\365' $'\366' $'\367' $'\370' $'\377' $'\302' $'\340' $'\360'; do
  check "$bad" '"�"' invalid-byte
 done
check $'\342\202' '"��"' truncated
check $'\300\257' '"��"' overlong-two
check $'\340\200\257' '"���"' overlong-three
check $'\360\200\200\257' '"����"' overlong-four
check $'\355\240\200' '"���"' surrogate
check $'\364\220\200\200' '"����"' out-of-range
check $'\342X\202' '"�X�"' broken-continuation
check $'\355\277\277' '"���"' surrogate-upper
check $'\364\277\277\277' '"����"' out-of-range-upper
check $'\360\220' '"��"' truncated-four-two
check $'\360\220\200' '"���"' truncated-four-three
check $'\302X' '"�X"' broken-two
check $'\342\202X' '"��X"' broken-three-last
check $'\360\220X\200' '"��X�"' broken-four-middle
check $'\360\220\200X' '"���X"' broken-four-last
for ((i=128; i<=255; i++)); do
  # Every stray continuation and every forbidden leading byte, not just samples.
  if ((i<=191 || i==192 || i==193 || i>=245)); then
    printf -v oct '%03o' "$i"; printf -v byte '%b' "\\$oct"
    check "$byte" '"�"' invalid-byte-range
  fi
done
before=${LC_ALL-unset}; json_str 'Tiếng Việt' >/dev/null
[ "${LC_ALL-unset}" = "$before" ] || { echo 'FAIL -- LC_ALL leaked'; exit 1; }
# Bash strings cannot contain NUL; every other control byte is representable.
for ((i=1; i<32; i++)); do
  printf -v oct '%03o' "$i"; printf -v byte '%b' "\\$oct"
  case "$i" in
    8) want='\b';; 9) want='\t';; 10) want='\n';; 12) want='\f';; 13) want='\r';;
    *) printf -v want '\\u%04x' "$i" ;;
  esac
  check "$byte" "\"$want\"" all-controls
done
sig=$(json_signature '/a:colon/"quote' 12 'MATCH' WSIR-SIG-001 '2026-01-01T00:00:00Z' user 123 644)
[ "$sig" = '{"type":"finding","section":"6","check":"signature","sig_id":"WSIR-SIG-001","path":"/a:colon/\"quote","line":12,"excerpt":"MATCH","mtime":"2026-01-01T00:00:00Z","owner":"user","size":123,"perm":"644"}' ]
sig=$(json_signature '/a' 1 '' '' '' '' '' '')
[ "$sig" = '{"type":"finding","section":"6","check":"signature","path":"/a","line":1,"excerpt":""}' ]
echo 'PASS -- signature field order and unavailable-field omission'
# Exercise serialization/counters with extracted helpers, not scanner execution.
JSON=enabled; WORK=$LAB; OUT="$LAB/report"; JSON_BUF="$LAB/buf"; JSON_SECTIONS="$LAB/sections"
JSON_ID=7; JSON_TITLE='OBFUSCATION HEURISTICS'; JSON_STATUS=ran; JSON_REASON=''
JSON_RAN=''; JSON_SKIPPED=''; JSON_TOTAL=0; MAXHITS=2
: > "$OUT"; : > "$JSON_BUF"; : > "$JSON_SECTIONS"
printf '/one\n/two\n/three\n' | capj 7 long-line > "$LAB/stdout"
printf '/one\n/two\n' > "$LAB/expected"
cmp "$LAB/expected" "$LAB/stdout" && cmp "$OUT" "$LAB/stdout"
[ -f "$WORK/json.truncated.7" ]
json_check http not-requested 'pass --http to enable'
if grep -qF '"type":"check"' "$JSON_BUF"; then
  echo 'FAIL -- check record reached the finding buffer before section close'
  exit 1
fi
json_close_section
grep -qF '"check":"http","status":"not-requested"' "$JSON_BUF"
[ "$JSON_TOTAL" = 2 ] && [ "$JSON_RAN" = '"7"' ]
grep -qF '"findings":2,"truncated":true' "$JSON_BUF"
grep -qF '"path":"/one","excerpt":"/one"' "$JSON_BUF"
JSON_ID=8; JSON_TITLE='hidden'; JSON_STATUS=skipped; JSON_REASON='no webroots'
json_close_section
[ "$JSON_TOTAL" = 2 ] && [ "$JSON_SKIPPED" = '"8"' ]
JSON_ID=12
printf '/one\n/two\n' | capj 12 upload-dir-executable > /dev/null
[ ! -f "$WORK/json.truncated.12" ]
printf -v long '%0201d' 0
json_finding 12 long "$long"
grep -qF '"excerpt_truncated":true' "$JSON_BUF"
# JSON-on also preserves the final line without adding a newline.
printf 'one\ntwo' | capj 12 partial-line > "$LAB/on-partial"
printf 'one\ntwo' > "$LAB/expected"
cmp "$LAB/expected" "$LAB/on-partial"
printf 'one\ntwo' | teej 12 partial-line > "$LAB/tee-partial"
cmp "$LAB/expected" "$LAB/tee-partial"
# Off means the exact original head/tee pipeline, including an incomplete line.
JSON=''; printf 'one\ntwo' | capj 7 long-line > "$LAB/off"
printf 'one\ntwo' | head -n 2 > "$LAB/expected"
cmp "$LAB/expected" "$LAB/off"
echo 'PASS -- capped output parity, parent counts, section status, truncation boundaries'
# Empty descriptor until final flush; no scanner startup, tree walk or fixtures.
JSON=enabled; IR_VERSION=0.2.0; HOST=unit; JSON_STARTED='2026-01-01T00:00:00Z'; JSON_DAYS=30
PANELS=(); ROOTS=(); EXTRA_ROOTS=(); WEBSRV=unknown
DO_HTTP=0; DO_SUMS=0; JSON_NO_NICE=1
exec 9> "$LAB/final.jsonl"
[ ! -s "$LAB/final.jsonl" ]
json_finish
head -n 1 "$LAB/final.jsonl" | grep -qF '{"type":"run","schema":1,"tool":"webshell-triage.sh","version":"0.2.0","host":"unit",'
head -n 1 "$LAB/final.jsonl" | grep -qF '"panels":[],"webserver":"unknown","roots":[],"options":{"days":30,"http":false,"checksums":false,"no_nice":true,"explicit_roots":false}'
tail -n 1 "$LAB/final.jsonl" | grep -qF '{"type":"summary",'
echo 'PASS -- deferred descriptor flush, run field order/options, first run and last summary'
# Focused regressions use only extracted helpers and inert, bounded inputs.
regression_failures=0
ROOTS=(); TMPDIRS=(/tmp); JSON_ID=''
sec '6. WEBSHELL SIGNATURES' > /dev/null
json_close_section
if grep -qF '"type":"section","id":"6","title":"WEBSHELL SIGNATURES","status":"skipped","reason":"no webroots"' "$JSON_BUF"; then
  echo 'PASS -- section 6 stays skipped without webroots when /tmp is available'
else
  echo 'FAIL -- section 6 must be skipped with exact reason no webroots'
  regression_failures=$((regression_failures+1))
fi
if grep -qF '"type":"check","section":"6","check":"temporary-directories","status":"ran"' "$JSON_BUF"; then
  echo 'PASS -- retained temporary-directory scope is reported separately'
else
  echo 'FAIL -- retained temporary-directory scope is not reported separately'
  regression_failures=$((regression_failures+1))
fi
# Extract only the parity normalizer, never the script that starts two scans.
sed -n "/^    awk '\$/,/^    ' /{ /^    awk '\$/d; /^    ' /d; p; }" \
  "$HERE/tools/test-text-parity.sh" > "$LAB/normalizer.awk"
[ -s "$LAB/normalizer.awk" ] || { echo 'FAIL -- parity normalizer missing'; exit 1; }
for stamp in 2026-12-02-1200 2026-12-02-1201; do
  printf '       tar czf /root/evidence-%s.tar.gz -T /tmp/tmp.TEST01/cand\n' "$stamp" \
    | awk -f "$LAB/normalizer.awk" > "$LAB/normalized.$stamp"
done
if cmp -s "$LAB/normalized.2026-12-02-1200" "$LAB/normalized.2026-12-02-1201"; then
  echo 'PASS -- parity archive command masks a minute-boundary timestamp'
else
  echo 'FAIL -- parity archive command still differs across a minute boundary'
  regression_failures=$((regression_failures+1))
fi
printf '       tar czf /root/evidence-<STAMP>.tar.gz -T /tmp/<WORK>/cand\n' > "$LAB/archive.expected"
cmp "$LAB/archive.expected" "$LAB/normalized.2026-12-02-1200" || { echo 'FAIL -- parity mask changed nonvolatile archive text'; exit 1; }
printf '    hit: 12:tar czf /root/evidence-2026-12-02-1200.tar.gz -T /evidence\n' > "$LAB/excerpt"
awk -f "$LAB/normalizer.awk" "$LAB/excerpt" > "$LAB/excerpt.normal"
cmp "$LAB/excerpt" "$LAB/excerpt.normal" || { echo 'FAIL -- parity mask changed excerpt evidence'; exit 1; }
# Only this candidate-building block is sourced; grep sees an inert test pattern.
sed -n '/^CAND="\$WORK\/cand"$/,/^# --exclude-dir/{ /^# --exclude-dir/!p; }' \
  "$HERE/webshell-triage.sh" > "$LAB/root-candidates"
[ -s "$LAB/root-candidates" ] || { echo 'FAIL -- candidate block missing'; exit 1; }
mkdir "$LAB/root" "$LAB/work"
printf 'unit candidate\n' > "$LAB/root/outside.php"
printf 'unit candidate\n' > "$LAB/control.pattern"
WORK="$LAB/work"; SIG="$LAB/control.pattern"; ROOTS=("$LAB/root"); SCAN_INC=(--include='*.php')
for JSON in '' "$LAB/root/out"; do
  # shellcheck disable=SC1091
  . "$LAB/root-candidates"
  if grep -qxF "$LAB/root/outside.php" "$CAND"; then
    echo "PASS -- inert outside.php candidate retained (JSON=${JSON:-off})"
  else
    echo 'FAIL -- JSON path prefix changed the root candidate surface'
    regression_failures=$((regression_failures+1))
  fi
done
[ "$regression_failures" -eq 0 ] || { printf 'FAIL -- %s focused regressions\n' "$regression_failures"; exit 1; }
bash "$HERE/tools/test-json-regressions.sh"
bash "$HERE/tools/test-measure-json.sh"
bash "$HERE/tools/test-inventory-helpers.sh"
printf -v ascii '%0200d' 0
SECONDS=0
for ((i=0; i<2000; i++)); do json_str "$ascii" >/dev/null; done
ascii_time=$SECONDS
SECONDS=0
for ((i=0; i<200; i++)); do json_str "Tiếng Việt 😀 $ascii" >/dev/null; done
mixed_time=$SECONDS
printf 'timing: 2000 x 200-byte ASCII = %ss; 200 mixed = %ss\n' "$ascii_time" "$mixed_time"
[ "$ascii_time" -le 60 ] && [ "$mixed_time" -le 60 ] || { echo 'FAIL -- absurd helper runtime'; exit 1; }
printf 'PASS -- %s JSON string cases; locale restored; timing sane\n' "$N"
