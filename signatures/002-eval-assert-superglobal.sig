id: WSIR-SIG-002
title: Evaluation of request input
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
notes: The clean control here is not specific to this pattern; a dedicated one is wanted.
pattern: (eval|assert|create_function)[[:space:]]*\([^)]{0,120}\$_(GET|POST|REQUEST|COOKIE|SERVER|FILES)
--- detect: assert-on-superglobal.php
<?php
assert($_REQUEST['cmd']);
--- clean: wp-sanitize-post.php
<?php
$name = sanitize_text_field( wp_unslash( $_POST['name'] ) );
--- end
