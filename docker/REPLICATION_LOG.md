---
venue: IROS
year: 2016
repo: darwinlau__CASPR
url: https://github.com/darwinlau/CASPR
commit: a6971ee
paper: "CASPR: A comprehensive cable-robot analysis and simulation platform for the research of cable-driven parallel robots"
languages: MATLAB (C/C++ only for hardware drivers)
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.sh, docker/octave_port.sh, docker/octave_port.py, docker/gen_octave_enums.py, docker/octave_shims/ (xmlread, optimoptions, quadprog, linprog, ode113, verLessThan, caspr_octave_init, caspr_demo_check)
base_image: gnuoctave/octave:9.4.0
gpu_required: "no"
data: bundled (XML robot models and trajectories in data/model_config)
demo: 10 upstream example scripts under GNU Octave (IK, FK, 6 inverse-dynamics solvers, forward dynamics, computed-torque control) on the bundled planar XY / BMArm models, each validated numerically
run_command: docker build --progress=plain -t osrr/darwinlau__caspr:demo . && docker run --rm --name osrr_caspr osrr/darwinlau__caspr:demo
result: success
result_detail: "10/10 examples PASS under Octave 9.4: IK 101 steps; FK length error 4.2e-3; ID closed-form/QP/LP/min-inf-norm/optimally-safe/feasible-polygon 0 solver errors; FD vs ref max err 3.8e-3; CTC tracking err 3.1e-4"
fixes: "Octave port applied to an image copy: removed methods(Abstract) blocks; MATLAB enumerations (68) -> numeric Constant classes; inlined self-referencing constant in property default; xmlread shim via Java DOM; optimoptions/quadprog(qp)/linprog(glpk)/ode113(ode45) shims; verLessThan shim so CASPR's round(x,n) works; initialise_CASPR replaced (no matlab.unittest)"
image_size: 4.33 GB
build_minutes: 1
work_minutes: 90
date: "2026-12-04"
---

## Summary

CASPR is a pure-MATLAB, heavily object-oriented toolbox (~590 `.m`, ~300 `classdef`) for cable-driven
parallel robots. MATLAB is licensed, so the replication runs it under GNU Octave 9.4 in Docker with an
automatic, build-time source port of a copy of the repository plus a few function shims. The paper's core
analysis pipeline (XML model loading, inverse/forward kinematics, inverse dynamics with several solvers,
forward dynamics, computed-torque control) runs headless and passes numerical checks on 10 of the bundled
example scripts. Workspace analysis, design optimisation, the GUI, live-script tutorials and the
`matlab.unittest` suites were not replicated (see Limitations).

## Repository

- Entry point `initialise_CASPR.m` (path setup, writes `data/config/CASPR_environment.mat`, runs
  `matlab.unittest` suites); examples in `scripts/examples/{kinematics,dynamics,control,workspace}`.
- Models: XML under `data/model_config/models/` (e.g. `Example planar XY`, `BMArm`), parsed via Java DOM (`xmlread`).
- MATLAB-only features used: 68 `enumeration` classes (one `< uint32`), `methods (Abstract, Static)` blocks,
  Optimization Toolbox (`quadprog`, `linprog`, `optimoptions`, `lsqnonlin`, `fmincon`), `ode113`, `matlab.unittest`.
- No Dockerfile upstream; no ROS; no GPU code.

## Steps

1. Pulled `gnuoctave/octave:9.4.0` (Ubuntu 24.04, Octave 9.4 with Java). Loading anything failed immediately:
   `error: class not found: uint32` (`CASPRLogLevel < uint32` enumeration). Octave does not implement
   `enumeration` blocks.
2. `docker/gen_octave_enums.py`: converts every enumeration class into a classdef with numeric `Constant`
   properties (explicit value or 1-based index) and renames the originals to `*.m.matlab_enum` (in the image
   copy only). Tested in Octave that `==`, `switch` and `JointType.(str)` work with this representation.
