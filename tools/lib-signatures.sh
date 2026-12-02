#!/bin/bash
# Shared build/test data reader, not sourced by the deployed scanner.
# Parse with bash 4.2 builtins only; never source/eval signature content.
# SIG_* and BLOCK_* are the reader's result, consumed by the two callers.
# shellcheck disable=SC2034

sig_error() {
  printf '%s: %s\n' "$1" "$2" >&2
  return 1
}

# sig_read FILE sig|detect|clean
# For shared files the second argument restricts the allowed block kind.
# Results: SIG_ID/TITLE/SECTION/AUTHOR/ADDED/REFS/NOTES/STATUS/PATTERN,
# BLOCK_COUNT and indexed BLOCK_KIND/NAME/TEXT arrays. Text includes each LF.
# 0 = valid, 1 = invalid data, 2 = cannot read the input.
sig_read() {
  local file="$1" mode="$2" line key value seen=' ' ended=0 in_blocks=0
  local detect=0 clean=0 block=-1 number=0 required
  SIG_ID=; SIG_TITLE=; SIG_SECTION=; SIG_AUTHOR=; SIG_ADDED=
  SIG_REFS=; SIG_NOTES=; SIG_STATUS=; SIG_PATTERN=
  BLOCK_KIND=(); BLOCK_NAME=(); BLOCK_TEXT=(); BLOCK_COUNT=0
  [ -f "$file" ] && [ -r "$file" ] || {
    printf '%s: cannot read file\n' "$file" >&2; return 2;
  }
  while IFS= read -r line || [ -n "$line" ]; do
    number=$((number+1))
    case "$line" in
      *$'\r'*) sig_error "$file" "line $number: expected LF, found CR"; return 1 ;;
    esac
    if [ "$ended" -eq 1 ]; then
      sig_error "$file" "line $number: content after --- end"; return 1
    fi
    case "$line" in
      '--- end') ended=1; continue ;;
      '--- detect:'*|'--- clean:'*)
        in_blocks=1
        key=${line%%:*}; key=${key#'--- '}
        value=${line#*:}
        case "$value" in
          ' '*) value=${value#' '} ;;
          '') sig_error "$file" "line $number: empty block filename"; return 1 ;;
          *) sig_error "$file" "line $number: expected a space before block filename"; return 1 ;;
        esac
        # Basenames only: fixtures must never escape or overwrite the lab tree.
        case "$value" in
          ''|.|..|*[!a-zA-Z0-9._-]*)
            sig_error "$file" "line $number: empty or unsafe block filename: $value"; return 1 ;;
        esac
        if [ "$mode" != sig ] && [ "$key" != "$mode" ]; then
          sig_error "$file" "line $number: expected a $mode block, got $key"; return 1
        fi
        block=$BLOCK_COUNT; BLOCK_COUNT=$((BLOCK_COUNT+1))
        BLOCK_KIND[$block]=$key; BLOCK_NAME[$block]=$value; BLOCK_TEXT[$block]=''
        if [ "$key" = detect ]; then detect=$((detect+1)); else clean=$((clean+1)); fi
        continue ;;
      '--- '*) sig_error "$file" "line $number: unknown block kind: $line"; return 1 ;;
    esac
    if [ "$in_blocks" -eq 1 ]; then
      BLOCK_TEXT[$block]="${BLOCK_TEXT[$block]}$line"$'\n'
      continue
    fi
    if [ "$mode" != sig ]; then
      sig_error "$file" "line $number: expected a --- $mode: block"; return 1
    fi
    case "$line" in
      \#*) continue ;;         # Header comments only; fixture comments are data.
      *': '*) key=${line%%:*}; value=${line#*: } ;;
      refs:|notes:) key=${line%:}; value='' ;;
      *) sig_error "$file" "line $number: expected a header key: value"; return 1 ;;
    esac
    case "$seen" in
      *" $key "*) sig_error "$file" "line $number: duplicate header key: $key"; return 1 ;;
    esac
    seen="$seen$key "
    case "$key" in
      id) SIG_ID=$value ;;
      title) SIG_TITLE=$value ;;
      section) SIG_SECTION=$value ;;
      author) SIG_AUTHOR=$value ;;
      added) SIG_ADDED=$value ;;
      refs) SIG_REFS=$value ;;
      notes) SIG_NOTES=$value ;;
      status) SIG_STATUS=$value
        [ "$value" = retired ] || {
          sig_error "$file" "status must be retired or omitted"; return 1;
        } ;;
      pattern) SIG_PATTERN=$value ;;
      *) sig_error "$file" "line $number: unknown header key: $key"; return 1 ;;
    esac
    case "$key" in
      id|title|section|author|added|pattern)
        case "$value" in
          *[![:space:]]*) ;;
          *) sig_error "$file" "empty required key: $key"; return 1 ;;
        esac ;;
    esac
  done < "$file"
  [ "$ended" -eq 1 ] || { sig_error "$file" "unterminated blocks: missing --- end"; return 1; }
  if [ "$mode" = sig ]; then
    for required in id title section author added pattern; do
      case "$seen" in
        *" $required "*) ;;
        *) sig_error "$file" "missing required key: $required"; return 1 ;;
      esac
    done
    [[ "$SIG_ID" =~ ^WSIR-SIG-[0-9]{3}$ ]] || {
      sig_error "$file" "invalid id: $SIG_ID (expected WSIR-SIG-NNN)"; return 1;
    }
    [ "$SIG_SECTION" = 6 ] || { sig_error "$file" "section must be 6"; return 1; }
    [ "$detect" -ge 1 ] || { sig_error "$file" "needs at least one detect block"; return 1; }
    [ "$clean" -ge 1 ] || { sig_error "$file" "needs at least one clean block"; return 1; }
  fi
  [ "$BLOCK_COUNT" -gt 0 ] || { sig_error "$file" "needs at least one $mode block"; return 1; }
  return 0
}

