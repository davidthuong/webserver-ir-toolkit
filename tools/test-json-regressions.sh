#!/bin/bash
# Pure/bounded JSON regressions: no scanner startup, tree walk or malware fixtures.
# Extracted functions deliberately run with errexit OFF, as in production.
# shellcheck disable=SC2034
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
LAB=$(mktemp -d) || exit 1
trap 'rm -rf "$LAB"' EXIT
trap 'exit 1' INT TERM HUP
sed -n '/^# --- json helpers begin ---$/,/^# --- json helpers end ---$/p' \
  "$HERE/webshell-triage.sh" > "$LAB/helpers"
# shellcheck disable=SC1091
. "$LAB/helpers"
FAIL=0
pass() { printf 'PASS -- %s\n' "$1"; }
fail() { printf 'FAIL -- %s\n' "$1"; FAIL=$((FAIL+1)); }
# Attribution helper sees only an inert one-file candidate set and one pattern.
mkdir "$LAB/attr"
WORK="$LAB/attr"; SIG="$LAB/inert.pattern"; SIGIDS="$LAB/inert.ids"
printf 'x\n' > "$SIG"; printf 'WSIR-SIG-001\n' > "$SIGIDS"
printf '%01000d\n' 0 | tr 0 x > "$LAB/repeated.txt"
REPORTED=("$LAB/repeated.txt")
json_attribute || fail 'inert attribution helper failed'
if [ -f "$WORK/json.attr.1" ] && [ "$(wc -l < "$WORK/json.attr.1")" -eq 1 ] \
  && grep -qxF '1 WSIR-SIG-001' "$WORK/json.attr.1"; then
  pass 'one attribution per path/line/id for 1000 inert matches on one line'
else fail 'repeated matches multiply attribution rows'; fi
# Unknown source lines must not invent a numeric line or retain a signature ID.
sig=$(json_signature /inert '' 'Binary file /inert matches' WSIR-SIG-001 '' owner 5 644)
if [ "$sig" = '{"type":"finding","section":"6","check":"signature","path":"/inert","excerpt":"Binary file /inert matches","owner":"owner","size":5,"perm":"644"}' ]; then
  pass 'binary diagnostic omits unknown line and sig_id but retains metadata'
else fail 'binary diagnostic invents a source line or signature attribution'; fi
hline=''; excerpt=''
if declare -F json_parse_hit >/dev/null; then
  for diagnostic in 'Binary file /inert matches' 'no-number:diagnostic' '0:zero' '-1:negative'; do
    json_parse_hit "    hit: $diagnostic"
    if [ -z "$hline" ] && [ "$excerpt" = "    hit: $diagnostic" ]; then
      pass 'non-numeric report hit preserved without a source line'
    else fail 'non-numeric report hit was misparsed'; fi
  done
  json_parse_hit '    hit: 12:inert:match'
  if [ "$hline" = 12 ] && [ "$excerpt" = 'inert:match' ]; then pass 'valid source line parsed'; else fail 'valid source line parse'; fi
else fail 'no extracted signature hit parser for diagnostic regression'; fi
# Isolate only the generated ID write and its enclosing JSON guard, if present.
sed -n '/^PATTERNS$/,/^SCAN_INC=/{ /^PATTERNS$/d; /^SCAN_INC=/d; p; }' \
  "$HERE/webshell-triage.sh" > "$LAB/guarded-ids"
SIGIDS="$LAB/no-json.ids"; JSON=''
# shellcheck disable=SC1091
. "$LAB/guarded-ids"
if [ ! -e "$SIGIDS" ]; then pass 'no-JSON creates no SIGIDS bookkeeping file'; else fail 'no-JSON creates SIGIDS'; fi
SIGIDS="$LAB/with-json.ids"; JSON=enabled
# shellcheck disable=SC1091
. "$LAB/guarded-ids"
sed -n '/^cat > "\$SIGIDS" <<.SIGIDS.$/,/^SIGIDS$/p' "$HERE/webshell-triage.sh" \
  | sed '1d;$d' > "$LAB/expected.ids"
