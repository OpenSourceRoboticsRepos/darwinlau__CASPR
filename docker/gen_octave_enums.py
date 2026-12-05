#!/usr/bin/env python3
"""Convert MATLAB `enumeration` classdefs of CASPR into Octave-compatible
classdefs whose members are numeric Constant properties.

Octave (<= 9) parses but does not implement `enumeration` blocks, nor
classdefs deriving from builtin types (e.g. `CASPRLogLevel < uint32`).
Each member becomes `NAME = <value>` where value is the explicit integer
argument if given (e.g. `DEBUG (1)`) or the 1-based position otherwise.
A static `Names()` method returns the member names (used by the
`enumeration()` shim) .

usage: gen_octave_enums.py <CASPR root> <output dir>
"""
import os
import re
import sys

root, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
n_done = 0
for dp, dn, fn in os.walk(root):
    if '.git' in dp or os.path.abspath(dp).startswith(os.path.abspath(out)):
        continue
    for f in fn:
        if not f.endswith('.m'):
            continue
        src = open(os.path.join(dp, f), encoding='utf-8', errors='replace').read()
        if not re.search(r'^\s*enumeration\b', src, re.M):
            continue
        m = re.search(r'^\s*classdef\s*(\([^)]*\))?\s*(\w+)', src, re.M)
        name = m.group(2)
        body = re.search(r'^\s*enumeration\b(.*?)^\s*end\b', src, re.M | re.S).group(1)
        members = []
        for line in body.splitlines():
            line = line.split('%', 1)[0].strip()
            if not line:
                continue
            mm = re.match(r'(\w+)\s*(?:\((.*)\))?', line)
            val = None
            if mm.group(2):
                try:
                    val = int(mm.group(2).split(',')[0].strip(), 0)
                except ValueError:
                    val = None
            members.append((mm.group(1), val))
        lines = ['%% AUTO-GENERATED Octave shim for MATLAB enumeration %s (docker/gen_octave_enums.py)' % name,
                 'classdef %s' % name, '  properties (Constant)']
        names = []
        for i, (mname, val) in enumerate(members):
            lines.append('    %s = %d;' % (mname, val if val is not None else i + 1))
            names.append("'%s'" % mname)
        lines += ['  end', '  methods (Static)',
                  '    function n = Names()', '      n = {%s};' % ', '.join(names), '    end',
                  '    function v = Values()', '      v = [%s];' % ', '.join(
                      str(v if v is not None else i + 1) for i, (_, v) in enumerate(members)),
                  '    end', '  end', 'end', '']
        open(os.path.join(out, name + '.m'), 'w').write('\n'.join(lines))
        n_done += 1
print('generated %d enum shims in %s' % (n_done, out))