# Collect only numbered signatures, in byte-sorted NNN order, and validate the
# complete data tree before either caller writes anything. No fixture is emitted.
sig_collect() {
  local root="$1" file base nnn ids=' ' numbers=' ' rc group kind active=0
  SIGNATURE_FILES=(); SHARED_FILES=(); SHARED_KINDS=(); SHARED_COUNT=0
  [ -d "$root" ] || { printf '%s: cannot find signatures directory\n' "$root" >&2; return 2; }
  for file in "$root"/[0-9][0-9][0-9]-*.sig; do
    [ -e "$file" ] || continue
    sig_read "$file" sig || { rc=$?; return "$rc"; }
    base=${file##*/}; nnn=${base%%-*}
    case "$numbers" in
      *" $nnn "*) sig_error "$file" "duplicate NNN: $nnn"; return 1 ;;
    esac
    case "$ids" in
      *" $SIG_ID "*) sig_error "$file" "duplicate id: $SIG_ID"; return 1 ;;
    esac
    [ "$SIG_ID" = "WSIR-SIG-$nnn" ] || {
      sig_error "$file" "id/NNN mismatch: $SIG_ID does not match $nnn"; return 1;
    }
    numbers="$numbers$nnn "; ids="$ids$SIG_ID "
    SIGNATURE_FILES+=("$file")
    [ "$SIG_STATUS" = retired ] || active=$((active+1))
  done
  [ "$active" -gt 0 ] || { sig_error "$root" "cannot find any active numbered .sig files"; return 2; }
  for group in section7 section16 clean; do
    kind=detect; [ "$group" = clean ] && kind=clean
    [ -d "$root/_shared/$group" ] || {
      printf '%s: cannot find shared fixture directory\n' "$root/_shared/$group" >&2; return 2;
    }
    for file in "$root/_shared/$group"/*.fixture; do
      [ -e "$file" ] || continue
      sig_read "$file" "$kind" || { rc=$?; return "$rc"; }
      SHARED_FILES+=("$file"); SHARED_KINDS+=("$group"); SHARED_COUNT=$((SHARED_COUNT+1))
    done
  done
  return 0
}
