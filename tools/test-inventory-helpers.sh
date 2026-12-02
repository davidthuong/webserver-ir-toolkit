#!/bin/bash
# Workstation-safe extracted helpers + inert metadata fixtures; no scanner startup.
# shellcheck disable=SC2034
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
LAB=$(mktemp -d)
trap 'rm -rf "$LAB"' EXIT
trap 'exit 1' INT TERM HUP
sed -n '/^# --- inventory helpers begin ---$/,/^# --- inventory helpers end ---$/p' \
  "$HERE/webshell-triage.sh" > "$LAB/helpers"
[ -s "$LAB/helpers" ] || { echo 'FAIL -- inventory helper markers missing'; exit 1; }
# Only function definitions, never scanner startup.
# shellcheck disable=SC1091
. "$LAB/helpers"
assert_value() {
  [ "$1" = "$2" ] || { printf 'FAIL -- %s: got <%s> expected <%s>\n' "$3" "$1" "$2"; exit 1; }
}
old_locale=${LC_ALL-unset}
inventory_value $' \t"  First\\quote\"\t\033\177  " \r\nignored'
assert_value "$INV_VALUE" 'First\quote' sanitizer
inventory_value ' Tiếng Việt '
assert_value "$INV_VALUE" 'Tiếng Việt' utf8
printf -v long '%0500d' 0
inventory_value "$long"
assert_value "${#INV_VALUE}" 100 byte-bound
inventory_value $'\xffvalue'
assert_value "$INV_VALUE" $'\xffvalue' invalid-utf8-left-for-json
assert_value "${LC_ALL-unset}" "$old_locale" locale-not-exported
printf -v prefix '%0110d' 0
inventory_path "/sites/$prefix/one"
assert_value "$INV_PATH" "/sites/$prefix/one" full-long-root-one
inventory_path "/sites/$prefix/two"
assert_value "$INV_PATH" "/sites/$prefix/two" full-long-root-two
inventory_path $'/sites/a\\b\t\n\033\177'
assert_value "$INV_PATH" '/sites/a\\b\t\n\x1b\x7f' reversible-path-controls
inventory_header $'<?php\n/**\n * Plugin Name: Example\n * Version: "1.2"\n */\nVersion: 999\n' 'Plugin Name'
assert_value "$INV_NAME" Example plugin-name
assert_value "$INV_VERSION" 1.2 comment-version
inventory_header $'<?php\n/* Version: 999 */\n/* Plugin Name: Correct */\nVersion: 123\n' 'Plugin Name'
assert_value "$INV_NAME" Correct separate-comment-name
assert_value "$INV_VERSION" '' separate-comment-not-version
inventory_header $'<?php\n// Plugin Name: Single\n// Version: 2.0\n' 'Plugin Name'
assert_value "$INV_VERSION" 2.0 line-comment-header
inventory_header $'/* Theme Name: Theme */\nVersion: not-a-comment\n' 'Theme Name'
assert_value "$INV_NAME" Theme theme-name
assert_value "$INV_VERSION" '' code-is-not-header
padding=${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}${long}
inventory_header $'/*\nPlugin Name: Late\n'"$padding"$'\nVersion: fake\n*/' 'Plugin Name'
assert_value "$INV_NAME" Late bounded-name
assert_value "$INV_VERSION" '' after-8192-not-version
inventory_core wordpress $'<?php\n$wp_version = "6.4.3";\n'
assert_value "$INV_VERSION" 6.4.3 wordpress-core
inventory_core drupal $'<?php\nconst VERSION = "10.2.3";\n'
assert_value "$INV_VERSION" 10.2.3 drupal-core
inventory_core drupal7 $'<?php\ndefine(\'VERSION\', \'7.98\');\n'
assert_value "$INV_VERSION" 7.98 drupal7-core
inventory_xml $'<?xml version="1.0"?>\n<!-- <fake/> -->\n<extension type="component"><name>Example</name><version>4.4.2</version><author><![CDATA[Joomla! Project]]></author></extension>'
assert_value "$INV_XML_OK" 1 manifest-root
assert_value "$INV_NAME" Example manifest-name
assert_value "$INV_VERSION" 4.4.2 manifest-version
assert_value "$INV_CORE" true manifest-author-claim
inventory_xml '<extension><!-- <version>wrong</version><author>Joomla! Project</author> --><name>Real</name><version>1.2</version><author>Example</author></extension>'
assert_value "$INV_VERSION" 1.2 xml-comments-not-fields
assert_value "$INV_CORE" false xml-comment-not-author
inventory_core joomla '<extension><!-- <version>wrong</version> --><version>4.4.2</version></extension>'
assert_value "$INV_VERSION" 4.4.2 core-xml-comment
inventory_xml $'\357\273\277<?xml version="1.0"?><extension><name>BOM</name><version>1.2</version></extension>'
assert_value "$INV_XML_OK" 1 xml-bom
assert_value "$INV_NAME" BOM xml-bom-name
inventory_xml '<extension><name><![CDATA[Literal <!-- text -->]]></name><version>1.2</version></extension>'
assert_value "$INV_NAME" 'Literal <!-- text -->' cdata-is-not-a-comment
inventory_xml '<extension><name><![CDATA[Example <version>wrong</version> <!-- literal -->]]></name><version>1.2</version><author>Example</author></extension>'
assert_value "$INV_VERSION" 1.2 cdata-tags-not-fields
assert_value "$INV_NAME" 'Example <version>wrong</version> <!-- literal -->' cdata-value-preserved
printf -v big '%065536d' 0
bounded='<extension><name><![CDATA[<!-- literal --> <version>wrong</version>'"$big"']]></name><version>1.2</version></extension>'
bounded=${bounded:0:65536}
inventory_xml "$bounded"
assert_value "$INV_VERSION" '' truncated-cdata-not-a-field
inventory_core joomla "$bounded"
assert_value "$INV_VERSION" '' truncated-core-cdata-not-a-field
inventory_xml '<other><extension><name>Not an extension root</name></extension></other>'
assert_value "$INV_XML_OK" 0 nested-extension-rejected
inventory_xml '<extensionlike><name>Wrong root</name></extensionlike>'
assert_value "$INV_XML_OK" 0 extension-prefix-not-root
inventory_xml $'<extension\ntype="module"><name>Multiline root</name></extension>'
assert_value "$INV_XML_OK" 1 root-whitespace-boundary
inventory_xml '<!-- <extension> --> <install><version>3.0</version></install>'
assert_value "$INV_XML_OK" 1 joomla-install-root
inventory_info $'name: "Module"\ntype: module\nversion: \'1.2\'\n' module yml
assert_value "$INV_NAME" Module yaml-name
assert_value "$INV_VERSION" 1.2 yaml-version
assert_value "$INV_KIND" module yaml-kind
inventory_info $'name = "Legacy"\nversion = "7.x-1.2"\n' module info
assert_value "$INV_VERSION" 7.x-1.2 drupal7-info
inventory_info $'name: No version\ntype: theme\n' module yml
assert_value "$INV_VERSION" '' omitted-version
assert_value "$INV_KIND" theme yaml-type
# Read boundaries preserve LF, stop stored data at NUL and count BYTES, not
# characters. In particular -N must not silently skip attacker-supplied NULs.
INV_ROOT=$LAB
printf 'first\nsecond\000ignored\n' > "$LAB/bounded"
inventory_load "$LAB/bounded" 8
assert_value "$INV_DATA" $'first\nse' bounded-load
inventory_load "$LAB/bounded" 65536
assert_value "$INV_DATA" $'first\nsecond' nul-prefix
printf '\303\251\303\251\303\251' > "$LAB/bounded"
inventory_load "$LAB/bounded" 3
assert_value "$INV_DATA" $'\303\251\303' byte-not-character-bound
# Compare the buffered path with the original NUL-delimited read on this Bash
# (including 4.2 in CI). Nothing after NUL may be shifted into the byte prefix.
for prefix in '' first $'first\nsecond' $'first\nsecond\n'; do
  for bound in 3 8 8192 65536; do
    printf '%s\000hidden-on-same-line\nlater-line\n' "$prefix" > "$LAB/bounded"
    expected=''
    IFS= read -r -d '' -n "$bound" expected < "$LAB/bounded" || :
    inventory_load "$LAB/bounded" "$bound" 128
    assert_value "$INV_DATA" "$expected" mapfile-versus-read-nul-prefix
  done
