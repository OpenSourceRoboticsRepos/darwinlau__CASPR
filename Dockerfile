# CASPR (IROS 2016) - Cable-robot Analysis and Simulation Platform for Research,
# run headless under GNU Octave 9 instead of MATLAB.
#
# CASPR is MATLAB-only. This image copies the repository to /opt/CASPR and
# applies an automatic, build-time Octave port to that COPY (tracked upstream
# files in the repo are not modified):
#   docker/octave_port.py      remove `methods (Abstract ...)` declaration blocks,
#                              inline self-referencing constants in property defaults
#   docker/gen_octave_enums.py MATLAB `enumeration` classes -> numeric Constant classes
#   docker/octave_shims/       xmlread (Java DOM), optimoptions/quadprog (qp)/linprog (glpk),
#                              ode113 (-> ode45), verLessThan, caspr_octave_init, demo check
#
# Build:   docker build --progress=plain -t osrr/darwinlau__caspr:demo .
# Demo:    docker run --rm --name osrr_caspr osrr/darwinlau__caspr:demo
#          (runs 10 example scripts: IK, FK, 6 inverse-dynamics solvers, forward
#           dynamics, computed-torque control; prints "[demo] RESULT: PASS|FAIL")
# One example:
#          docker run --rm osrr/darwinlau__caspr:demo /opt/CASPR/docker/run_demo.sh dynamics/script_ID_quadprog_example
# Interactive Octave with CASPR on the path:
#          docker run --rm -it osrr/darwinlau__caspr:demo octave-cli --eval \
#              "addpath('/opt/CASPR/octave_port/shims'); caspr_octave_init();" --persist
FROM gnuoctave/octave:9.4.0

ENV CASPR_HOME=/opt/CASPR
COPY . /opt/CASPR
RUN cd /opt/CASPR \
 && rm -rf .git data/config \
 && bash docker/octave_port.sh /opt/CASPR /opt/CASPR/docker \
 && chmod -R a+rwX /opt/CASPR

WORKDIR /opt/CASPR
CMD ["/opt/CASPR/docker/run_demo.sh"]
