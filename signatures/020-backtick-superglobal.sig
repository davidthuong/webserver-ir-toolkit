id: WSIR-SIG-020
title: Backtick execution of request input
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: (=|echo|print|return|\()[[:space:]]*`[^`]*\$_(GET|POST|REQUEST|COOKIE)
--- detect: backtick-from-superglobal.php
<?php
echo `{$_GET['c']}`;
--- clean: markdown-comment-superglobal.php
<?php
// Read the page argument: `$_GET['page']` is reliable this early. See `$_POST`.
$page = isset( $_GET['page'] ) ? sanitize_key( $_GET['page'] ) : '';
--- end
