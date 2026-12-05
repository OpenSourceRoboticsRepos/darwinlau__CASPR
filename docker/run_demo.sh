#!/bin/bash
# Headless CASPR demo under GNU Octave: runs the paper's example scripts
# (kinematics, inverse/forward dynamics, computed-torque control) on the
# bundled robot models and validates the numerical results.
# usage: run_demo.sh [example ...]   (paths relative to scripts/examples)
CASPR_HOME=${CASPR_HOME:-/opt/CASPR}
CASES=("$@")
if [ ${#CASES[@]} -eq 0 ]; then
  CASES=(kinematics/script_IK_example
         kinematics/script_FK_differential_example
         dynamics/script_ID_closed_form_example
         dynamics/script_ID_quadprog_example
         dynamics/script_ID_linprog_example
         dynamics/script_ID_min_inf_norm_example
         dynamics/script_ID_optimally_safe_example
         dynamics/script_ID_feasible_polygon_example
         dynamics/script_FD_example
         control/script_control_CTC_example)
fi
pass=0; fail=0
for c in "${CASES[@]}"; do
  echo "[demo] ===== $c"
  out=$(CASPR_CASE=$c timeout 600 octave-cli --no-window-system --eval "
    addpath('$CASPR_HOME/octave_port/shims'); caspr_octave_init('$CASPR_HOME');
    graphics_toolkit('gnuplot'); set(0, 'defaultfigurevisible', 'off');
    try
      run('$CASPR_HOME/scripts/examples/$c.m');
      caspr_demo_check;
    catch err
      fprintf('[check] FAIL %s: %s\n', getenv('CASPR_CASE'), err.message);
    end" 2>&1 | grep -v '^WARNING: \|^error: ignoring const execution_exception')
  echo "$out" | grep -v '^\s*$' | grep -v 'shadows a core library\|^warning: called from\|^ *caspr_octave_init\|^ *__' | tail -n 12
  if echo "$out" | grep -q "^\[check\] PASS"; then pass=$((pass+1)); else fail=$((fail+1)); fi
done
echo "[demo] examples passed: $pass / $((pass+fail))"
if [ $fail -eq 0 ]; then echo "[demo] RESULT: PASS"; exit 0; else echo "[demo] RESULT: FAIL"; exit 1; fi
