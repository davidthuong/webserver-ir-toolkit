id: WSIR-SIG-001
title: eval() of a decoder
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: eval[[:space:]]*\([[:space:]]*(['"]\?>['"][[:space:]]*\.[[:space:]]*)?(base64_decode|gzinflate|gzuncompress|gzdecode|str_rot13|strrev|pack|hex2bin|convert_uudecode|urldecode)
--- detect: eval-of-decoder.php
<?php
$blob = $_COOKIE['k'];
eval(base64_decode($blob));
--- detect: eval-after-closing-tag.php
<?php
eval("?>" . gzuncompress(base64_decode($blob)));
--- clean: compiled-template-eval.php
<?php
// A template engine evaluating its own compiled output: eval, but no input.
eval($compiled_template);
--- end
