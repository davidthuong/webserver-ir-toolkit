id: WSIR-SIG-017
title: Mail relay with request-controlled fields
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: (^|[^a-zA-Z0-9_>:$])mail[[:space:]]*\(.*\$_(GET|POST|REQUEST).*\$_(GET|POST|REQUEST)
--- detect: mail-relay.php
<?php
mail($_POST['to'], $_POST['subj'], $_POST['body']);
--- clean: wp-mail-send.php
<?php
wp_mail( $to, $subject, $message );
--- clean: is-email-check.php
<?php
// WordPress network.php: is_email() is not mail().
$admin_email = is_email( $_POST['email'] ) ? wp_unslash( $_POST['email'] ) : '';
--- end
