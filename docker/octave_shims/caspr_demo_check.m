% Validation run after one CASPR example script (as a script, so it sees the
% example's workspace). Prints "[check] PASS|FAIL <name>: ..." lines.
cc_ok = true; cc_msg = {};
cc_cat = @(c) cell2mat(reshape(c, 1, []));
if exist('idsim', 'var')
  F = cc_cat(idsim.cableForces);
  nerr = sum(cellfun(@(e) double(e ~= IDSolverExitType.NO_ERROR), idsim.IDExitType));
  % equilibrium residual of the ID result: M q_dd + C + G = -L' f  (CASPR convention)
  cc_ok = cc_ok && all(isfinite(F(:))) && nerr == 0;
  cc_msg{end+1} = sprintf('ID: %d steps, %d cables, force range [%.3f, %.3f] N, solver errors %d, mean solve time %.2f ms', ...
      size(F, 2), size(F, 1), min(F(:)), max(F(:)), nerr, 1e3*mean(idsim.compTime));
end
if exist('fdsim', 'var')
  Qfd = cc_cat(fdsim.trajectory.q); Qref = cc_cat(trajectory.q);
  e = max(abs(Qfd(:) - Qref(:)));
  cc_ok = cc_ok && isfinite(e) && e < 1e-2;
  cc_msg{end+1} = sprintf('FD vs reference trajectory: max |q_fd - q_ref| = %.3e', e);
end
if exist('ctrl_sim', 'var')
  Qc = cc_cat(ctrl_sim.trajectory.q); Qref = cc_cat(trajectory_ref.q);
  n = min(size(Qc, 2), size(Qref, 2));
  e = max(max(abs(Qc(:, 1:n) - Qref(:, 1:n))));
  cc_ok = cc_ok && isfinite(e) && e < 5e-2;
  cc_msg{end+1} = sprintf('CTC control: %d steps, max tracking error %.3e', n, e);
end
for cc_v = {'sim', 'iksim'}
  if exist(cc_v{1}, 'var') && isa(eval(cc_v{1}), 'InverseKinematicsSimulator')
    s = eval(cc_v{1}); L = cc_cat(s.cableLengths);
    cc_ok = cc_ok && all(isfinite(L(:))) && all(L(:) > 0);
    cc_msg{end+1} = sprintf('IK: %d steps, %d cables, lengths [%.4f, %.4f] m', size(L, 2), size(L, 1), min(L(:)), max(L(:)));
  end
end
if exist('fksim', 'var')
  e = fksim.lengthErrorTotal;
  cc_ok = cc_ok && isfinite(e) && e < 1e-2;
  cc_msg{end+1} = sprintf('FK: total cable-length error %.3e', e);
end
if isempty(cc_msg), cc_ok = false; cc_msg{1} = 'no simulator object found'; end
cc_res = {'FAIL', 'PASS'};
fprintf('[check] %s %s: %s\n', cc_res{cc_ok + 1}, getenv('CASPR_CASE'), strjoin(cc_msg, '; '));
