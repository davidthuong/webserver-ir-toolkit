# Open-source program applications — drafts (checked 2026-12-03)

The maintainer submits these. Nothing has been sent. Every figure below was read from the repo or the GitHub API on 2026-12-03.

## Facts at time of writing
- Repository: davidthuong/webserver-ir-toolkit. MIT licence, public, created 2026-08-06.
- Release: v0.2.0, published 2026-12-03, with SHA256SUMS and SLSA build provenance (`gh attestation verify` passes).
- Detection: 483/710 public malware samples. False positives: 0 from signatures across ~33,700 clean PHP files (ROADMAP.md, docs/en/MEASUREMENT.md).
- CI: 6 Linux environments.
- Lab checks: Plesk, cPanel, CyberPanel and Virtualmin.
- Field use: DirectAdmin and CentOS 7.
- Adoption: 0 stars, 0 forks.
- Outside contributors: none yet. The only other contributor is dependabot; all 11 human PRs and the only issue are the maintainer's.
- AI review workflow: merged, but inactive until the OPENAI_API_KEY and ANTHROPIC_API_KEY secrets are added.
- GitHub account: created 2018-12-26, 33 public repos.

---

## 1. Codex for Open Source

Form: https://openai.com/form/codex-for-oss/
Terms: https://learn.chatgpt.com/docs/codex-for-oss-terms

The form has six fields and no free-text answer. The two 500-character texts in SPEC.md's appendix no longer have a place on the form.

| Field | Value |
|---|---|
| First name / Last name | (yours) |
| Email | the email of your ChatGPT account |
| GitHub username | davidthuong (profile must be public) |
| GitHub repository URL | https://github.com/davidthuong/webserver-ir-toolkit |
| Role | **Primary maintainer** |

The form has no thresholds. OpenAI weighs usage, importance to the ecosystem, active maintenance and program capacity. Our weak point is usage (0 stars). OpenAI may ask for more information to verify maintainer status. Decisions are final.

---

## 2. Claude for Open Source

Program page: https://claude.com/open-source-max
Terms: https://www.anthropic.com/claude-for-oss-terms

Grant: 6 months of the subscription the terms name, capped at 10,000 recipients. Rejected applicants are not notified. You may reapply while the program is open.

### Eligibility

- **General requirements (§2.3), all met:** adult; GitHub account at least 2 years old; public activity in the last 90 days; an OSI-approved licence (MIT).
  - Also confirm: you live in a country where Claude.ai is offered, and you are not an Anthropic employee or contractor, nor a relative of one.
- **Numeric routes (§2.1), none met.** The nearest route is "20+ unique external contributors with merged PRs in 12 months", and we have 0.
- **Route to use:** §2.2 "Ecosystem Impact Track" ("apply anyway"). It is judged on downstream dependents and breadth of use, so this is a long shot today.

Form: sign in with GitHub, give your email, then answer the two questions below.

### Field: how you plan to use the subscription (no stated limit)

> I maintain webserver-ir-toolkit alone. I will use Claude to:
> - review contributor PRs against the project's hard rules: the scanner stays read-only, runs on bash 4.2 (CentOS 7), and every signature ships with a detection fixture and a clean control;
> - turn false-positive and evasion reports into tested signatures;
> - extend control-panel coverage (HestiaCP, LiteSpeed Enterprise, nginx-only stacks);
> - keep the English and Vietnamese documentation in step.
>
> The repo already has a comment-only, diff-only AI review workflow that a Claude model can drive.

### Field: why you qualify (≤ 500 words; this draft ≈ 230)

> webserver-ir-toolkit is an open, read-only incident-response scanner for compromised shared-hosting servers running DirectAdmin, Plesk, cPanel, CyberPanel or Virtualmin. When a hosting admin finds a webshell, the tool shows where else the attacker persists. Beyond PHP file contents, it covers crontabs, .htaccess, systemd units, panel-specific document roots, FTP and login logs, and an inventory of CMS extensions. It never modifies the host. This read-only guarantee is checked in CI.
>
> Its accuracy claims are measured, not asserted:
> - 483 of 710 samples detected, from four public webshell collections pinned to exact commits;
> - 0 signature false positives across about 33,700 clean PHP files (WordPress with 12 popular plugins, Joomla, Drupal);
> - 22/22 detections and 0/24 false positives in a signature regression suite, run on six Linux environments including CentOS 7.
>
> Signatures are plain data files, so a new signature needs no shell expertise. v0.2.0 ships with checksums and SLSA provenance. The documentation is in English and Vietnamese, so it also reaches hosting admins in Vietnam who do not read English documentation comfortably.
>
> Honest status: the project is new and has no downstream dependents or external contributors yet, so it meets no numeric route. I have drafted 22 contributor-ready issues (field corrections, clean controls, evasion classes) and a "first contribution in 15 minutes" guide to reach the 20-external-contributor route. I am applying under the Ecosystem Impact track because open, reproducibly measured incident-response tooling for compromised shared hosting is rare, and I want this project to fill that gap.

---

## Suggested timing
- Before submitting, add the two API secrets so the AI review is real, and file the 22 seed issues. Both answers above assume this has been done.
- Codex: submit after the step above. Usage is the only factor still weak, and waiting will not change it soon.
- Claude: submit now via §2.2, then reapply if the project reaches 20 external contributors with merged PRs in a 12-month window.
