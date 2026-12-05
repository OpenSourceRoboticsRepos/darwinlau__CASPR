% Octave shim for verLessThan. For 'matlab', Octave is reported as
% MATLAB 8.3 (R2014a): CASPR's @double/round.m then uses its own
% round(x, n) implementation (Octave's builtin round has no digits arg).
function r = verLessThan(pkgname, v)
  if strcmpi(pkgname, 'matlab')
    r = compare_versions('8.3', v, '<');
  else
    l = pkg('list', pkgname);
    if isempty(l), error('verLessThan: package "%s" is not installed', pkgname); end
    r = compare_versions(l{1}.version, v, '<');
  end
end
