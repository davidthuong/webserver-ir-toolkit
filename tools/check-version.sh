#!/bin/bash
# Read versions as text only; never execute either deployed script.
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
fail() { printf 'FAIL -- %s\n' "$*" >&2; exit 1; }
tag=''
if [ "$#" -gt 0 ]; then
  [ "$#" -eq 2 ] && [ "$1" = --tag ] || fail 'usage: bash tools/check-version.sh [--tag vX.Y.Z[-pre]]'
  tag=$2
  [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?$ ]] || fail "invalid version tag: $tag"
fi
version() {
  local lines
  lines=$(grep -E '^IR_VERSION="[0-9]+\.[0-9]+\.[0-9]+"$' "$1") || return 1
  [ "$(printf '%s\n' "$lines" | wc -l)" -eq 1 ] || return 1
  printf '%s\n' "${lines#IR_VERSION=}" | tr -d '"'
}
scanner=$(version "$HERE/webshell-triage.sh") || fail 'scanner needs exactly one plain IR_VERSION assignment'
baseline=$(version "$HERE/tools/baseline.sh") || fail 'baseline needs exactly one plain IR_VERSION assignment'
[ "$scanner" = "$baseline" ] || fail "version mismatch: scanner=$scanner baseline=$baseline"
printf 'PASS -- scanner and baseline IR_VERSION=%s (read as text)\n' "$scanner"
[ -n "$tag" ] || exit 0
base=${tag#v}; base=${base%%-*}
[ "$base" = "$scanner" ] || fail "tag $tag does not match IR_VERSION=$scanner"
case "$tag" in
  *-*) printf 'PASS -- prerelease %s matches; CHANGELOG release-heading check skipped\n' "$tag"; exit 0 ;;
esac
released=$(awk '/^## \[Unreleased\]$/ { seen=1; next }
  seen && /^## \[/ { print; exit }' "$HERE/CHANGELOG.md")
[[ "$released" =~ ^##\ \[([0-9]+\.[0-9]+\.[0-9]+)\]\ -\ [0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] \
  || fail 'first CHANGELOG heading after [Unreleased] is not a dated released version'
[ "${BASH_REMATCH[1]}" = "$scanner" ] || fail "top released CHANGELOG is ${BASH_REMATCH[1]}, expected $scanner for $tag"
printf 'PASS -- final tag %s matches top released CHANGELOG heading\n' "$tag"
