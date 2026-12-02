id: WSIR-SIG-009
title: Superglobal referenced by string name
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
notes: The clean control here is not specific to this pattern; a dedicated one is wanted.
pattern: \$\{[[:space:]]*['"]_(GET|POST|REQUEST|COOKIE)
--- detect: superglobal-by-name.php
<?php
$in = ${'_REQUEST'}['id'];
--- clean: slug-preg-replace.php
<?php
$slug = preg_replace( '/[^a-z0-9-]/', '', strtolower( $title ) );
--- end
