#!/usr/bin/env python
"""Test-only JSONL assertions, compatible with Python 2.7 and Python 3.

Decode strictly before json.loads: Python 2 otherwise accepts invalid UTF-8.
Never imported or executed by the deployed scanner.
"""
from __future__ import print_function
from collections import OrderedDict
import json
import sys

try:
    text_type = unicode
except NameError:
    text_type = str


def inventory_value(value):
    assert isinstance(value, text_type) and value, 'empty/non-string inventory value'
    # The producer caps INPUT bytes; repaired invalid bytes can occupy 3 UTF-8 bytes.
    assert len(value) <= 100, 'inventory scalar exceeds input-byte limit'
    assert all(ord(c) >= 32 and ord(c) != 127 for c in value), 'inventory control byte'


with open(sys.argv[1], 'rb') as stream:
    records = [json.loads(line.decode('utf-8', 'strict'), object_pairs_hook=OrderedDict)
               for line in stream]
assert records and records[0]['type'] == 'run', 'first record must be run'
assert records[-1]['type'] == 'summary', 'last record must be summary'
run, summary = records[0], records[-1]
assert run['schema'] == 1 and run['version'] == '0.2.0'
assert list(run) == ['type', 'schema', 'tool', 'version', 'host', 'started', 'root',
                     'panels', 'webserver', 'roots', 'options'], 'run field order'
assert isinstance(run['root'], bool)
assert run['started'].endswith('Z') and summary['ended'].endswith('Z')
sections = [r for r in records if r['type'] == 'section']
ids = [r['id'] for r in sections]
expected = ['1', '2', '2B', '3', '4', '5', '5B', '6', '7', '8', '9',
            '10', '11', '12', '13', '14', '15', '16', '17', '19', '18']
assert ids == expected, 'missing, duplicated or unordered sections: ' + repr(ids)
findings = [r for r in records if r['type'] == 'finding']
assert len(findings) == summary['findings_total'], 'total disagrees with findings'
assert all(r['section'] != '19' for r in findings), 'inventory is not a finding'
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
inventories = [r for r in records if r['type'] == 'inventory']
s19 = next(r for r in sections if r['id'] == '19')
assert type(summary['inventory_sites']) is int and type(s19['inventory']) is int
assert len(inventories) == summary['inventory_sites'] == s19['inventory']
assert len(inventories) <= 400, 'site cap exceeded'
if not run['roots']:
    assert s19['status'] == 'skipped' and s19['reason'] == 'no webroots'
    assert not inventories
else:
    assert s19['status'] == 'ran'
start, stop = records.index(next(r for r in sections if r['id'] == '17')), records.index(s19)
assert all(start < i < stop for i, r in enumerate(records) if r['type'] == 'inventory')
assert len(set(r['root'] for r in inventories)) == len(inventories), 'duplicate site root'
allowed = {'wordpress': ('plugin', 'mu-plugin', 'theme'),
           'joomla': ('component', 'module', 'plugin', 'template', 'package', 'library'),
           'drupal': ('module', 'theme', 'profile')}
for site in inventories:
    assert site['cms'] in allowed
    assert isinstance(site['root'], text_type) and site['root'].startswith('/')
    assert isinstance(site['extensions'], list) and len(site['extensions']) <= 400
    assert isinstance(site['extensions_truncated'], bool)
    order = ['type', 'cms']
    if 'version' in site:
        inventory_value(site['version'])
        order.append('version')
    order += ['root', 'extensions', 'extensions_truncated']
    assert list(site) == order, 'inventory field order'
    if site['extensions_truncated']:
        assert s19['truncated'], 'extension truncation not reflected in section'
    for extension in site['extensions']:
        assert extension['kind'] in allowed[site['cms']]
        inventory_value(extension['slug'])
        order = ['kind', 'slug']
        for field in ('name', 'version'):
            if field in extension:
                inventory_value(extension[field])
                order.append(field)
        if site['cms'] == 'joomla':
            assert isinstance(extension['core'], bool)
            order.append('core')
        assert list(extension) == order, 'extension field order/omission'
if len(sys.argv) > 2:
    path = sys.argv[2]
    if sys.version_info[0] >= 3:
        path = path.encode('utf-8', 'surrogateescape').decode('utf-8', 'replace')
    else:
        path = path.decode('utf-8', 'replace')
    assert any(r['section'] == '6' and r.get('path') == path and r.get('sig_id')
               for r in findings), 'escaped path absent from signature findings'
print(len(records))
