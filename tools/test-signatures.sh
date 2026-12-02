#!/bin/bash
# =============================================================================
#  test-signatures.sh -- test the webshell signature set in both directions
#
#  CONTRIBUTING.md asks contributors to verify pattern changes against real
#  shell forms *and* against clean code, and until this script existed it
#  offered no way to do it. The corpus behind the numbers quoted in the README
#  lived only as ad-hoc shell commands, which means every pattern PR had to be
#  taken on trust. This makes that instruction executable.
#
#  Two directions, because a signature set fails in two ways and the second one
#  is quieter: a pattern that misses a shell leaves a compromised host looking
#  clean, and a pattern that flags legitimate code trains a responder to skim
#  past the section that matters.
#
#  Two layers, because those are not the only ways this can be wrong:
#
#    LAYER 1  the patterns themselves. Extracted from webshell-triage.sh at run
#             time, never copied here -- a test holding its own copy of the
#             thing under test passes forever while the real code rots. Each
#             pattern is also compiled on its own, because a malformed bracket
#             expression makes grep exit 2 with a message, and the scanner runs
#             its greps with stderr suppressed, so a broken pattern looks
#             exactly like a pattern that found nothing.
#
#    LAYER 2  the scanner as it actually runs. Layer 1 can pass completely while
#             the report a responder reads is empty -- that shipped, undetected,
#             from the first commit until someone opened the report file instead
#             of watching the terminal. So this layer plants the same fixtures
#             in a throwaway webroot, runs the real scanner over it, and checks
#             the REPORT FILE names them. It also covers the section 16 checks,
#             whose patterns are written inline and cannot be extracted.
#
#  No malware is stored in this repository. Fixtures live as text blocks in
#  signatures/*.sig and signatures/_shared/*/*.fixture, never as committed PHP
#  or JS files. Each is a minimal synthetic reproduction, not a working shell.
#  They are written only into the temporary test lab and removed on exit.
#  A signature's detect blocks must match its OWN pattern; clean blocks must
#  match NONE of the shipped patterns. The scanner remains the source of truth.
#
#  Layer 1 runs anywhere with GNU grep. Layer 2 runs the scanner, which needs
#  Linux and GNU coreutils -- on macOS or under MSYS/Cygwin it either fails on
#  `stat -c` or walks a Windows filesystem for a very long time, so this script
#  declines to run it there rather than reporting a platform problem as a defect
#  in the patterns. On a workstation, use --patterns-only.
#
#  Usage:  bash tools/test-signatures.sh [--patterns-only] [-v]
#    --patterns-only   layer 1 only; does not execute the scanner
#    -v, --verbose     show which pattern matched which fixture
#
#    exit 0  PASS          every fixture behaved as declared
#    exit 1  FAIL          a missed shell form, a flagged clean sample, or a
#                          pattern that does not compile
#    exit 2  INCONCLUSIVE  signature data could not be parsed, patterns could not
#                          be extracted, or the scanner could not be exercised
#
#  IR_TEST_TIMEOUT   seconds to allow the scanner in layer 2 (default 900)
# =============================================================================

set -u

RUN_SCANNER=1
VERBOSE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --patterns-only) RUN_SCANNER=0; shift ;;
    -v|--verbose)    VERBOSE=1; shift ;;
    -h|--help)       sed -n '2,50p' "$0"; exit 0 ;;
    *) echo "unknown arg: $1"; exit 2 ;;
  esac
done

HERE=$(cd "$(dirname "$0")/.." && pwd)
SCANNER="$HERE/webshell-triage.sh"
[ -f "$SCANNER" ] || { echo "INCONCLUSIVE -- cannot find $SCANNER"; exit 2; }

LAB=$(mktemp -d) || { echo "INCONCLUSIVE -- mktemp failed"; exit 2; }
# INT/TERM/HUP as well as EXIT: a shell killed by an untrapped signal exits
# without running its EXIT trap, and this script creates a directory full of
# deliberately malware-shaped files that must not survive an interrupted run.
trap 'rm -rf "$LAB"' EXIT INT TERM HUP

# The fixtures live inside a webroot-shaped tree so that layer 2 can point the
# scanner at it with --root. Layer 1 reads the same files directly.
W="$LAB/tree/home/u1/domains/example.test/public_html"
MALDIR="$W/sigtest/mal"
CLEANDIR="$W/sigtest/clean"
mkdir -p "$MALDIR" "$CLEANDIR" || { echo "INCONCLUSIVE -- cannot build lab"; exit 2; }

