id: WSIR-SIG-018
title: Call on the result of str_replace()
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: str_replace[[:space:]]*\([^()]*\)[[:space:]]*\([[:space:]]*['"]?\$
--- detect: str-replace-then-call.php
<?php
str_replace('x', '', 'evxal')($_POST['c']);
--- clean: template-str-replace.php
<?php
echo str_replace( '%name%', $name, $template );
--- clean: cast-in-call-args.php
<?php
// Jetpack: a cast inside the arguments is not a call on the result.
$name = str_replace( 'field-', '', (string) ( $block['name'] ?? '' ) );
--- end
