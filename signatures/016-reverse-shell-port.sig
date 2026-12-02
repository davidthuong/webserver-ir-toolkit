id: WSIR-SIG-016
title: Socket to a common reverse-shell port
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
pattern: (fsockopen|pfsockopen)[[:space:]]*\(.*(4444|1337|31337|9001)
--- detect: reverse-shell-port.php
<?php
$sock = fsockopen('192.0.2.10', 4444);
--- clean: smtp-socket.php
<?php
$fp = fsockopen( 'mail.example.com', 587, $errno, $errstr, 10 );
--- end