FAIL=0
INCONCLUSIVE=0
L2_RAN=0                       # layer 2 reached a verdict rather than being skipped
NR6=0; NR7=0; NR16=0; NRFP=0
NRJSON=0; JSON_LINES=0

# -----------------------------------------------------------------------------
#  Extract the pattern set from the scanner -- one source of truth
# -----------------------------------------------------------------------------
SIGFILE="$LAB/sig.txt"
sed -n '/^cat > "\$SIG" <<.PATTERNS.$/,/^PATTERNS$/p' "$SCANNER" \
  | sed '1d;$d' | grep -v '^[[:space:]]*$' > "$SIGFILE"

PAT=(); NPAT=0
while IFS= read -r line; do
  PAT+=("$line"); NPAT=$((NPAT+1))
done < "$SIGFILE"

if [ "$NPAT" -eq 0 ]; then
  echo "INCONCLUSIVE -- extracted 0 patterns from $SCANNER."
  echo "  The heredoc this script reads is expected to look exactly like:"
  echo '      cat > "$SIG" <<'"'"'PATTERNS'"'"
  echo "  If section 6 was restructured, update the sed address above and the"
  echo "  matching instructions in CONTRIBUTING.md together."
  exit 2
fi

echo "signature set: $NPAT patterns extracted from webshell-triage.sh"
echo

# -----------------------------------------------------------------------------
#  Fixtures
#
#  mal6   must be matched by the section 6 pattern set
#  mal16  not a section 6 shape at all; the section 16 checks own these, so only
#         layer 2 can judge them
#  clean  legitimate code that must NOT be matched -- chosen to be the
#         constructs a naive pattern trips on, not arbitrary safe code
# -----------------------------------------------------------------------------
M6_NAME=();  M6_PATH=()
M16_NAME=(); M16_PATH=()
M7_NAME=();  M7_PATH=()
CL_NAME=();  CL_PATH=()

[ -r "$HERE/tools/lib-signatures.sh" ] || {
  echo "INCONCLUSIVE -- $HERE/tools/lib-signatures.sh: cannot read parser"; exit 2;
}
# shellcheck source=tools/lib-signatures.sh
. "$HERE/tools/lib-signatures.sh"
sig_collect "$HERE/signatures" || { echo 'INCONCLUSIVE -- signature data could not be loaded (see file above).'; exit 2; }

NM6=0; NM16=0; NM7=0; NCL=0; NSIG=0
S_ID=(); S_FILE=(); S_PATTERN=(); S_DET=(); S_NDET=(); S_FP=(); S_NCL=()
M6_OWNER=(); CL_OWNER=(); CL_SOURCE=()

# One basename per destination prevents silent overwrites, including shared
# fixtures. The parser already rejects directories and path traversal.
load_fixture() {
  local group="$1" name="$2" text="$3" source="$4" owner="$5" f
  f="$MALDIR/$name"; [ "$group" = clean ] && f="$CLEANDIR/$name"
  [ ! -e "$f" ] || { echo "INCONCLUSIVE -- $source: duplicate fixture filename: $name"; exit 2; }
  printf '%s' "$text" > "$f" || { echo "INCONCLUSIVE -- $source: cannot write fixture $name"; exit 2; }
  case "$group" in
    section6) M6_NAME+=("$name"); M6_PATH+=("$f"); M6_OWNER+=("$owner"); NM6=$((NM6+1)) ;;
    section7) M7_NAME+=("$name"); M7_PATH+=("$f"); NM7=$((NM7+1)) ;;
    section16) M16_NAME+=("$name"); M16_PATH+=("$f"); NM16=$((NM16+1)) ;;
    clean) CL_NAME+=("$name"); CL_PATH+=("$f"); CL_OWNER+=("$owner"); CL_SOURCE+=("$source"); NCL=$((NCL+1)) ;;
  esac
}

