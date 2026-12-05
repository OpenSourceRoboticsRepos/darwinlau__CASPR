#!/bin/bash
# Source-level Octave port applied to a COPY of CASPR inside the image
# (upstream tracked files are never modified in the repo).
# usage: octave_port.sh <CASPR copy root> <docker dir>
set -e
R=$1; D=$2
# 1. generic source rewrites (see octave_port.py)
python3 "$D/octave_port.py" "$R"
# 2. MATLAB enumerations -> numeric Constant-property classes
python3 "$D/gen_octave_enums.py" "$R" "$R/octave_port/enums"
grep -rlE '^\s*enumeration\b' --include=*.m "$R/src" "$R/data" "$R/unit_tests" "$R/GUI" "$R/scripts" | while read f; do
  mv "$f" "$f.matlab_enum"; done
# 3. function shims (xmlread, ...)
mkdir -p "$R/octave_port/shims"; cp "$D"/octave_shims/*.m "$R/octave_port/shims/"
