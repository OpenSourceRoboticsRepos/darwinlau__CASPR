# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

CASPR (Cable-robot Analysis and Simulation Platform for Research, IROS 2016, Lau/Eden/Tan/Oetomo) is a
MATLAB object-oriented toolbox (~590 `.m` files, ~300 `classdef`s) for cable-driven parallel robots (CDPRs):
kinematics (IK/FK), inverse dynamics (closed form, QP, LP, min-inf-norm, feasible polygon, optimally safe, ...),
forward dynamics (ODE solvers), motion control (computed torque, ...), workspace analysis (point- and
ray-based), and design optimisation. Robots are described in XML (bodies, cables, trajectories, operational
spaces) under `data/model_config/`. There is no build step; the C/C++ files are only hardware drivers
(Dynamixel, T-motor) under `src/HardwareInterface`.

## Run (MATLAB, upstream)

```matlab
initialise_CASPR          % writes data/config/CASPR_environment.mat, adds paths, runs matlab.unittest suites
CASPR_GUI                 % GUI
run scripts/examples/dynamics/script_ID_quadprog_example.m
```

## Architecture

- `src/Model/` - `SystemModel` (bodies `SystemModelBodies`, joints `Joints/*` keyed by `JointType`, cables
  `SystemModelCables`, `CableModels/*`), built from XML via `ModelConfig(<name>).getModel(<cable set>)`.
- `data/model_config/` - `ModelConfig*`, `models_list.csv` (name -> folder/XML files), models in `models/`.
- `src/Analysis/` - `InverseKinematics`, `ForwardKinematics`, `InverseDynamics` (`IDSolver*`, objectives,
  constraints), `ForwardDynamics` (`FDSolverType` -> ode45/ode113/...), `Control`, `Workspace`, `DesignOptimisation`.
- `src/Simulation/` - `*Simulator` classes run an analysis over a `JointTrajectory` and plot results.
- `scripts/examples/` - example scripts per module; `scripts/tutorials/` - live scripts (`.mlx`).
- `unit_tests/` - `matlab.unittest` suites (`CASPRTestScript`).
- Heavy use of MATLAB-only features: `enumeration` classes (68, one deriving from `uint32`), Java DOM
  via `xmlread`, Optimization Toolbox (`quadprog`, `linprog`, `lsqnonlin`, `fmincon`), `matlab.unittest`.

## Docker (GNU Octave port)

`Dockerfile` (base `gnuoctave/octave:9.4.0`) copies the repo to `/opt/CASPR` and runs
`docker/octave_port.sh` on that copy at build time (tracked files are never edited):

- `docker/octave_port.py` - removes `methods (Abstract ...)` declaration blocks (Octave only allows body-less
  signatures in @-folders; it parses them as "external methods") and inlines same-class constants used as
  property defaults (`force = CableModelBase.INVALID_FORCE` makes Octave fail to load the class).
- `docker/gen_octave_enums.py` - each `enumeration` class becomes a classdef with numeric `Constant`
  properties (`JointType.R_X == 1`); originals are renamed `*.m.matlab_enum`. Comparisons, `switch` and
  `JointType.(str)` work; `char(enum)` / enum-vs-string comparisons do not.
- `docker/octave_shims/` - `xmlread` (Java DOM through Octave's Java bridge), `optimoptions` (struct),
  `quadprog` (core `qp`), `linprog` (core `glpk`), `ode113` (-> `ode45`), `verLessThan` (reports MATLAB 8.3 so
  CASPR's own `round(x,n)` is used), `caspr_octave_init` (replaces `initialise_CASPR`, no unit tests),
  `caspr_demo_check` (validates the workspace after an example).
- `docker/run_demo.sh` - default CMD; runs 10 examples in separate Octave processes, prints
  `[check] PASS|FAIL ...` per example and `[demo] RESULT: PASS|FAIL`.

```bash
docker build --progress=plain -t osrr/darwinlau__caspr:demo .
docker run --rm --name osrr_caspr osrr/darwinlau__caspr:demo
docker run --rm osrr/darwinlau__caspr:demo /opt/CASPR/docker/run_demo.sh dynamics/script_FD_example
```

Not working under Octave: `lsqnonlin`/`fmincon`-based FK and design optimisation (no optim package),
the workspace example scripts (they call factory methods with signatures that no longer match the
library at this commit - also broken in MATLAB), `quatnormalize`, GUI, `.mlx` tutorials, unit tests
(`matlab.unittest`), hardware interfaces.

<!-- osrr-prebuilt-image -->
- Prebuilt image (instead of building): the fork's GitHub Actions workflow (`.github/workflows/osrr-docker.yml`)
  builds this Dockerfile on every push to `osrr-replication` and publishes it as a public package (linux/amd64):
  `docker pull ghcr.io/opensourceroboticsrepos/darwinlau__caspr:demo`
  `docker tag ghcr.io/opensourceroboticsrepos/darwinlau__caspr:demo osrr/darwinlau__caspr:demo`
  then use the same `docker run` command as above. The demo itself still runs locally (data/GPU as noted above).
