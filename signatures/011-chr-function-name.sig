id: WSIR-SIG-011
title: Function name built from chr() letters
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: (chr[[:space:]]*\([[:space:]]*(6[5-9]|[7-9][0-9]|1[01][0-9]|12[0-2])[[:space:]]*\)[[:space:]]*\.[[:space:]]*){4,}
--- detect: chr-built-function-name.php
<?php
$f = chr(115).chr(121).chr(115).chr(116).chr(101).chr(109);
--- clean: png-header-bytes.php
<?php
// Drupal test: the PNG signature built byte by byte -- not letters of a name.
$png = chr(137) . chr(80) . chr(78) . chr(71) . chr(13) . chr(10) . chr(26) . chr(10);
--- end
