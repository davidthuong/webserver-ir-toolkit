id: WSIR-SIG-014
title: Upload destination from request input
section: 6
author: github:davidthuong
added: 2026-08-06
refs:
pattern: move_uploaded_file[[:space:]]*\([[:space:]]*\$_FILES[^;]*\$_(GET|POST|REQUEST)
--- detect: upload-to-attacker-path.php
<?php
move_uploaded_file($_FILES['f']['tmp_name'], $_POST['dest']);
--- clean: upload-handler.php
<?php
move_uploaded_file( $_FILES['file']['tmp_name'], $upload_dir . '/' . $safe_name );
--- end
