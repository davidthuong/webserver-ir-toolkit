#!/bin/bash
# Maintainer-run issue seeding. Default: offline dry-run; only --create calls gh.
# Usage: bash scripts/seed-issues.sh [--dry-run|--create] [--repo OWNER/NAME]
# Sourceable for the offline parser test; never source/eval the Markdown input.

seed_error() { printf 'seed-issues: %s\n' "$*" >&2; return 2; }

seed_parse() {
    local input=$1 out=$2 line title old raw label number i
    local heading='^### ([1-9][0-9]*)\. (.+)$'
    local label_line='^Labels: `[^`]+`(,[[:space:]]*`[^`]+`)*$'
    local label_part='^`([^`]+)`(,[[:space:]]*|$)'
    SEED_COUNT=0
    SEED_TITLES=()
    SEED_LABELS=()
    [ -r "$input" ] && [ -d "$out" ] || { seed_error 'input/output unavailable'; return 2; }
    while IFS= read -r line || [ -n "$line" ]; do
        # Reject CRLF/BOM through ordinary syntax validation, not silent rewriting.
        if [[ $line == '### '* ]]; then
            [[ $line =~ $heading ]] || { seed_error "invalid heading: $line"; return 2; }
            number=${BASH_REMATCH[1]}
            title=${BASH_REMATCH[2]}
            [ "$number" = "$((SEED_COUNT+1))" ] || { seed_error 'issue numbers must be sequential from 1'; return 2; }
            [[ ! $title =~ [[:cntrl:]] && ! $title =~ ^[[:space:]] && ! $title =~ [[:space:]]$ ]] \
                || { seed_error 'title has control/edge whitespace'; return 2; }
            for old in ${SEED_TITLES[@]+"${SEED_TITLES[@]}"}; do
                [ "$old" != "$title" ] || { seed_error "duplicate title: $title"; return 2; }
            done
            SEED_TITLES[$SEED_COUNT]=$title
            SEED_LABELS[$SEED_COUNT]=''
            : > "$out/$SEED_COUNT.md" || return 2
            SEED_COUNT=$((SEED_COUNT+1))
        elif [ "$SEED_COUNT" -gt 0 ]; then
            i=$((SEED_COUNT-1))
            if [ -z "${SEED_LABELS[$i]}" ]; then
                [[ $line =~ $label_line ]] || { seed_error "missing/invalid Labels for issue $SEED_COUNT"; return 2; }
                raw=${line#Labels: }
                while [ -n "$raw" ]; do
                    [[ $raw =~ $label_part ]] || { seed_error 'invalid label list'; return 2; }
                    label=${BASH_REMATCH[1]}
                    raw=${raw#"${BASH_REMATCH[0]}"}
                    [[ ! $label =~ [[:cntrl:],] && ! $label =~ ^[[:space:]] && ! $label =~ [[:space:]]$ ]] \
                        || { seed_error 'label has comma/control/edge whitespace'; return 2; }
                    [ -z "${SEED_LABELS[$i]}" ] || SEED_LABELS[$i]+=','
                    SEED_LABELS[$i]+=$label
                done
            else
                printf '%s\n' "$line" >> "$out/$i.md" || return 2
            fi
        fi
    done < "$input"
    [ "$SEED_COUNT" -gt 0 ] || { seed_error 'no issues found'; return 2; }
    for ((i=0; i<SEED_COUNT; i++)); do
        [ -n "${SEED_LABELS[$i]}" ] && grep -q '[^[:space:]]' "$out/$i.md" \
            || { seed_error "empty labels/body for issue $((i+1))"; return 2; }
    done
}

seed_main() {
    set -euo pipefail
    local root mode=dry-run mode_set=0 repo='' i label found current search n skipped=0 created=0
    local -a repo_args=() labels=() args=() exists=()
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --dry-run|--create)
                [ "$mode_set" -eq 0 ] || { seed_error 'choose exactly one mode'; return 2; }
                mode=${1#--}; mode_set=1; shift ;;
            --repo)
                [ "$#" -ge 2 ] && [ -z "$repo" ] || { seed_error '--repo requires OWNER/NAME once'; return 2; }
                [[ $2 =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { seed_error 'invalid OWNER/NAME'; return 2; }
                repo=$2; shift 2 ;;
            -h|--help)
                printf 'Usage: bash scripts/seed-issues.sh [--dry-run|--create] [--repo OWNER/NAME]\n'
                return 0 ;;
            *) seed_error "unknown argument: $1"; return 2 ;;
        esac
    done
    root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd) || return 2
    SEED_WORK=$(mktemp -d) || return 2
    trap 'rm -rf -- "$SEED_WORK"' EXIT
    trap 'exit 2' HUP INT TERM
    seed_parse "$root/docs/seed-issues.md" "$SEED_WORK" || return 2
    [ "$SEED_COUNT" -ge 15 ] || { seed_error 'expected at least 15 issues'; return 2; }
    [ -z "$repo" ] || repo_args=(--repo "$repo")
    printf 'Issues parsed: %s\n' "$SEED_COUNT"

    if [ "$mode" = create ]; then
        command -v gh >/dev/null 2>&1 || { seed_error 'gh is required for --create'; return 2; }
        # Preflight EVERY label before the first write. A missing label is an error,
        # never an invitation to provision it or silently create an unlabelled issue.
        gh label list ${repo_args[@]+"${repo_args[@]}"} --limit 1000 --json name \
            --template '{{range .}}{{printf "%s\n" .name}}{{end}}' > "$SEED_WORK/labels" || return 2
        for ((i=0; i<SEED_COUNT; i++)); do
            IFS=',' read -r -a labels <<< "${SEED_LABELS[$i]}"
            for label in "${labels[@]}"; do
                grep -Fxq -- "$label" "$SEED_WORK/labels" \
                    || { seed_error "missing label: $label (nothing created)"; return 2; }
            done
        done
        # Resolve all searches before writes too. --search is only a candidate
        # filter; compare exact complete titles, including CLOSED issues.
        for ((i=0; i<SEED_COUNT; i++)); do
            search=${SEED_TITLES[$i]//\\/\\\\}
            search=${search//\"/\\\"}
            gh issue list ${repo_args[@]+"${repo_args[@]}"} --state all \
                --search "in:title \"$search\"" --limit 1000 --json title \
                --template '{{range .}}{{printf "%s\n" .title}}{{end}}' > "$SEED_WORK/existing" || return 2
            found=0; n=0
            while IFS= read -r current; do
                n=$((n+1))
                [ "$current" != "${SEED_TITLES[$i]}" ] || found=1
            done < "$SEED_WORK/existing"
            if [ "$found" -eq 0 ] && [ "$n" -ge 1000 ]; then
                seed_error 'search limit reached; cannot safely rule out an existing title'; return 2
            fi
            exists[$i]=$found
        done
    else
        printf 'Dry-run only: no gh calls. Body files below are temporary and removed on exit.\n'
        printf 'Run this script with --create after reviewing; do not copy expired body-file paths.\n'
    fi

    for ((i=0; i<SEED_COUNT; i++)); do
        args=(gh issue create --title "${SEED_TITLES[$i]}" --label "${SEED_LABELS[$i]}" --body-file "$SEED_WORK/$i.md")
        [ -z "$repo" ] || args+=(--repo "$repo")
        if [ "$mode" = create ]; then
            if [ "${exists[$i]}" -eq 1 ]; then
                printf 'Skip existing exact title: %s\n' "${SEED_TITLES[$i]}"
                skipped=$((skipped+1))
            else
                "${args[@]}" || return 2
                created=$((created+1))
            fi
        else
            printf '%q ' "${args[@]}"; printf '\n'
        fi
    done
    if [ "$mode" = create ]; then
        printf 'Issues: %s parsed, %s created, %s skipped (exact title already exists).\n' "$SEED_COUNT" "$created" "$skipped"
    else
        printf 'Issues: %s parsed, %s commands printed, 0 created.\n' "$SEED_COUNT" "$SEED_COUNT"
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    seed_main "$@"
fi