if [ -s "$SIGIDS" ] && cmp -s "$LAB/expected.ids" "$SIGIDS"; then pass 'JSON guard retains the generated SIGIDS block'; else fail 'JSON SIGIDS block'; fi
# All failure probes intentionally run inside an if: set -e cannot rescue them.
prepare() {
  mkdir "$LAB/$1" || exit 1
  WORK="$LAB/$1"; JSON=enabled; JSON_BUF="$WORK/buf"; JSON_SECTIONS="$WORK/sections"
  JSON_ID=''; JSON_TITLE=''; JSON_STATUS=ran; JSON_REASON=''
  JSON_RAN=''; JSON_SKIPPED=''; JSON_TOTAL=0
  IR_VERSION=0.2.0; HOST=unit; JSON_STARTED='2026-01-01T00:00:00Z'; JSON_DAYS=30
  PANELS=(); ROOTS=(); EXTRA_ROOTS=(); WEBSRV=unknown
  DO_HTTP=0; DO_SUMS=0; JSON_NO_NICE=1; MAXHITS=2
  : > "$JSON_BUF"; : > "$JSON_SECTIONS"
}
no_summary() {
  if grep -qF '"type":"summary"' "$1"; then fail 'failure emitted a successful summary'; else pass 'failure emits no successful summary'; fi
}
prepare missing-buffer
JSON_BUF="$WORK/absent"
exec 9> "$WORK/output"
if json_finish; then fail 'missing buffer accepted by final flush'; else pass 'missing buffer fails final flush'; fi
exec 9>&-
no_summary "$WORK/output"
prepare missing-sections
JSON_SECTIONS="$WORK/absent"
exec 9> "$WORK/output"
if json_finish; then fail 'missing section index accepted by final flush'; else pass 'missing section index fails final flush'; fi
exec 9>&-
no_summary "$WORK/output"
prepare failed-append
# A directory is a portable unwritable file target even for root, unlike chmod.
mkdir "$WORK/directory"
JSON_BUF="$WORK/directory"
if json_finding 7 inert text; then fail 'failed finding append reported success'; else pass 'failed finding append returns nonzero'; fi
if [ ! -s "$WORK/json.count.7" ]; then pass 'failed append does not increment finding count'; else fail 'failed append increments finding count'; fi
JSON_BUF="$WORK/buf"
exec 9> "$WORK/output"
if json_finish; then fail 'parent missed append error flag'; else pass 'parent notices failed append'; fi
exec 9>&-
no_summary "$WORK/output"
prepare pipeline-append
mkdir "$WORK/directory"; JSON_BUF="$WORK/directory"; OUT="$WORK/report"; JSON_ID=7
if printf 'inert\n' | capj 7 inert > "$WORK/text"; then fail 'pipeline append reported success'; else pass 'pipeline append fails without errexit'; fi
JSON_BUF="$WORK/buf"
exec 9> "$WORK/output"
if json_finish; then fail 'parent missed pipeline error flag'; else pass 'parent notices subshell append failure'; fi
exec 9>&-
no_summary "$WORK/output"
prepare failed-counter
mkdir "$WORK/json.count.7"
if json_finding 7 inert text; then fail 'counter append reported success'; else pass 'counter append failure returns nonzero'; fi
exec 9> "$WORK/output"
if json_finish; then fail 'parent missed counter error flag'; else pass 'parent notices failed counter append'; fi
exec 9>&-
no_summary "$WORK/output"
prepare failed-check
JSON_ID=7; mkdir "$WORK/json.checks.7"
if json_check inert skipped reason; then fail 'check append reported success'; else pass 'check append failure returns nonzero'; fi
JSON_ID=''
exec 9> "$WORK/output"
if json_finish; then fail 'parent missed check error flag'; else pass 'parent notices failed check append'; fi
exec 9>&-
no_summary "$WORK/output"
prepare interrupted-read
# Fault injection is confined to this helper-only subshell, not a scanner run.
if (
  cat() {
    if [ "$1" = "$JSON_BUF" ]; then printf '{"type":"finding"}\n'; return 1; fi
    command cat "$@"
  }
  exec 9> "$WORK/output"
  json_finish
); then fail 'partial buffer read reported success'; else pass 'partial buffer read fails final flush'; fi
no_summary "$WORK/output"
prepare failed-output
# A read-only descriptor is deterministic everywhere, including MSYS (no /dev/full).
exec 9< "$JSON_BUF"
if json_finish; then fail 'unwritable output descriptor accepted'; else pass 'unwritable output descriptor fails flush'; fi
exec 9<&-
[ "$FAIL" -eq 0 ] || { printf 'FAIL -- %s additional focused regressions\n' "$FAIL"; exit 1; }
echo 'PASS -- additional focused JSON regressions (errexit disabled)'
