'use strict';
// No network, secrets, actions runtime or scanner execution.
const assert = require('node:assert/strict');
const { render } = require('../.github/scripts/ai-review-comment.cjs');
for (const token of ['sk-ant-example', 'sk-proj-example', 'sk-example', 'ghp_example',
  'ghs_example', 'github_pat_example', 'a'.repeat(41), 'ABc/09+'.repeat(7),
  'sk-​example']) {
  const body = render('Codex', `Finding: ${token}`);
  assert.match(body, /withheld/);
  assert.ok(!body.includes(token));
}
for (const token of ['sk-ant-DEMO', 'sk-proj-DEMO', 'sk-DEMO', 'ghp_DEMO',
  'ghs_DEMO', 'github_pat_DEMO', 'a'.repeat(41)]) {
  const escaped = Array.from(token, c => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0')).join('');
  const raw = '{"summary":"' + escaped + '","findings":[]}';
  assert.match(render('Claude', raw), /withheld/, 'decoded JSON credential must be blocked');
}
assert.match(render('Claude', JSON.stringify({ summary: 's\u0001k-ant-DEMO', findings: [] })), /withheld/);
assert.match(render('Codex', 's\u0001k-ant-DEMO'), /withheld/);
assert.equal(render('Codex', ''), null);
assert.match(render('Claude', '{broken'), /Invalid structured output/);
assert.match(render('Claude', JSON.stringify({ summary: 'No findings.', findings: [] })), /No findings/);
assert.match(render('Claude', JSON.stringify({ summary: 'Review', findings: [
  { file: 'tools/check.sh', line: 12, severity: 'high', issue: 'Unsafe expansion.' },
] })), /tools\/check.sh:12/);
const hostile = render('Codex', '![image](https://example.invalid/x)\n```\n@someone <script>');
assert.ok(!hostile.includes('@someone'));
assert.equal((hostile.match(/```/g) || []).length, 2);
assert.ok(!hostile.includes('<script>'));
assert.match(render('Codex', '. '.repeat(40000)), /too large/);
assert.throws(() => render('Other', 'text'));
console.log('PASS -- AI output key filter, malformed output, plain-text rendering, mention and size guards');
