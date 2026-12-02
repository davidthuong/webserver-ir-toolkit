id: WSIR-SIG-006
title: preg_replace() with the /e modifier
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: preg_replace[[:space:]]*\([[:space:]]*['"](/[^'"]*/|#[^'"]*#)[imsxuADSUXJ]*e[imsxuADSUXJ]*['"]
--- detect: preg-replace-e-modifier.php
<?php
preg_replace('/(.*)/e', $_POST['payload'], '');
--- clean: preg-replace-quoted-path.php
<?php
// UpdraftPlus: '/files"' is a path in a pattern, not a closing delimiter and /e.
$line = preg_replace('/files"/', '"', $line);
--- end
