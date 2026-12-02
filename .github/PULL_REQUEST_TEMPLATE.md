## Summary

What changed?

## Why

Why is this change needed, and what evidence supports it?

## Checklist

Mark conditional items complete only when satisfied, or explain why they are not applicable.

- [ ] Read-only guarantee kept: no `rm`, `mv`, `chmod`, `chown`, `sed -i`, or writes
      except the report in `webshell-triage.sh`; `bash tools/verify-readonly.sh` is green in CI.
- [ ] Portable to bash 4.2 and RHEL/CentOS 7 GNU coreutils: no bash 5 syntax, no `grep -P`.
- [ ] One pass per webroot; no per-file process pipelines over a webroot.
- [ ] If `$SIG` changed: `bash tools/test-signatures.sh` passed in Linux CI; counts are below.
- [ ] If a new pattern was added: it has a synthetic detect fixture and a clean control;
      neither is real malware or a working shell.
- [ ] If panel paths, roots, logs, crontabs, FTP or domains changed: `tools/lab-check.sh`
      passed on a lab host; the panel and exact version are recorded below.
- [ ] Matching `docs/en/` and `docs/vi/` pages updated, or the missing side and issue link
      are recorded below.
- [ ] ROADMAP: no row moved to verified without evidence in this PR; synthetic CI is
      not evidence of panel verification.
- [ ] No hostnames, IPs, account names or credentials from a real host in the diff,
      fixtures, excerpts or attachments; no real malware.

## Verification evidence

- CI run/link:
- Signature test (if `$SIG` changed): detected X/Y; clean flagged X/Y; patterns exercised X/Y.
- New pattern fixture and clean control (if applicable):
- Panel lab-check (if applicable): panel + version; command; passed checks X/Y.
- Documentation parity (or missing language + issue link):
- ROADMAP verification evidence (if applicable):

PR bằng tiếng Việt hoàn toàn được, không cần dịch. Không đính kèm mã độc thật
hoặc dữ liệu định danh từ host thật.