for file in "${SIGNATURE_FILES[@]+"${SIGNATURE_FILES[@]}"}"; do
  sig_read "$file" sig || { echo "INCONCLUSIVE -- $file: cannot parse signature"; exit 2; }
  [ "$SIG_STATUS" = retired ] && continue
  S_ID+=("$SIG_ID"); S_FILE+=("$file"); S_PATTERN+=("$SIG_PATTERN")
  S_DET+=(0); S_NDET+=(0); S_FP+=(0); S_NCL+=(0)
  b=0
  while [ "$b" -lt "$BLOCK_COUNT" ]; do
    group=section6
    if [ "${BLOCK_KIND[$b]}" = clean ]; then
      group=clean; S_NCL[$NSIG]=$(( ${S_NCL[$NSIG]} + 1 ))
    else
      S_NDET[$NSIG]=$(( ${S_NDET[$NSIG]} + 1 ))
    fi
    load_fixture "$group" "${BLOCK_NAME[$b]}" "${BLOCK_TEXT[$b]}" "$file" "$NSIG"
    b=$((b+1))
  done
  NSIG=$((NSIG+1))
done
s=0
while [ "$s" -lt "$SHARED_COUNT" ]; do
  file=${SHARED_FILES[$s]}; group=${SHARED_KINDS[$s]}
  kind=detect; [ "$group" = clean ] && kind=clean
  sig_read "$file" "$kind" || { echo "INCONCLUSIVE -- $file: cannot parse shared fixtures"; exit 2; }
  b=0
  while [ "$b" -lt "$BLOCK_COUNT" ]; do
    load_fixture "$group" "${BLOCK_NAME[$b]}" "${BLOCK_TEXT[$b]}" "$file" -1
    b=$((b+1))
  done
  s=$((s+1))
done

# The shipped set still comes exclusively from the scanner. Data files declare
# an independent contract, so an unbuilt change or an accidentally reassigned
# fixture fails even when some OTHER shipped pattern happens to match it.
s=0
while [ "$s" -lt "$NSIG" ]; do
  present=0; j=0
  while [ "$j" -lt "$NPAT" ]; do
    [ "${S_PATTERN[$s]}" != "${PAT[$j]}" ] || present=1
    j=$((j+1))
  done
  if [ "$present" -eq 0 ]; then
    FAIL=1
    echo "  UNBUILT ${S_FILE[$s]}: pattern not in scanner set (fixtures belong to ${S_ID[$s]})"
  fi
  s=$((s+1))
done
i=0
while [ "$i" -lt "$NM6" ]; do
  s=${M6_OWNER[$i]}
  if grep -qE -e "${S_PATTERN[$s]}" "${M6_PATH[$i]}" 2>"$LAB/greperr"; then
    S_DET[$s]=$(( ${S_DET[$s]} + 1 ))
  else
    FAIL=1
    echo "  OWN MISS ${S_FILE[$s]}: ${M6_NAME[$i]} is not matched by its own pattern"
    [ ! -s "$LAB/greperr" ] || cat "$LAB/greperr"
  fi
  i=$((i+1))
done

# -----------------------------------------------------------------------------
#  LAYER 1a -- every pattern must compile
#
#  This is not defensive padding. A bracket expression containing '[.' opens a
#  POSIX collating symbol; grep exits 2 with "Unmatched [", and since the
#  scanner suppresses stderr, the section prints nothing and reads as clean.
#  That shipped once already.
# -----------------------------------------------------------------------------
echo "-- pattern compilation --"
NBROKEN=0
i=0
for p in "${PAT[@]}"; do
  i=$((i+1))
  printf 'compile probe\n' | grep -qE -e "$p" >/dev/null 2>"$LAB/greperr"
  if [ "$?" -ge 2 ]; then
    NBROKEN=$((NBROKEN+1))
    FAIL=1
    echo "  BROKEN  pattern $i: $(head -n 1 "$LAB/greperr")"
    echo "          $p"
  fi
done
if [ "$NBROKEN" -eq 0 ]; then
  echo "  all $NPAT patterns compile"
fi
echo

# -----------------------------------------------------------------------------
#  LAYER 1b -- detection: every malicious fixture must match the set
# -----------------------------------------------------------------------------
echo "-- detection (must match) --"
COVER=()
i=0
while [ "$i" -lt "$NPAT" ]; do COVER+=(0); i=$((i+1)); done

NDET=0
i=0
while [ "$i" -lt "$NM6" ]; do
  f="${M6_PATH[$i]}"; n="${M6_NAME[$i]}"
  hits=""
  j=0
  while [ "$j" -lt "$NPAT" ]; do
    if grep -qE -e "${PAT[$j]}" "$f" 2>/dev/null; then
      hits="$hits $((j+1))"
      COVER[$j]=$(( ${COVER[$j]} + 1 ))
    fi
    j=$((j+1))
  done
  if [ -n "$hits" ]; then
    NDET=$((NDET+1))
    [ "$VERBOSE" = "1" ] && echo "  ok      $n  (pattern$hits )"
  else
    FAIL=1
    echo "  MISSED  $n"
    echo "          no pattern in the set matches this file:"
    sed 's/^/            /' "$f"
  fi
  i=$((i+1))
