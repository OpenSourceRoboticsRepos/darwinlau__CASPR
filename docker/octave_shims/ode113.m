% Octave shim: ode113 (Adams-Bashforth-Moulton) is not in Octave; use ode45.
function varargout = ode113(varargin)
  [varargout{1:nargout}] = ode45(varargin{:});
end
