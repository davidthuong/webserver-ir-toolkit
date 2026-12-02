id: WSIR-SIG-019
title: Error suppression and unbounded runtime
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
pattern: @?(ini_set|error_reporting)[[:space:]]*\([[:space:]]*['"]?(display_errors|0)['"]?[[:space:]]*,?[[:space:]]*(0|false|off)?[[:space:]]*\)[[:space:]]*;[[:space:]]*@?set_time_limit
--- detect: silence-and-run-forever.php
<?php
@ini_set('display_errors', 0); @set_time_limit(0);
--- clean: import-script-prelude.php
<?php
// The same two calls a bulk importer makes -- on separate lines, which is what
// separates a long-running admin job from a shell settling in.
ini_set( 'display_errors', 0 );
set_time_limit( 300 );
--- end
