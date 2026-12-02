# Copy to NNN-your-pattern.sig; use the next unused number, never a retired one.
# Header comments start with #. Inside blocks, every line is fixture text.
# id: required WSIR-SIG-NNN matching the filename prefix.
# title: required short description; section: required, currently 6 only.
# author: required attribution; added: required YYYY-MM-DD introduction date.
# refs: optional links, empty or omitted; notes: optional explanation/limitations.
# status: omit for active signatures; set to retired to retain without shipping.
# pattern: required single POSIX ERE; everything after the space is verbatim.
# Every signature, including a retired record, retains detect and clean blocks.
# Replace these inert sentinel controls with safe minimal reproductions. Never
# supply working shells or real samples. See docs/en/SIGNATURES.md and SECURITY.md.
id: WSIR-SIG-022
title: Replace with the property this pattern detects
section: 6
author: github:your-handle
added: 2026-12-02
refs:
notes: This template uses inert text; replace it before submitting.
pattern: WSIR_SYNTHETIC_022
--- detect: synthetic-detect.php
<?php // WSIR_SYNTHETIC_022: inert sentinel, not a payload
--- clean: synthetic-clean.php
<?php // Replace with a real, attributed clean-code near miss.
--- end
