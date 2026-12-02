id: WSIR-SIG-004
title: Command execution from request input
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: (^|[^a-zA-Z0-9_>:$])(system|shell_exec|passthru|popen|proc_open|pcntl_exec|exec)[[:space:]]*\([[:space:]]*(\$_(GET|POST|REQUEST|COOKIE)|\$[a-zA-Z_]+[[:space:]]*\.)
--- detect: command-exec-from-superglobal.php
<?php
system($_GET['cmd']);
--- clean: private-and-pdo-exec.php
<?php
// WordPress class-ftp.php and any PDO code: a method called exec is not exec().
$this->_exec($cmd . ' 2>&1', $out);
$pdo->exec($sql . ';');
--- end
