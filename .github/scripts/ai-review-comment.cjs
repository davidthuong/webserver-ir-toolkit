'use strict';
// Executed only by the no-API-secrets posting job, from the trusted default branch.
// Output is hostile data: reject the ENTIRE result before parsing or truncating.
function render(model, raw) {
  if (!['Claude', 'Codex'].includes(model)) throw new Error('Unknown reviewer');
  if (!raw) return null;
  const heading = `### ${model} review\n\n`;
  // Deliberately conservative: includes long hashes, base64url and ordinary slugs.
  const keyLike = /sk-ant-|sk-proj-|sk-|ghp_|ghs_|github_pat_|[A-Za-z0-9+/_=-]{41,}/i;
  const hasKey = value => keyLike.test(value.normalize('NFKC')
    .replace(/[​-‏⁠-⁯﻿\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, ''));
  const withheld = heading + 'Output withheld: possible credential-shaped text. Review manually.';
  if (hasKey(raw)) return withheld;
  if (raw.length > 50000) return heading + 'Output too large; withheld. Review manually.';
  let text = raw;
  if (model === 'Claude') {
    try {
      const result = JSON.parse(raw);
      if (typeof result.summary !== 'string' || !Array.isArray(result.findings)) throw new Error('shape');
      const lines = result.findings.map(f => {
        if (!f || typeof f.file !== 'string' || !Number.isInteger(f.line) || f.line < 1 ||
            typeof f.severity !== 'string' || typeof f.issue !== 'string') throw new Error('finding');
        return `${f.file}:${f.line} [${f.severity}] ${f.issue}`;
      });
      text = result.summary + '\n\n' + (lines.length ? lines.join('\n\n') : 'No findings.');
    } catch {
      return heading + 'Invalid structured output; no review verdict. Review manually.';
    }
  }
  // JSON escapes can hide a key in the raw wire text. Check the decoded result
  // too, including characters that final rendering removes and might join it.
  if (hasKey(text)) return withheld;
  // A literal block prevents images/links/HTML; no injected closing fence/mentions.
  text = text.replace(/`/g, 'ˋ').replace(/@/g, '@​')
    .replace(/</g, '‹').replace(/>/g, '›').replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, '');
  return heading + '```text\n' + text + '\n```\n\nAI-assisted, diff-only feedback; not an approval or a test result.';
}
module.exports = { render };
