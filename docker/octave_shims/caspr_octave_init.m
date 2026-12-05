% Octave replacement for initialise_CASPR.m (headless, no matlab.unittest).
% Adds CASPR + the Octave port (enum shims, function shims) to the path and
% writes data/config/CASPR_environment.mat like setup_CASPR does.
function caspr_octave_init(home)
  if nargin < 1, home = getenv('CASPR_HOME'); end
  if isempty(home), home = '/opt/CASPR'; end
  cd(home);
  warning('off', 'all');
  p = strsplit(genpath(home), pathsep);
  keep = cellfun(@isempty, strfind(p, '.git')) & cellfun(@isempty, strfind(p, 'octave_port')) & cellfun(@isempty, strfind(p, [home '/docker']));
  addpath(p{keep});
  addpath([home '/octave_port/shims']);   % shims shadow MATLAB-only functions
  addpath([home '/octave_port/enums']);
  CASPR_homepath = home;
  CASPR_version = 20191021;
  CASPR_model_config_path = [home '/data/model_config'];
  CASPR_GUI_dev_model_config = 0;
  log_level = CASPRLogLevel.INFO;
  log_path = [home '/data/logs/CASPR_log.txt'];
  if ~exist([home '/data/config'], 'dir'), mkdir([home '/data/config']); end
  if ~exist([home '/data/logs'], 'dir'), mkdir([home '/data/logs']); end
  save('-mat7-binary', [home '/data/config/CASPR_environment.mat'], 'CASPR_homepath', 'CASPR_version', ...
       'CASPR_model_config_path', 'CASPR_GUI_dev_model_config', 'log_level', 'log_path');
  addpath([home '/data/config']);
  fprintf('[caspr-octave] CASPR initialised in %s (Octave %s)\n', home, OCTAVE_VERSION);
end
