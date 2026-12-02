id: WSIR-SIG-010
title: Indirect call through GLOBALS
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
pattern: \$GLOBALS[[:space:]]*\[[[:space:]]*['"][^'"]{1,20}['"][[:space:]]*\][[:space:]]*\(
--- detect: globals-indirect-call.php
<?php
$GLOBALS['h']('whoami');
--- clean: wp-globals-query.php
<?php
$posts = $GLOBALS['wp_query']->posts;
--- end