done
echo "  detected $NDET/$NM6"
echo

# -----------------------------------------------------------------------------
#  LAYER 1c -- false positives: no clean fixture may match
#
#  Reported per pattern rather than per file, because the actionable unit of a
#  false positive is the pattern that has to change.
# -----------------------------------------------------------------------------
echo "-- false positives (must not match) --"
NFP=0
i=0
while [ "$i" -lt "$NCL" ]; do
  f="${CL_PATH[$i]}"; n="${CL_NAME[$i]}"
  flagged=0
  j=0
  while [ "$j" -lt "$NPAT" ]; do
    if grep -qE -e "${PAT[$j]}" "$f" 2>/dev/null; then
      if [ "$flagged" = "0" ]; then
        NFP=$((NFP+1)); FAIL=1
        echo "  FLAGGED $n (${CL_SOURCE[$i]}) -- legitimate code matched by:"
      fi
      flagged=1
      echo "          pattern $((j+1)): ${PAT[$j]}"
      grep -nE -e "${PAT[$j]}" "$f" 2>/dev/null | head -2 | sed 's/^/            line /'
    fi
    j=$((j+1))
  done
  s=${CL_OWNER[$i]}
  if [ "$flagged" -eq 1 ] && [ "$s" -ge 0 ]; then
    S_FP[$s]=$(( ${S_FP[$s]} + 1 ))
  fi
  [ "$flagged" = "0" ] && [ "$VERBOSE" = "1" ] && echo "  ok      $n"
  i=$((i+1))
done
echo "  false positives $NFP/$NCL"
echo

if [ "$VERBOSE" = 1 ]; then
  s=0
  while [ "$s" -lt "$NSIG" ]; do
    printf '%s  detect %s/%s  clean %s/%s flagged\n' "${S_ID[$s]}" \
      "${S_DET[$s]}" "${S_NDET[$s]}" "${S_FP[$s]}" "${S_NCL[$s]}"
    s=$((s+1))
  done
  echo
fi

# -----------------------------------------------------------------------------
#  LAYER 1d -- coverage: a pattern no fixture exercises is untested
#
#  A warning, not a failure. Adding a pattern for a family you have just seen in
#  the field is legitimate and should not be blocked by this script; it should
#  be followed by a fixture, and this is the reminder.
# -----------------------------------------------------------------------------
NUNCOVERED=0
j=0
while [ "$j" -lt "$NPAT" ]; do
  if [ "${COVER[$j]}" = "0" ]; then
    if [ "$NUNCOVERED" = "0" ]; then
      echo "-- coverage --"
      echo "  WARNING: patterns no fixture exercises. Nothing here is proven to"
      echo "  work; add a minimal synthetic reproduction in signatures/."
    fi
    NUNCOVERED=$((NUNCOVERED+1))
    echo "          pattern $((j+1)): ${PAT[$j]}"
  fi
  j=$((j+1))
done
if [ "$NUNCOVERED" -gt 0 ]; then echo; fi

# The scanner scans /tmp as well as the webroots, and this file holds the whole
# pattern set -- so it matches the signature scan on every line, exactly the way
# the scanner's own working files used to. Layer 1 is done with it; remove it
# before layer 2 rather than teach layer 2 to ignore it.
rm -f "$SIGFILE"

# -----------------------------------------------------------------------------
#  LAYER 2 -- the scanner as it actually runs, judged by the report file
# -----------------------------------------------------------------------------
KERNEL=$(uname -s 2>/dev/null || echo unknown)
case "$KERNEL" in
  Linux) ;;
  *) if [ "$RUN_SCANNER" = "1" ]; then
       RUN_SCANNER=2          # not attempted, and already explained below
       INCONCLUSIVE=1
       echo "-- end to end: not attempted on $KERNEL --"
       echo "  The scanner targets Linux with GNU coreutils. Running it here"
       echo "  would measure the platform, not the toolkit. Layer 1 above is"
       echo "  unaffected; re-run with --patterns-only for a clean verdict on"
       echo "  the patterns alone, or run this whole script on the server."
       echo
     fi ;;
