id: WSIR-SIG-007
title: Long base64 literal decoded by PHP
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
pattern: base64_decode[[:space:]]*\([[:space:]]*['"][A-Za-z0-9+/=]{120,}
--- detect: long-base64-literal.php
<?php
$stage = base64_decode('QUJDREVGR0hJSktMTU5PUFFSU1RVVldYWVphYmNkZWZnaGlqa2xtbm9wcXJzdHV2d3h5ejAxMjM0NTY3ODlBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWmFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6MDEyMzQ1Njc4OQ==');
--- clean: inline-icon-data-uri.php
<?php
// A legitimately embedded asset: a long base64 run that is never decoded by
// PHP. Section 17 measures runs like this by length; section 6 must not.
$icon = 'data:image/png;base64,QUJDREVGR0hJSktMTU5PUFFSU1RVVldYWVphYmNkZWZnaGlqa2xtbm9wcXJzdHV2d3h5ejAxMjM0NTY3ODlBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWmFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6MDEyMzQ1Njc4OQ==';
--- end
