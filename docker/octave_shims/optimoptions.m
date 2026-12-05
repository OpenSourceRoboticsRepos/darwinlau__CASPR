% Octave shim for MATLAB optimoptions: returns a struct (solver + options).
function o = optimoptions(solver, varargin)
  if isa(solver, 'function_handle'), solver = func2str(solver); end
  if isstruct(solver), o = solver; else o = struct('Solver', solver); end
  for k = 1:2:numel(varargin)
    o.(varargin{k}) = varargin{k+1};
  end
end
