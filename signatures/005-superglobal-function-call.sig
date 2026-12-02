id: WSIR-SIG-005
title: Direct call of a superglobal element
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
notes: The clean control here is not specific to this pattern; a dedicated one is wanted.
pattern: \$_(GET|POST|REQUEST|COOKIE)[[:space:]]*\[[^]]*\][[:space:]]*\(
--- detect: variable-function-call.php
<?php
$_POST['fn']($_POST['arg']);
--- clean: wp-array-map-post.php
<?php
$clean = array_map( 'sanitize_text_field', wp_unslash( $_POST ) );
--- end