esac

if [ "$RUN_SCANNER" = "1" ]; then
  echo "-- end to end: does the REPORT name these files? --"
  REPORT="$LAB/report.txt"
  JSON_REPORT="$LAB/out.jsonl"
  # A separate end-to-end control; never included in the 22/22 or 0/24 counts.
  ESC_DIR="$W/"$'json-"\\\t:\xff'
  mkdir -p "$ESC_DIR"
  ESC_FILE="$ESC_DIR/escape.php"
  cp -- "${M6_PATH[0]}" "$ESC_FILE"
  # A hang is a real outcome here -- an unbounded read of a large host is how
  # this check would otherwise fail, silently, at 3am. Bound it and say so.
  SCAN_TIMEOUT=${IR_TEST_TIMEOUT:-900}
  if command -v timeout >/dev/null 2>&1; then
    timeout "$SCAN_TIMEOUT" bash "$SCANNER" --root "$W" --days 400 \
      --out "$REPORT" --json "$JSON_REPORT" --no-nice >"$LAB/scan.out" 2>&1
  else
    bash "$SCANNER" --root "$W" --days 400 --out "$REPORT" --json "$JSON_REPORT" --no-nice \
      >"$LAB/scan.out" 2>&1
  fi
  SRC=$?
  echo "  scanner exit: $SRC   sections in report: $(grep -c '^## ' "$REPORT" 2>/dev/null || echo 0)"
  if [ "$SRC" = "124" ]; then
    echo "  the scanner did not finish within ${SCAN_TIMEOUT}s and was stopped;"
    echo "  raise IR_TEST_TIMEOUT if this host is genuinely that large."
  fi

  # Everything between a section header and the next one.
  block() {
    awk -v want="## $1" '
      index($0, want) == 1 { inb = 1; next }
      /^## / { inb = 0 }
      inb { print }
    ' "$REPORT" 2>/dev/null
  }

  S6=$(block "6.")
  S16=$(block "16.")
  S7=$(block "7.")

  if [ ! -s "$REPORT" ] || [ -z "$S6" ]; then
    INCONCLUSIVE=1
    echo "  INCONCLUSIVE -- the scanner produced no section 6 in the report."
    echo "  It could not run here rather than running and finding nothing."
    echo "  Last lines of its output:"
    tail -n 5 "$LAB/scan.out" 2>/dev/null | sed 's/^/    /'
  else
    in_block() { printf '%s\n' "$2" | grep -qF -- "$1"; }
    L2_RAN=1

    i=0
    while [ "$i" -lt "$NM6" ]; do
      if in_block "${M6_PATH[$i]}" "$S6"; then
        NR6=$((NR6+1))
      else
        FAIL=1
        echo "  ABSENT  ${M6_NAME[$i]} -- matched by the patterns, missing from section 6"
      fi
      i=$((i+1))
    done

    i=0
    while [ "$i" -lt "$NM16" ]; do
      if in_block "${M16_PATH[$i]}" "$S16"; then
        NR16=$((NR16+1))
      else
        FAIL=1
        echo "  ABSENT  ${M16_NAME[$i]} -- section 16 did not report this file"
      fi
      i=$((i+1))
    done

    i=0
    while [ "$i" -lt "$NM7" ]; do
      if in_block "${M7_PATH[$i]}" "$S7"; then
        NR7=$((NR7+1))
      else
        FAIL=1
        echo "  ABSENT  ${M7_NAME[$i]} -- section 7 did not report this file"
      fi
      i=$((i+1))
    done

    i=0
    while [ "$i" -lt "$NCL" ]; do
      if in_block "${CL_PATH[$i]}" "$S6" || in_block "${CL_PATH[$i]}" "$S16"; then
        NRFP=$((NRFP+1)); FAIL=1
        echo "  FLAGGED ${CL_NAME[$i]} -- clean file named in section 6 or 16"
      fi
      i=$((i+1))
    done

    echo "  section 6 reported $NR6/$NM6   section 7 reported $NR7/$NM7   section 16 reported $NR16/$NM16   clean files named: $NRFP"

    if [ ! -s "$JSON_REPORT" ]; then
      FAIL=1; echo '  JSON FAIL -- empty or missing JSON output'
    else
      head -n 1 "$JSON_REPORT" | grep -qF '{"type":"run",' || FAIL=1
      tail -n 1 "$JSON_REPORT" | grep -qF '{"type":"summary",' || FAIL=1
      for section in 6 7 16; do
        grep -E '^\{"type":"section","id":"'"$section"'",.*"status":"ran"' "$JSON_REPORT" >/dev/null || {
          FAIL=1; echo "  JSON FAIL -- section $section did not run";
        }
      done
      i=0
      while [ "$i" -lt "$NM6" ]; do
        s=${M6_OWNER[$i]}
        # Fixed field order is part of the documented producer contract.
        if grep -F '"type":"finding","section":"6","check":"signature","sig_id":"'"${S_ID[$s]}"'","path":"'"${M6_PATH[$i]}"'",' "$JSON_REPORT" >/dev/null; then
          NRJSON=$((NRJSON+1))
        else FAIL=1; echo "  JSON ABSENT -- ${M6_NAME[$i]} with ${S_ID[$s]}"; fi
        i=$((i+1))
      done
      i=0
      while [ "$i" -lt "$NCL" ]; do
        if grep -E '^\{"type":"finding","section":"(6|16)",' "$JSON_REPORT" \
          | grep -F '"path":"'"${CL_PATH[$i]}"'"' >/dev/null; then
          FAIL=1; echo "  JSON FLAGGED -- ${CL_NAME[$i]}"
        fi
        i=$((i+1))
      done
      PYTHON=''
      if command -v python3 >/dev/null 2>&1; then PYTHON=python3
      elif command -v python >/dev/null 2>&1; then PYTHON=python; fi
      if [ -z "$PYTHON" ]; then
        INCONCLUSIVE=1; echo '  INCONCLUSIVE -- JSON validation needs python3 or python (test dependency only)'
      elif JSON_LINES=$("$PYTHON" "$HERE/tools/validate-json.py" "$JSON_REPORT" "$ESC_FILE"); then
        echo "  json: $NRJSON/$NM6 section 6 fixtures with own sig_id, $JSON_LINES lines valid; escaped path present"
      else FAIL=1; echo '  JSON FAIL -- strict UTF-8/schema/count/escaped-path validation'; fi
    fi

    if [ "$NR6" = "0" ] && [ "$NDET" -gt 0 ]; then
      echo
      echo "  READ THIS: the patterns matched these files when tested directly,"
      echo "  and the report names none of them. That is not a detection gap --"
      echo "  it means the section runs and its output never reaches the report."
      echo "  A responder reading the report sees a clean host. Check that every"
      echo "  line in section 6 goes through log() or cap(), not bare echo."
    fi
  fi
  echo
