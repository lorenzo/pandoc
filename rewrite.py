#!/usr/bin/env python3
"""Rewrite GHC AArch64/Darwin assembly for subsections-via-symbols.
usage: rewrite.py VARIANT in.s out.s
  a    directive only
  b    a + dsp_ label at table start and .long info-dsp after the code (what GHC emits today
       if the platform flag is on)
  c    a + dsp_ label + .alt_entry on every info label
"""
import re, sys
var, inp, out = sys.argv[1:4]
src = open(inp, encoding='latin-1').read().split('\n')
SECT = re.compile(r'^\s*\.(text|data|section|const|cstring|literal\w+|const_data|bss)\b')
LABEL = re.compile(r'^([A-Za-z_$][\w$.]*|"[^"]+"):')
DATA = re.compile(r'^\s*\.(quad|long|short|byte)\b')
res, stats = [], dict(tables=0, inner=0, jt=0)

def is_text(l):
    return re.match(r'^\s*(\.text\b|\.section\s+__TEXT,\s*__text)', l) is not None

i, n = 0, len(src)
chunks, cur = [], []
for l in src:
    if SECT.match(l):
        chunks.append(cur); cur = []
    cur.append(l)
chunks.append(cur)
for ch in chunks:
    if not ch or not is_text(ch[0]):
        res += ch; continue
    first_label = next((k for k, l in enumerate(ch) if LABEL.match(l)), None)
    first_data = next((k for k, l in enumerate(ch) if DATA.match(l)), None)
    has_table = first_label is not None and first_data is not None and first_data < first_label
    dsp = info = None
    if has_table:
        info = LABEL.match(ch[first_label]).group(1)
        dsp = 'dsp_' + info
        stats['tables'] += 1
    for k, l in enumerate(ch):
        if has_table and k == first_data and var in 'bc':
            res.append(dsp + ':')
        m = LABEL.match(l)
        if m and var == 'c' and not m.group(1).startswith('L') and (has_table or k != first_label):
            res.append('.alt_entry ' + m.group(1))
            if k != first_label: stats['inner'] += 1
        res.append(l)
    if has_table and var == 'b':
        res.append('\t.long ' + info + ' - ' + dsp)
res.append('.subsections_via_symbols')
res.append('')
open(out, 'w', encoding='latin-1').write('\n'.join(res))
if '-v' in sys.argv: print(stats)
