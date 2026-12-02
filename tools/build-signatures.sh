#!/bin/bash
# Build-time tool acting on the repository, not something the scanner does.
# Regenerating the committed single-file scanner does not affect its read-only
# guarantee: the deployed scanner never reads signatures/ or runs this build.
# Usage: bash tools/build-signatures.sh [--check]
# Exit 0 = success, 1 = invalid data/drift, 2 = environment problem.
set -u
export LC_ALL=C
CHECK=0
case "${1:-}" in
  '') [ "$#" -eq 0 ] || { echo 'unexpected empty argument' >&2; exit 2; } ;;
  --check) CHECK=1; shift ;;
  -h|--help) printf 'Usage: bash tools/build-signatures.sh [--check]\n'; exit 0 ;;
  *) printf 'unknown arg: %s\n' "$1" >&2; exit 2 ;;
esac
[ "$#" -eq 0 ] || { echo 'too many arguments' >&2; exit 2; }
HERE=$(cd "$(dirname "$0")/.." && pwd) || exit 2
SCANNER="$HERE/webshell-triage.sh"
[ -r "$HERE/tools/lib-signatures.sh" ] || { echo "$HERE/tools/lib-signatures.sh: cannot read parser" >&2; exit 2; }
# shellcheck source=tools/lib-signatures.sh
. "$HERE/tools/lib-signatures.sh"
for tool in grep awk diff cmp mktemp chmod mv; do
  command -v "$tool" >/dev/null 2>&1 || { echo "environment: cannot find $tool" >&2; exit 2; }
done
[ -f "$SCANNER" ] && [ -r "$SCANNER" ] || { echo "$SCANNER: cannot read scanner" >&2; exit 2; }
LAB=$(mktemp -d) || { echo 'environment: mktemp failed' >&2; exit 2; }
TARGET_TMP=''
cleanup() {
  rm -rf -- "$LAB"
  [ -z "$TARGET_TMP" ] || rm -f -- "$TARGET_TMP"
}
trap cleanup EXIT
trap 'exit 2' INT TERM HUP
sig_collect "$HERE/signatures" || exit "$?"
: > "$LAB/patterns" || exit 2
: > "$LAB/sigids" || exit 2
COUNT=0
for file in "${SIGNATURE_FILES[@]+"${SIGNATURE_FILES[@]}"}"; do
  sig_read "$file" sig || exit "$?"
  # A valid ERE must not terminate the generated shell heredoc early.
  [ "$SIG_PATTERN" != PATTERNS ] || {
    sig_error "$file" 'pattern is the reserved heredoc terminator PATTERNS'; exit 1;
  }
  # Compile even retired entries: retirement keeps the historical record valid.
  grep -E -e "$SIG_PATTERN" /dev/null > /dev/null 2>"$LAB/greperr"
  rc=$?
  if [ "$rc" -ge 2 ]; then
    printf '%s: pattern does not compile: ' "$file" >&2
    cat "$LAB/greperr" >&2
    exit 1
  fi
  [ "$SIG_STATUS" = retired ] && continue
  printf '%s\n' "$SIG_PATTERN" >> "$LAB/patterns" || exit 2
  printf '%s\n' "$SIG_ID" >> "$LAB/sigids" || exit 2
  COUNT=$((COUNT+1))
done
# awk edits only the delimited heredoc, never parses signature data. Validate the
# delimiters too so a scanner refactor cannot silently generate a partial file.
awk -v patterns="$LAB/patterns" -v sigids="$LAB/sigids" '
  BEGIN { start = "cat > \"$SIG\" <<\047PATTERNS\047"
          ids = "cat > \"$SIGIDS\" <<\047SIGIDS\047" }
  $0 == start || $0 == ids {
    if (inside) exit 1
    if ($0 == start) { starts++; inside = 1; source = patterns }
    else { idstarts++; inside = 2; source = sigids }
    print
    while ((getline p < source) > 0) print p
    close(source); next
  }
  inside == 1 && $0 == "PATTERNS" {
    ends++; inside = 0; print; next
  }
  inside == 2 && $0 == "SIGIDS" {
    idends++; inside = 0; print; next
  }
  !inside && ($0 == "PATTERNS" || $0 == "SIGIDS") { exit 1 }
  !inside { print }
  END { if (starts != 1 || ends != 1 || idstarts != 1 || idends != 1 || inside) exit 1 }
' "$SCANNER" > "$LAB/scanner" || {
  echo "$SCANNER: expected exactly one complete SIG/PATTERNS and SIGIDS/SIGIDS heredoc" >&2; exit 2;
}
if [ "$CHECK" -eq 1 ]; then
  diff -u -- "$SCANNER" "$LAB/scanner"
  rc=$?
  case "$rc" in
    0) printf 'OK -- %s active signatures reproduce the PATTERNS and SIGIDS blocks.\n' "$COUNT" ;;
    1) echo 'Signature build drift: run bash tools/build-signatures.sh' >&2 ;;
    *) exit 2 ;;
  esac
  exit "$rc"
fi
# Nothing in the checkout is touched until all validation and generation pass.
# The replacement is adjacent for atomic rename; --check only uses $LAB above.
if ! cmp -s -- "$SCANNER" "$LAB/scanner"; then
  TARGET_TMP=$(mktemp "$SCANNER.XXXXXX") || { echo "$SCANNER: cannot create replacement" >&2; exit 2; }
  cat "$LAB/scanner" > "$TARGET_TMP" && chmod --reference="$SCANNER" "$TARGET_TMP" &&
    mv -f -- "$TARGET_TMP" "$SCANNER" || { echo "$SCANNER: cannot replace scanner" >&2; exit 2; }
  TARGET_TMP=''
fi
printf 'Built %s active signatures into webshell-triage.sh.\n' "$COUNT"
