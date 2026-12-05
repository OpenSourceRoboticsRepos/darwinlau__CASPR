% Octave shim for MATLAB linprog using Octave's core glpk():
%   min f'x  s.t. A x <= b, Aeq x = beq, lb <= x <= ub
function [x, fval, exitflag, output, lambda] = linprog(f, A, b, Aeq, beq, lb, ub, varargin)
  if nargin < 4, Aeq = []; end
  if nargin < 5, beq = []; end
  if nargin < 6, lb = []; end
  if nargin < 7, ub = []; end
  f = f(:); n = numel(f);
  if isempty(A), A = zeros(0, n); end
  if isempty(Aeq), Aeq = zeros(0, n); end
  if isempty(lb), lb = -Inf(n, 1); end
  if isempty(ub), ub = Inf(n, 1); end
  AA = [A; Aeq]; bb = [b(:); beq(:)];
  ctype = [repmat('U', 1, size(A, 1)), repmat('S', 1, size(Aeq, 1))];
  vartype = repmat('C', 1, n);
  param.msglev = 0;
  if isempty(AA)   % glpk needs at least one constraint row
    AA = zeros(1, n); bb = 0; ctype = 'U';
  end
  [x, fval, errnum, extra] = glpk(f, AA, bb, lb(:), ub(:), ctype, vartype, 1, param);
  if errnum == 0 && extra.status == 5
    exitflag = 1;
  elseif extra.status == 6 || extra.status == 3 || extra.status == 4 || extra.status == 1
    exitflag = -2;
  else
    exitflag = -2;
  end
  if exitflag ~= 1, x = NaN(n, 1); fval = NaN; end
  output = struct('message', sprintf('glpk errnum %d status %d', errnum, extra.status));
  lam = -extra.lambda(:);   % glpk sign convention -> MATLAB (>= 0 for active <=)
  ni = size(A, 1);
  lambda = struct('ineqlin', lam(1:min(ni, numel(lam))), 'eqlin', lam(ni+1:end), ...
                  'lower', max(extra.redcosts(:), 0), 'upper', max(-extra.redcosts(:), 0));
end
