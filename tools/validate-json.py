#!/usr/bin/env python
"""Test-only JSONL assertions, compatible with Python 2.7 and Python 3.

Decode strictly before json.loads: Python 2 otherwise accepts invalid UTF-8.
Never imported or executed by the deployed scanner.
"""
from __future__ import print_function
import json
import sys

with open(sys.argv[1], 'rb') as stream:
    records = [json.loads(line.decode('utf-8', 'strict')) for line in stream]
assert records and records[0]['type'] == 'run', 'first record must be run'
assert records[-1]['type'] == 'summary', 'last record must be summary'
run, summary = records[0], records[-1]
assert run['schema'] == 1 and 'version' not in run
assert isinstance(run['root'], bool)
assert run['started'].endswith('Z') and summary['ended'].endswith('Z')
sections = [r for r in records if r['type'] == 'section']
ids = [r['id'] for r in sections]
expected = ['1', '2', '2B', '3', '4', '5', '5B', '6', '7', '8', '9',
            '10', '11', '12', '13', '14', '15', '16', '17', '18']
assert ids == expected, 'missing, duplicated or unordered sections: ' + repr(ids)
findings = [r for r in records if r['type'] == 'finding']
assert len(findings) == summary['findings_total'], 'total disagrees with findings'
for section in sections:
    sid = section['id']
    count = sum(r['section'] == sid for r in findings)
    assert section['findings'] == count, 'section count disagrees: ' + sid
    assert summary['sections'][sid] == {'status': section['status'], 'findings': count}
    assert isinstance(section['truncated'], bool)
assert summary['verdict_sections'] == [r['id'] for r in sections if r['status'] == 'ran']
assert summary['skipped_sections'] == [r['id'] for r in sections if r['status'] != 'ran']
for slug in ['http', 'wordpress-checksums', 'joomla-checksums']:
    assert any(r['type'] == 'check' and r['section'] == '17' and r['check'] == slug
               and r['status'] == 'not-requested' for r in records), slug
if len(sys.argv) > 2:
    path = sys.argv[2]
    if sys.version_info[0] >= 3:
        path = path.encode('utf-8', 'surrogateescape').decode('utf-8', 'replace')
    else:
        path = path.decode('utf-8', 'replace')
    assert any(r['section'] == '6' and r.get('path') == path and r.get('sig_id')
               for r in findings), 'escaped path absent from signature findings'
print(len(records))
