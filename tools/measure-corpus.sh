#!/bin/bash
# Offline measurement on a disposable Linux VM, as root; never on a live server.
# Usage: bash tools/measure-corpus.sh --malware DIR --clean DIR
#          [--scanner PATH] [--work NEW_DIR] [--keep]
# No downloads, PHP execution, jq or Python. Bash 4.2 + GNU coreutils/awk/grep.
# --work must not exist: only the exclusively created private work tree is removed.
# IR_MEASURE_BATCH=1..80 is TEST-ONLY (default 80); never changes scanner env.

# --- measurement path helpers begin ---
measure_under() { [ "$1" = "$2" ] || [[ "$1" = "$2"/* ]]; }
measure_webroot_path() {
  # Section 2's conventions, conservatively including /var/www as a whole and
  # /home/*/www. Physical paths are checked too (symlinked webroot aliases).
  case "$1" in
    /home/*/domains/*/public_html|/home/*/domains/*/public_html/*|\
    /home/*/domains/*/private_html|/home/*/domains/*/private_html/*|\
    /home/*/public_html|/home/*/public_html/*|/home/*/www|/home/*/www/*|\
    /var/www|/var/www/*|/usr/share/nginx/html|/usr/share/nginx/html/*|\
    /srv/www|/srv/www/*|/opt/lampp/htdocs|/opt/lampp/htdocs/*) return 0 ;;
  esac
  return 1
}
measure_temp_path() {
  case "$1" in /|/tmp|/tmp/*|/var/tmp|/var/tmp/*|/dev/shm|/dev/shm/*|\
    /var/spool/cron|/var/spool/cron/*|/home/*/tmp|/home/*/tmp/*) return 0 ;; esac
  return 1
}
measure_refuse_webroot() {
  local path=$1 root
  measure_webroot_path "$path" && return 0
  for root in "${MEASURE_ROOTS[@]+"${MEASURE_ROOTS[@]}"}"; do
    measure_under "$path" "$root" && return 0
  done
  return 1
}
# --- measurement path helpers end ---
# Sourcing exposes ONLY the pure path helpers, for the Linux test's refusal cases.
if [ "${BASH_SOURCE[0]}" != "$0" ]; then return 0; fi
set -Eeuo pipefail
fail() { printf 'COULD NOT MEASURE -- %s\n' "$*" >&2; exit 2; }
usage() { sed -n '2,7p' "$0"; }
HERE=$(cd "$(dirname "$0")/.." && pwd -P)
MALWARE=''; CLEAN=''; WORK_ARG=''; KEEP=0; WORK=''; SCANNER="$HERE/webshell-triage.sh"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --malware|--clean|--work|--scanner)
      [ "$#" -ge 2 ] && [ -n "$2" ] || fail "$1 needs a value"
      case "$1" in
        --malware) MALWARE=$2 ;; --clean) CLEAN=$2 ;;
        --work) WORK_ARG=$2 ;; --scanner) SCANNER=$2 ;;
      esac
      shift 2 ;;
    --keep) KEEP=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; fail "unknown option: $1" ;;
  esac
done
[ "$(uname -s)" = Linux ] && [ "$(id -u)" = 0 ] || fail 'Linux and root are required'
[ -n "$MALWARE" ] && [ -n "$CLEAN" ] || fail '--malware and --clean are required'
for tool in awk grep find sort sha256sum cp chmod mktemp; do
  command -v "$tool" >/dev/null 2>&1 || fail "required GNU tool missing: $tool"
done
MALWARE=$(cd -P -- "$MALWARE" && pwd -P) || fail 'cannot resolve malware directory'
CLEAN=$(cd -P -- "$CLEAN" && pwd -P) || fail 'cannot resolve clean directory'
SCANNER=$(cd -P -- "$(dirname -- "$SCANNER")" && printf '%s/%s' "$PWD" "$(basename -- "$SCANNER")") \
  || fail 'cannot resolve scanner'
[ -f "$SCANNER" ] && [ -r "$SCANNER" ] || fail 'scanner is not a readable regular file'
VERSION=$(grep -E '^IR_VERSION="[0-9]+\.[0-9]+\.[0-9]+"$' "$SCANNER") || fail 'scanner has no plain IR_VERSION'
[[ "$VERSION" != *$'\n'* ]] || fail 'scanner has multiple IR_VERSION assignments'
VERSION=${VERSION#IR_VERSION=\"}; VERSION=${VERSION%\"}
[ -r "$HERE/tools/measure-json.awk" ] || fail 'missing measure-json.awk helper'

# Mirror section 2 dynamic roots without executing the scanner. All commands are
# read-only; a failed panel query cannot silently certify a location as non-webroot.
MEASURE_ROOTS=()
for root in /home/*/domains/*/public_html /home/*/domains/*/private_html /home/*/public_html \
  /home/*/www /var/www/vhosts/*/httpdocs /var/www/vhosts/*/*/httpdocs \
  /var/www/vhosts/*/subdomains/* /var/www/vhosts/default/htdocs \
  /var/www/html /var/www /usr/share/nginx/html /srv/www /opt/lampp/htdocs; do
  [ -d "$root" ] || continue
  resolved=$(cd -P -- "$root" && pwd -P) || fail "cannot resolve webroot: $root"
  MEASURE_ROOTS+=("$resolved")
done
if [ -d /var/cpanel/userdata ]; then
  roots=$(grep -rhs '^documentroot:' /var/cpanel/userdata/ | sed 's/^documentroot:[[:space:]]*//' | sort -u) \
    || fail 'cannot read cPanel document roots'
  while IFS= read -r root; do
    [[ "$root" = /* ]] && [ -d "$root" ] || continue
    MEASURE_ROOTS+=("$(cd -P -- "$root" && pwd -P)")
  done <<< "$roots"
fi
if command -v plesk >/dev/null 2>&1; then
  roots=$(plesk db -Ne 'SELECT www_root FROM hosting') || fail 'cannot read Plesk document roots'
  while IFS= read -r root; do
    [[ "$root" = /* ]] && [ -d "$root" ] || continue
    MEASURE_ROOTS+=("$(cd -P -- "$root" && pwd -P)")
  done <<< "$roots"
fi
for root in "$MALWARE" "$CLEAN"; do
  measure_refuse_webroot "$root" && fail "corpus is under a webroot: $root"
done
if measure_under "$MALWARE" "$CLEAN" || measure_under "$CLEAN" "$MALWARE"; then
  fail 'malware and clean directories must not overlap'
fi
if [ -n "$WORK_ARG" ]; then
  # Resolve the existing physical parent before any mkdir. Never reuse/delete a
  # caller-owned directory; /tmp/x is refused even when x does not exist.
  case "$WORK_ARG" in */|.|..) fail '--work must name a new directory without trailing slash' ;; esac
  parent=$(cd -P -- "$(dirname -- "$WORK_ARG")" && pwd -P) || fail '--work parent must exist'
  WORK_CANDIDATE="${parent%/}/$(basename -- "$WORK_ARG")"
else
  parent=$(cd -P -- "$HOME" && pwd -P) || fail 'cannot resolve HOME for default work directory'
  WORK_CANDIDATE="${parent%/}/measure-corpus.pending"
fi
measure_refuse_webroot "$WORK_CANDIDATE" && fail "work directory is under a webroot: $WORK_CANDIDATE"
measure_temp_path "$WORK_CANDIDATE" && fail "work directory is in scanner temporary scope: $WORK_CANDIDATE"
# Existing JSON path extraction is line/space oriented. Refuse rather than silently
# lose heuristic paths; the hashed basenames themselves are always plain ASCII.
[[ "$WORK_CANDIDATE" != *[[:space:]\\]* ]] || fail 'work path must contain no whitespace or backslashes'
for root in "$MALWARE" "$CLEAN"; do
  if measure_under "$WORK_CANDIDATE" "$root" || measure_under "$root" "$WORK_CANDIDATE"; then
    fail 'work and corpus directories must not overlap'
  fi
done
BATCH=${IR_MEASURE_BATCH:-80}
[[ "$BATCH" =~ ^([1-9]|[1-7][0-9]|80)$ ]] || fail 'test-only IR_MEASURE_BATCH must be 1..80'
umask 077
if [ -n "$WORK_ARG" ]; then
  mkdir -m 700 -- "$WORK_CANDIDATE" || fail '--work already exists or could not be created'
  WORK=$WORK_CANDIDATE
else
  WORK=$(mktemp -d "$parent/measure-corpus.XXXXXX") || fail 'cannot create private work directory'
fi
cleanup() {
  if [ "$KEEP" = 1 ]; then printf 'Kept private work directory: %s\n' "$WORK" >&2
  else rm -rf -- "$WORK"; fi
}
trap cleanup EXIT
trap 'exit 2' INT TERM HUP
# All unexpected I/O/command errors become inconclusive, never exit 1/false clean.
trap 'printf "COULD NOT MEASURE -- command failed at line %s\n" "$LINENO" >&2; exit 2' ERR
START=$SECONDS

prepare_set() {
  local kind=$1 source=$2 file rc digest copy_digest relative collection ordinal=0 batch=0
  mkdir "$WORK/$kind"
  : > "$WORK/$kind/index.tsv"
  find "$source" -type d -name .git -prune -o -type f -print0 > "$WORK/$kind/unsorted"
  LC_ALL=C sort -z "$WORK/$kind/unsorted" > "$WORK/$kind/input"
  while IFS= read -r -d '' file; do
    # Lexical PHP opener filter, including <?php, <?= and short tags. Binary text
    # is included; this is not a PHP parser. grep error != no PHP.
    if grep -aqE '<\?' -- "$file"; then :
    else rc=$?; [ "$rc" = 1 ] && continue; fail "cannot inspect input: $file"; fi
    digest=$(sha256sum < "$file"); digest=${digest%% *}
    [[ "$digest" =~ ^[0-9a-f]{64}$ ]] || fail "invalid sha256: $file"
    [ ! -e "$WORK/$kind/seen.$digest" ] || continue
    : > "$WORK/$kind/seen.$digest"
    batch=$((ordinal / BATCH + 1)); ordinal=$((ordinal+1))
    mkdir -p "$WORK/$kind/batch.$batch"
    cp -- "$file" "$WORK/$kind/batch.$batch/$digest.php"
    chmod 600 "$WORK/$kind/batch.$batch/$digest.php"
    copy_digest=$(sha256sum < "$WORK/$kind/batch.$batch/$digest.php"); copy_digest=${copy_digest%% *}
    [ "$copy_digest" = "$digest" ] || fail "input changed while copying: $file"
    printf '%s\n' "$digest" >> "$WORK/$kind/batch.$batch.sha"
    relative=${file#"$source"/}; collection='(top-level)'
    if [[ "$relative" = */* ]]; then collection=${relative%%/*}; fi
    # Escape arbitrary collection names before line-oriented TSV/reporting.
    printf -v collection '%q' "$collection"
    printf '%s\t%s\t%s\n' "$digest" "$batch" "$collection" >> "$WORK/$kind/index.tsv"
  done < "$WORK/$kind/input"
  [ "$ordinal" -gt 0 ] || fail "$kind contains 0 eligible PHP files; no measurement"
  printf '%s\n' "$ordinal" > "$WORK/$kind/total"
  printf '%s\n' "$batch" > "$WORK/$kind/batches"
}
scan_set() {
  local kind=$1 batch total dir count batches
  total=$(< "$WORK/$kind/total"); batches=$(< "$WORK/$kind/batches")
  : > "$WORK/$kind/results.tsv"
  for ((batch=1; batch<=batches; batch++)); do
    dir="$WORK/$kind/batch.$batch"
    count=$(wc -l < "$dir.sha")
    printf 'Measuring %s batch %s/%s (%s/%s unique PHP files)\n' "$kind" "$batch" "$batches" "$count" "$total" >&2
    if ! bash "$SCANNER" --root "$dir" --days 36500 --out "$dir.report" \
      --json "$dir.jsonl" --no-nice > "$dir.stdout" 2> "$dir.stderr"; then
      fail "$kind batch $batch/$batches: scanner exit was not 0 (see --keep diagnostics)"
    fi
    if ! IR_MEASURE_BATCH_DIR="$dir" IR_MEASURE_EXPECTED_VERSION="$VERSION" \
      awk -f "$HERE/tools/measure-json.awk" "$dir.sha" "$dir.jsonl" > "$dir.counts"; then
      fail "$kind batch $batch/$batches: JSON validation failed (see --keep diagnostics)"
    fi
    cat "$dir.counts" >> "$WORK/$kind/results.tsv"
  done
}
prepare_set malware "$MALWARE"
prepare_set clean "$CLEAN"
scan_set malware
scan_set clean
# Stage both summaries before publishing ANY result row; even an aggregation I/O
# failure must not leave a partial table looking like a completed measurement.
for kind in malware clean; do
  IR_MEASURE_KIND="$kind" awk -F '\t' '
    FILENAME == ARGV[1] { collection[$1]=$3; next }
    {
      if (!($1 in collection) || seen[$1]++) { bad=1; next }
      c=collection[$1]; N++; CN[c]++
      for (i=2;i<=6;i++) { C[i]+=$i; CC[c,i]+=$i }
    }
    function frac(n,d) { return sprintf("%d/%d (%d%%)",n,d,int(n*100/d+0.5)) }
    END {
      if (bad || !N) exit 2
      for (sha in collection) if (!(sha in seen)) exit 2
      if (ENVIRON["IR_MEASURE_KIND"] == "malware") {
        printf "| Public malware corpus | %s content-based; signatures alone %s |\n",frac(C[2],N),frac(C[3],N)
        for (c in CN) printf "Collection malware %s: content %s; signatures %s\n",c,frac(CC[c,2],CN[c]),frac(CC[c,3],CN[c])
      } else {
        printf "| Public clean corpus | %s signature false positives; heuristic 7 %s, 16 %s, 17 %s |\n",frac(C[3],N),frac(C[4],N),frac(C[5],N),frac(C[6],N)
        for (c in CN) printf "Collection clean %s: signatures %s; heuristic 7 %s, 16 %s, 17 %s\n",c,frac(CC[c,3],CN[c]),frac(CC[c,4],CN[c]),frac(CC[c,5],CN[c]),frac(CC[c,6],CN[c])
      }
    }
  ' "$WORK/$kind/index.tsv" "$WORK/$kind/results.tsv" > "$WORK/$kind.summary"
done
printf 'Scanner IR_VERSION=%s; elapsed=%ss; batch size=%s (default 80)\n' "$VERSION" "$((SECONDS-START))" "$BATCH"
printf '| Layer | Result |\n|---|---|\n'
awk '/^\| Public /' "$WORK/malware.summary" "$WORK/clean.summary"
awk '/^Collection /' "$WORK/malware.summary" "$WORK/clean.summary"
printf 'Counts are distinct copied files with JSON paths, not a clean-host verdict.\n'
