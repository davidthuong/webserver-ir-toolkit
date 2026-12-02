id: WSIR-SIG-012
title: Known shell family markers
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: FilesMan|WSOsetcookie|wso_|b374k|r57shell|c99shell|c100shell|IndoXploit|alfashell|ALFA_DATA|AnonymousFox|priv8|Marijuana|MiniShell|Zone-H([^a-zA-Z]|$)|zone-h\.org|Sh3ll|by\.?Orb|xIndoShell|GhostShell
--- detect: known-shell-marker.php
<?php
$default_action = 'FilesMan';
--- clean: timezone-helper.php
<?php
// "ZoneH" in a class name and "zone-h" in a CSS class are not the defacement archive.
$h = new TimeZoneHelper();
echo '<h2 class="shipping-zone-heading">';
--- end