done
printf 'first\nsecond\n' > "$LAB/bounded"
inventory_load "$LAB/bounded" 8192 13
assert_value "$INV_DATA" $'first\nsecond\n' buffered-preserves-final-lf
printf '\303\251\303\251\303\251' > "$LAB/bounded"
inventory_load "$LAB/bounded" 3 6
assert_value "$INV_DATA" $'\303\251\303' buffered-byte-not-character-bound
printf '%s\n/* Plugin Name: Too late */\n' "$padding" > "$LAB/bounded"
inventory_load "$LAB/bounded" 8192 9000
inventory_header "$INV_DATA" 'Plugin Name'
assert_value "$INV_NAME" '' buffered-header-past-8192-excluded
# Early-stop manifests must give exactly the same fields as the original full
# bounded load, including when tempting raw tags are only comments or CDATA.
manifest_head='<extension><name>Example</name><version>4.4.2</version><author>Joomla! Project</author>'
for manifest in \
  "$manifest_head<files>$long$long</files></extension>" \
  "<!-- <extension><name>Fake</name><version>wrong</version><author>Joomla! Project</author></extension> -->$long$long$manifest_head</extension>" \
  '<extension><name><![CDATA[Literal <version>wrong</version><author>Joomla! Project</author>'"$long$long"']]></name><version>1.2</version><author>Other</author></extension>' \
  '<extension><name>Missing author</name><files>'"$long$long"'</files><version>2.3</version></extension>' \
  '<extension><name>Bound</name><files>'"$big"'</files><version>must-not-read</version></extension>'; do
  printf '%s' "$manifest" > "$LAB/manifest"
  inventory_load "$LAB/manifest" 65536
  inventory_xml "$INV_DATA"
  expected="$INV_XML_OK|$INV_NAME|$INV_VERSION|$INV_CORE"
  for size in 1048576 1048577; do
    inventory_manifest "$LAB/manifest" "$size"
    assert_value "$INV_XML_OK|$INV_NAME|$INV_VERSION|$INV_CORE" "$expected" manifest-early-stop-parity
    [ "${#INV_DATA}" -le 65536 ] || { echo 'FAIL -- manifest byte bound'; exit 1; }
  done
