id: WSIR-SIG-003
title: Callback from request input
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
pattern: (call_user_func|call_user_func_array|array_map|usort|register_tick_function)[[:space:]]*\([[:space:]]*\$_(GET|POST|REQUEST|COOKIE)
--- detect: callback-from-superglobal.php
<?php
call_user_func($_POST['f'], 'arg');
--- clean: callback-dispatch.php
<?php
$value = call_user_func( $callback, $args );
--- end
