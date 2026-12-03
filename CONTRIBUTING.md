# Contributing

Field corrections are the most valuable contribution here. This toolkit was built during a
real incident on a specific stack; every path and command that came from documentation rather
than a live server is a guess until someone verifies it.

Đóng góp bằng tiếng Việt hoàn toàn được — mở issue hoặc PR bằng tiếng Việt, không cần dịch.

---

## Especially wanted

**Paths and commands for stacks marked untested.** The README lists what has actually been run
in the field. cPanel, CyberPanel, HestiaCP, Virtualmin, nginx and LiteSpeed Enterprise
specifics are implemented from vendor documentation. If you run one of those, a one-line
correction to a log path or config location is worth more than a new feature.

**Webshell samples that evade the current signatures.** Do not attach the malware. Open an
issue with:
- the pattern class (obfuscation technique, not the payload)
- a **minimal synthetic reproduction** — the smallest code that has the property and is not
  itself a working shell
- what the file was named and where it landed

**Clean code that the scanner flags.** False positives are worse than gaps, because a noisy
scanner gets ignored. A snippet of legitimate code that trips a pattern is a bug report.

---

## Rules for the scanner

**`webshell-triage.sh` is read-only and stays that way.** No `rm`, `mv`, `chmod`, `chown`,
`sed -i`, or writes anywhere except the single report file. This is not a style preference:
responders run it on production servers mid-incident, and the guarantee that it cannot make
things worse is why they are willing to.

Cleanup, quarantine and remediation belong in documentation, where a human decides.

**Verify that guarantee rather than trusting it, and re-verify after any change you make.**
`bash tools/verify-readonly.sh` builds a throwaway webroot, snapshots every hash, permission
bit and directory entry, runs the scanner against that tree alone, and diffs.

| Exit | Meaning |
|---|---|
| 0 | pass — the tree came back byte-identical |
| 1 | fail — a file that existed before the scan is gone; the guarantee is broken |
| 2 | inconclusive — the environment interfered, so the run proved nothing either way |

Both this check and the signature test below run in CI on every pull request, across six
Linux environments — see [.github/workflows/tests.yml](.github/workflows/tests.yml). If you have
no Linux host, push to a fork and read the result there. Exit 2 fails the job on purpose.

To run it yourself, use a server, not a workstation. Endpoint antivirus quarantines the deliberately
malware-shaped files the test creates, and a file your AV removed looks exactly like one the
scanner removed — which is why the script tracks paths that were already unreadable before the
scan started and excludes them from the verdict instead of reporting a false failure.

**Signature changes must be tested both ways.** Add or edit a file in `signatures/`,
not the generated `$SIG` heredoc. For a new signature, copy the template and use the
next unused number (never reuse retired numbers):

```bash
cp signatures/_template.sig signatures/022-your-pattern.sig
# Edit the metadata, one POSIX ERE pattern, detect blocks and clean controls.
bash tools/build-signatures.sh
bash tools/build-signatures.sh --check
bash tools/test-signatures.sh            # on a Linux host: both layers
# Anywhere else, use this INSTEAD of the full test; CI runs layer 2:
bash tools/test-signatures.sh --patterns-only
```

Format, retirement, and safe fixture guidance: [SIGNATURES.md](docs/en/SIGNATURES.md).

It extracts the patterns from `webshell-triage.sh` itself rather than keeping a copy, so it
cannot drift away from the code it tests. It checks three things a pattern set gets wrong:

| Check | Why it is there |
|---|---|
| every pattern compiles | a malformed bracket expression makes `grep` exit 2, and the scanner suppresses stderr — a broken pattern reads as a clean result |
| shell forms are detected | the direction everyone tests |
| clean code is not flagged | the direction that decides whether the section gets read at all |

It then plants the same fixtures in a throwaway webroot, runs the real scanner over it, and
checks that the **report file** names them — because the patterns matching and the report
saying so are two different claims, and the second one was false for weeks without anyone
noticing.

| Exit | Meaning |
|---|---|
| 0 | pass |
| 1 | fail — a miss (including its own pattern), a false positive, an unbuilt pattern, or a pattern that does not compile |
| 2 | inconclusive — signature data could not be parsed, patterns could not be extracted, or the scanner could not be run here |

**A new pattern needs detect and clean fixtures in its `.sig` file.** The test requires
every detect block to match its own pattern, every active pattern to be present verbatim
in the generated scanner, and every clean block to match no shipped pattern. It also warns
about any shipped pattern no fixture exercises. Use the template workflow above for a
minimal synthetic reproduction — something with the property the pattern looks for, that
is not itself a working shell — and a clean near miss. Never commit real malware.

State the results in the PR: how many shell forms detected, how many clean samples flagged.
A pattern that adds one detection and two false positives is a regression.