done
# NUL must terminate the stored manifest, not shift later bytes into the prefix.
printf '%s\000<version>wrong</version>' "$manifest_head" > "$LAB/manifest"
for size in 1048576 1048577; do
  inventory_manifest "$LAB/manifest" "$size"
  assert_value "$INV_VERSION" 4.4.2 manifest-nul-boundary
  assert_value "$INV_DATA" "$manifest_head" manifest-nul-stops-stored-data
done
# Reproduce the scale regression through the real WP extension path (not just
# the parser). Each ~20 KB file has many short lines but NO metadata header.
# A PATH-local wrapper counts grep processes, forwarding all actual matching to
# GNU grep. Fixtures are inert; only these extracted functions run on Windows.
wp_scale_test() {
  local INV_ROOT="$LAB/wp-scale" INV_CMS=wordpress WORK=$LAB MAXHITS=400
  local INV_CORE_TEXT='' INV_THIRD_LINES=0 INV_EXT_TRUNCATED=false
  local -a INV_KINDS=() INV_SLUGS=() INV_NAMES=() INV_VERSIONS=() INV_CORES=()
  local row payload='' p n start end elapsed count file
  mkdir -p "$INV_ROOT/wp-content/plugins" "$LAB/bin"
  printf -v row '// inert metadata-free helper documentation %040d\n' 0
  for ((n=0; n<250; n++)); do payload+=$row; done
  for ((p=1; p<=20; p++)); do
    mkdir -p "$INV_ROOT/wp-content/plugins/plugin$p"
    for ((n=1; n<=15; n++)); do
      printf '%s' "$payload" > "$INV_ROOT/wp-content/plugins/plugin$p/file$n.php"
    done
  done
  local IR_REAL_GREP IR_GREP_COUNT="$LAB/grep.count" IR_GREP_FAILURE=0
  local IR_REAL_FIND IR_FIND_COUNT="$LAB/find.count"
  IR_REAL_GREP=$(command -v grep)
  IR_REAL_FIND=$(command -v find)
  cat > "$LAB/bin/find" <<'WRAPPER'
#!/bin/bash
printf '.\n' >> "$IR_FIND_COUNT"
exec "$IR_REAL_FIND" "$@"
WRAPPER
  chmod +x "$LAB/bin/find"
  export IR_REAL_FIND IR_FIND_COUNT
  : > "$IR_FIND_COUNT"
  cat > "$LAB/bin/grep" <<'WRAPPER'
#!/bin/bash
printf '.\n' >> "$IR_GREP_COUNT"
if [ "$IR_GREP_FAILURE" = 2 ]; then
  # Deliberately produce a partial valid filename before an I/O-style error.
  for file; do :; done
  printf '%s\0' "$file"
  exit 2
fi
exec "$IR_REAL_GREP" "$@"
WRAPPER
  chmod +x "$LAB/bin/grep"
  : > "$IR_GREP_COUNT"
  start=$(date +%s%N)
  PATH="$LAB/bin:$PATH" IR_REAL_GREP=$IR_REAL_GREP IR_GREP_COUNT=$IR_GREP_COUNT \
    IR_GREP_FAILURE=0 inventory_extensions
  end=$(date +%s%N); elapsed=$((end-start))
  count=0
  while IFS= read -r file; do count=$((count+1)); done < "$IR_GREP_COUNT"
  printf 'WP candidate regression: 0/300 selected, %d grep process(es), %d ns (limit 10000000000 ns)\n' "$count" "$elapsed"
  assert_value "${#INV_KINDS[@]}" 0 headerless-files-not-selected
  assert_value "$count" 1 one-grep-for-300-files
  count=0
  while IFS= read -r file; do count=$((count+1)); done < "$IR_FIND_COUNT"
  assert_value "$count" 1 one-find-for-300-files
  [ "$elapsed" -lt 10000000000 ] || { echo 'FAIL -- headerless WP candidate path exceeds 10 seconds'; exit 1; }
  # NUL-delimited paths, case-insensitive filtering, 8 KiB selection and mu-plugin
  # fallback all exercise the same helper path, without starting the scanner.
  mkdir -p "$INV_ROOT/wp-content/mu-plugins" "$INV_ROOT/wp-content/themes/quiet"
  printf '/* pLuGiN nAmE: Mixed\nVersion: 1.2\n*/\n' > "$INV_ROOT/wp-content/plugins/space name.php"
  printf '/* Plugin Name: Newline\nVersion: 2.3\n*/\n' > "$INV_ROOT/wp-content/plugins/"$'line\nbreak.php'
  printf '%s\n/* Plugin Name: Too late */\n' "$payload" > "$INV_ROOT/wp-content/plugins/late.php"
  printf '// inert must-use file without metadata\n' > "$INV_ROOT/wp-content/mu-plugins/loader.php"
  printf '/* tHeMe NaMe: Quiet\nVersion: 3.4\n*/\n' > "$INV_ROOT/wp-content/themes/quiet/style.css"
  : > "$IR_GREP_COUNT"; : > "$IR_FIND_COUNT"
  PATH="$LAB/bin:$PATH" IR_REAL_GREP=$IR_REAL_GREP IR_GREP_COUNT=$IR_GREP_COUNT \
    IR_GREP_FAILURE=0 inventory_extensions
  assert_value "${#INV_KINDS[@]}" 4 candidate-exact-count
  # find order is filesystem-dependent; compare complete slug/version pairs,
  # not parallel strings whose association could accidentally be swapped.
  local actual_pairs expected_pairs
  expected_pairs=$'line|2.3\nloader|\nquiet|3.4\nspace name|1.2'
  actual_pairs=$(for ((i=0; i<${#INV_SLUGS[@]}; i++)); do
    printf '%s|%s\n' "${INV_SLUGS[$i]}" "${INV_VERSIONS[$i]}"
  done | LC_ALL=C sort)
  assert_value "$actual_pairs" "$expected_pairs" candidate-paths-versions-and-mu-fallback
  count=0
  while IFS= read -r file; do count=$((count+1)); done < "$IR_GREP_COUNT"
  assert_value "$count" 2 two-grep-processes-with-themes
  count=0
  while IFS= read -r file; do count=$((count+1)); done < "$IR_FIND_COUNT"
  assert_value "$count" 3 three-finds-for-three-wp-locations
  # xargs may split long operand lists at ARG_MAX. No-match-only batches must
  # not discard real matches in another batch (both grep 1/2 become xargs 123).
  local IR_REAL_XARGS
  IR_REAL_XARGS=$(command -v xargs)
  cat > "$LAB/bin/xargs" <<'WRAPPER'
#!/bin/bash
exec "$IR_REAL_XARGS" -s 4096 "$@"
WRAPPER
  chmod +x "$LAB/bin/xargs"
  INV_KINDS=(); INV_SLUGS=(); INV_NAMES=(); INV_VERSIONS=(); INV_CORES=()
  PATH="$LAB/bin:$PATH" IR_REAL_GREP=$IR_REAL_GREP IR_GREP_COUNT=$IR_GREP_COUNT \
    IR_REAL_XARGS=$IR_REAL_XARGS IR_GREP_FAILURE=0 inventory_extensions
  assert_value "${#INV_KINDS[@]}" 4 mixed-match-and-no-match-batches
  actual_pairs=$(for ((i=0; i<${#INV_SLUGS[@]}; i++)); do
    printf '%s|%s\n' "${INV_SLUGS[$i]}" "${INV_VERSIONS[$i]}"
  done | LC_ALL=C sort)
  assert_value "$actual_pairs" "$expected_pairs" batched-header-versions
  # grep exit 2 (one unreadable or vanished file) must not abort the site and
  # must not hide what grep did list: listed files still go through the header
  # parser, which remains the real filter.
  INV_KINDS=(); INV_SLUGS=(); INV_NAMES=(); INV_VERSIONS=(); INV_CORES=()
  PATH="$LAB/bin:$PATH" IR_REAL_GREP=$IR_REAL_GREP IR_GREP_COUNT=$IR_GREP_COUNT \
    IR_REAL_XARGS=$IR_REAL_XARGS IR_GREP_FAILURE=2 inventory_extensions
  case " ${INV_SLUGS[*]} " in *' loader '*) ok=yes ;; *) ok=no ;; esac
  assert_value "$ok" yes grep-error-keeps-unconditional-mu-plugin
  ok=yes
  for ((i=0; i<${#INV_KINDS[@]}; i++)); do
    [ "${INV_KINDS[$i]}" = mu-plugin ] || [ -n "${INV_NAMES[$i]}" ] || ok=no
  done
  assert_value "$ok" yes grep-error-listed-files-still-need-a-header
}
wp_scale_test
# Fixed-depth enumeration, hostile filesystem objects and buffered/huge routing.
# Only sourced helpers run; fixtures are inert, including the >1 MiB main file.
inventory_fs_test() (
  local INV_ROOT="$LAB/fs [*?]" INV_CMS=wordpress WORK=$LAB MAXHITS=400 INV_DRUPAL7=0
  local INV_CORE_TEXT='' INV_THIRD_LINES=0 INV_EXT_TRUNCATED=false
  local -a INV_KINDS=() INV_SLUGS=() INV_NAMES=() INV_VERSIONS=() INV_CORES=()
  local -a INV_FILES=() INV_SIZES=()
  local file directory actual read_loads=0 mapfile_loads=0 find_calls=0 arg
  find() { find_calls=$((find_calls+1)); command find "$@"; }
  reset_inventory() {
    INV_KINDS=(); INV_SLUGS=(); INV_NAMES=(); INV_VERSIONS=(); INV_CORES=()
    INV_CORE_TEXT=''; INV_THIRD_LINES=0; INV_EXT_TRUNCATED=false
  }
  inventory_pairs() {
    local i
    for ((i=0; i<${#INV_SLUGS[@]}; i++)); do
      printf '%s|%s|%s\n' "${INV_KINDS[$i]}" "${INV_SLUGS[$i]}" "${INV_VERSIONS[$i]}"
    done | LC_ALL=C sort
  }
  mkdir -p "$INV_ROOT/wp-content/plugins/visible/deeper" "$INV_ROOT/wp-content/plugins/.hidden" \
    "$INV_ROOT/wp-content/themes/visible" "$INV_ROOT/wp-content/themes/.hidden" \
    "$INV_ROOT/wp-content/mu-plugins" "$LAB/outside/subdir"
  for file in "$INV_ROOT/wp-content/plugins/visible/main.php" \
    "$INV_ROOT/wp-content/plugins/.hidden/hidden.php" "$INV_ROOT/wp-content/plugins/.hidden.php" \
    "$INV_ROOT/wp-content/plugins/visible/.hidden.php" "$INV_ROOT/wp-content/plugins/visible/deeper/deep.php" \
    "$LAB/outside/linked.php" "$LAB/outside/subdir/linked.php"; do
    printf '/* Plugin Name: Visible\nVersion: 1.2\n*/\n' > "$file"
  done
  printf '// no metadata\n' > "$INV_ROOT/wp-content/mu-plugins/loader.php"
  for directory in visible .hidden; do
    printf '/* Theme Name: Visible\nVersion: 2.3\n*/\n' > "$INV_ROOT/wp-content/themes/$directory/style.css"
  done
  mkfifo "$INV_ROOT/wp-content/plugins/fifo.php"
  MSYS=winsymlinks:sys ln -s /dev/zero "$INV_ROOT/wp-content/plugins/zero.php"
  MSYS=winsymlinks:sys ln -s "$LAB/outside" "$INV_ROOT/wp-content/plugins/linked"
  inventory_extensions
  actual=$(inventory_pairs)
  assert_value "$actual" $'mu-plugin|loader|\nplugin|visible|1.2\ntheme|visible|2.3' dot-depth-fifo-device-intermediate-symlink
  if inventory_load "$INV_ROOT/wp-content/plugins/fifo.php" 8192 0; then
    echo 'FAIL -- FIFO passed the final load check'; exit 1
  fi
  if inventory_load "$INV_ROOT/wp-content/plugins/zero.php" 8192 0; then
    echo 'FAIL -- device symlink passed the final load check'; exit 1
  fi
  assert_value "$find_calls" 3 wp-one-find-per-location
  # A symlink in START, its parents, or INV_ROOT must prevent any enumeration.
  find_calls=0
  MSYS=winsymlinks:sys ln -s "$LAB/outside" "$INV_ROOT/start-link"
  inventory_find 1 1 '*.php' "$INV_ROOT/start-link"
  assert_value "${#INV_FILES[@]}" 0 symlinked-start-directory
  inventory_find 1 1 '*.php' "$INV_ROOT/start-link/subdir"
  assert_value "${#INV_FILES[@]}" 0 symlinked-start-intermediate
  MSYS=winsymlinks:sys ln -s "$INV_ROOT" "$LAB/site-link"
  INV_ROOT="$LAB/site-link" inventory_find 1 2 '*.php' "$LAB/site-link/wp-content/plugins"
  assert_value "${#INV_FILES[@]}" 0 symlinked-site-start
  inventory_find 1 1 '*.php' relative-start
  assert_value "${#INV_FILES[@]}" 0 start-must-be-absolute
  assert_value "$find_calls" 0 unsafe-start-never-spawns-find
  # Instrument builtins only in this subshell. A size from find must select the
  # slow bounded read for a huge file, not discard it or buffer the whole file.
  mkdir -p "$LAB/huge/wp-content/plugins/large"
  printf -v long '%01048577d' 0
  printf '/* Plugin Name: Large\nVersion: 9.8\n*/\n%s\n' "$long" > "$LAB/huge/wp-content/plugins/large/main.php"
  read() {
    for arg; do :; done
    if [ "$arg" = INV_DATA ]; then read_loads=$((read_loads+1)); fi
    builtin read "$@"
  }
  mapfile() { mapfile_loads=$((mapfile_loads+1)); builtin mapfile "$@"; }
  reset_inventory
  INV_ROOT="$LAB/huge" inventory_extensions
  assert_value "$(inventory_pairs)" 'plugin|large|9.8' huge-main-file-not-dropped
  assert_value "$read_loads" 1 huge-file-uses-bounded-read
  assert_value "$mapfile_loads" 0 huge-file-does-not-use-mapfile
  inventory_load "$INV_ROOT/wp-content/plugins/visible/main.php" 8192 1048576
  assert_value "$read_loads" 1 small-file-does-not-use-read
  assert_value "$mapfile_loads" 1 threshold-inclusive-uses-mapfile
  : > "$LAB/empty"
  inventory_load "$LAB/empty" 8192 0
  assert_value "$INV_DATA" '' empty-buffered-file
  unset -f read mapfile
  INV_CMS=joomla
  for directory in administrator/components/com_visible modules/mod_visible administrator/modules/mod_admin \
    plugins/content/visible templates/visible administrator/templates/admin \
    administrator/manifests/packages administrator/manifests/libraries \
    administrator/components/other modules/other plugins/.hidden/visible templates/.hidden; do
    mkdir -p "$INV_ROOT/$directory"
    case "$directory" in
      *templates/*) file=templateDetails.xml ;;
      *modules/*) file=mod_visible.xml ;;
      *) file=visible.xml ;;
    esac
    printf '<extension><name>Visible</name><version>3.4</version><author>Example</author></extension>\n' > "$INV_ROOT/$directory/$file"
  done
  printf '<extension><name>Hidden</name></extension>\n' > "$INV_ROOT/administrator/components/com_visible/.hidden.xml"
  reset_inventory; find_calls=0; inventory_extensions
  assert_value "$find_calls" 8 joomla-one-find-per-location
  assert_value "$(inventory_pairs)" $'component|com_visible|3.4\nlibrary|visible|3.4\nmodule|mod_admin|3.4\nmodule|mod_visible|3.4\npackage|visible|3.4\nplugin|content/visible|3.4\ntemplate|admin|3.4\ntemplate|visible|3.4' joomla-fixed-locations-and-parent-patterns
  INV_CMS=drupal
  for directory in modules/one modules/contrib/two modules/contrib/three/sub modules/a/b/c/deep \
    modules/.hidden modules/contrib/.hidden modules/tests/fake modules/node_modules/fake \
    core/modules/hidden themes/pretty profiles/demo sites/all/modules/siteonly sites/all/themes/old; do
    mkdir -p "$INV_ROOT/$directory"
    printf 'name: Visible\nversion: 4.5\n' > "$INV_ROOT/$directory/entry.info.yml"
  done
  printf 'name: Hidden\n' > "$INV_ROOT/modules/one/.hidden.info.yml"
  reset_inventory; find_calls=0; inventory_extensions
  assert_value "$find_calls" 4 drupal-one-find-per-location
  assert_value "$(inventory_pairs)" $'module|entry|4.5\nmodule|entry|4.5\nmodule|entry|4.5\nmodule|entry|4.5\nprofile|entry|4.5\ntheme|entry|4.5\ntheme|entry|4.5' drupal-depths-exclusions-and-site-locations
  # Multisite locations share one find invocation, even when they are empty.
  for ((i=1; i<=12; i++)); do
    mkdir -p "$INV_ROOT/sites/site$i/modules" "$INV_ROOT/sites/site$i/themes"
  done
  reset_inventory; find_calls=0; inventory_extensions
  assert_value "$find_calls" 4 drupal-multisite-find-count-is-constant
  assert_value "${#INV_KINDS[@]}" 7 multisite-does-not-change-records
  printf 'name = Legacy\nversion = 7.x-1.2\n' > "$INV_ROOT/sites/all/modules/siteonly/legacy.info"
  printf 'name = Excluded\n' > "$INV_ROOT/modules/one/top.info"
  INV_DRUPAL7=1; reset_inventory; inventory_extensions
  assert_value "$(inventory_pairs)" 'module|legacy|7.x-1.2' drupal7-only-site-local-info
  printf 'PASS -- dot entries, safe START, symlink/FIFO/device rejection, huge fallback and CMS depths\n'
)
inventory_fs_test
# Python 2.7 defaults to ASCII source; do not require CentOS CI to catch this.
# Only inspect source text, never execute the end-to-end test on a workstation.
if LC_ALL=C grep -D skip -q '[^[:print:][:space:]]' "$HERE/tools/test-inventory.sh"; then
  echo 'FAIL -- Python-2-compatible inventory test source must remain ASCII'; exit 1
fi
# Serialization is extracted too, without starting the scanner.
sed -n '/^# --- json helpers begin ---$/,/^# --- json helpers end ---$/p' \
  "$HERE/webshell-triage.sh" > "$LAB/json-helpers"
# shellcheck disable=SC1091
. "$LAB/json-helpers"
INV_CMS=wordpress; INV_ROOT=/unit; INV_EXT_TRUNCATED=false
INV_KINDS=(plugin mu-plugin); INV_SLUGS=(example loader); INV_NAMES=('Name "quote"' '')
INV_VERSIONS=(1.2 ''); INV_CORES=(false false)
record=$(json_inventory_record 6.4.3)
assert_value "$record" '{"type":"inventory","cms":"wordpress","version":"6.4.3","root":"/unit","extensions":[{"kind":"plugin","slug":"example","name":"Name \"quote\"","version":"1.2"},{"kind":"mu-plugin","slug":"loader"}],"extensions_truncated":false}' inventory-field-order
INV_CMS=joomla; INV_KINDS=(component); INV_SLUGS=(com_content); INV_NAMES=('')
INV_VERSIONS=(''); INV_CORES=(true); INV_EXT_TRUNCATED=true
record=$(json_inventory_record '')
assert_value "$record" '{"type":"inventory","cms":"joomla","root":"/unit","extensions":[{"kind":"component","slug":"com_content","core":true}],"extensions_truncated":true}' joomla-unknown-fields
# Cap acceptance in memory, without opening files or spawning extension processes.
INV_KINDS=(); INV_SLUGS=(); INV_NAMES=(); INV_VERSIONS=(); INV_CORES=()
INV_CMS=wordpress; INV_CORE=false; INV_CORE_TEXT=''; INV_THIRD_LINES=0
INV_EXT_TRUNCATED=false; INV_NAME=''; INV_VERSION=''; MAXHITS=2
inventory_add plugin one; inventory_add plugin two; inventory_add plugin three
assert_value "${#INV_KINDS[@]}" 2 extension-cap
assert_value "$INV_EXT_TRUNCATED" true extension-truncation
# A no-JSON inventory never accidentally calls the serializer.
JSON=''; ROOTS=(); OUT="$LAB/report"
inventory_run > "$LAB/no-roots"
assert_value "$INVENTORY_SITES" 0 no-root-count
assert_value "$(< "$LAB/no-roots")" 'no webroots -- nothing to inventory' no-root-message
# Timing is opt-in and must never leak into report/stdout bytes.
OUT="$LAB/untimed.report"
IR_TIME_SECTION19=0 inventory_timed_run > "$LAB/untimed.out" 2> "$LAB/untimed.err"
OUT="$LAB/timed.report"
IR_TIME_SECTION19=1 inventory_timed_run > "$LAB/timed.out" 2> "$LAB/timed.err"
cmp "$LAB/untimed.report" "$LAB/timed.report"
cmp "$LAB/untimed.out" "$LAB/timed.out"
[ ! -s "$LAB/untimed.err" ]
grep -Eq '^section19 wall ns: [0-9]+$' "$LAB/timed.err"
JSON=enabled; JSON_ID=''; WORK=$LAB; JSON_BUF="$LAB/buf"; JSON_SECTIONS="$LAB/sections"
JSON_RAN=''; JSON_SKIPPED=''; JSON_TOTAL=0; TMPDIRS=()
: > "$JSON_BUF"; : > "$JSON_SECTIONS"
sec '19. CMS AND EXTENSION INVENTORY' > /dev/null
json_close_section
assert_value "$JSON_STATUS" skipped inventory-no-roots-status
grep -qF '"findings":0,"truncated":false,"inventory":0}' "$JSON_BUF"
# Only extract the fail-closed range filter; never execute the parity scans.
sed -n '/^# --- parity inventory filter begin ---$/,/^# --- parity inventory filter end ---$/p' \
  "$HERE/tools/test-text-parity.sh" > "$LAB/parity-filter"
# shellcheck disable=SC1091
. "$LAB/parity-filter"
printf 'before\n\n===\n## 19. CMS AND EXTENSION INVENTORY\n===\nsite\n\n===\n## 18. SUMMARY\n===\nCMS sites inventoried:      1 (wordpress 1, joomla 0, drupal 0)\nafter\n' > "$LAB/new"
strip_inventory "$LAB/new" > "$LAB/stripped"
printf 'before\n\n===\n## 18. SUMMARY\n===\nafter\n' > "$LAB/expected"
cmp "$LAB/expected" "$LAB/stripped"
for bad in missing-summary duplicate-summary duplicate-inventory missing-cms duplicate-cms missing-blank intervening; do
  case "$bad" in
    missing-summary) sed '/^## 18/d' "$LAB/new" > "$LAB/bad" ;;
    duplicate-summary) { printf '## 18. SUMMARY\n'; cat "$LAB/new"; } > "$LAB/bad" ;;
    duplicate-inventory) { printf '## 19. CMS AND EXTENSION INVENTORY\n'; cat "$LAB/new"; } > "$LAB/bad" ;;
    missing-cms) sed '/^CMS sites inventoried:/d' "$LAB/new" > "$LAB/bad" ;;
    duplicate-cms) { cat "$LAB/new"; printf 'CMS sites inventoried:      1 (wordpress 1, joomla 0, drupal 0)\n'; } > "$LAB/bad" ;;
    missing-blank) sed '/^$/d' "$LAB/new" > "$LAB/bad" ;;
    intervening) sed '/^site$/a ## 20. MUST NOT DISAPPEAR' "$LAB/new" > "$LAB/bad" ;;
  esac
  if strip_inventory "$LAB/bad" > /dev/null 2>&1; then printf 'FAIL -- parity accepted %s\n' "$bad"; exit 1; fi
done
printf 'PASS -- inventory parsers, sanitizer, JSON omission/order/counts/caps and fail-closed parity filter\n'
