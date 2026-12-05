#!/usr/bin/env python3
"""Source-level Octave port of CASPR applied to a COPY of the repository
inside the Docker image (tracked upstream files are never edited).

usage: octave_port.py <CASPR copy root>

Transformations (each one is a MATLAB feature Octave 9 does not implement):
  1. `methods (Abstract ...)` declaration blocks are removed (Octave only
     accepts method signatures without body in @-folders); concrete
     subclasses define the methods anyway.
  2. Default values of non-Constant properties that reference a Constant
     of the same class (`force = CableModelBase.INVALID_FORCE`) make Octave
     fail to load the class; the literal value of the constant is inlined.
"""
import os
import re
import sys



def inline_self_constants(src):
    m = re.search(r'^\s*classdef\s*(\([^)]*\))?\s*(\w+)', src, re.M)
    if not m:
        return src, 0
    cls = m.group(2)
    lines = src.split('\n')
    consts, block = {}, None
    for l in lines:
        if re.match(r'^\s*properties\b', l):
            block = 'const' if 'Constant' in l else 'prop'
            continue
        if block and re.match(r'^\s*end\b', l):
            block = None
            continue
        if block == 'const':
            mm = re.match(r'^\s*(\w+)\s*=\s*([-+]?[0-9.eE+-]+|\'[^\']*\'|true|false)\s*;?\s*(%.*)?$', l)
            if mm:
                consts[mm.group(1)] = mm.group(2)
    n, block = 0, None
    for i, l in enumerate(lines):
        if re.match(r'^\s*properties\b', l):
            block = 'const' if 'Constant' in l else 'prop'
            continue
        if block and re.match(r'^\s*end\b', l):
            block = None
            continue
        if block == 'prop':
            def rep(mm):
                return consts.get(mm.group(1), mm.group(0))
            nl = re.sub(r'\b' + cls + r'\.(\w+)', rep, l)
            if nl != l:
                lines[i] = nl
                n += 1
    return '\n'.join(lines), n


root = sys.argv[1]
n_abs = 0
n_const = 0
for dp, dn, fn in os.walk(root):
    if '.git' in dp:
        continue
    for f in fn:
        if not f.endswith('.m'):
            continue
        p = os.path.join(dp, f)
        src = open(p, encoding='utf-8', errors='replace').read()
        orig = src
        lines = src.split('\n')
        out, skip = [], False
        for line in lines:
            if not skip and re.match(r'^\s*methods\s*\([^)]*\bAbstract\b', line):
                skip = True
                n_abs += 1
                continue
            if skip:
                if re.match(r'^\s*end\b', line):
                    skip = False
                continue
            out.append(line)
        src = '\n'.join(out)
        src, k = inline_self_constants(src)
        n_const += k
        if src != orig:
            open(p, 'w', encoding='utf-8').write(src)
print('octave_port: removed %d abstract method blocks, inlined %d self-referencing constants' % (n_abs, n_const))