**Changes that touch panel paths need a real panel.** CI runs on a synthetic tree, so it
cannot see a document root the scanner never finds, a log it never opens or a domain it never
fetches — and every such defect leaves a section empty, which reads as clean. If you change
how the scanner finds roots, logs, crontabs, FTP or domains, run this on a lab host with that
panel installed and at least one site:

```bash
bash tools/lab-check.sh --lab --root <site document root> --domain <site> --log <its access log>
```

It plants inert fixtures in that site (each PHP file starts with `exit;`; the cron line is
scheduled for 31 February), runs the scanner over the whole host, checks the report names each
one in the section that should catch it, and removes what it planted. **It writes to a
webroot: lab hosts only, never a host under investigation.** State in the PR which panel and
version it passed on.

**Portability.** Target `bash` 4.2 and GNU coreutils as shipped on RHEL 7 — that is the oldest
system people are still running this on. No `bash` 5 syntax, no `grep -P`, no GNU-only flags
that BusyBox lacks if you can avoid them.

---

## Documentation

Both languages are maintained: `docs/en/` and `docs/vi/`. A change to one should come with the
matching change to the other. If you only speak one of them, say so in the PR and open an
issue for the other side — a correct document in one language beats a stale document in two.

Write commands out in full rather than describing them. Someone reads these at 2am on a server
that is actively being attacked.

**Say when something is unverified.** "Untested on Plesk 18" is useful. Silent confidence
about a path you have never seen is not.

---

## AI-assisted review comments

Same-repository non-draft PRs receive AI review automatically on open, new commits,
reopen and ready-for-review. Fork PRs stay silent until a maintainer adds the
`ai-review` label; after new commits, remove and re-add the label to request a new
review. Both paths use only diff text and the trusted default branch, never a PR
head checkout. The bots never push, approve or request changes. Human review and
CI remain required; diff-only review cannot inspect unchanged context.

A maintainer setting up their own fork adds `OPENAI_API_KEY` and/or
`ANTHROPIC_API_KEY` as Actions secrets, then runs `bash scripts/labels.sh` when
ready to create labels. Each missing secret produces a notice and a successful
skip, with no comment for that model. Do not paste keys into issues or workflows.
To send Codex through a self-hosted Responses API endpoint instead of OpenAI's,
add the full URL (ending in `/v1/responses`, reachable from GitHub runners) as the
secret `OPENAI_RESPONSES_ENDPOINT`. Keep it a secret: public logs print action
inputs. `OPENAI_API_KEY` then holds that endpoint's Bearer key, and the optional
repository variable `CODEX_MODEL` names a model it serves.
The model jobs have read-only GitHub permissions; a separate job with no API
secrets filters credential-shaped output, renders plain text and posts comments.
Withheld/invalid/oversized output is a notice, never a clean review verdict. Keep
Actions debug/full model output off when handling untrusted diffs.

**Tiếng Việt:** PR không nháp từ cùng repo được nhận xét AI tự động khi mở, thêm
commit, mở lại hoặc chuyển sang ready-for-review. PR từ fork chỉ được xét khi
người bảo trì gắn `ai-review`; sau commit mới, bỏ rồi gắn lại nhãn để yêu cầu lượt
mới. Cả hai đường chỉ dùng diff dạng văn bản và nhánh mặc định đáng tin, không
checkout PR head. Bot không push, không approve, không request changes; vẫn cần
người duyệt và CI. Review chỉ có diff nên không xem được ngữ cảnh không đổi.

Người bảo trì fork riêng thêm secret Actions `OPENAI_API_KEY` và/hoặc
`ANTHROPIC_API_KEY`, rồi chạy `bash scripts/labels.sh` khi sẵn sàng tạo nhãn. Thiếu
secret nào thì in thông báo và bỏ qua thành công, không đăng nhận xét của model
đó. Không dán key vào issue hay workflow. Muốn Codex đi qua endpoint Responses API tự
host thay vì OpenAI, thêm URL đầy đủ (đuôi `/v1/responses`, runner GitHub gọi tới
được) làm secret `OPENAI_RESPONSES_ENDPOINT`. Để ở Secrets vì log công khai in giá
trị input. Khi đó `OPENAI_API_KEY` là Bearer key của endpoint đó; biến repo tùy chọn
`CODEX_MODEL` ghi tên model endpoint phục vụ. Job model chỉ có quyền GitHub đọc; job
riêng không có API secret lọc đầu ra giống thông tin xác thực, hiển thị văn bản
thuần và đăng nhận xét. Đầu ra bị giữ lại/sai dạng/quá lớn không phải kết luận
review sạch. Không bật debug Actions hay toàn bộ đầu ra model với diff không tin cậy.

---

## Reporting security issues in the toolkit itself

If you find something in this repository that could damage a server it runs on — a command
that writes when it should not, a pattern that could be abused, a path traversal in the report
writer — see [SECURITY.md](SECURITY.md).
