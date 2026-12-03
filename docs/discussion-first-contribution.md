# First-contribution Discussion draft

> **Maintainer note — not part of the post:** GitHub Discussions are NOT enabled
> on this repository yet. If wanted, enable Discussions in repository Settings
> first, then create a Discussion with the title below, copy only the post body,
> and pin it. This file does not create, enable or publish anything. Publish the
> selected seed issues first so the filtered lists have useful starting points.

**Suggested title:** Your first contribution in 15 minutes

## Post body

Welcome! This is a read-only incident-response toolkit for people who administer
hosting servers. You do not need a malware sample, a production incident or deep
bash knowledge to help. A verified path correction or one carefully chosen clean
control is a useful first contribution. Vietnamese reports and PRs are welcome;
you do not have to translate them.

Pick one route:

**A. Verify one path on a stack you run.** Choose an open
[field-correction issue](https://github.com/davidthuong/webserver-ir-toolkit/issues?q=is%3Aopen+label%3Afield-correction)
for your stack. The issue names the exact scanner sections and paths to compare.
On a host you administer, collect only metadata, for example:

```bash
grep '^PRETTY_NAME=' /etc/os-release
ls -ld /etc/nginx /usr/local/lsws /usr/local/hestia /var/log/nginx /var/log/apache2
# Substitute your actual config, document-root and access-log paths locally:
stat -c '%F %a %s %n' /path/to/config /path/to/document-root /path/to/access.log
```

Include missing-path/permission errors, distro release and panel/web-server
versions. On a suspect host use trusted tools under your incident procedure;
its own output is not proof of cleanliness. Do not install packages, restart
services, run the scanner or plant fixtures just for this metadata contribution.

Before posting, replace real hostnames, addresses, user/domain identities and
identifying paths with placeholders. Never send config contents, site files,
log records, crontab commands, keys or credentials. Use the
[field-correction form](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=field-correction.yml)
to say what the scanner assumed, what you observed, and how you checked it;
reference the starter issue. A correction does not require a code PR. CI on a
synthetic tree cannot verify panel paths, so your accurately scoped evidence matters.

**B. Add one clean control.** Browse
[good first issues](https://github.com/davidthuong/webserver-ir-toolkit/issues?q=is%3Aopen+label%3A%22good+first+issue%22)
and read [A good clean control](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/en/SIGNATURES.md#a-good-clean-control).
Choose a small legitimate near miss for an existing `signatures/NNN-*.sig`.
Copy just the `--- clean:` block structure from `signatures/_template.sig` into
that signature before `--- end`, with a unique basename. Keep existing controls;
name software, exact version and relative source path in a comment when known.
Do not overwrite a numbered signature with the whole template, change its pattern,
or commit generated PHP fixture files. From the trusted checkout root run:

```bash
bash tools/build-signatures.sh --check
bash tools/test-signatures.sh --patterns-only -v
```

These do not run the scanner. Open a PR with your near-miss rationale and the
**detected/total** and **clean flagged/total** results. Every clean control must
match none of the shipped patterns. CI runs the remaining full Linux tests;
never run full malware-shaped fixture tests on a workstation with endpoint AV.

Same-repo non-draft PRs receive AI review comments automatically. Fork PRs are
opt-in: a maintainer adds `ai-review`. Bots never push or approve; missing optional
API secrets skip the corresponding model, and human review/CI are still required.
See [CONTRIBUTING.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/CONTRIBUTING.md)
for the complete workflow and [SECURITY.md](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/SECURITY.md)
for private reporting of security flaws in the toolkit itself.

Please never attach malware, working shells or incident reports. Signature-gap
reports use only minimal inert, non-working reproductions under the signature
safety rules. Not sure which issue fits? Comment here with your stack/version or
the clean-code construct you want to cover, without identifying host data, and ask.

**Tiếng Việt:** Bạn có thể bắt đầu bằng việc xác minh một đường dẫn trên stack mình
quản trị, hoặc thêm một mẫu code sạch đối chứng cho signature có sẵn. Chỉ gửi
metadata đã ẩn danh, không gửi dữ liệu site/log/config, thông tin xác thực hay mã
độc. Hai lệnh kiểm tra ở trên không chạy scanner; CI chạy các bài test đầy đủ.
Hướng dẫn đủ hai lựa chọn bằng tiếng Việt nằm ở
[README tiếng Việt](https://github.com/davidthuong/webserver-ir-toolkit/blob/main/docs/vi/README.md#đóng-góp-đầu-tiên-trong-15-phút).
