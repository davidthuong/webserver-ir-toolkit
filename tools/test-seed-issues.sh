#!/bin/bash
# Offline parser checks only: no scanner, malware fixtures or GitHub requests.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d) || exit 2
trap 'rm -rf -- "$WORK"' EXIT
trap 'exit 2' HUP INT TERM
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
# The parser is deliberately sourceable without running its CLI.
# shellcheck source=scripts/seed-issues.sh
source "$ROOT/scripts/seed-issues.sh"
mkdir "$WORK/parsed"
seed_parse "$ROOT/docs/seed-issues.md" "$WORK/parsed" || fail 'seed document does not parse'
[ "$SEED_COUNT" -ge 15 ] || fail 'fewer than 15 issues'
count=$SEED_COUNT
label_count=0
for ((i=0; i<SEED_COUNT; i++)); do
    [ -n "${SEED_TITLES[$i]}" ] || fail "empty title $i"
    [ -n "${SEED_LABELS[$i]}" ] || fail "empty labels $i"
    [ -s "$WORK/parsed/$i.md" ] || fail "empty body $i"
    grep -q '^\*\*Why:\*\*' "$WORK/parsed/$i.md" || fail "missing Why in $i"
    grep -q '^\*\*What to do:\*\*' "$WORK/parsed/$i.md" || fail "missing steps in $i"
    grep -q '^\*\*Evidence to attach:\*\*' "$WORK/parsed/$i.md" || fail "missing evidence in $i"
    grep -q '^\*\*Done when:\*\*' "$WORK/parsed/$i.md" || fail "missing completion criteria in $i"
    grep -q '^\*\*Size:\*\* [SML]$' "$WORK/parsed/$i.md" || fail "invalid size in $i"
    IFS=',' read -r -a labels <<< "${SEED_LABELS[$i]}"
    for label in "${labels[@]}"; do
        label_count=$((label_count+1))
        # All proposed labels must be provisioned by the existing setup script.
        grep -Fq "lbl '$label' " "$ROOT/scripts/labels.sh" || fail "unprovisioned label: $label"
    done
    for ((j=0; j<i; j++)); do
        [ "${SEED_TITLES[$i]}" != "${SEED_TITLES[$j]}" ] || fail 'duplicate title'
    done
done
printf 'PASS: %s issues, %s label assignments; titles unique, labels provisioned, bodies and required fields nonempty\n' "$count" "$label_count"

# Adversarial text must stay literal, with multiple labels and a body preserved.
cat > "$WORK/valid.md" <<'FIXTURE'
Intro ignored before the first issue.
### 1. Literal "quotes", apostrophe's and $(touch NEVER_EXECUTE)
Labels: `good first issue`, `docs:en`
**Why:** inert text
**What to do:**
1. Keep $HOME and `backticks` literal.
**Evidence to attach:** text only
**Done when:** text preserved
**Size:** S
### 2. Second title
Labels: `help wanted`
second body
FIXTURE
mkdir "$WORK/valid"
seed_parse "$WORK/valid.md" "$WORK/valid" || fail 'literal fixture rejected'
[ "$SEED_COUNT" -eq 2 ] || fail 'fixture count'
[ "${SEED_LABELS[0]}" = 'good first issue,docs:en' ] || fail 'multiple labels lost'
[ "${SEED_TITLES[0]}" = 'Literal "quotes", apostrophe'"'"'s and $(touch NEVER_EXECUTE)' ] || fail 'title changed'
grep -Fxq '1. Keep $HOME and `backticks` literal.' "$WORK/valid/0.md" || fail 'body changed'
! grep -q '^Labels:' "$WORK/valid/0.md" || fail 'labels leaked into body'
! grep -q '^### ' "$WORK/valid/0.md" || fail 'next issue leaked into body'
[ "$(< "$WORK/valid/1.md")" = 'second body' ] || fail 'final body missing'

