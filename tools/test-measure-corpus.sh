#!/bin/bash
# CI ONLY, disposable Linux + root. Synthetic .sig fixtures, never real malware.
# Do not run on a workstation with endpoint antivirus.
set -euo pipefail
[ "$(uname -s)" = Linux ] && [ "$(id -u)" = 0 ] || { echo 'INCONCLUSIVE -- Linux/root required'; exit 2; }
HERE=$(cd "$(dirname "$0")/.." && pwd)
M="$HERE/tools/measure-corpus.sh"
LAB=$(mktemp -d /opt/ir-measure-test.XXXXXX)
trap 'rm -rf "$LAB"' EXIT
trap 'exit 1' INT TERM HUP
mkdir -p "$LAB/malware/synthetic" "$LAB/clean/synthetic"
# shellcheck source=tools/lib-signatures.sh
. "$HERE/tools/lib-signatures.sh"
sig_collect "$HERE/signatures"
for file in "${SIGNATURE_FILES[@]}"; do
  sig_read "$file" sig
  [ "$SIG_STATUS" != retired ] || continue
  for ((b=0;b<BLOCK_COUNT;b++)); do
    kind=malware; [ "${BLOCK_KIND[$b]}" != clean ] || kind=clean
    target="$LAB/$kind/synthetic/${BLOCK_NAME[$b]}"
    [ ! -e "$target" ] || { echo 'FAIL -- duplicate fixture basename'; exit 1; }
    printf '%s' "${BLOCK_TEXT[$b]}" > "$target"
  done
done
# Same PHP-code filter as the measurement. Current numbered .sig files contain
# 22/22 eligible detect blocks, 23/23 eligible clean blocks; all are unique. The
# 24th clean control in test-signatures comes from _shared and is not used here.
for kind in malware clean; do
  : > "$LAB/$kind.sha"
  for file in "$LAB/$kind/synthetic/"*; do
    if grep -aqE '<\?' "$file"; then
      sha256sum < "$file" >> "$LAB/$kind.sha"
    fi
  done
  sort -u "$LAB/$kind.sha" > "$LAB/$kind.unique"
done
[ "$(wc -l < "$LAB/malware.unique")" -eq 22 ]
[ "$(wc -l < "$LAB/clean.unique")" -eq 23 ]
printf 'no PHP open tag: must not enter the denominator\n' > "$LAB/malware/not-php.txt"
printf 'no PHP open tag: must not enter the denominator\n' > "$LAB/clean/not-php.txt"
assert_rows() {
  grep -qxF '| Public malware corpus | 22/22 (100%) content-based; signatures alone 22/22 (100%) |' "$1"
  grep -qxF '| Public clean corpus | 0/23 (0%) signature false positives; heuristic 7 0/23 (0%), 16 0/23 (0%), 17 0/23 (0%) |' "$1"
  grep -q '^Collection malware synthetic: content 22/22' "$1"
  grep -q '^Collection clean synthetic: signatures 0/23' "$1"
}
bash "$M" --malware "$LAB/malware" --clean "$LAB/clean" --work "$LAB/work1" > "$LAB/normal"
assert_rows "$LAB/normal"
[ ! -e "$LAB/work1" ]
printf 'PASS -- exact synthetic counts: malware 22/22; signatures 22/22; clean 0/23\n'
# Dedupe AND split into five batches per set. No source env is changed on the
# scanner: only the measurement reads this test-only batch-size setting.
first=("$LAB/malware/synthetic/"*)
cp "${first[0]}" "$LAB/malware/synthetic/duplicate.txt"
IR_MEASURE_BATCH=5 bash "$M" --malware "$LAB/malware" --clean "$LAB/clean" \
  --work "$LAB/work2" --keep > "$LAB/split" 2> "$LAB/progress"
