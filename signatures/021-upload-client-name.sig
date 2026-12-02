id: WSIR-SIG-021
title: Upload preserving the client filename
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
notes: The clean control here is not specific to this pattern; a dedicated one is wanted.
pattern: move_uploaded_file[[:space:]]*\([^;]*\$_FILES[^;]*\[[[:space:]]*['"]name['"][[:space:]]*\][[:space:]]*\)
--- detect: upload-keeps-client-name.php
<?php
move_uploaded_file($_FILES['f']['tmp_name'], 'up/' . $_FILES['f']['name']);
--- clean: chr-line-ending.php
<?php
$eol = chr(13) . chr(10);
--- end