reject() {
    local name=$1 text=$2
    mkdir "$WORK/$name"
    printf '%s' "$text" > "$WORK/$name.md"
    if seed_parse "$WORK/$name.md" "$WORK/$name" > "$WORK/$name.out" 2>&1; then
        fail "accepted invalid input: $name"
    fi
}
reject duplicate $'### 1. Same\nLabels: `help wanted`\nbody\n### 2. Same\nLabels: `help wanted`\nbody\n'
reject no-label $'### 1. Title\nbody\n'
reject empty-label $'### 1. Title\nLabels: ``\nbody\n'
reject malformed-label $'### 1. Title\nLabels: `help wanted`,\nbody\n'
reject empty-body $'### 1. Title\nLabels: `help wanted`\n \n'
reject missing-number $'### Title\nLabels: `help wanted`\nbody\n'
reject out-of-order $'### 2. Title\nLabels: `help wanted`\nbody\n'
reject no-issues $'Only a preamble.\n'
reject controls $'### 1. Bad\ttitle\nLabels: `help wanted`\nbody\n'
printf 'PASS: literal parsing and 9 malformed-input cases\n'

# A failing gh stub proves default/explicit dry-run never reach the network.
mkdir "$WORK/bin"
cat > "$WORK/bin/gh" <<'STUB'
#!/bin/bash
: > "${SEED_GH_CALLED:?}"
printf 'gh must not run in dry-run\n' >&2
exit 99
STUB
chmod +x "$WORK/bin/gh"
SEED_GH_CALLED="$WORK/gh-called" PATH="$WORK/bin:$PATH" bash "$ROOT/scripts/seed-issues.sh" > "$WORK/default.out"
SEED_GH_CALLED="$WORK/gh-called" PATH="$WORK/bin:$PATH" bash "$ROOT/scripts/seed-issues.sh" --dry-run --repo example/toolkit > "$WORK/dry.out"
[ ! -e "$WORK/gh-called" ] || fail 'dry-run invoked gh'
[ "$(grep -c '^gh issue create ' "$WORK/dry.out")" -eq "$count" ] || fail 'dry-run count differs'
grep -Fq -- '--repo example/toolkit' "$WORK/dry.out" || fail 'repo option lost'
grep -Fq "Issues parsed: $count" "$WORK/default.out" || fail 'default is not dry-run'
printf 'PASS: default and explicit dry-run print %s commands without calling gh\n' "$count"

# Exercise write-mode decisions with an IN-PROCESS FAKE, never the gh executable.
# It returns inert titles/labels and records attempted writes only in our temp dir.
gh() {
    local k item arg body='' previous=''
    local -a fake_labels=()
    printf '%s %s\n' "$1" "$2" >> "$WORK/fake-gh.log"
    case "$1 $2" in
        'label list')
            for ((k=0; k<SEED_COUNT; k++)); do
                IFS=',' read -r -a fake_labels <<< "${SEED_LABELS[$k]}"
                for item in "${fake_labels[@]}"; do
                    if [ "$SEED_FAKE_MODE" != missing ] || [ "$item" != signature ]; then
                        printf '%s\n' "$item"
                    fi
                done
            done ;;
        'issue list')
            [[ " $* " == *' --state all '* ]] || return 99
            # A closed exact match must be skipped; a substring match must not.
            printf '%s\n' "${SEED_TITLES[0]}" "${SEED_TITLES[1]} (different title)" ;;
        'issue create')
            for arg in "$@"; do
                [ "$previous" != --body-file ] || body=$arg
                previous=$arg
            done
            [ -s "$body" ] || return 99
            printf 'FAKE ONLY: issue body validated\n' ;;
        *) return 99 ;;
    esac
}
: > "$WORK/fake-gh.log"
(SEED_FAKE_MODE=existing; seed_main --create --repo example/toolkit) > "$WORK/fake-existing.out" \
    || fail 'fake exact-title scenario failed'
[ "$(grep -c '^issue create$' "$WORK/fake-gh.log")" -eq "$((count-1))" ] || fail 'exact/substr title handling'
grep -Fq "$((count-1)) created, 1 skipped" "$WORK/fake-existing.out" || fail 'fake create summary'
: > "$WORK/fake-gh.log"
if (SEED_FAKE_MODE=missing; seed_main --create --repo example/toolkit) > "$WORK/fake-missing.out" 2>&1; then
    fail 'missing label accepted'
fi
! grep -q '^issue ' "$WORK/fake-gh.log" || fail 'missing label allowed issue requests'
grep -Fq 'missing label: signature (nothing created)' "$WORK/fake-missing.out" || fail 'missing label diagnostic'
unset -f gh
printf 'PASS: in-process fake only: closed exact title skipped, substring retained; missing label prevents all issue requests\n'