3. `xmlread` is missing in Octave -> `docker/octave_shims/xmlread.m` using `javax.xml.parsers.DocumentBuilderFactory`
   through the Java bridge (the rest of CASPR's DOM calls work unchanged). First version used `java.io.File(...)`
   which Octave does not support (`'java' undefined`); switched to `javaObject('java.io.File', f)`.
4. Parse error: `external methods are only allowed in @-folders` for body-less abstract signatures in
   `methods (Abstract, Static)` (JointBase.m). Octave 9 rejects these even in plain `methods (Abstract)`.
   `docker/octave_port.py` removes the 34 abstract declaration blocks (subclasses implement them).
5. Segfault (exit 139) while loading the model; traced with `echo on all` to `CableModelIdeal`. Root cause:
   `CableModelBase` property default `force = CableModelBase.INVALID_FORCE` (self-reference; a minimal
   repro gives `error: no such file` in Octave). `octave_port.py` inlines same-class constants in property defaults.
6. `load('CASPR_environment.mat')` relies on the file being on the path -> `caspr_octave_init.m` replaces
   `initialise_CASPR` (writes the .mat, adds paths, adds `data/config`; no unit tests).
7. Model loaded; IK and FK-differential examples ran. ID/control failed with `verLessThan: package "matlab" is not installed`
   then `Invalid call to round` (CASPR's `@double/round.m` delegates to builtin `round(x,n)` unless MATLAB < 8.4).
   `verLessThan` shim reports MATLAB 8.3 so CASPR uses its own `round(x,n)`.
8. `optimoptions` missing -> shims `optimoptions` (struct), `quadprog` (core `qp`, exit flags and lambda mapped),
   `linprog` (core `glpk`). `ode113` missing (FD example uses `FDSolverType.ODE113`) -> shim to `ode45`.
9. Survey of all 24 example scripts: 11 run (all kinematics IK/FK-differential, all 8 dynamics incl. FD after the
   ode113 shim, CTC control x2). Remaining failures: `lsqnonlin` (FK least squares, needs optim pkg),
   `script_controller_simulator_template_with_CTC` (FK assertion on cable count in the template's config),
   and all 12 workspace scripts, which call APIs that do not exist at this commit
   (`CreateWorkspaceCondition(type,[],[])` vs 2-arg definition, `CreateWorkspaceMetric` commented out,
   `INTERFERENCE_CABLE_PLANESURF` not in the enum, argument order of `CreateWorkspaceRayCondition`) - these
   are upstream bit-rot and would fail in MATLAB too; `quatnormalize` (Aerospace Toolbox) also missing.
10. Wrote `docker/run_demo.sh` + `caspr_demo_check.m`: each example runs in its own Octave process; the check
    inspects the resulting simulator objects (finite forces and no ID solver errors; FD trajectory vs the
    reference trajectory; CTC tracking error; IK cable lengths positive; FK length error).
11. Built the image (~1 min, base image already pulled) and ran the default container.

## Result

```
[check] PASS kinematics/script_IK_example: IK: 101 steps, 4 cables, lengths [0.5297, 0.7620] m
[check] PASS kinematics/script_FK_differential_example: IK: 101 steps, 4 cables, lengths [0.5297, 0.7620] m; FK: total cable-length error 4.152e-03
[check] PASS dynamics/script_ID_closed_form_example: ID: 101 steps, 4 cables, force range [264.102, 603.278] N, solver errors 0, mean solve time 3.61 ms
[check] PASS dynamics/script_ID_quadprog_example: ID: 101 steps, 4 cables, force range [0.010, 0.631] N, solver errors 0, mean solve time 5.69 ms
[check] PASS dynamics/script_ID_linprog_example: ID: 101 steps, 4 cables, force range [0.010, 0.631] N, solver errors 0, mean solve time 5.27 ms
[check] PASS dynamics/script_ID_min_inf_norm_example: ID: 101 steps, 4 cables, force range [0.010, 0.631] N, solver errors 0, mean solve time 7.64 ms
[check] PASS dynamics/script_ID_optimally_safe_example: ID: 101 steps, 4 cables, force range [304.485, 695.525] N, solver errors 0, mean solve time 5.55 ms
[check] PASS dynamics/script_ID_feasible_polygon_example: ID: 101 steps, 8 cables, force range [-0.000, 67.474] N, solver errors 0, mean solve time 11.61 ms
[check] PASS dynamics/script_FD_example: ID: 101 steps, 4 cables, force range [0.010, 0.631] N, solver errors 0, mean solve time 8.12 ms; FD vs reference trajectory: max |q_fd - q_ref| = 3.843e-03
[check] PASS control/script_control_CTC_example: CTC control: 801 steps, max tracking error 3.117e-04
[demo] examples passed: 10 / 10
[demo] RESULT: PASS
```

The FD check is a meaningful closed loop: forces from the QP inverse dynamics are integrated by forward
dynamics and reproduce the reference quintic trajectory to 3.8e-3. Whole demo takes about 3 minutes
(FD with ode45 ~65 s).

## How to reproduce

```bash
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/darwinlau__CASPR.git
cd darwinlau__CASPR
docker build --progress=plain -t osrr/darwinlau__caspr:demo .
docker run --rm --name osrr_caspr osrr/darwinlau__caspr:demo
# a single example:
docker run --rm osrr/darwinlau__caspr:demo /opt/CASPR/docker/run_demo.sh dynamics/script_ID_quadprog_example
```

## Limitations / notes

- Runs on GNU Octave, not MATLAB: results come from Octave's `qp`/`glpk`/`ode45` via shims instead of
  MATLAB's `quadprog`/`linprog`/`ode113`, so timings and exact numbers differ from the paper/MATLAB.
- Enumerations are emulated as numbers: code that prints enums with `char()` or compares enums with strings
  (e.g. `q_dofType == 'TRANSLATION'` in ray-based trajectory verification) will not work.
- Not replicated: workspace analysis examples (stale APIs upstream at this commit), FK least squares
  (`lsqnonlin`; Octave optim package not installed), design optimisation (`fmincon`), GUI, `.mlx` tutorials,
  `matlab.unittest` suites, hardware interfaces (Dynamixel/T-motor), optional qhull/OptiToolbox dependencies.
- Plots are produced on invisible figures and discarded.
- The base image is large (4.3 GB) because the official Octave image ships the full toolchain.
- CPU only; no GPU involved.