elif [ "$RUN_SCANNER" = "0" ]; then
  echo "-- end to end: skipped (--patterns-only) --"
  echo
fi

# -----------------------------------------------------------------------------
#  Verdict
# -----------------------------------------------------------------------------
if [ "$FAIL" = "1" ]; then
  echo "FAIL"
  echo "  patterns: detected $NDET/$NM6, false positives $NFP/$NCL, broken $NBROKEN"
  [ "$L2_RAN" = "1" ] && \
  echo "  report:   section 6 named $NR6/$NM6, section 7 named $NR7/$NM7, section 16 named $NR16/$NM16, clean files named $NRFP"
  echo "  A pattern that adds one detection and two false positives is a regression."
  echo "  State both numbers in the pull request."
  exit 1
elif [ "$INCONCLUSIVE" = "1" ]; then
  echo "INCONCLUSIVE -- the pattern set passed ($NDET/$NM6 detected, $NFP/$NCL"
  echo "        false positives), but the scanner could not be exercised here,"
  echo "        so nothing was proven about the report it writes. Re-run on a"
  echo "        Linux host, or use --patterns-only to assert layer 1 alone."
  exit 2
else
  echo "PASS -- $NDET/$NM6 shell forms detected, $NFP/$NCL clean samples flagged,"
  echo "        all $NPAT patterns compile."
  [ "$L2_RAN" = "1" ] && \
  echo "        The report file named all $NR6 section 6, $NR7 section 7 and $NR16 section 16 findings."
  [ "$L2_RAN" = "1" ] && echo "        json: $NRJSON/$NM6 section 6 fixtures with own sig_id, $JSON_LINES lines valid."
  [ "$NUNCOVERED" -gt 0 ] && echo "        $NUNCOVERED pattern(s) have no fixture -- see the warning above."
  exit 0
fi
