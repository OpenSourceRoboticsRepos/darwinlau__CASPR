% Octave shim for MATLAB quadprog using Octave's core qp():
%   min 0.5 x'Hx + f'x  s.t. A x <= b, Aeq x = beq, lb <= x <= ub
function [x, fval, exitflag, output, lambda] = quadprog(H, f, A, b, Aeq, beq, lb, ub, x0, options)
  if nargin < 3, A = []; end
  if nargin < 4, b = []; end
  if nargin < 5, Aeq = []; end
  if nargin < 6, beq = []; end
  if nargin < 7, lb = []; end
  if nargin < 8, ub = []; end
  if nargin < 9, x0 = []; end
  n = size(H, 1);
  f = f(:);
  if isempty(x0), x0 = zeros(n, 1); end
  maxit = 200;
  if nargin >= 10 && isstruct(options)
    if isfield(options, 'MaxIter'), maxit = max(options.MaxIter, 200); end
    if isfield(options, 'MaxIterations'), maxit = max(options.MaxIterations, 200); end
  end
  H = (H + H') / 2;
  [x, obj, info, lam] = qp(x0(:), H, f, Aeq, beq(:), lb(:), ub(:), [], A, b(:), struct('MaxIter', maxit));
  fval = obj;
  switch info.info
    case 0, exitflag = 1;      % global (or local for non-convex) optimum
    case 1, exitflag = 1;
    case 3, exitflag = 0;      % max iterations
    case 6, exitflag = -2;     % infeasible
    otherwise, exitflag = -2;
  end
  output = struct('iterations', info.solveiter, 'message', sprintf('qp info %d', info.info));
  % qp() multipliers: [equality; lb; ub; inequality]  (Octave convention)
  ne = size(Aeq, 1); nl = numel(lb); nu = numel(ub); ni = size(A, 1);
  lam = lam(:);
  lambda = struct('eqlin', [], 'lower', [], 'upper', [], 'ineqlin', []);
  if numel(lam) >= ne + nl + nu + ni
    lambda.eqlin = lam(1:ne);
    lambda.lower = lam(ne+1:ne+nl);
    lambda.upper = lam(ne+nl+1:ne+nl+nu);
    lambda.ineqlin = lam(ne+nl+nu+1:ne+nl+nu+ni);
  end
end