assert_rows "$LAB/split"
[ "$(find "$LAB/work2/malware" -maxdepth 1 -type d -name 'batch.*' | wc -l)" -eq 5 ]
[ "$(find "$LAB/work2/clean" -maxdepth 1 -type d -name 'batch.*' | wc -l)" -eq 5 ]
[ "$(wc -l < "$LAB/work2/malware/batch.5.sha")" -eq 2 ]
[ "$(wc -l < "$LAB/work2/clean/batch.5.sha")" -eq 3 ]
printf 'PASS -- duplicate leaves 22/22 denominator; 5/5 batches per set with test size 5\n'
# Pure path predicates: no need to create a real /home or /var/www webroot.
# shellcheck source=tools/measure-corpus.sh
. "$M"
MEASURE_ROOTS=(/lab/custom-root)
for path in /home/u/public_html /home/u/public_html/sub /home/u/domains/x/private_html/sub \
  /home/u/www/sub /var/www/vhosts/x/httpdocs/sub /var/www/vhosts/x/subdomains/y \
  /srv/www/sub /usr/share/nginx/html/sub /opt/lampp/htdocs/sub /lab/custom-root/sub; do
  measure_refuse_webroot "$path" || { printf 'FAIL -- accepted webroot %s\n' "$path"; exit 1; }
done
for path in / /tmp /tmp/x /var/tmp/x /dev/shm/x /var/spool/cron/x /home/u/tmp/x; do
  measure_temp_path "$path" || { printf 'FAIL -- accepted temp scope %s\n' "$path"; exit 1; }
done
if measure_refuse_webroot /opt/offline-corpus || measure_temp_path /root/offline-work; then
  echo 'FAIL -- safe path refused'; exit 1
fi
refuses() {
  local name=$1 rc=0; shift
  bash "$M" --malware "$LAB/malware" --clean "$LAB/clean" "$@" > "$LAB/refusal" 2>&1 || rc=$?
  [ "$rc" -eq 2 ] || { printf 'FAIL -- %s exit %s, expected 2\n' "$name" "$rc"; exit 1; }
  if grep -q 'Public clean corpus\|Public malware corpus' "$LAB/refusal"; then
    echo 'FAIL -- incomplete measurement printed a verdict'; exit 1
  fi
  printf 'PASS -- %s refuses (exit 2, no rows)\n' "$name"
}
refuses temp-work --work /tmp/ir-measure-must-not-be-created
refuses existing-work --work "$LAB/work2"
refuses overlapping-work --work "$LAB/malware/work"
# Stub writes only tiny inert JSON records, never executes any fixture.
cat > "$LAB/stub.sh" <<'STUB'
#!/bin/bash
IR_VERSION="0.2.0"
set -eu
ROOT=''; JSON=''
while [ "$#" -gt 0 ]; do
  case "$1" in --root) ROOT=$2; shift 2 ;; --json) JSON=$2; shift 2 ;;
    --days|--out) shift 2 ;; --no-nice) shift ;; *) exit 2 ;; esac
done
[ "${IR_MEASURE_STUB:-}" != nonzero ] || exit 1
: > "$JSON"
[ "$IR_MEASURE_STUB" != empty ] || exit 0
printf '{"type":"run","schema":1,"tool":"webshell-triage.sh","version":"0.2.0","root":true,"roots":["%s"]}\n' "$ROOT" >> "$JSON"
for section in 6 7 16 17; do
  status=ran; truncated=false
  [ "$IR_MEASURE_STUB:$section" != skipped:6 ] || status=skipped
  [ "$IR_MEASURE_STUB:$section" != truncated:6 ] || truncated=true
  printf '{"type":"section","id":"%s","status":"%s","findings":0,"truncated":%s}\n' "$section" "$status" "$truncated" >> "$JSON"
done
[ "$IR_MEASURE_STUB" != missing-summary ] || exit 0
printf '{"type":"summary","sections":{"6":{"status":"ran","findings":0},"7":{"status":"ran","findings":0},"16":{"status":"ran","findings":0},"17":{"status":"ran","findings":0}},"findings_total":0}\n' >> "$JSON"
[ "$IR_MEASURE_STUB" != bad-json ] || printf '{broken\n' >> "$JSON"
STUB
for mode in empty truncated skipped missing-summary bad-json nonzero; do
  IR_MEASURE_STUB=$mode refuses "stub $mode" --scanner "$LAB/stub.sh" --work "$LAB/bad-$mode"
done
echo 'PASS -- synthetic measurement, dedupe, split, refusals and fail-closed JSON'
