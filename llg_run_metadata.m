function metadata = llg_run_metadata(cfg, entry_sources)
%LLG_RUN_METADATA Capture effective inputs and source identity before integration.
% The caller records rng_after immediately after the solver returns.
if nargin < 2
    entry_sources = {};
end
[~, constants] = normalize_params(cfg);
metadata = struct();
metadata.schema_version = 2;
metadata.config = cfg;
metadata.constants = constants;
metadata.units = result_units(cfg);
metadata.component_order = {'x', 'y', 'z'};
metadata.initial_magnetization = cfg.initial.magnetization;
metadata.solver = cfg.solver;
metadata.solver.sample_count = round(cfg.solver.runtime / cfg.solver.tstep) + 1;
metadata.solver.first_time = 0;
metadata.solver.last_time = (metadata.solver.sample_count - 1) * cfg.solver.tstep;
metadata.solver.integration_time_scale = 1;
metadata.solver.rhs_scale = constants.gam / (1 + cfg.material.damping^2);
if cfg.solver.dimensionless
    metadata.solver.integration_time_scale = ...
        cfg.solver.g * cfg.fields.Hk / (1 + cfg.material.damping^2);
    metadata.solver.rhs_scale = 1;
end
metadata.solver.normalization = 'after each full RK4 step';
metadata.solver.thermal_sampling = 'three normrnd draws per RHS evaluation; four RHS calls per step';
metadata.solver.limitations = 'Thermal RK4 and dimensionless modes are not validated by the dimensional deterministic baselines.';

provenance = struct();
provenance.created_utc = char(datetime('now', 'TimeZone', 'UTC', ...
    'Format', 'yyyy-MM-dd''T''HH:mm:ssXXX'));
provenance.rng_before = rng;
repo_root = fileparts(mfilename('fullpath'));
provenance.git = git_identity(repo_root);
provenance.runtime = struct('matlab_version', version, ...
    'matlab_release', version('-release'), 'platform', computer, ...
    'toolboxes', ver, 'cpu_threads_available_to_jvm', ...
    double(java.lang.Runtime.getRuntime().availableProcessors()), ...
    'processor_identifier', getenv('PROCESSOR_IDENTIFIER'));
if isempty(provenance.runtime.processor_identifier)
    provenance.runtime.processor_identifier = 'unavailable: PROCESSOR_IDENTIFIER is not set';
end
source_names = {'default_params', 'validate_params', 'normalize_params', ...
    'physical_constants', 'rk4_4llg_solver', 'field_eta', 'LLG_solver', ...
    'llg_run_metadata', 'llg_file_sha256', 'validate_llg_output_path'};
source_paths = cellfun(@which, source_names, 'UniformOutput', false);
source_paths = unique([source_paths, entry_sources], 'stable');
provenance.sources = struct('path', {}, 'sha256', {});
for k = 1:numel(source_paths)
    file_name = source_paths{k};
    provenance.sources(k).path = file_name;
    provenance.sources(k).sha256 = llg_file_sha256(file_name);
end
provenance.source_retention = 'Hashes identify source bytes; retain the corresponding files to replay uncommitted code.';
metadata.provenance = provenance;
end

function identity = git_identity(repo_root)
identity = struct('root', repo_root);
[status, output] = system(sprintf('git -C "%s" rev-parse --show-toplevel 2>&1', repo_root));
identity.probe_exit_status = status;
identity.probe_output = strtrim(output);
if status ~= 0
    identity.status = 'unavailable';
    return;
end
commands = {'rev-parse HEAD', 'branch --show-current', 'status --porcelain --untracked-files=all'};
fields = {'commit', 'branch', 'working_tree'};
identity.status = 'available';
for k = 1:numel(commands)
    [status, output] = system(sprintf('git -C "%s" %s 2>&1', repo_root, commands{k}));
    identity.(fields{k}) = strtrim(output);
    if status ~= 0
        identity.status = 'incomplete';
        identity.probe_exit_status = status;
        identity.probe_output = strtrim(output);
        return;
    end
end
identity.dirty = ~isempty(identity.working_tree);
end

function units = result_units(cfg)
% All unlisted input quantities are dimensionless, including flags and tensors.
units = struct('tt', 's', 'magnetization', '1', 'internal_Ms', 'A/m', ...
    'effective_flux_density', 'T', 'torque_amplitudes', 'T');
units.config = dimensionless_units(cfg);
units.config.material.Ms = 'emu/cm^3';
geometry_names = fieldnames(cfg.geometry);
for k = 1:numel(geometry_names)
    units.config.geometry.(geometry_names{k}) = 'm';
end
units.config.solver.runtime = 's';
units.config.solver.tstep = 's';
units.config.solver.method = 'selection';
units.config.solver.g = 'legacy dimensionless-mode scaling input';
units.config.fields.Hk = 'T';
units.config.fields.external = 'T';
units.config.torques.stt.current_density = 'A/m^2';
units.config.torques.sot.current_density = 'A/m^2';
units.config.torques.sot.spin_diffusion_length = 'm';
units.config.thermal.temperature = 'K';
units.config.output.line_width = 'points';
units.constants = struct('gam', 'rad/(s T)', 'ele', 'C', 'mu_0', 'T m/A', ...
    'mub', 'J/T', 'hbar_over_e_eVs_or_Js_per_C', 'J s/C', 'kb', 'J/K');
end

function units = dimensionless_units(cfg)
units = struct();
names = fieldnames(cfg);
for k = 1:numel(names)
    if isstruct(cfg.(names{k}))
        units.(names{k}) = dimensionless_units(cfg.(names{k}));
    else
        units.(names{k}) = '1';
    end
end
end
