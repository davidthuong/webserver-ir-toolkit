id: WSIR-SIG-008
title: Layered decoders with an embedded blob
section: 6
author: github:davidthuong
added: 2026-11-15
refs:
pattern: (gzinflate|gzuncompress|str_rot13)[[:space:]]*\([[:space:]]*base64_decode[[:space:]]*\([[:space:]]*['"][A-Za-z0-9+/=]{40,}
--- detect: layered-decoders.php
<?php
// A packed payload carries its blob inline; decoding a variable is also what
// Drupal core does legitimately, which is why the pattern now wants a literal.
$stage = gzinflate(base64_decode('S0xMSk5JTUvPyMzKzsnNyy8oLCouKS0rr6isqq6prauvb2hsam5pbWvv6OzqBgA='));
--- clean: decode-compressed-arg.php
<?php
// Drupal UrlHelper: decompressing a decoded argument, no embedded blob.
$return = @gzuncompress(base64_decode(str_replace(['-', '_'], ['+', '/'], $compressed)));
--- end
