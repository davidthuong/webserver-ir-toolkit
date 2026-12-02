id: WSIR-SIG-015
title: Evaluation of the raw request body
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
pattern: php://input.*eval|eval.*php://input
--- detect: eval-of-request-body.php
<?php
eval(file_get_contents('php://input'));
--- clean: rest-json-body.php
<?php
$payload = json_decode( file_get_contents( 'php://input' ), true );
--- end
